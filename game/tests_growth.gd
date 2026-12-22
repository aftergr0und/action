extends SceneTree
# Weapon skills, mastery, the mage and the elements.

const L = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
const P = preload("res://profile.gd")
const E = P.E
var checks = 0
var failures = 0

func check(ok,what):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",what)

func skills():
	for slot in L.TYPES.size():
		for active in 4:
			var name = str([slot,active])
			var f = Fight.new(L.TYPES[slot].new())
			f.weapon.config.might = 1
			var build = preload("res://build.gd").new()
			build.slot = slot
			build.apply(f)
			f.boss.intro = 0
			f.boss.gap = 9999
			f.p.x = f.b.x-60
			f.aim = f.b
			if slot==7:
				f.weapon.set_stance([0,0,2,1][active])
			else: f.weapon.energy = f.weapon.config.capacity
			f.step({"skill":true})
			check(not f.weapon.move and f.cast.id<0,"locked skill "+name)
			build.ranks[active] = 1
			build.active = active
			if slot==0 and active==2:
				# Dives from a jump only.
				f.step({"jump":true})
				for tick in 10: f.step()
			f.step({"skill":true})
			check(f.weapon.move or f.cast.id>=0,"starts "+name)
			for tick in 260: f.step()
			check(f.boss.hp<f.boss.cfg.hp,"hits "+name)
			check(f.cast.id<0 and f.weapon.move=="","ends "+name)

func mastery():
	P.data = P.fresh()
	check(P.points("bow")==1 and P.learn("bow",0) and P.data.mastery.bow.active==0 and P.points("bow")==0,"the first skill opens at once")
	check(not P.learn("bow",1),"no points, no skill")
	check(not P.ready_skill("bow",1),"unlearned skills cannot be worn")
	var wins = 0
	while P.data.mastery.bow.level<20:
		P.train("bow","normal",true,"B",1.0)
		wins += 1
		if wins==8: check(P.earned(P.data.mastery.bow.level)>=20 and P.earned(P.data.mastery.bow.level)<=30,"about half a tree after eight wins")
	check(P.earned(20)==43 and wins<25,"level 20 gives 43 points")
	check(P.data.mastery.katana.level==1,"weapons learn apart")
	for i in [1,1,4,4,4,6]: P.learn("bow",i)
	check(P.data.mastery.bow.ranks[6]==0,"speed needs reach first")
	var lost = P.train("dual","normal",false,"C",0.5)
	check(lost.gain>0 and lost.gain<P.K.mastery.win.normal*0.5,"a loss teaches a little")

func granting():
	P.data = P.fresh()
	check(P.grant()=={} ,"the mage wants materials")
	var seen = [0,0,0,0]
	for i in 40000:
		P.data.elements = {}
		P.data.materials = {"steel":15,"garon1":1,"iella1":1,"volkar1":1}
		seen[E.kinds[P.grant().id].grade] += 1
	for i in 4: check(absf(seen[i]/400.0-E.grades[i].odds)<2,"odds of grade %d" % i)
	check(P.amount("steel")==0 and P.commons()==0,"and takes them")
	P.data.elements = {}
	var draws = 0
	P.give({"steel":100000,"garon1":100000})
	while P.grantable():
		P.grant()
		draws += 1
	check(draws==49 and P.data.elements.values().all(func(x): return x==7),"seven elements, seven levels, nothing wasted")
	check(P.wear("fire",0) and P.wear("ice",1) and P.data.worn==["fire","ice"],"two worn")
	P.wear("ice",0)
	check(P.data.worn==["ice","fire"],"the other key swaps")
	P.wear("holy",0)
	check(P.data.worn==["holy","fire"],"never more than two")
	P.wear("holy",0)
	check(P.data.worn==["","fire"],"and off again")
	check(not P.wear("none",0),"only owned ones")

func saves():
	P.data = P.fresh()
	P.give({"steel":7})
	P.train("hammer","hard",true,"S",1.0)
	P.learn("hammer",2)
	P.data.elements = {"bolt":3}
	P.data.worn = ["","bolt"]
	var kept = P.checked(JSON.parse_string(JSON.stringify(P.data)))
	check(kept==P.data,"growth survives a save")
	var old = JSON.parse_string(JSON.stringify(P.data))
	for key in ["mastery","elements","worn"]: old.erase(key)
	var back = P.checked(old)
	check(back.materials.steel==7 and back.mastery==P.fresh().mastery and back.worn==["",""],"older saves gain a fresh tree")
	old = JSON.parse_string(JSON.stringify(P.data))
	old.mastery.hammer.ranks = [5,5,5,5,5,5,5,5]
	old.elements.nothing = 4
	old.worn = ["bolt","bolt"]
	back = P.checked(old)
	check(back.mastery.hammer.ranks.max()==0 and not back.elements.has("nothing") and back.worn==["bolt",""],"edited saves are trimmed")

func elements():
	for id in E.kinds:
		var f = Fight.new(L.TYPES[0].new())
		var build = preload("res://build.gd").new()
		build.elements = [id,""]
		var speed = f.gear.speed
		build.apply(f)
		f.boss.intro = 0
		f.boss.gap = 9999
		f.p.x = f.b.x-60
		f.boss.shoot(f.p+Vector2(30,-20),Vector2.ZERO,f.boss.cfg.beats.values()[0])
		f.step({"element1":true})
		check(f.boss.hp==f.boss.cfg.hp and f.cast.log.size()==1,id+" gathers first")
		for i in int(E.wind): f.step()
		check(f.cast.log.any(func(x): return x[0]=="blow" and x[3]) and f.boss.hp<f.boss.cfg.hp and f.cast.ready[0]>f.time,id+" strikes")
		match id:
			"water": check(not f.boss.shots and f.cast.push>0,"wave clears shots and pushes")
			"wind": check(f.gear.speed>speed and f.cast.lift>0,"wind is quick and lifts")
			"holy": check(f.cast.shield>f.time,"holy shields")
		var at = f.b
		for i in 20: f.step()
		if id=="water": check(f.b.x>at.x+20,"pushed back")
		if id=="wind": check(f.b.y<f.cfg.floor-20,"in the air")
		for i in 40: f.step()
		check(f.b.y==f.cfg.floor,id+" boss stands again")
		var hp = f.boss.hp
		f.weapon.hit_kind = "j1"
		f.strike(10,0)
		f.strike(10,0)
		f.strike(10,0)
		match id:
			"fire": check(f.boss.burn>f.time,"burns")
			"water": check(f.boss.wet>f.time and hp-f.boss.hp>31,"wet")
			"poison": check(f.boss.venom==5 and hp-f.boss.hp>31.5,"venom")
			"bolt": check(hp-f.boss.hp>33,"third hit chains")
			"ice": check(f.boss.slow_until>f.time,"slowed")
		if id=="holy":
			f.hp = 0.5
			f.step()
			f.hp = 0
			f.step()
			check(f.hp==1,"survives once")
			f.hp = 0
			f.step()
			check(f.hp==0,"but only once")

# Every chain, pressed the way a player presses it.
func arena(slot,dist=40):
	var f = Fight.new(L.TYPES[slot].new())
	f.weapon.config.might = 1 # the moves own numbers, before the weapon-wide balance
	f.boss.intro = 0
	f.boss.gap = 9999
	f.cfg.combo_bonus = [0,0,0]
	f.b.x = f.p.x+dist
	return f

func wait(f,n,keys={}):
	for i in n: f.step(keys)

func idle(f):
	for i in 200:
		if not f.weapon.move and f.grounded: return
		f.step()

func rolled(f,n=1):
	for i in n:
		f.step({"dodge":true})
		wait(f,f.cfg.roll-1)
		if i<n-1: wait(f,f.cfg.recovery+2)

func parried(f,late=3):
	f.step({"parry":true})
	wait(f,late)
	f.receive(f.boss.cfg.beats.cut)
	check(f.parries==1,"perfect parry")

func lands(f,id,least,before):
	check(f.weapon.move==id,"%s starts, got '%s'" % [id,f.weapon.move])
	idle(f)
	wait(f,30)
	check(before-f.boss.hp>=least,"%s hits for %.0f" % [id,before-f.boss.hp])

func chains():
	# Katana.
	var f = arena(0)
	rolled(f)
	f.step({"light":true})
	lands(f,"step",16,f.boss.hp)
	f = arena(0,60)
	var x = f.p.x
	f.step({"dodge":true})
	wait(f,f.cfg.roll-3)
	f.step({"light":true})
	wait(f,3)
	check(f.weapon.move=="step","pressed late in the roll it still comes out")
	f = arena(0)
	f.step({"jump":true})
	wait(f,14)
	f.step({"heavy":true})
	check(f.vy>0 and not f.grounded,"falls fast")
	lands(f,"fall",20,f.boss.hp)
	f = arena(0)
	for i in 3:
		f.step({"light":true})
		idle(f)
	f.step({"heavy":true})
	check(f.weapon.move=="still","sheathes")
	idle(f)
	var hp = f.boss.hp
	f.step({"light":true})
	idle(f)
	check(is_equal_approx(hp-f.boss.hp,8*1.3),"next attack is stronger")
	hp = f.boss.hp
	f.step({"light":true})
	idle(f)
	check(is_equal_approx(hp-f.boss.hp,8),"only the next one")
	f = arena(0)
	parried(f)
	hp = f.boss.meter
	f.step({"heavy":true})
	lands(f,"scale",26,f.boss.hp)
	# Hammer.
	f = arena(1)
	rolled(f)
	f.step({"light":true})
	lands(f,"uplift",22,f.boss.hp)
	f = arena(1)
	f.step({"light":true})
	idle(f)
	f.step({"heavy":true})
	wait(f,2)
	check(f.weapon.move=="tap","first slam")
	wait(f,f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-3)
	f.step({"heavy":true})
	wait(f,4)
	lands(f,"crush",48,f.boss.hp)
	f = arena(1,200)
	f.step({"heavy":true,"held":true})
	wait(f,30,{"held":true})
	var began = f.weapon.charge_at
	x = f.p.x
	f.step({"dodge":true,"held":true})
	wait(f,f.cfg.roll,{"held":true})
	check(f.weapon.charging and f.weapon.charge_at==began and f.p.x>x+60,"the charge rolls along")
	wait(f,90-30-f.cfg.roll,{"held":true})
	f.step()
	check(f.weapon.move=="smash3","and is released in full")
	f = arena(1)
	parried(f)
	hp = f.boss.meter
	f.step({"light":true})
	check(f.weapon.move=="bulwark","bulwark starts")
	wait(f,9)
	check(f.boss.meter>hp+30 or f.boss.stun,"bulwark shakes")
	# Dual blades.
	f = arena(2)
	f.step({"light":true})
	f.step({"jump":true})
	wait(f,6)
	check(f.weapon.move=="soar" and not f.grounded,"leaps out of the ground chain")
	for i in 12:
		if f.weapon.move=="soar": f.step()
	f.step({"light":true})
	check(f.weapon.move=="a2","and goes on in the air")
	wait(f,10)
	f.step({"heavy":true})
	lands(f,"plunge",11,f.boss.hp)
	f = arena(2,90)
	rolled(f,2)
	f.b.x = f.p.x+40
	f.step({"light":true})
	lands(f,"cross",26,f.boss.hp)
	f = arena(2)
	rolled(f)
	f.step({"light":true})
	check(f.weapon.move=="d1","one dodge is not enough")
	f = arena(2)
	parried(f)
	f.step({"light":true})
	lands(f,"flow",36,f.boss.hp)
	# Bow.
	f = arena(3,200)
	f.weapon.energy = 0
	rolled(f)
	f.step({"heavy":true})
	lands(f,"flip",5,f.boss.hp)
	f = arena(3,100)
	f.weapon.energy = 0
	for i in 3:
		f.step({"light":true})
		for k in 30:
			if f.weapon.move: f.step()
	f.step({"heavy":true})
	lands(f,"scatter",12,f.boss.hp)
	f = arena(3,90)
	f.step({"jump":true})
	wait(f,14)
	f.step({"light":true})
	lands(f,"strafe",10,f.boss.hp)
	f = arena(3,60)
	f.build = L.trained()
	f.build.elements = ["",""]
	parried(f)
	x = f.b.x
	f.step({"light":true})
	lands(f,"boom",20,f.boss.hp)
	check(f.b.x>x+30,"the blast pushes the boss")
	great()
	sickle()
	knuckle()
	await staff()
	await gauntlet()
	gauntlet_pilots()
	single_hits()
	for slot in L.TYPES.size(): check(L.controls(slot).size()>=9,"the lists name them")

# Holds K for n ticks, then lets go.
func held(f,n):
	f.step({"heavy":true,"held":true})
	wait(f,n-1,{"held":true})
	f.step()

func great():
	var f = arena(4)
	for i in 2:
		var before = f.boss.hp
		f.step({"light":true})
		lands(f,"g"+str(i+1),[12,15][i],before)
	for row in [[10,"tap"],[34,"slash1"],[70,"slash2"],[112,"slash3"]]:
		f = arena(4)
		held(f,row[0])
		lands(f,row[1],15,f.boss.hp)
	# Joined charges: each starts where the last one ended, the third is the finisher.
	f = arena(4)
	held(f,34)
	for row in [[2,"slash2"],[3,"apex"]]:
		while f.weapon.move: f.step({"heavy":true,"held":true})
		check(f.weapon.charging and f.weapon.charge_at<=f.time-f.weapon.config.charge[row[0]-2],"starts one stage up")
		while f.time-f.weapon.charge_at<f.weapon.config.charge[row[0]-1]: f.step({"held":true})
		f.step()
		check(f.weapon.move==row[1],"joined "+row[1]+" got "+f.weapon.move)
	f = arena(4)
	held(f,70)
	while f.weapon.move: f.step({"heavy":true,"held":true})
	f.step()
	check(f.weapon.move=="tap","no free slash without charging on")
	f = arena(4)
	held(f,34)
	idle(f)
	wait(f,40)
	f.step({"heavy":true,"held":true})
	check(f.weapon.charge_at==f.time,"too late to join")
	# Shoulder charge.
	f = arena(4,200)
	f.step({"heavy":true,"held":true})
	wait(f,20,{"held":true})
	var x = f.p.x
	wait(f,10,{"held":true,"right":true})
	check(is_equal_approx(f.p.x-x,10*f.cfg.speed/60.0*0.3*f.gear.speed),"walks at 30%")
	var began = f.weapon.charge_at
	x = f.p.x
	f.step({"dodge":true,"held":true})
	var hp = f.hp
	f.receive(f.boss.cfg.beats.cut)
	check(is_equal_approx(hp-f.hp,f.boss.cfg.beats.cut.damage*f.boss.mod.damage/f.gear.defense*0.5),"no safety, half damage")
	wait(f,f.weapon.config.ram,{"held":true})
	check(f.weapon.charging and f.weapon.charge_at==began and f.p.x>x+50 and f.time-f.roll_at>100,"keeps the charge and moves")
	f.step({"heavy":true,"held":true})
	f.step()
	check(f.weapon.move=="slash2","pushes on at stage two, got "+f.weapon.move)
	f = arena(4)
	f.step({"heavy":true,"held":true})
	f.receive(f.boss.cfg.beats.cut)
	check(not f.weapon.charging,"an ordinary hit breaks the charge")
	# Chains.
	f = arena(4)
	held(f,112)
	while f.weapon.move=="slash3": f.step({"light":true})
	lands(f,"backcut",23,f.boss.hp)
	f = arena(4,90)
	f.step({"dodge":true})
	wait(f,3)
	f.receive(f.boss.cfg.beats.cut)
	check(f.dodges==1,"perfect dodge")
	wait(f,f.cfg.roll)
	f.b.x = f.p.x+40
	f.step({"heavy":true})
	lands(f,"quick",30,f.boss.hp)
	f = arena(4)
	for i in 2:
		f.step({"light":true})
		idle(f)
	f.step({"heavy":true})
	check(f.weapon.move=="rise","rises")
	while f.weapon.move=="rise": f.step()
	check(not f.grounded,"is in the air")
	f.step({"heavy":true})
	lands(f,"g_plunge",42,f.boss.hp)
	f = arena(4)
	f.step({"jump":true})
	wait(f,6)
	f.step({"heavy":true})
	lands(f,"cleave",28,f.boss.hp)
	f = arena(4)
	parried(f,1)
	f.step({"heavy":true,"held":true})
	f.step()
	check(f.weapon.move=="slash2","a perfect parry fills two stages")
	# Full spirit.
	f = arena(4)
	held(f,112)
	check(f.weapon.energy==0,"nothing before the blow")
	idle(f)
	check(f.weapon.energy==30,"charged blows fill spirit")
	wait(f,60)
	f.weapon.energy = 100
	held(f,112)
	check(f.weapon.move=="awake" and f.weapon.energy==0,"awakened slash")
	lands(f,"awake",126,f.boss.hp)
	f = arena(4)
	f.build = preload("res://build.gd").new()
	f.build.slot = 4
	f.build.active = 3
	f.weapon.energy = 30
	f.step({"skill":true})
	check(not f.weapon.move,"release needs spirit")
	# Saves from before the sword.
	var old = P.fresh()
	old.mastery.katana.level = 7
	old.items.erase("great")
	old.mastery.erase("great")
	var back = P.checked(JSON.parse_string(JSON.stringify(old)))
	check(back.items.has("great") and back.mastery.has("great") and back.mastery.katana.level==7,"old saves gain the greatsword")
	# A save from before the three weapons and two bosses, with things in it.
	old = P.fresh()
	for id in ["great","sickle","knuckle","staff","charge"]:
		old.items.erase(id)
		old.mastery.erase(id)
	for id in old.materials.keys():
		if id.begins_with("orgon") or id.begins_with("serin"): old.materials.erase(id)
	old.materials.steel = 41
	old.materials.volkar3 = 2
	old.mastery.bow.level = 9
	old.items.katana.level = 5
	old.elements = {"bolt":3}
	old.worn = ["bolt",""]
	back = P.checked(JSON.parse_string(JSON.stringify(old)))
	check(back.materials.steel==41 and back.materials.volkar3==2 and back.mastery.bow.level==9 and back.items.katana.level==5 and back.elements=={"bolt":3} and back.worn==["bolt",""],"an older save keeps all it had")
	check(["great","sickle","knuckle","staff","charge"].all(func(id): return back.items.has(id) and back.mastery.has(id)) and back.materials.get("serin3",0)==0,"and gains the new weapons")
	var mine = P.data
	old.records = {"volkar":{"normal":{"clears":1,"grade":"B","time":90.0}}}
	P.data = P.checked(JSON.parse_string(JSON.stringify(old)))
	check(P.open("orgon") and not P.open("serin"),"who beat Volkar before Orgon existed finds his door open")
	old.version = 1
	old.records.orgon = {"easy":{"clears":1,"grade":"B","time":90.0}}
	P.data = P.checked(JSON.parse_string(JSON.stringify(old)))
	check(["karsha","marionetta","serin"].all(func(x): return P.open(x)),"who had Serin open finds every new door open")
	P.data = P.checked(JSON.parse_string(JSON.stringify(P.data)))
	check(P.open("serin"),"and it stays so after saving")
	old.version = 2
	P.data = P.checked(JSON.parse_string(JSON.stringify(old)))
	check(P.open("karsha") and not P.open("marionetta") and not P.open("serin"),"new saves open them one by one")
	P.data = mine

func hooked(dist=110):
	var f = arena(5,dist)
	f.step({"heavy":true})
	for i in 30:
		if f.weapon.hook=="boss" and not f.weapon.move: break
		f.step()
	check(f.weapon.hook=="boss","the hook catches the boss")
	return f

func sickle():
	var f = arena(5,120)
	for i in 3:
		var before = f.boss.hp
		f.step({"light":true})
		lands(f,"w"+str(i+1),7,before)
	f = arena(5)
	for i in 2:
		var before = f.boss.hp
		f.step({"light":true})
		lands(f,"s"+str(i+1),5.5,before)
	check(f.weapon.energy>0,"hits wind the chain up")
	f.weapon.energy = 80
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.energy==40,"a hit halves it")
	var slow = f.weapon.config.moves.w1.reach
	f.weapon.energy = 100
	f.weapon.start(f,"w1")
	check(f.weapon.stats.reach>slow*1.2 and f.weapon.stats.damage>f.weapon.config.moves.w1.damage*1.29,"spin adds reach and damage")
	# Fly in, then the spinning cut.
	f = hooked()
	var x = f.p.x
	f.step({"heavy":true})
	f.step()
	check(f.weapon.move=="fly" and f.weapon.invulnerable(),"a tap flies, safe at first")
	var hp = f.boss.hp
	for i in 20:
		if f.weapon.move!="fly": break
		f.step()
	check(f.weapon.move=="reap" and f.p.x>x+40,"arrives with a slash")
	idle(f)
	check(hp-f.boss.hp>=17,"which hits")
	hp = f.boss.hp
	f.step({"light":true})
	lands(f,"wheel",25,hp)
	var light = Fight.new(L.TYPES[2].new())
	light.boss.intro = 0
	light.weapon.hit_kind = "j1"
	light.strike(10,0)
	check(is_equal_approx(light.boss.cfg.hp-light.boss.hp,10*light.weapon.config.might),"the weapon-wide balance reaches the boss (%s)" % (light.boss.cfg.hp-light.boss.hp))
	# Hold to tie.
	f = hooked()
	f.step({"heavy":true,"held":true})
	wait(f,f.weapon.config.hold+1,{"held":true})
	check(f.weapon.hook=="bind" and f.boss.slow_until>f.time,"a hold ties the boss and slows it")
	hp = f.boss.hp
	f.step({"light":true})
	check(f.weapon.move=="lash","beats the tied boss")
	idle(f)
	var meter = f.boss.meter
	x = f.b.x
	wait(f,int(f.weapon.config.bind))
	check(f.weapon.hook=="" and f.boss.meter>=meter+10 and f.b.x<x-10,"the chain pulls and shakes as it comes loose")
	check(hp-f.boss.hp>=25+10,"lash and pull hurt")
	f.p.x = f.b.x-110
	f.step({"heavy":true})
	wait(f,24)
	f.step({"heavy":true,"held":true})
	wait(f,f.weapon.config.hold+1,{"held":true})
	check(f.weapon.hook!="bind","not again for eight seconds")
	f = arena(5)
	parried(f)
	check(f.weapon.hook=="bind","a perfect parry ties at once")
	# Anchors: swing, let go, catch the next one.
	f = arena(5,320)
	f.p.x = 90
	f.b.x = 440
	f.step({"jump":true})
	wait(f,16)
	f.step({"heavy":true})
	for i in 12:
		if f.weapon.move=="swing": break
		f.step()
	check(f.weapon.move=="swing","hangs from an anchor")
	x = f.p.x
	wait(f,28)
	check(f.weapon.move=="swing" and not f.grounded and f.p.x>x+40,"swings forward, %.0f" % (f.p.x-x))
	f.step({"jump":true})
	check(f.weapon.move=="" and f.vy<-200,"a jump lets go upwards")
	wait(f,14)
	f.step({"heavy":true})
	for i in 12:
		if f.weapon.move=="swing": break
		f.step()
	check(f.weapon.move=="swing" and f.weapon.target.x>200,"and the next anchor is in reach")
	wait(f,200)
	check(f.grounded and f.weapon.move=="","never stuck in the air")
	# Air chain into the drop.
	f = arena(5,60)
	f.step({"jump":true})
	wait(f,8)
	for i in 3:
		f.step({"light":true})
		check(f.weapon.move=="a"+str(i+1),"air lash %d" % i)
		while f.weapon.move: f.step()
	check(not f.grounded,"air hits keep you up")
	f.step({"heavy":true})
	lands(f,"plumb",22,f.boss.hp)
	f = arena(5,200)
	rolled(f)
	x = f.p.x
	f.step({"light":true})
	lands(f,"recoil",15,f.boss.hp)
	check(f.p.x<x-40,"backs off while striking")
	f = arena(5)
	f.boss.shoot(f.p-Vector2(20,20),Vector2.ZERO,f.boss.cfg.beats.fan)
	f.build = preload("res://build.gd").new()
	f.build.slot = 5
	f.build.active = 0
	f.step({"skill":true})
	wait(f,20)
	check(f.boss.shots.is_empty(),"the storm sweeps shots away")

func weaved(f):
	f.step({"dodge":true})
	wait(f,3)
	f.receive(f.boss.cfg.beats.cut)
	check(f.dodges==1,"weaves under the blow")

func knuckle():
	var m = arena(6,36).weapon.config.moves
	var f = arena(6,36)
	for i in 4:
		var before = f.boss.hp
		f.step({"light":true})
		lands(f,"p"+str(i+1),m.p4.damage,before) if i==3 else idle(f)
	f = arena(6,36)
	for i in 4:
		f.step({"light":true})
		idle(f)
	f.step({"heavy":true})
	lands(f,"finish",m.finish.damage,f.boss.hp)
	f = arena(6,36)
	f.step({"heavy":true})
	f.step()
	lands(f,"blow",m.blow.damage,f.boss.hp)
	f = arena(6,36)
	f.step({"heavy":true,"held":true})
	wait(f,36,{"held":true})
	f.step()
	lands(f,"iron",m.iron.damage,f.boss.hp)
	# Weaving.
	f = arena(6,200)
	var x = f.p.x
	rolled(f)
	var other = arena(0,200)
	var y = other.p.x
	rolled(other)
	check(absf((f.p.x-x)*2-(other.p.x-y))<2,"half the distance of a dodge")
	for row in [["light","cjab"],["heavy","cblow"]]:
		f = arena(6,60)
		weaved(f)
		check(f.weapon.counter_until-f.time>=20,"0.4 seconds to answer")
		f.b.x = f.p.x+34
		f.step({row[0]:true})
		lands(f,row[1],m[row[1]].damage,f.boss.hp)
	f = arena(6,60)
	weaved(f)
	f.b.x = f.p.x+34
	f.step({"light":true})
	idle(f)
	f.step({"light":true})
	lands(f,"flow",m.flow.damage*5,f.boss.hp)
	f = arena(6,60)
	rolled(f)
	f.step({"light":true})
	check(f.weapon.move=="p1","no counter without a blow to duck")
	# Parries.
	f = arena(6,36)
	parried(f,1)
	f.step({"light":true})
	lands(f,"rush",m.rush.damage*5,f.boss.hp)
	f = arena(6,36)
	parried(f,1)
	var meter = f.boss.meter
	var hp = f.boss.hp
	f.step({"heavy":true})
	check(f.weapon.move=="ascend","ascends")
	while f.weapon.move=="ascend": f.step()
	check(hp-f.boss.hp>=m.ascend.damage and (f.boss.stun or f.boss.meter>=meter+m.ascend.breaks) and not f.grounded,"a great blow that lifts off")
	hp = f.boss.hp
	f.step({"light":true})
	lands(f,"barrage",m.barrage.damage*3,hp)
	f = arena(6,36)
	f.step({"jump":true})
	wait(f,12)
	f.step({"heavy":true})
	lands(f,"dunk",m.dunk.damage,f.boss.hp)
	# Risk: more damage taken, weak blocks.
	f = arena(6,36)
	other = arena(0,36)
	for one in [f,other]: one.receive(one.boss.cfg.beats.cut)
	check(is_equal_approx(f.max_hp-f.hp,(other.max_hp-other.hp)*1.15),"+15% damage taken")
	f = arena(6,36)
	f.step({"parry":true})
	wait(f,12)
	hp = f.hp
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.energy==0 and is_equal_approx(hp-f.hp,f.boss.cfg.beats.cut.damage*f.boss.mod.damage*1.15*0.5),"a plain block stops half")
	# Frenzy.
	f = arena(6,36)
	f.weapon.energy = 99
	f.step({"light":true})
	idle(f)
	check(f.weapon.frenzied,"full spirit breaks loose")
	f.weapon.start(f,"iron")
	check(is_equal_approx(f.weapon.stats.breaks,f.weapon.config.moves.iron.breaks*1.5),"more stagger")
	wait(f,600)
	check(not f.weapon.frenzied and f.weapon.energy==0,"for ten seconds")

func staff_key(code,pressed):
	var key = InputEventKey.new()
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func staff_press(a,f,codes):
	a.f = f
	a.freeze = 0
	for code in codes:
		staff_key(code,true)
	await physics_frame
	a._physics_process(0)
	for code in codes: staff_key(code,false)
	await physics_frame

func staff():
	var m = arena(7,50).weapon.config.moves
	var f
	var a = preload("res://arena.gd").new()
	root.add_child(a)
	a.set_physics_process(false)
	var routes = [["","plant","shield"],["vault","","pole_whirl"],["pole_rise","slide",""]]
	for source in 3:
		f = arena(7,45)
		f.weapon.set_stance(source)
		for id in [["t1","t3","t4"],["low1","low2","low3"],["jab1","jab2","jab3","jab4","jab5"]][source]:
			var before = f.boss.hp
			await staff_press(a,f,[KEY_J])
			check(f.weapon.move==id,"J "+id)
			idle(f)
			check(f.boss.hp<before,"hit "+id)
		check(f.weapon.energy==f.weapon.chain,"same stance trickle")
		wait(f,20) # past the link that would follow the string
		await staff_press(a,f,[KEY_D,KEY_K])
		check(f.weapon.move==["pole_plunge","v1","ward"][source],"walking K never vaults")
		var hp_k = f.boss.hp
		idle(f)
		check(f.boss.hp<hp_k,"K hits "+str(source))
		for to in 3:
			if source==to: continue
			for n in [1,2,3]:
				f = arena(7,40)
				var w = f.weapon
				w.set_stance(source)
				for j in n:
					f.step({"light":true})
					if j<n-1: idle(f)
					else: wait(f,w.stats.wind)
				await staff_press(a,f,[KEY_S,KEY_K if to==(source+2)%3 else KEY_J])
				var id = routes[source][to]
				check(w.move==id and w.stance==to,"switch "+id)
				check(is_equal_approx(w.stats.damage,m[id].damage*(1.3 if n>=2 else 1.0)),"bonus "+id+str(n))
				check(w.energy==n+w.config.fresh,"switch flow "+id)
				var hp_before = f.boss.hp
				wait(f,8)
				check(f.boss.hp<hp_before and (not w.move or id=="vault"),"transition hits in nine ticks "+id)
	# The S modifier survives releasing both keys during recovery.
	for reverse in [false,true]:
		f = arena(7,40)
		f.step({"heavy":true})
		for tick in 80:
			if f.grounded and f.weapon.age>=f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-2: break
			f.step({"down":true})
		f.step({"down":true,"heavy" if reverse else "light":true})
		wait(f,2)
		check(f.weapon.move==("shield" if reverse else "plant"),"buffered switch, however long S was held")
	f = arena(7,40)
	f.step({"jump":true})
	f.step({"light":true})
	idle(f)
	check(f.weapon.hits==4,"heaven airborne four hits")
	f = arena(7,40)
	f.weapon.set_stance(2)
	f.step({"parry":true})
	wait(f,9)
	check(f.parry_grade()==2,"human extended perfect window")
	f.receive(f.boss.cfg.beats.cut)
	f.step({"light":true})
	check(f.weapon.stats.damage>m.trip.damage,"human counter")
	for i in [1,2,3]:
		f = arena(7,40)
		f.weapon.set_stance([0,1,0,2][i])
		f.weapon.skill(f,i)
		check(not f.weapon.move,"wrong stance rejects "+str(i))
	# Kicks round the planted staff.
	f = arena(7,50)
	f.weapon.set_stance(1)
	var hp = f.boss.hp
	for id in ["v1","v2","v3"]:
		f.step({"heavy":true})
		for i in 30:
			if f.weapon.move==id: break
			f.step()
		check(f.weapon.move==id and f.weapon.planted()==1,"kick "+id)
	idle(f)
	check(hp-f.boss.hp>=m.v1.damage+m.v2.damage+m.v3.damage,"all three land")
	# Over the boss.
	f = arena(7,70)
	var x = f.b.x
	f.weapon.set_stance(1)
	f.step({"heavy":true,"down":true})
	check(f.weapon.move=="vault","earth to heaven vault")
	var high = 0.0
	for i in 90:
		if f.weapon.move!="vault": break
		f.step({"right":true})
		high = maxf(high,f.cfg.floor-f.p.y)
	check(high>70 and f.p.x>x and f.face==-1,"over the boss, facing it again")
	lands(f,"alight",m.alight.damage,f.boss.hp)
	f = arena(7,90)
	f.weapon.set_stance(1)
	f.step({"heavy":true,"down":true})
	wait(f,16)
	f.step({"light":true})
	check(is_equal_approx(f.weapon.stats.damage,m.halo.damage*1.3),"the spin out of a vault is stronger")
	lands(f,"halo",m.halo.damage,f.boss.hp)
	# On top of the staff: a low blow passes underneath.
	f = arena(7,50)
	f.weapon.set_stance(1)
	f.step({"heavy":true})
	wait(f,9)
	f.step({"jump":true})
	check(f.weapon.move=="perch","jump climbs the staff")
	wait(f,10)
	check(f.cfg.floor-f.p.y==46 and not Rect2(0,f.cfg.floor-30,480,30).intersects(f.body(f.p,f.cfg)),"above low blows")
	hp = f.boss.hp
	f.step({"light":true})
	check(f.weapon.move=="heel","heel drop")
	while f.weapon.move=="heel": f.step()
	check(hp-f.boss.hp>=m.heel.damage,"which lands")
	f.step({"light":true})
	lands(f,"spring",m.spring.damage,f.boss.hp)
	f = arena(7,50)
	f.weapon.set_stance(1)
	f.step({"heavy":true})
	wait(f,9)
	f.step({"jump":true})
	wait(f,120)
	check(f.grounded and f.weapon.move=="","never stuck up there")
	# Parry, sweep, slam.
	f = arena(7,45)
	parried(f)
	var meter = f.boss.meter
	f.step({"light":true})
	check(f.weapon.move=="trip","a perfect parry sweeps the legs")
	while f.weapon.move=="trip": f.step()
	check(f.boss.stun or f.boss.meter>=meter+m.trip.breaks,"and staggers hard")
	f.step({"light":true})
	lands(f,"fell",m.fell.damage,f.boss.hp)
	# Held: shots come back, purple ones do not.
	f = arena(7,200)
	f.weapon.set_stance(2)
	f.step({"heavy":true,"held":true})
	wait(f,30,{"held":true})
	check(f.weapon.move=="ward","holding spins the staff")
	var shot = f.boss.cfg.beats.cut.duplicate()
	for color in ["blue","purple"]:
		shot = shot.duplicate()
		shot.size = 8
		shot.color = color
		shot.damage = 1
		f.boss.shoot(f.p+Vector2(30,-30),Vector2(-1,0),shot)
	f.step({"held":true})
	check(f.boss.shots.filter(func(s): return s.get("mine",false)).size()==1 and f.boss.shots.size()==2,"bats the blue one back only")
	x = f.p.x
	f.step({"held":true,"left":true})
	check(absf(x-f.p.x-f.cfg.speed/60.0*0.5)<0.01,"walks at half speed")
	f.step()
	check(f.weapon.move=="pole_pierce","release thrust")
	# Full flow empties over ten seconds; switch moves are faster and stronger meanwhile.
	f = arena(7,40)
	for i in 5:
		f.step({"down":true,"light":true})
		idle(f)
	f.step()
	check(f.weapon.flow>580,"flow opens by itself")
	for early in [true,false]:
		if not early:
			wait(f,600)
			check(not f.weapon.flowing() and not f.weapon.energy,"flow runs dry after ten seconds")
		f.weapon.cancel()
		f.p.x = f.b.x-40
		f.weapon.set_stance(0)
		for i in 2:
			f.step({"light":true})
			if i==0: idle(f)
			else: wait(f,f.weapon.stats.wind)
		f.step({"down":true,"light":true})
		var s = f.weapon.stats
		check(f.weapon.move=="plant" and is_equal_approx(s.damage,m.plant.damage*(1.6 if early else 1.3)),"switch bonus "+str(early))
		check(s.wind+s.active+s.end==(5 if early else 9),"switch length "+str(early))
		idle(f)
	# R is the equipped skill whatever the flow.
	for full in [false,true]:
		for i in 4:
			f = arena(7,40)
			f.weapon.set_stance([0,0,2,1][i])
			f.build = preload("res://build.gd").new()
			f.build.slot = 7
			f.build.active = i
			f.build.ranks[i] = 1
			if full:
				f.weapon.energy = 100
				f.step()
			await staff_press(a,f,[KEY_R])
			check(f.weapon.move==f.weapon.config.skills[i] and f.weapon.flowing()==full,"R is the skill "+str([full,i]))
	f = arena(7,40)
	f.weapon.energy = 100
	f.step()
	f.step({"skill":true})
	check(f.weapon.move=="gyre","no other move on R")
	a.free()

func gauntlet_pilots():
	for pilot in [preload("res://pilot.gd").new(0),preload("res://pilot_human.gd").new(0)]:
		var a = preload("res://arena.gd").new()
		a.f = arena(8,40)
		a.f.weapon.ready_at = 500
		a.f.boss.stun = 400
		a.f.weapon.energy = 175
		var jab = false
		var resumed = false
		for i in 360:
			var w = a.f.weapon
			var saved = w.resume_until>=a.f.time and w.level>0
			a.advance_frame(pilot.drive(a,8))
			if w.move=="e1" and w.level: jab = true
			if saved and w.charging and w.level: resumed = true
			if a.f.charged_damage: break
		check(jab and resumed and a.f.charged_damage>0,"pilot saves charge with a jab and releases")
		a.free()

# First damage event on fresh normal Garon, full weapon resource, no previous hits or gear.
func single_hits():
	var best = 0.0
	for slot in L.TYPES.size():
		var peak = 0.0
		var source = ""
		var levels = {}
		for id in L.TYPES[slot].new().config.moves:
			var f = Fight.new(L.TYPES[slot].new())
			f.boss.intro = 0
			var w = f.weapon
			w.energy = w.config.capacity
			if slot==0: f.focus_until = 1
			if slot==4 and id in w.config.skills:
				w.charge(f,3)
				w.skill(f,w.config.skills.find(id))
			elif slot==6 and id=="release": w.skill(f,3)
			else: w.start(f,id)
			var damage = w.stats.damage
			if slot==3 and id in ["pierce","boom"]: damage *= w.config.point_blank*w.config.gale_power
			var hp = f.boss.hp
			w.hit_kind = id
			f.strike(damage,w.stats.breaks)
			levels[id] = hp-f.boss.hp
			if levels[id]>peak:
				peak = levels[id]
				source = id
		if slot<3:
			var f = Fight.new(L.TYPES[slot].new())
			f.boss.intro = 0
			var hp = f.boss.hp
			var k = f.cast.K
			var art = k.damage.slice(slot*4,slot*4+4).max()
			f.cast.edge = f.weapon.config.focus if slot==0 else 1.0
			f.cast.hit(f,art,0)
			if hp-f.boss.hp>peak:
				peak = hp-f.boss.hp
				source = "art"
		print("W2 hit ",L.NAMES[slot]," ",source," ",peak)
		if slot==8:
			print("W2 stage 3 ",levels.nova)
			check(levels.nova>best and levels.reactor_blast>best,"both beat all direct hits")
		best = maxf(best,peak)

func real_hold(a,f,ticks):
	a.f = f
	a.freeze = 0
	staff_key(KEY_K,true)
	await physics_frame
	a._physics_process(0)
	await physics_frame
	for i in ticks-1: a._physics_process(0)
	staff_key(KEY_K,false)
	await physics_frame
	a._physics_process(0)

func gauntlet():
	var a = preload("res://arena.gd").new()
	root.add_child(a)
	a.set_physics_process(false)
	var f = arena(8)
	for i in 4:
		await staff_press(a,f,[KEY_J] if i==0 else [KEY_D,KEY_J])
		check(f.weapon.move=="e"+str(i+1),"direction continues jab "+str(i))
		idle(f)
	check(f.weapon.energy==4*f.weapon.config.heat and f.b.y<f.cfg.floor,"jab pressure and uppercut")
	wait(f,16)
	check(f.b.y==f.cfg.floor,"boss lands")
	for code in [KEY_A,KEY_D]:
		f = arena(8,140)
		var x = f.p.x
		await staff_press(a,f,[code,KEY_J])
		check(f.weapon.move=="jet" and f.face==(-1 if code==KEY_A else 1),"direction starts dash")
		if code==KEY_D:
			check(f.p.x>x+5,"dash step")
			idle(f)
			await staff_press(a,f,[KEY_D,KEY_J])
			check(f.weapon.move=="e2","dash opens a string")
	f = arena(8)
	await staff_press(a,f,[KEY_SHIFT])
	wait(f,f.cfg.roll)
	await staff_press(a,f,[KEY_J])
	check(f.weapon.move=="bodyblow","slide")
	for code in [KEY_J,KEY_K]:
		f = arena(8,150)
		await staff_press(a,f,[KEY_SPACE])
		wait(f,8)
		if code==KEY_J:
			await staff_press(a,f,[code])
			wait(f,f.weapon.stats.wind)
			check(f.weapon.move=="hammerfall" and f.vy>0,"hammer fist")
		else:
			await real_hold(a,f,3)
			check(f.weapon.move=="rebound" and f.vy<0,"rebound")
			wait(f,14)
			await real_hold(a,f,2)
			check(not f.weapon.move,"once per jump")
	var sounds = []
	a.sound_requested.connect(func(cue):
		if cue.begins_with("coil"): sounds.append(cue))
	for row in [[23,"tackle"],[24,"piston"],[53,"piston"],[54,"cannon"],[95,"cannon"],[96,"nova"],[143,"nova"],[144,"reactor_blast"],[161,"reactor_blast"],[162,"reactor_blast"],[180,"reactor_blast"]]:
		f = arena(8)
		f.weapon.energy = 300
		sounds.clear()
		await real_hold(a,f,row[0])
		check(f.weapon.move==row[1],"real K "+str(row))
		if row[0]==144: check(sounds==["coil1","coil2","coil3","coil4"],"four ascending cues")
		if row[0]>=144:
			check(is_equal_approx(f.weapon.stats.damage,f.weapon.config.moves.nova.damage*1.8*(1.2 if row[0]<162 else 1.0)),"perfect "+str(row[0]))
		if row[0]==23:
			var x = f.b.x
			idle(f)
			check(f.b.x>x,"shoulder pushes")
		if row[0]==96:
			for i in f.weapon.stats.wind: a.advance_frame({})
			check(a.freeze==9,"overload stop")
	f = arena(8,180)
	await staff_press(a,f,[KEY_D,KEY_J])
	await real_hold(a,f,17+24)
	check(f.weapon.move=="piston","K held through long recovery")
	f = arena(8)
	await staff_press(a,f,[KEY_J])
	await real_hold(a,f,2)
	wait(f,7)
	check(f.weapon.move=="tackle","buffered tap stays short")
	f = arena(8)
	f.weapon.energy = 200
	f.step({"heavy":true,"held":true})
	wait(f,53,{"held":true})
	await staff_press(a,f,[KEY_J])
	await real_hold(a,f,50+int(a.feel.stops.e1))
	check(f.weapon.move=="nova","real K re-pressed during cancel jab continues to stage 3")
	# The cells decide how far a hold goes, and only the released stage is paid for.
	for cells in 4:
		f = arena(8)
		f.weapon.energy = cells*100+50 if cells<3 else 300
		await real_hold(a,f,145 if cells==3 else 400)
		check(f.weapon.move==["piston","cannon","nova","reactor_blast"][cells],"fuel caps the stage at "+str(cells))
		check(f.weapon.energy==(50 if cells<3 else 0) and f.hp==f.max_hp,"spent on release, no overheating "+str(cells))
		f = arena(8)
		f.weapon.energy = 300
		await real_hold(a,f,[24,54,96,144][cells])
		check(f.weapon.energy==300-100*cells,"stage costs "+str(cells))
	f = arena(8)
	f.step({"heavy":true,"held":true})
	wait(f,60,{"held":true})
	check(f.weapon.short() and f.weapon.level==1,"cells short")
	f.weapon.energy = 100
	wait(f,30,{"held":true})
	check(f.weapon.level==2,"goes on once there is fuel")
	f = arena(8)
	f.weapon.energy = 300
	f.hp = 3
	f.step({"heavy":true,"held":true})
	wait(f,180,{"held":true})
	check(f.hp==1 and f.locked-f.time==60 and not f.weapon.charging,"nonlethal heat")
	f = arena(8)
	f.weapon.energy = 300
	var start = f.p.x
	f.step({"heavy":true,"held":true,"right":true})
	check(is_equal_approx(f.p.x-start,f.cfg.speed/120.0),"half walk")
	wait(f,95,{"held":true})
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.level==2 and f.locked>f.time,"hit drops stage and staggers")
	wait(f,f.cfg.hurt)
	check(f.weapon.move=="cannon" and f.weapon.energy==200,"release during stun pays the lower stage")
	for delta in [30,31]:
		f = arena(8)
		f.weapon.energy = 100
		f.step({"heavy":true,"held":true})
		wait(f,53,{"held":true})
		f.step({"light":true})
		check(f.weapon.move=="e1" and f.weapon.level==2,"cancel jab")
		wait(f,delta-1)
		held(f,2)
		check(f.weapon.move==("cannon" if delta==30 else "tackle"),"resume "+str(delta))
	for i in 4:
		f = arena(8)
		var w = f.weapon
		f.build = preload("res://build.gd").new()
		f.build.slot = 8
		f.build.active = i
		f.build.ranks[i] = 1
		if i!=2: w.energy = 300
		await staff_press(a,f,[KEY_R])
		idle(f)
		match i:
			0:
				held(f,48)
				check(w.move=="nova" and w.surging(),"surge doubles")
				wait(f,480)
				check(not w.surging(),"surge ends")
			1:
				held(f,96)
				var hits_before = f.combo
				idle(f)
				check(f.combo==hits_before+3 and not w.armed,"two extra hits")
			2:
				f.step({"parry":true})
				f.receive({"color":"yellow","damage":1,"parry":true})
				check(w.level==2 and w.energy==w.config.parried+100 and not w.armed,"absorb and parry pressure")
				held(f,1)
				check(w.move=="cannon" and w.energy==w.config.parried,"absorbed stage pays for itself")
			3:
				held(f,210)
				check(w.move=="reactor_blast" and is_equal_approx(w.stats.damage,w.config.moves.nova.damage*5.4) and not w.armed,"one safe triple")
	f = arena(8)
	f.step({"dodge":true})
	wait(f,2)
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.energy==f.weapon.config.evade,"dodge pressure")
	f = arena(8)
	f.weapon.skill(f,2)
	idle(f)
	f.step({"parry":true})
	wait(f,10)
	f.receive({"color":"yellow","damage":1,"parry":true})
	check(f.weapon.level==2 and f.weapon.cells()==1,"ordinary yellow parry absorbs its own cell")
	a.free()
	for boss in [0,3]:
		f = Fight.new(L.TYPES[8].new(),L.BOSSES[boss].new("normal"))
		f.boss.intro = 0
		f.boss.gap = 500
		f.p.x = f.b.x-40
		f.weapon.energy = 300
		held(f,162)
		wait(f,f.weapon.stats.wind)
		check(f.boss.broken[0]>=0 if boss==0 else f.boss.core_until>f.time,"critical gimmick "+str(boss))

func click(at,button=MOUSE_BUTTON_LEFT):
	var e = InputEventMouseButton.new()
	e.position = at
	e.button_index = button
	e.pressed = true
	return current_scene.menu.mouse(e)

func spot(act,value=0):
	for s in current_scene.menu.spots:
		if s[0].size.x and s[1]==act and s[2]==value:
			return s[0].get_center()
	return Vector2(-1,-1)

func open(kind):
	current_scene.menu = current_scene.Menus.new(current_scene,kind)
	current_scene.overlay.queue_redraw()
	await process_frame
	await process_frame

# Every row of every screen stays inside the panel, and the mouse can do what the keys do.
func screens():
	P.path = "user://test_ui.json"
	P.data = P.fresh()
	for boss in P.G.bosses:
		for level in P.G.levels:
			P.win(boss,level,80.0,2,9,30)
	for id in P.G.materials: P.give({id:200})
	for id in P.catalogue():
		if id.contains("_"): P.craft(id)
	for id in P.data.items.keys():
		for i in 9: P.upgrade(id)
	for kind in P.G.runes: P.carve(kind+"1")
	for id in P.E.kinds: P.data.elements[id] = 5
	P.data.worn = ["fire","water"]
	change_scene_to_file("res://hub.tscn")
	await scene_changed
	current_scene.set_physics_process(false)
	for kind in ["door","forge","anvil","altar","rack","dojo","mage","settings","bag"]:
		await open(kind)
		var m = current_scene.menu
		for tab in maxi(1,m.TABS.get(kind,["",""] if kind!="door" else ["","",""]).size() if kind!="settings" else 1):
			m.tab = tab
			m.row = 0
			for row in m.rows().size():
				m.row = row
				current_scene.overlay.queue_redraw()
				await process_frame
				check(m.widest<=467,"%s %d %d fits: %.0f" % [kind,tab,row,m.widest])
	await runes_move()
	await open("rack")
	var m = current_scene.menu
	click(spot("tab",1))
	check(m.tab==1,"a click picks a tab")
	current_scene.overlay.queue_redraw()
	await process_frame
	click(spot("row",1))
	check(m.row==1,"a click picks a row")
	click(spot("ok"))
	check(P.data.equipped.helm==m.current(),"a click wears it")
	click(Vector2.ZERO,MOUSE_BUTTON_WHEEL_DOWN)
	check(m.row==2,"the wheel moves")
	check(click(spot("back"))=="close" and click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)=="close","cross and right button close")
	await open("mage")
	current_scene.menu.tab = 1
	current_scene.menu.row = 3
	current_scene.overlay.queue_redraw()
	await process_frame
	click(spot("wear",0))
	check(P.data.worn[0]==current_scene.menu.current(),"a click sets an element")
	current_scene.menu = null
	DirAccess.remove_absolute("user://test_ui.json")

# Moving runes between pieces, the strength numbers, and NEW.
func runes_move():
	var kept = P.data.duplicate(true)
	P.data = P.fresh()
	for id in ["garon_helm","iella_helm","katana_garon"]: P.data.items[id] = {"level":6,"runes":[]}
	P.data.items.garon_helm.level = 3
	P.data.items.iella_helm.runes = ["power2","life1"]
	P.data.equipped.helm = "garon_helm"
	await open("rack")
	var m = current_scene.menu
	m.tab = 1
	m.row = m.rows().find("garon_helm")
	m.key(KEY_R)
	check(m.item=="garon_helm" and "iella_helm|power2" in m.rows(),"runes in other pieces are offered")
	m.row = m.rows().find("iella_helm|power2")
	m.key(KEY_E)
	check(P.data.items.garon_helm.runes==["power2"] and P.data.items.iella_helm.runes==["life1"],"one step moves it")
	# The only socket is taken: the old rune goes to the bag.
	m.row = m.rows().find("iella_helm|life1")
	m.key(KEY_E)
	check(P.data.items.garon_helm.runes==["life1"] and P.data.runes.power2==1 and P.data.items.iella_helm.runes.is_empty(),"a full socket swaps")
	check(P.restore() and P.data.items.garon_helm.runes==["life1"] and P.data.runes.power2==1,"saved and loaded alike")
	check(not P.place("garon_helm","life1") and not P.place("katana","power2") and P.data.runes.power2==1,"nothing is lost when it cannot go in")
	P.data.runes.life3 = 1
	check(P.place("garon_helm","life3") and P.data.items.garon_helm.runes==["life3"] and P.data.runes.life1==1,"a better rune of the same kind replaces it")
	# Without sets in play, a piece with a higher number never makes the total lower.
	for slot in ["weapon","helm"]:
		var all = P.catalogue().filter(func(id): return P.info(id).slot==slot and (slot=="helm" or P.info(id).type=="katana"))
		P.data.equipped = {"weapon":"katana","helm":"","armor":"","charm":""}
		for id in all: P.data.items[id] = {"level":randi()%10,"runes":[]}
		all.sort_custom(func(a,b): return P.item_power(a)<P.item_power(b))
		for i in all.size()-1: check(P.power_with(all[i])<=P.power_with(all[i+1])+1,"numbers agree "+all[i])
	# Song's older saves know nothing of NEW.
	var old = P.data.duplicate(true)
	old.erase("new")
	check(P.checked(JSON.parse_string(JSON.stringify(old,"",true,true))).new==[],"old saves load")
	P.data = P.fresh()
	P.give({"steel":99,"garon1":99,"garon2":99})
	P.craft("garon_helm")
	check(P.data.new==["garon_helm"],"crafted things are new")
	await open("rack")
	m = current_scene.menu
	m.tab = 1
	m.row = 0
	m.key(KEY_S)
	check(P.data.new.is_empty(),"looking at it is enough")
	for i in 3: m.key(KEY_F)
	m.tab = 0
	m.key(KEY_Q)
	check(m.rows()==["katana"],"one kind of weapon")
	for i in L.TYPES.size(): m.key(KEY_Q)
	check(m.rows().size()==L.TYPES.size(),"all weapons again")
	P.data = kept

func _init():
	call_deferred("run")

func run():
	seed(7)
	skills()
	mastery()
	granting()
	saves()
	elements()
	await chains()
	await screens()
	print("Growth checks = %d failures = %d" % [checks,failures])
	quit(failures)

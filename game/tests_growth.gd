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
	for slot in 4:
		for active in 4:
			var name = str([slot,active])
			var f = Fight.new(L.TYPES[slot].new())
			var build = preload("res://build.gd").new()
			build.slot = slot
			build.apply(f)
			f.boss.intro = 0
			f.boss.gap = 9999
			f.p.x = f.b.x-60
			f.aim = f.b
			f.weapon.energy = f.weapon.config.capacity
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
	check(draws==35 and P.data.elements.values().all(func(x): return x==5),"seven elements, five levels, nothing wasted")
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
	old.mastery.hammer.ranks = [3,3,3,3,3,3,3,3]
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
		check(f.boss.hp<f.boss.cfg.hp and f.cast.ready[0]>f.time,id+" strikes")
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

func _init():
	seed(7)
	skills()
	mastery()
	granting()
	saves()
	elements()
	print("Growth checks = %d failures = %d" % [checks,failures])
	quit(failures)

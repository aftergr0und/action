extends SceneTree
# Tempering, rune words, the exchange, the hunter's paths and what is learned about a boss.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Fight = preload("res://fight.gd")
const Board = preload("res://board.gd")
const Glyph = preload("res://glyphs.gd")
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func duel(gear={}):
	var f = Fight.new(L.TYPES[0].new())
	f.gear.merge(gear,true)
	f.boss.intro = 0
	f.boss.gap = 9999
	return f

# Damage of one plain blow.
func blow(f):
	var hp = f.boss.hp
	f.combo = maxi(f.combo,0)
	f.strike(100,0)
	return hp-f.boss.hp

func known(gear,name_):
	for key in gear: check(key in ["might","lore","bounty"] or Fight.new().gear.has(key),"%s: %s does something" % [name_,key])

func tempering():
	P.data = P.fresh()
	P.data.items.garon_helm = {"level":15,"runes":["life1"]}
	P.data.equipped.helm = "garon_helm"
	for slot in P.data.equipped:
		check(P.T[slot].size()==4 and P.T[slot].all(func(x): return x.size()==2),"two ways four times "+slot)
		for pair in P.T[slot]:
			for one in pair:
				known(one.gear,one.name)
				check(one.text and Glyph.MAP.has(one.glyph),"shown "+one.name)
	check(P.untempered()==[["garon_helm",0],["garon_helm",1],["garon_helm",2]],"three choices wait at +15")
	check(not P.temper("garon_helm",3,0) and not P.temper("katana",0,0) and not P.temper("garon_helm",0,2),"not before its level")
	var plain = P.totals().defense
	check(P.temper("garon_helm",0,1) and is_equal_approx(P.totals().defense,plain+0.04),"the second way counts")
	check(P.temper("garon_helm",0,0) and is_equal_approx(P.totals().defense,plain) and P.totals().cooldown<1,"changed for free")
	# Nothing is lost when runes move between pieces.
	P.data.items.iella_helm = {"level":9,"runes":[]}
	P.equip("iella_helm")
	P.equip("garon_helm")
	check(P.way("garon_helm",0)==0 and P.data.items.garon_helm.runes==["life1"],"the choice stays with the piece")
	P.dress_up()
	check(P.untempered().is_empty() and P.way("garon_helm",0)==0,"the best kit fills open choices and leaves made ones")

func words():
	P.data = P.fresh()
	for one in P.W.words:
		known(one.gear,one.name)
		check(one.runes.size() in [2,3] and one.runes.all(func(x): return P.G.runes.has(x)),"runes of "+one.name)
		var worn = one.runes.map(func(x): return x+"1")
		check(one in P.words(worn) and not one in P.words(worn.slice(1)),"word "+one.name)
		P.data.items.katana = {"level":9,"runes":[]}
		var none = P.totals()
		P.data.items.katana.runes = worn
		check(one.gear.keys().all(func(key): return P.totals().get(key,0.0)!=none.get(key,0.0)),"counts "+one.name)
	for kind in P.G.runes: check(P.W.words.any(func(w): return kind in w.runes),"every rune is part of a word "+kind)

func exchange():
	P.data = P.fresh()
	P.data.materials = {"steel":12,"garon2":5,"iella2":1}
	var cost = P.swap_cost("volkar2")
	check(cost.get("volkar2",0)==0 and cost.steel==12 and cost.values().reduce(func(a,b): return a+b)==15,"three and some steel "+str(cost))
	check(cost.garon2==3 and P.swap("volkar2") and P.amount("volkar2")==1 and P.amount("steel")==0,"fullest first")
	var before = P.data.materials.duplicate()
	check(not P.swap("volkar2") and P.data.materials==before,"not without the price")
	check("garon2" not in P.swap_cost("garon2"),"never paid with itself")

func hunter():
	P.data = P.fresh()
	check(P.hunter_points()==0 and not P.walk(0),"no points at first")
	for i in 400: P.train("katana","abyss",true,"S",1.0)
	check(P.data.hunter.level==P.H.max and P.hunter_points()==P.H.max-1 and P.data.hunter.xp==0,"the last level")
	check(P.H.paths.size()==4 and P.H.max-1<P.H.paths.size()*6,"not enough for everything")
	for i in 4:
		for step in P.H.paths[i].steps:
			known(step.gear,step.text)
			P.forget()
		for k in 6:
			var before = P.totals()
			check(P.walk(i),"step %d of %d" % [k,i])
			check(P.totals()!=before,"each step counts %d %d" % [i,k])
		check(not P.walk(i),"six steps and no more")
	P.forget()
	check(P.hunter_points()==P.H.max-1 and P.data.hunter.ranks==[0,0,0,0],"all points back")
	var goal = P.goal("garon","hard")
	for k in 6: P.walk(0)
	check(P.goal("garon","hard")==goal,"the goals do not move with the hunter")
	P.data = P.fresh()
	var gain = P.train("bow","normal",false,"C",0.5)
	check(gain.hunter==0 and P.data.hunter.xp>0,"a loss teaches too")

func lore():
	P.data = P.fresh()
	check(P.lore("garon")[0]==0,"unknown")
	for i in 4: P.win("garon","abyss",90,3,20,20)
	check(P.lore("garon")[0]==3 and P.lore("iella")[0]==0,"four deep wins make three steps")
	var usual = P.bill(P.G.loot.abyss,"garon").garon1
	check(P.loot("garon","abyss","B").garon1==usual+1,"one more common find")
	P.data.hunter = {"level":6,"xp":0,"ranks":[0,0,0,2]}
	check(P.loot("garon","abyss","B").steel==roundi(P.G.loot.abyss[0]*1.1),"the hunt pays more steel")
	L.boss = 0
	L.climb = 0
	var f = duel()
	L.suit_up(f)
	check(f.gear.research==3,"known in the fight")
	var a = duel()
	var b = duel({"research":3})
	seed(1)
	var x = blow(a)
	check(is_equal_approx(blow(b),x*1.09),"hits harder")
	a.receive({"color":"purple","damage":20,"parry":false})
	b.receive({"color":"purple","damage":20,"parry":false})
	check(b.hp>a.hp,"and is hurt less")

func effects():
	var plain = blow(duel())
	var f = duel({"execute":0.15})
	check(is_equal_approx(blow(f),plain),"no execution yet")
	f.boss.hp = f.boss.cfg.hp*0.2
	f.combo = 0
	check(is_equal_approx(blow(f),plain*1.15),"below a third")
	f = duel({"tempo":0.03})
	f.combo = 45
	var g = duel()
	g.combo = 45
	check(is_equal_approx(blow(f),blow(g)*1.06),"two steps of twenty")
	f = duel({"streak":0.03})
	for i in 8: f.shine()
	check(f.flawless==5 and is_equal_approx(blow(f),plain*1.15),"five at most")
	f.receive({"color":"purple","damage":5,"parry":false})
	check(f.flawless==0,"gone with a wound")
	f = duel({"rush":30})
	f.weapon.ready_at = 100
	f.shine()
	check(f.weapon.ready_at==70,"skills come back sooner")
	f = duel({"aegis":1})
	g = duel()
	for one in [f,g]: one.receive({"color":"purple","damage":20,"parry":false})
	check(is_equal_approx(f.max_hp-f.hp,(g.max_hp-g.hp)/2) and "aegis" in f.events and f.aegis_at>f.time,"half of one blow")
	f = duel({"grit":0.2})
	g = duel()
	for one in [f,g]:
		one.hp = one.max_hp*0.3
		one.receive({"color":"purple","damage":10,"parry":false})
	check(f.hp>g.hp,"harder to finish")
	f = duel({"breather":5})
	f.hp = 50
	f.boss.stun = 60
	for i in 20: f.step({})
	check(f.hp==55,"one breath per fall %s" % f.hp)
	f = duel({"feast":0.15})
	f.hp = 50
	f.step({"potion":true})
	for i in int(f.cfg.drink)+2: f.step({})
	check(f.feast_until>f.time,"the feast begins")
	# Every weapon's skill lights the surge.
	for slot in L.TYPES.size():
		f = Fight.new(L.TYPES[slot].new())
		var build = preload("res://build.gd").new()
		build.slot = slot
		build.active = 0
		build.ranks = [1,0,0,0,0,0,0,0]
		build.apply(f)
		f.gear.surge = 0.2
		f.boss.intro = 0
		f.boss.gap = 9999
		f.weapon.energy = int(f.weapon.config.capacity)
		f.step({"skill":true})
		for i in 12: f.step({})
		check(f.surge_until>f.time,"surge of weapon %d" % slot)

func saves():
	P.data = P.fresh()
	P.data.items.katana.level = 10
	P.temper("katana",1,1)
	P.data.hunter = {"level":5,"xp":7,"ranks":[1,0,3,0]}
	P.path = "user://test_x2.json"
	var before = P.data.duplicate(true)
	P.store()
	P.data = P.fresh()
	check(P.restore() and P.data==before,"round trip")
	var bad = JSON.parse_string(JSON.stringify(before))
	bad.items.katana.ways = ["x",7,1,0,1,1]
	bad.hunter = {"level":99,"xp":-3,"ranks":[9,9,9,9]}
	var clean = P.checked(bad)
	check(clean.items.katana.ways==[-1,-1,1,0] and clean.hunter.level==P.H.max and clean.hunter.ranks==[0,0,0,0],"damaged ones are cleaned")
	bad.erase("hunter")
	bad.records = {"garon":{"hard":{"clears":9,"time":80.0,"grade":"A"}}}
	check(P.checked(bad).hunter.level>2,"older saves are paid for past wins")
	DirAccess.remove_absolute(P.path)
	P.path = ""

func press(code):
	current_scene.menu.key(code)

func screens():
	P.data = P.fresh()
	P.win("garon","normal",90,3,20,20)
	P.data.items.katana.level = 10
	P.data.hunter = {"level":4,"xp":0,"ranks":[0,0,0,0]}
	P.data.materials = {"steel":50,"iella1":9}
	check(P.advice()[1] in ["dojo","board"],"points are pointed out")
	change_scene_to_file("res://hub.tscn")
	await scene_changed
	for i in 3: await process_frame
	current_scene.set_physics_process(false)
	var open_ = func(kind,tab):
		current_scene.menu = current_scene.Menus.new(current_scene,kind)
		current_scene.menu.tab = tab
		current_scene.menu.row = 0
	open_.call("anvil",2)
	check(current_scene.menu.rows()==["katana|0","katana|1","katana|2"],"open steps and the next one")
	press(KEY_E)
	check(P.way("katana",0)==0,"E takes one")
	press(KEY_E)
	check(P.way("katana",0)==1,"and the other")
	press(KEY_S)
	press(KEY_S)
	press(KEY_E)
	check(P.way("katana",2)<0 and not current_scene.menu.good,"+15 is still shut")
	open_.call("dojo",2)
	press(KEY_E)
	check(P.data.hunter.ranks==[1,0,0,0],"a step on the path")
	press(KEY_R)
	check(P.hunter_points()==3,"and back")
	open_.call("mage",2)
	check(current_scene.menu.rows()==["garon1","garon2","garon3"],"only bosses already met")
	press(KEY_E)
	check(P.amount("garon1")>0 and P.amount("iella1")==6,"exchanged")

func _init():
	await process_frame
	tempering()
	words()
	exchange()
	hunter()
	lore()
	effects()
	saves()
	await screens()
	print("X2 checks = %d failures = %d" % [checks,failures])
	quit(int(failures>0))

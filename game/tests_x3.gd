extends SceneTree
# Schools: three ways of fighting with every weapon.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Fight = preload("res://fight.gd")
const Glyph = preload("res://glyphs.gd")
const School = preload("res://schools.gd")
const CONDITIONS = ["air","ground","near","far","slow","down","up","gauge","always"]
const EVENTS = ["hit","air","perfect","dodge","parry","endure","spend"]
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func duel(slot,index,mastery=40):
	var f = Fight.new(L.TYPES[slot].new())
	f.boss.intro = 0
	f.boss.gap = 9999
	if index>=0: School.new(P.G.weapons.keys()[slot],index,mastery).apply(f)
	return f

func blow(f,kind="j1"):
	var hp = f.boss.hp
	f.combo = 0
	f.weapon.hit_kind = kind
	f.strike(100,0)
	return hp-f.boss.hp

# Every name in the data is something the game knows.
func data():
	check(School.D.keys().filter(func(k): return k not in ["open","steps"])==P.G.weapons.keys(),"every weapon has schools")
	for slot in P.G.weapons.size():
		var type = P.G.weapons.keys()[slot]
		var w = L.TYPES[slot].new().config
		check(School.D[type].size()==3,"three for "+type)
		for one in School.D[type]:
			var tag = type+" "+one.id
			check(Glyph.MAP.has(one.glyph) and one.steps.size()==School.D.steps.size() and one.runes.all(func(x): return P.G.runes.has(x)),"shown "+tag)
			for key in one.lean: check(P.G.worth.has(key) or key in ["defense","health","crit"],"%s leans on %s" % [tag,key])
			for step in one.steps:
				check(step.text!="","words "+tag)
				for key in step: check(key in ["text","moves","config","plus","set","gear","stack","when","energy","heal","ready","echo"],"%s knows %s" % [tag,key])
				for names in step.get("moves",{}):
					for move in names.split(" "):
						check(w.moves.has(move) and step.moves[names].keys().all(func(k): return w.moves[move].has(k)),"%s move %s" % [tag,move])
				for key in step.get("config",{}): check(w.has(key),"%s config %s" % [tag,key])
				for key in step.get("plus",{}): check(w.has(key),"%s plus %s" % [tag,key])
				for key in step.get("gear",{}): check(Fight.new().gear.has(key),"%s gear %s" % [tag,key])
				for one_ in step.get("when",[]): check(one_["if"] in CONDITIONS,"%s if %s" % [tag,one_["if"]])
				var named = step.get("stack",{}).get("on",{}).keys()+step.get("energy",{}).keys()+step.get("heal",{}).keys()+step.get("ready",{}).keys()
				named += Array(step.get("stack",{}).get("spend","").split(" ",false))+Array(step.get("echo",{}).get("moves","").split(" ",false))
				for what in named: check(what in EVENTS or w.moves.has(what.trim_prefix("@")),"%s event %s" % [tag,what])

# Each school fights on for a while without a stumble, and differs from the plain weapon.
func rounds():
	for slot in 9:
		for index in 3:
			var f = duel(slot,index)
			var plain = duel(slot,-1)
			check(JSON.stringify(f.weapon.config)!=JSON.stringify(plain.weapon.config) or f.school.when.size()>0,"changes the weapon %d %d" % [slot,index])
			seed(slot*3+index)
			for i in 900:
				f.boss.hp = f.boss.cfg.hp
				f.p.x = f.b.x-60 if i%200==0 else f.p.x
				var keys = {}
				if i%9==0: keys[["light","light","heavy","light","skill"][i/9%5]] = true
				if i%70<30: keys.held = true
				if i%110==0: keys.jump = true
				if i%150==0: keys.dodge = true
				f.step(keys)
				if f.school.stack: check(f.school.stacks<=int(f.school.stack.max),"never above the top") if i%300==0 else null
			check(f.best_combo>0,"fights %d %d" % [slot,index])

func stacks():
	var f = duel(0,0,3)
	check(f.school.changes.size()==1 and duel(0,0,10).school.changes.size()==2 and duel(0,0,28).school.changes.size()==4,"steps open with mastery")
	for i in 5: f.school.event(f,"perfect")
	check(f.school.stacks==3 and "school_full" in f.events,"insight stops at three")
	var plain = blow(duel(0,-1),"counter")
	f.weapon.start(f,"counter")
	f.school.tick(f)
	check(f.school.stacks==0 and "school_spend" in f.events,"the counter takes it all")
	check(is_equal_approx(blow(f,"counter"),plain*1.66),"and hits for it")
	check(is_equal_approx(blow(f,"j1"),plain),"nothing else does")
	f.school.tick(f)
	check(is_equal_approx(blow(f,"counter"),plain*1.66),"the same move is not counted twice")
	f.weapon.start(f,"counter")
	f.school.tick(f)
	check(is_equal_approx(blow(f,"counter"),plain),"the next one starts empty")
	f.school.event(f,"perfect")
	f.time = f.school.until
	f.school.tick(f)
	check(f.school.stacks==0,"forgotten in time")
	# Momentum: every hit, a little faster, halved by a wound.
	f = duel(0,1)
	for i in 12: blow(f)
	check(f.school.stacks==10,"momentum")
	f.weapon.start(f,"j3")
	var end = f.weapon.stats.end
	f.school.tick(f)
	check(f.weapon.stats.end<end,"swings faster")
	f.school.hurt()
	check(f.school.stacks==5,"half is left after a wound")
	# The second cut only at the top.
	f = duel(0,1)
	blow(f)
	check(not "twin" in f.events,"no second cut yet")
	f.school.stacks = 10
	blow(f)
	check("twin" in f.events,"second cut")

func conditions():
	var plain = blow(duel(2,-1))
	var f = duel(2,1,3)
	check(is_equal_approx(blow(f),plain*0.94),"weaker on the ground")
	f = duel(2,1,3)
	f.grounded = false
	check(is_equal_approx(blow(f),plain*1.22),"stronger in the air")
	f = duel(5,0,3)
	f.p.x = f.b.x-200
	check(f.school.holds(f,"far") and not f.school.holds(f,"near"),"far")
	f.p.x = f.b.x-30
	check(f.school.holds(f,"near") and not f.school.holds(f,"far"),"near")
	# A gauge is filled by the weapon's own rule.
	f = duel(0,2)
	f.school.event(f,"charged")
	f.weapon.tick(f)
	check(f.weapon.energy==1,"the charged draw leaves ki")
	f = duel(6,1)
	f.weapon.energy = 99
	f.school.event(f,"p1")
	check(f.weapon.frenzied and f.weapon.brimming(),"spirit runs over into frenzy")
	# Armour while charging keeps the charge.
	f = duel(6,2,3)
	f.weapon.charging = true
	f.receive({"damage":10,"color":"red","parry":true})
	check(f.weapon.charging and f.hp<f.max_hp,"the iron fist does not let go")
	f = duel(6,-1)
	f.weapon.charging = true
	f.receive({"damage":10,"color":"red","parry":true})
	check(not f.weapon.charging,"without the school it does")

func saves():
	P.data = P.fresh()
	check(not P.follow("katana",0) and P.school("katana")<0,"needs some mastery")
	P.data.mastery.katana.level = 12
	P.data.mastery.katana.ranks = [2,0,0,0,1,0,0,0]
	P.data.mastery.katana.active = 0
	check(P.advice()[0].contains("유파") or P.advice()[1] in ["dojo","board"],"pointed out")
	check(P.follow("katana",0) and P.school("katana")==0 and not P.follow("katana",0),"chosen")
	var power = P.power()
	P.data.items.garon_helm = {"level":3,"runes":["life1"]}
	P.data.items.iella_helm = {"level":3,"runes":[]}
	P.equip("garon_helm")
	P.follow("katana",1)
	P.unlearn("katana")
	check(P.points("katana")==P.earned(12),"every point comes back")
	P.learn("katana",1)
	P.equip("iella_helm")
	P.follow("katana",0)
	check(P.data.mastery.katana.ranks[0]==2 and P.data.mastery.katana.active==0 and P.data.equipped.helm=="garon_helm","the first school kept its points and gear")
	check(P.data.items.garon_helm.runes==["life1"] and P.data.items.iella_helm.runes==[],"runes come along")
	P.equip("garon_helm")
	check(P.power()==power,"a school is not part of the power shown")
	var kept = P.checked(JSON.parse_string(JSON.stringify(P.data)))
	check(kept.mastery.katana.school==0 and kept.mastery.katana.plans["1"].ranks[1]==1 and kept.mastery.katana.plans["1"].kit.helm=="iella_helm","kept in the save")
	var bad = JSON.parse_string(JSON.stringify(P.data))
	bad.mastery.katana.school = 9
	bad.mastery.katana.plans = {"0":{"ranks":[5,5,5,5,5,5,5,5],"active":0,"kit":{}},"1":4,"2":{"ranks":["x"],"kit":[]}}
	bad.mastery.dual.erase("school")
	bad = P.checked(bad)
	check(bad.mastery.katana.school==-1 and bad.mastery.katana.plans=={} and bad.mastery.dual.school==-1,"nonsense is dropped")
	# The fight and the best kit know the school.
	L.sync()
	var f = Fight.new(L.equipped(),L.enemy())
	L.suit_up(f)
	check(f.school and f.school.id=="riposte" and f.school.changes.size()==2,"taken into the fight")
	P.dress_up()
	check(P.lean=={},"leaning ends with the choice")

func press(code): current_scene.menu.key(code)

func screens():
	P.data = P.fresh()
	for type in P.data.mastery: P.data.mastery[type].level = 40
	change_scene_to_file("res://hub.tscn")
	await process_frame
	await process_frame
	current_scene.menu = preload("res://menus.gd").new(current_scene,"dojo")
	var m = current_scene.menu
	check(m.schools(),"opens on the schools until one is chosen")
	for level in [1,40]:
		for type in P.data.mastery: P.data.mastery[type].level = level
		for tab in 9:
			for row in 3:
				m.tab = 1
				m.hand = tab
				m.row = row
				current_scene.overlay.queue_redraw()
				await process_frame
				await process_frame
				check(m.widest<=468,"fits %d %d %d: %d" % [level,tab,row,m.widest])
				check(m.lowest<=220,"room below %d %d %d: %d" % [level,tab,row,m.lowest])
	# Skills of every weapon stay inside their card.
	for hand in 9:
		for row in 8:
			m.tab = 0
			m.hand = hand
			m.row = row
			current_scene.overlay.queue_redraw()
			await process_frame
			check(m.widest<=468,"skill fits %d %d: %d" % [hand,row,m.widest])
	for type in P.G.weapons:
		for one in P.School.D[type]: check(m.lines(one.text,290).size()<=2,"two lines: "+one.name)
	m.tab = 1
	m.hand = 0
	m.row = 1
	press(KEY_E)
	check(P.school("katana")==1,"E takes it")
	press(KEY_D)
	check(m.paths(),"three pages")
	press(KEY_A)
	check(m.schools() and m.row==1,"back on the school in use")
	press(KEY_Q)
	check(m.hand==1 and m.schools(),"Q takes the next weapon and stays on the page")
	m.hand = 0
	press(KEY_A)
	check(m.moves(),"and the skills")
	m.row = 4
	press(KEY_E)
	check(P.data.mastery.katana.ranks[4]==1,"learning still works")
	press(KEY_R)
	check(P.data.mastery.katana.ranks[4]==1,"asks first")
	press(KEY_R)
	check(P.data.mastery.katana.ranks[4]==0,"then gives back")
	m.row = 1
	press(KEY_F)
	check(not m.good and P.data.mastery.katana.active<0,"what is not learned cannot be set")
	press(KEY_E)
	m.row = 0
	press(KEY_E)
	m.row = 1
	press(KEY_F)
	check(P.data.mastery.katana.active==1 and P.data.mastery.katana.ranks[1]==1,"F sets a skill and costs nothing")
	press(KEY_G)
	var ranks = P.data.mastery.katana.ranks
	check(P.data.mastery.katana.active==1 and ranks[1]==5 and ranks[4]==5 and P.points("katana")>=0 and not P.learnables("katana").any(func(i): return ranks[i]==0),"one press spends the points: %s, %d left" % [ranks,P.points("katana")])
	press(KEY_G)
	check(not m.good,"nothing left to spend")
	P.data.mastery.bow.level = 4
	P.spread("bow")
	check(P.data.mastery.bow.ranks[0]>0 and P.data.mastery.bow.ranks[4]>0 and P.data.mastery.bow.active==0,"a few points go to a skill and to strength first")
	press(KEY_R)
	press(KEY_D)
	press(KEY_A)
	press(KEY_R)
	check(P.data.mastery.katana.ranks[1]==5,"asking on one page does not carry over")

func _init():
	await process_frame
	data()
	rounds()
	stacks()
	conditions()
	saves()
	await screens()
	print("X3 checks = %d failures = %d" % [checks,failures])
	quit(int(failures>0))

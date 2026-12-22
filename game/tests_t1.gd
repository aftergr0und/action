extends SceneTree
# The move tables against the real moves, and the training ground.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Fight = preload("res://fight.gd")
# No key of their own: the brand going off, and a swing only the staff's parry pose still borrows.
const SILENT = {"bow":["detonate"],"staff":["t2"]}
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func listed(slot):
	var out = {}
	for entry in L.CONTROLS[slot][0]+L.CONTROLS[slot][1]+L.told(L.Links.basics(P.G.weapons.keys()[slot])):
		for id in entry[2].split(" ",false): out[id] = true
	return out

# Random keys, parries and dodges that succeed: every move a player can reach turns up.
func wander(slot,ticks):
	var seen = {}
	seed(77+slot)
	var f
	var held = 0
	var down = 0
	for t in ticks:
		# Half of the time only the attack keys, so that long strings and full charges come out whole.
		var calm = t%600<300
		if t%2400==0:
			L.slot = slot
			f = Fight.new(L.equipped())
			f.boss.intro = 0
			f.cfg.anchors = [[130,104],[240,92],[350,104]]
			f.p.x = randf_range(60,420)
		f.boss.gap = 9999
		f.boss.warn = 0
		f.boss.hp = f.boss.cfg.hp
		f.boss.meter = 0
		f.hp = f.max_hp
		f.b = Vector2(240,f.cfg.floor)
		if randf()<0.004: f.weapon.energy = [0,int(f.weapon.config.capacity)][randi()%2]
		var keys = {}
		held = maxi(0,held-1)
		down = maxi(0,down-1)
		if randf()<(0.1 if t%1200<900 else 0.02) and not (calm and held): keys.light = true
		if not held and randf()<(0.07 if not calm else 0.03):
			keys.heavy = true
			held = [1,1,14,60,130,230][randi()%6]
		if held: keys.held = true
		if randf()<(0.03 if not calm else 0.004): keys.jump = true
		if not calm and randf()<0.02: keys.dodge = true
		if not calm and randf()<0.02: keys.parry = true
		if randf()<0.01: down = 12
		if down: keys.down = true
		# Now and then a leap with nothing but light blows and one heavy at the end.
		var leap = t%900
		if leap<90:
			held = 0
			keys = {}
			if leap in [2,20]: keys.jump = true
			elif not f.grounded and f.weapon.chain<3: keys.light = true
			elif not f.grounded and not f.weapon.move: keys.heavy = true
		if randf()<0.012: keys.skill = true
		var way = sin(t*0.013)
		if absf(way)>0.5: keys["right" if way>0 else "left"] = true
		f.step(keys)
		# What the boss would do: something to parry, something to dodge.
		if f.guard==f.time: f.receive(f.boss.cfg.beats.cut)
		elif f.dodge_grade()==2 and randf()<0.3: f.receive(f.boss.cfg.beats.cut)
		if f.weapon.move: seen[f.weapon.move] = true
		if f.weapon.hit_kind: seen[f.weapon.hit_kind] = true
	if slot==4:
		# Full charges joined one after another, which no random hand manages.
		for t in 1200:
			f.weapon.energy = 0
			f.boss.warn = 0
			f.boss.gap = 9999
			f.boss.meter = 0
			f.boss.hp = f.boss.cfg.hp
			# Half of the time the full blow is answered by a light one.
			if t<600 and f.weapon.move=="slash3" : f.step({"light":true} if f.weapon.age>f.weapon.stats.wind+f.weapon.stats.active+f.weapon.config.flow else {})
			else: f.step({} if f.weapon.charging and f.weapon.level==3 else {"heavy":true,"held":true} if not f.weapon.charging else {"held":true})
			if f.weapon.move: seen[f.weapon.move] = true
	return seen

func tables():
	for slot in L.TYPES.size():
		var weapon = L.TYPES[slot].new()
		var id = P.G.weapons.keys()[slot]
		var skills = weapon.config.get("skills",[])
		var table = listed(slot)
		var real = {}
		for move in weapon.config.moves:
			if move not in skills and move not in SILENT.get(id,[]): real[move] = true
		for move in real: check(table.has(move),id+" table lacks "+move)
		for move in table: check(real.has(move),id+" table names a move that is gone: "+move)
		check(table.size()==real.size(),"%s: %d moves, %d in the table" % [id,real.size(),table.size()])
		var seen = wander(slot,90000)
		for move in table: check(seen.has(move),id+" cannot reach "+move)
		var wide = 0.0
		for entry in L.controls(slot): wide = maxf(wide,preload("res://arena.gd").TEXT.get_string_size(entry[0]+entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+6)
		check(wide<=208,"%s row too wide %d" % [id,wide])
		check(ceili((L.controls(slot).size()+5)/2.0)<=12,id+" fits two columns")
		check(P.K.text[slot].size()==4 and P.K.text[slot].all(func(x): return x!=""),id+" skill texts")
		var words = "".join(L.controls(slot).map(func(x): return x[1]))+L.GAUGE[slot]+L.INFO[slot]+"".join(P.K.text[slot])
		for bad in ["%","초 ","0.","배 피해"]: check(not words.contains(bad),id+" text has a number: "+bad)
		print(id," ",real.size()," moves, ",L.controls(slot).size()," rows")

func key(code):
	var event = InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	current_scene._unhandled_key_input(event)

func settle():
	for i in 3: await process_frame

func tap(action):
	Input.action_press(action)
	current_scene._physics_process(0)
	Input.action_release(action)
	await process_frame

func run(a,n,keys={}):
	var goal = a.f.time+n
	while a.f.time<goal: a.advance_frame(keys.duplicate())

func press(a,keys,held={}):
	var now = a.f.time
	a.pending = keys
	while a.f.time==now: a.advance_frame(held.duplicate())

func ground():
	P.path = "user://test_t1.json"
	S.path = "user://test_t1_settings.json"
	P.data = P.fresh()
	var before = P.data.duplicate(true)
	change_scene_to_file("res://hub.tscn")
	await scene_changed
	await settle()
	current_scene.set_physics_process(false)
	current_scene.f.p.x = 122
	await tap("interact")
	await settle()
	check(current_scene.scene_file_path=="res://ground.tscn","the camp door leads to the training ground")
	var a = current_scene
	a.set_physics_process(false)
	var g = a.f.boss
	check(a.f.cfg.arena==1440 and Fight.new().cfg.arena==480,"only here is the arena wide")
	# Walking across moves the view, and it stops at both ends.
	a.f.p.x = 1400
	run(a,60)
	check(a.cam==960,"view ends at the right wall")
	a.f.p.x = 60
	run(a,60)
	check(a.cam==0,"and at the left")
	# Every target takes hits and stays where it belongs, whatever weapon hits it.
	for slot in 9:
		a.wield(slot)
		g = a.f.boss
		check(a.f.weapon.config.get("id",P.G.weapons.keys()[0])==P.G.weapons.keys()[slot] and P.data==before,"weapon %d in hand, nothing saved" % slot)
		for i in g.targets.size():
			var t = g.targets[i]
			a.reset()
			a.f.weapon.cancel()
			a.f.p = Vector2(t.pos.x-t.width/2.0-14,a.f.cfg.floor)
			if t.has("up"): a.f.p.y = t.pos.y
			a.f.face = 1
			a.f.vy = 0
			g.stand(a.f)
			check(g.at==i,"%s is the nearest" % t.name)
			for n in 6:
				press(a,{["light","heavy"][n%2]:true},{"held":true} if n%2 else {})
				run(a,14)
				a.f.p.y = minf(a.f.p.y,a.f.cfg.floor)
				if t.has("up") and not a.f.weapon.move: a.f.p.y = t.pos.y
			check(a.total>0 and a.best>0,"slot %d hits %s" % [slot,t.name])
			run(a,90)
			check(t.has("to") or absf(t.pos.x-t.x)<=16 and absf(t.pos.y-(a.f.cfg.floor-t.get("up",0)))<=8,t.name+" stays")
	# The doll: a steady beat, and the right word for each answer.
	a.wield(0)
	g = a.f.boss
	a.f.p = Vector2(1200,a.f.cfg.floor)
	a.f.face = 1
	for kind in [1,2]:
		for answer in [["fail",-1,0],["perfect",3,2],["normal",12 if kind==1 else 9,1]]:
			a.Field.kind = kind
			a.Field.tempo = 1
			g.hush()
			g.tally = [0,0,0]
			a.f.p.x = 1200
			var last = 0
			a.f.rolls.clear()
			for n in 6:
				while not g.lesson: run(a,1)
				if last: check(a.f.time-last==150,"steady beat")
				last = a.f.time
				a.f.p.x = 1200
				a.f.face = 1
				while g.lesson.warn>maxi(1,answer[1]): run(a,1)
				if answer[1]>0: press(a,{"parry" if kind==1 else "dodge":true})
				while g.lesson: run(a,1)
				a.f.rolls.clear()
				a.f.p.x = 1200
			check(g.tally[answer[2]]==6,"%s %s %s" % [["","red","purple"][kind],answer[0],g.tally])
	for kind in [3,4,5]:
		a.Field.kind = kind
		g.hush()
		g.tally = [0,0,0]
		a.f.p.x = 1200
		for n in 5:
			while not g.lesson: run(a,1)
			a.f.p.x = 1200
			while g.lesson: run(a,1)
		check(g.tally==[5,0,0],"standing still fails %d %s" % [kind,g.tally])
	a.Field.kind = 3
	g.hush()
	g.tally = [0,0,0]
	while not g.shots: run(a,1)
	while g.shots and g.shots[0].rect.position.x-a.f.p.x>16: run(a,1)
	press(a,{"parry":true})
	run(a,40)
	check(g.verdict[0]=="완벽 반사!" and g.tally[2]==1,"yellow goes back %s" % [g.verdict])
	a.Field.kind = 0
	g.hush()
	run(a,400)
	check(not g.lesson and not g.shots,"off is off")
	# Settings.
	a.opts.health = false
	a.f.hp = 1
	a.f.receive({"color":"red","damage":50,"parry":true})
	run(a,5)
	check(a.result=="" and a.f.hp==a.f.max_hp,"falling only refills")
	a.opts.energy = true
	a.opts.cooldown = true
	a.wield(7)
	a.f.weapon.ready_at = a.f.time+900
	run(a,3)
	check(a.f.weapon.energy>=90 and a.f.weapon.ready_at<=a.f.time,"full gauge, no waiting")
	a.opts.health = true
	a.opts.energy = false
	a.opts.cooldown = false
	# The rack and the menu by key, then home.
	a.f.p = Vector2(1000,a.f.cfg.floor)
	run(a,2)
	await tap("interact")
	check(a.menu!=null and a.menu.kind=="weapons" and a.menu.rows().size()==9,"rack")
	key(KEY_S)
	key(KEY_ENTER)
	check(a.menu==null and L.slot==1,"rack swaps")
	a.quiet = 0
	await tap("pause")
	check(a.menu!=null and a.menu.kind=="ground","Esc")
	for i in 4: key(KEY_S)
	key(KEY_ENTER)
	check(a.opts.boxes,"hitboxes on")
	key(KEY_ENTER)
	key(KEY_S)
	key(KEY_S)
	key(KEY_ENTER)
	check(a.menu.kind=="moves","move table")
	await process_frame
	key(KEY_ESCAPE)
	check(a.menu.kind=="ground","and back")
	for i in 8: key(KEY_S)
	key(KEY_ENTER)
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn" and L.slot==0 and P.data==before and not FileAccess.file_exists(P.path),"home again with the own weapon, nothing saved")
	check(absf(current_scene.f.p.x-122)<1,"at the door")

func start():
	tables()
	await ground()
	print("T1 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("start")

extends SceneTree
# Links: every one opens after the right move with the right key, hits, and belongs to its weapon or school.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Fight = preload("res://fight.gd")
const School = preload("res://schools.gd")
const Pose = preload("res://poses.gd")
const Links = preload("res://links.gd")
const LOOKS = ["arc","line","spin","cuts","beat_ring","fall","ghost","spikes","chain","tie","boss_cuts","slam","ring","flare","spray","boss_slam"]
const DO = ["leap","fall","chase","travel","turn","through","safe","spend","fill","heal","slow","ready","armor","lift","float","fan","melee","pierce","thrown","planted"]
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func duel(slot,index=-1,mastery=40):
	var f = Fight.new(L.TYPES[slot].new())
	f.boss.intro = 0
	if index>=0: School.new(P.G.weapons.keys()[slot],index,mastery).apply(f)
	f.p.x = f.b.x-46
	calm(f)
	return f

func calm(f):
	f.boss.gap = 9999
	f.boss.warn = 0
	f.boss.hp = f.boss.cfg.hp
	f.boss.meter = 0

func tick(f,keys={}):
	calm(f)
	f.step(keys)

# Starts the move a link follows, the way its weapon would leave it.
func lead(f,id):
	var w = f.weapon
	if w.links.known.has(id): w.links.begin(f,id)
	else:
		w.start(f,id)
		if id in ["a3","a4"] or w.links.known.values().any(func(x): return x.get("air",false) and id in x.after.split(" ")):
			f.grounded = false
			f.p.y = f.cfg.floor-60
			f.vy = 0

func every(call):
	for slot in 9:
		var type = P.G.weapons.keys()[slot]
		for one in Links.basics(type): call.call(slot,-1,one)
		for index in 3:
			for one in Links.D[type].schools[index]: call.call(slot,index,one)

func data(slot,index,one):
	var f = duel(slot,index)
	var tag = one.id
	check(f.weapon.config.moves.has(tag) and f.weapon.config.calls[tag]==one.name,"known "+tag)
	for id in one.after.split(" "): check(f.weapon.config.moves.has(id),"%s follows %s" % [tag,id])
	for key in one["do"]: check(key in DO,"%s does %s" % [tag,key])
	for q in one.look: check(q[0] in LOOKS,"%s looks %s" % [tag,q[0]])
	check(one.look.size()>0 and one.pose.size() in [2,3] and one.pose.all(func(p): return p.size()==11),"drawn "+tag)
	check(not one["do"].has("fall") or one.move.wind>=2,"a fall needs a wind-up "+tag)
	var stops = JSON.parse_string(FileAccess.get_file_as_string("res://data/feel.json")).stops
	check(stops.has(tag),"weight of "+tag)

# After the move, with the key pressed at three different moments; and not at all with the other key.
func opens(slot,index,one):
	for after in one.after.split(" "):
		for when in ["early","late","none"]:
			var f = duel(slot,index)
			var w = f.weapon
			lead(f,after)
			var got = false
			var landed = false
			var life = 0
			var pressed = false
			for t in 260:
				var keys = {}
				if one.has("air") and w.move==after: f.p.y = minf(f.p.y,f.cfg.floor-50)
				if when=="early" and w.move==after and w.age==int(w.stats.wind)+1 or when=="late" and not w.move and not pressed:
					keys[one.press] = true
					pressed = true
				if not got: f.p.x = f.b.x-46
				var hp = f.boss.cfg.hp
				tick(f,keys)
				if w.move==one.id:
					got = true
					life += 1
				if got and f.boss.hp<hp: landed = true
				if got and w.move!=one.id and t>60: break
			check(got==(when!="none"),"%s after %s, %s" % [one.id,after,when])
			if got: check(landed,"%s hits (%s)" % [one.id,after])
			check(life<100,"%s ends %d" % [one.id,life])

# Every frame of a link can be drawn: limbs reach, feet stay on the floor.
func body(slot,index,one):
	var f = duel(slot,index)
	var rig = f.weapon.create_rig()
	for p in one.pose:
		rig.bake(p,checks,0,false,false)
		var loose = rig.grip.distance_to(rig.point(p[2],p[3]))
		check(loose<=4,"%s hand %.1f off %s" % [one.id,loose,p])
		for side in [[1,9],[2,7]]:
			if p[side[1]+1]==0: check(rig.joints[side[0]].b.distance_to(rig.point(p[side[1]],2))<=1.5,"%s foot %s" % [one.id,p])
	lead(f,one.id)
	for t in 100:
		tick(f)
		if f.weapon.move!=one.id: break
		var p = Pose.hero(f,false,0,0,0)
		check(p.size()==11 and p.all(func(x): return is_finite(x)),"pose of "+one.id)
		Pose.carry(f.weapon)

func rules():
	# A school keeps its links to itself and opens the second at mastery eighteen.
	check(not duel(0).weapon.config.moves.has("k_wedge") and duel(0).weapon.config.moves.has("k_moon"),"plain weapon")
	check(duel(0,0,3).weapon.config.moves.has("k_wedge") and not duel(0,0,3).weapon.config.moves.has("k_verdict"),"first step")
	check(duel(0,0,18).weapon.config.moves.has("k_verdict") and not duel(0,0).weapon.config.moves.has("k_storm"),"third step")
	# The link takes the stacks.
	var f = duel(0,0)
	for i in 3: f.school.event(f,"perfect")
	lead(f,"k_verdict")
	f.school.tick(f)
	check(f.school.stacks==0 and f.school.burst.k_verdict>1.5,"insight goes into the verdict")
	# Too late is an ordinary blow; a dodge in between closes the link.
	f = duel(0)
	lead(f,"upper")
	while f.weapon.move: tick(f)
	for i in int(Links.D.window)+2: tick(f)
	tick(f,{"light":true})
	check(f.weapon.move=="j1","too late")
	f = duel(0)
	lead(f,"upper")
	while f.weapon.move: tick(f)
	f.weapon.cancel()
	tick(f,{"light":true})
	check(f.weapon.move=="j1","a cancelled string is over")
	# Answers to the boss go first.
	f = duel(1)
	lead(f,"uplift")
	while f.weapon.move: tick(f)
	f.weapon.energy = int(f.weapon.config.capacity)
	tick(f,{"heavy":true})
	check(f.weapon.move=="collapse","a full gauge is not wasted on a link")
	# Armour: less damage and no stagger, only while the link lasts.
	f = duel(1,2)
	lead(f,"h_shove")
	tick(f)
	f.receive({"damage":10,"color":"red","parry":true})
	check(f.weapon.move=="h_shove" and f.locked<=f.time,"the shove goes on")
	# Passing through is safe at first and ends behind the boss.
	f = duel(0,2)
	lead(f,"k_second")
	tick(f)
	var hp = f.hp
	f.receive({"damage":10,"color":"red","parry":true})
	check(f.hp==hp,"unhurt on the way through")
	while f.weapon.move: tick(f)
	check(f.p.x>f.b.x,"and out on the other side")
	# Whatever is mashed, nothing gets stuck.
	for slot in 9:
		for index in 3:
			f = duel(slot,index)
			seed(slot*7+index)
			var same = 0
			var was = ""
			for i in 3000:
				var keys = {}
				if randf()<0.2: keys[["light","light","light","heavy","heavy"][randi()%5]] = true
				if keys.has("heavy") or i%90<20: keys.held = true
				if randf()<0.01: keys.jump = true
				if randf()<0.01: keys.dodge = true
				tick(f,keys)
				same = same+1 if f.weapon.move and f.weapon.move==was else 0
				was = f.weapon.move
				if same>150: break
			check(same<=150,"stuck in %s" % was)

func tables():
	var feel = load("res://data/feel.json").data
	check(feel.numbers.all(func(x): return x is float),"sizes of damage numbers are numbers")
	for key in ["light","finisher","skill","strong","slams"]:
		check(feel[key].all(func(x): return x is String),"feel "+key+" holds move names")
	P.path = "user://test_links.json"
	P.data = P.fresh()
	check(L.school_links(0)==[],"no school, no school links")
	for slot in 9:
		var type = P.G.weapons.keys()[slot]
		P.data.mastery[type].level = 40
		for index in 3:
			P.data.mastery[type].school = index
			var rows = L.school_links(slot)
			check(rows.size()==3 and rows[0][0]==School.D[type][index].name,"rows of %s %d" % [type,index])
			for row in rows.slice(1):
				var wide = preload("res://arena.gd").TEXT.get_string_size(row[0]+row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+6
				check(wide<=208,"%s too wide %d" % [row,wide])

func start():
	for call in [data,opens,body]: every(call)
	rules()
	tables()
	print("links checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("start")

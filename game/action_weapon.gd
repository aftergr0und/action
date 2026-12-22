extends "res://weapon.gd"

var chain := 0
var chain_until := 0
var boost_until := 0
var level := 0
var charge_at := 0
var stats := {}
var next_hit := 0
var hits := 0
var facing := 1
const Motion = preload("res://weapon_motion.gd")

func _init(id):
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))
	links.learn(self,links.basics(id))
	tint = {"hammer":Motion.FIRE,"dual":Motion.JADE,"bow":Motion.LIME,"great":Color("ffd36b"),"sickle":Color("f59ac1"),"knuckle":Color("8fb8ff"),"staff":Color("f0cf9a"),"charge":Color("9ff4ff")}[id]

func create_rig():
	return preload("res://equipment.gd").new(config.id)

func pose(f,guarding,moving):
	return Motion.pose(self,f,guarding,moving)

func cancel():
	super.cancel()
	chain = 0

func can_cancel():
	return not move or age >= stats.wind+stats.active+stats.end-config.cancel

func start(f,id,rate=1.0):
	move = id
	stats = config.moves[id].duplicate()
	var duration = roundi((stats.wind+stats.active+stats.end)/rate)
	stats.wind = roundi(stats.wind/rate)
	stats.active = roundi(stats.active/rate)
	stats.end = duration-stats.wind-stats.active
	age = 0
	hits = 0
	next_hit = stats.wind
	facing = f.face
	charging = false
	if config.has("combo"):
		chain_until = f.time+int(config.combo)
	if config.calls.has(id):
		f.announce(config.calls[id])
	if id in ["quake","flurry","rain"]:
		ready_at = f.time+int(config.cooldown)

func tick(f):
	box = Rect2()
	if not move:
		return
	var stop = stats.wind+stats.active
	if age>=next_hit and age<stop and hits<stats.get("hits",1):
		if attack(f):
			hits += 1
			next_hit = stats.wind+floori(hits*stats.active/stats.get("hits",1))
	report(f)
	age += 1
	if age>=stop+stats.end:
		move = ""

# Tells the scene when each blow of a skill falls, hit or miss.
func report(f):
	var i = config.get("skills",[]).find(move)
	if i<0: return
	var n = int(stats.get("hits",1))
	for k in n:
		if age==stats.wind+floori(k*stats.active/n):
			f.cast.log.append(["blow",int(config.slot)*4+i,center(f),k==n-1])

# A step toward the boss that never runs into it.
func approach(f):
	if not stats.has("step") or age>=stats.wind+stats.active: return
	var goal = f.b.x-facing*(f.boss.cfg.width/2.0+16)
	if facing*(goal-f.p.x)>0: f.p.x = f.bound(move_toward(f.p.x,goal,stats.step),f.cfg.width)

func center(f):
	return f.p+Vector2(0 if stats.get("both",false) else facing*minf(50,stats.reach*0.6),-24)

func attack(f):
	var r = stats.reach
	var both = stats.get("both",false)
	var x = f.p.x-r if both or facing<0 else f.p.x
	var high = f.cfg.height*stats.get("tall",1)
	box = Rect2(x,f.p.y-high,r*2 if both else r,high+stats.get("low",0))
	hit_kind = move
	if not f.strike_box(box,stats.damage,stats.breaks,[],stats.get("ground",false)):
		return false
	energy = mini(config.capacity,energy+int(stats.get("gain",config.get("heat",0))))
	return true

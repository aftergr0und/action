extends RefCounted
# Shared boss flow: choose a pattern, warn, strike, rest. Bosses override the small hooks.

const LEVELS = ["easy","normal","hard"]
var cfg: Dictionary
var mod: Dictionary
var level := "normal"
var hp := 0.0
var phase := 1
var phases := []
var meter := 0.0
var limit := 0.0
var stun := 0
var reel := 0
var intro := 0
var roar := 0
var gap := 0
var pattern := {}
var previous := ""
var repeats := 0
var linked := 0
var index := 0
var id := ""
var beat := {}
var face := -1
var warn := 0
var finish := -100
var last := ""
var active := 0
var duration := 0
var target := 0.0
var origin := 0.0
var area := Rect2()
var wave := Rect2()
var hitbox := Rect2()
var landed := false
var shots := []
var zones := []

func data_file():
	return "res://data/garon.json"

func _init(difficulty := "normal"):
	level = difficulty
	cfg = JSON.parse_string(FileAccess.get_file_as_string(data_file()))
	var scale = JSON.parse_string(FileAccess.get_file_as_string("res://data/difficulty.json"))[level]
	mod = cfg.normal.duplicate()
	for key in ["warning","damage","gap"]:
		mod[key] *= scale[key]
	mod.link = scale.link
	mod.chain = scale.chain
	cfg.hp = roundf(cfg.hp*scale.hp)
	hp = cfg.hp
	limit = cfg.limit
	intro = int(cfg.salute)
	phases = scale.phases if level=="hard" else [cfg.phase]

func allowed(item):
	return item.phase<=phase and not (level=="easy" and item.get("easy",true)==false) and not (previous==item.name and repeats>=2)

func weight(item,_f):
	return item.weight

func choose(f=null):
	var pool := []
	var total := 0.0
	for item in cfg.patterns:
		if allowed(item):
			pool.append([item,weight(item,f)])
			total += pool.back()[1]
	var roll := randf()*total
	for entry in pool:
		roll -= entry[1]
		if roll<=0:
			pattern = entry[0]
			break
	repeats = repeats+1 if previous==pattern.name else 1
	previous = pattern.name
	index = 0

func begin(f):
	id = pattern.beats[index]
	beat = cfg.beats[id]
	face = 1 if f.p.x>=f.b.x else -1
	origin = f.b.x
	target = origin
	warn = roundi(beat.warn*mod.warning)
	duration = warn
	active = 0
	landed = false
	area = Rect2()
	prepare(f)

func reset_attack(f):
	pattern = {}
	id = ""
	beat = {}
	warn = 0
	active = 0
	hitbox = Rect2()
	area = Rect2()
	wave = Rect2()
	grounded(f)

func buildup(f,amount):
	if stun or roar or intro:
		return
	meter += amount*f.gear.breaks/beat.get("resist",1)
	if meter>=limit:
		meter = limit
		stun = int(cfg.stun)
		reel = 0
		gap = 0
		shots = shots.filter(func(x): return x.get("mine",false))
		zones.clear()
		reset_attack(f)
		f.events.append("stun")

# Boss-specific hooks.
func prepare(_f): pass
func windup(_f,_t): pass
func fire(_f): pass
func act(_f): return active>=beat.get("active",1)
func grounded(f): f.b.y = f.cfg.floor
func rest(_f): pass
func approach(_f): return false
func fallen(_f): pass
func finished(_f): pass

func shoot(at,velocity,data,extra={}):
	var size = data.get("size",9)
	var shot = {"rect":Rect2(at-Vector2.ONE*size/2,Vector2.ONE*size),"velocity":velocity,"data":data}
	shot.merge(extra)
	shots.append(shot)

func zone(rect,data,wait,life,extra={}):
	var item = {"rect":rect,"data":data,"warn":int(wait),"total":maxi(1,int(wait)),"life":int(life),"hit":false}
	item.merge(extra)
	zones.append(item)

# A perfectly parried yellow lantern flies back and burns through blue ones.
func reflect(f,data):
	var at = f.p-Vector2(0,24)
	shoot(at,at.direction_to(f.b-Vector2(0,cfg.height/2))*7,data,{"mine":true})

func update_shots(f):
	for shot in shots.duplicate():
		if stun and not shot.get("mine",false):
			continue
		if shot.get("mine",false):
			if shot.get("wait",0)>0:
				shot.wait -= 1
			else:
				shot.velocity = shot.rect.get_center().direction_to(f.b-Vector2(0,cfg.height/2))*7
			shot.rect.position += shot.velocity
			for other in shots.duplicate():
				if not other.get("mine",false) and other.data.color=="blue" and other.rect.grow(12).intersects(shot.rect):
					shots.erase(other)
			if shot.rect.intersects(f.body(f.b,cfg)):
				shots.erase(shot)
				var own = shot.has("own")
				f.weapon.hit_kind = "rune" if own else "reflect"
				f.weapon.box = shot.rect
				f.strike(shot.data.get("reflect",shot.data.damage)*(1.0 if own else f.gear.reflect),shot.data.get("reflect_break",0))
				if not own:
					f.events.append("reflected")
			continue
		if shot.has("turn"):
			var want = shot.rect.get_center().direction_to(f.p-Vector2(0,18))*shot.velocity.length()
			shot.velocity = shot.velocity.slerp(want,shot.turn) if shot.velocity.dot(want)>-0.99*want.length_squared() else shot.velocity.rotated(0.05)
		if shot.has("life"):
			shot.life -= 1
		shot.rect.position += shot.velocity
		if shot.get("life",1)<=0 or not shot.rect.intersects(Rect2(0,-60,f.cfg.arena,f.cfg.floor+60)):
			shots.erase(shot)
		elif shot.rect.intersects(f.body(f.p,f.cfg)) and f.hp>0:
			shots.erase(shot)
			f.receive(shot.data)

func update_zones(f):
	for item in zones.duplicate():
		if item.warn:
			item.warn -= 1
			if not item.warn:
				f.events.append(item.get("cue","bolt"))
				if item.has("drop"):
					shoot(Vector2(item.rect.get_center().x,42),Vector2(0,item.drop),item.data)
					zones.erase(item)
			continue
		item.life -= 1
		if item.life<0:
			zones.erase(item)
			continue
		if item.rect.intersects(f.body(f.p,f.cfg)):
			if item.data.color=="green":
				f.poison(item.data.damage*mod.damage/60.0)
			elif not item.hit:
				item.hit = true
				f.receive(item.data)

func tick(f):
	hitbox = Rect2()
	if intro:
		intro -= 1
		return
	if stun:
		stun -= 1
		fallen(f)
		update_shots(f)
		if not stun:
			meter = 0
			limit = minf(limit+cfg.limit*cfg.growth,cfg.limit*cfg.cap)
		return
	if phase<=phases.size() and hp<=cfg.hp*phases[phase-1]:
		phase += 1
		roar = int(cfg.roar)
		shots.clear()
		zones.clear()
		reset_attack(f)
		gap = 0
		reel = 0
		f.events.append("roar")
	if roar:
		roar -= 1
		return
	update_shots(f)
	update_zones(f)
	if stun or hp<=0:
		return
	if reel:
		reel -= 1
		if not warn:
			return
	if gap:
		gap -= 1
		rest(f)
		return
	if pattern.is_empty():
		choose(f)
	if id=="":
		if index==0 and approach(f):
			return
		begin(f)
		return
	if warn:
		warn -= 1
		windup(f,1.0-float(warn)/duration)
		if warn:
			return
		f.events.append(id)
		fire(f)
	active += 1
	var done = act(f)
	var player = f.body(f.p,f.cfg)
	if not landed and (hitbox.intersects(player) or wave.intersects(player)):
		landed = true
		f.receive(beat)
		if stun:
			return
	if done:
		finish = f.time
		last = id
		index += 1
		id = ""
		active = 0
		area = Rect2()
		wave = Rect2()
		if index>=pattern.beats.size():
			gap = maxi(int(cfg.min_gap),roundi(pattern.gap*mod.gap))
			if linked<mod.chain and randf()<mod.link:
				gap = int(cfg.min_gap)
				linked += 1
			else:
				linked = 0
			finished(f)
			pattern = {}

func create_rig():
	return preload("res://rig.gd").new(true)

func pose(f,moving,death):
	return preload("res://poses.gd").knight(f,moving,death)

func trail(_canvas,_pos): pass
func omen(_canvas,_f): pass
func scenery(canvas,f): canvas.courtyard(f)

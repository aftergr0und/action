extends RefCounted

const poses = preload("res://poses.gd").BEATS
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/garon.json"))
var hp := float(cfg.hp)
var phase := 1
var meter := 0.0
var limit := float(cfg.limit)
var stun := 0
var reel := 0
var intro := int(cfg.salute)
var roar := 0
var gap := 0
var pattern := {}
var previous := ""
var repeats := 0
var linked := false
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

func choose():
	var pool := []
	var total := 0.0
	for item in cfg.patterns:
		if item.phase > phase or (previous == item.name and repeats >= 2):
			continue
		total += item.weight
		pool.append(item)
	var roll := randf() * total
	for item in pool:
		roll -= item.weight
		if roll <= 0:
			pattern = item
			break
	repeats = repeats + 1 if previous == pattern.name else 1
	previous = pattern.name
	index = 0

func begin(f):
	id = pattern.beats[index]
	beat = cfg.beats[id]
	face = 1 if f.p.x >= f.b.x else -1
	origin = f.b.x
	target = f.bound(origin + face * beat.get("step", 0), cfg.width)
	warn = roundi(beat.warn * cfg.normal.warning)
	duration = warn
	active = 0
	landed = false
	var ground = f.cfg.floor
	var edge = target + face * beat.width
	area = Rect2(minf(origin, edge), ground - beat.height, absf(edge - origin), beat.height)
	if id == "rush":
		target = f.bound(f.cfg.arena if face > 0 else 0, cfg.width)
		area = Rect2(minf(origin, target) - beat.width / 2, ground - beat.height, absf(target - origin) + beat.width, beat.height)
	elif id == "slam":
		target = f.bound(f.p.x, cfg.width)
		area = Rect2(target - beat.width / 2, ground - beat.height, beat.width, beat.height)
		wave = Rect2(0, ground - beat.wave, f.cfg.arena, beat.wave)
	elif id == "fan":
		area = Rect2(origin - beat.width / 2, ground - beat.origin - beat.height / 2, beat.width, beat.height)

func reset_attack(f):
	pattern = {}
	id = ""
	beat = {}
	warn = 0
	active = 0
	hitbox = Rect2()
	wave = Rect2()
	f.b.y = f.cfg.floor

func buildup(f, amount):
	if stun or roar or intro:
		return
	meter += amount / beat.get("resist", 1)
	if meter >= limit:
		meter = limit
		stun = int(cfg.stun)
		reel = 0
		gap = 0
		shots.clear()
		reset_attack(f)
		f.events.append("stun")

func update_shots(f):
	for shot in shots.duplicate():
		if stun:
			return
		shot.rect.position += shot.velocity
		if not shot.rect.intersects(Rect2(0, 0, f.cfg.arena, f.cfg.floor)):
			shots.erase(shot)
		elif shot.rect.intersects(f.body(f.p, f.cfg)):
			shots.erase(shot)
			f.receive(shot.data)

func tick(f):
	hitbox = Rect2()
	if intro:
		intro -= 1
		return
	if stun:
		stun -= 1
		if not stun:
			meter = 0
			limit = minf(limit + cfg.limit * cfg.growth, cfg.limit * cfg.cap)
		return
	if phase == 1 and hp <= cfg.hp * cfg.phase:
		phase = 2
		roar = int(cfg.roar)
		shots.clear()
		reset_attack(f)
		gap = 0
		reel = 0
		f.events.append("roar")
	if roar:
		roar -= 1
		return
	update_shots(f)
	if stun:
		return
	if reel:
		reel -= 1
		if not warn:
			return
	if gap:
		gap -= 1
		return
	if pattern.is_empty():
		choose()
	if id == "":
		if index == 0 and absf(f.p.x - f.b.x) > cfg.engage and pattern.beats[0] in ["cut","fast","duel"]:
			face = 1 if f.p.x > f.b.x else -1
			f.b.x = move_toward(f.b.x, f.p.x, cfg.speed / 60.0)
			return
		begin(f)
		return
	if warn:
		warn -= 1
		if id != "rush":
			var t := 1.0 - float(warn) / duration
			f.b.x = lerpf(origin, target, t)
			if id == "slam":
				f.b.y = f.cfg.floor - 4 * beat.jump * t * (1 - t)
		if warn:
			return
		f.events.append(id)
		if id == "fan":
			for angle in beat.angles:
				shots.append({"rect":area,"velocity":Vector2(face,0).rotated(deg_to_rad(angle) * face) * beat.speed,"data":beat})
	active += 1
	var done = active >= beat.get("active", 1)
	if id == "rush":
		var old = f.b.x
		f.b.x = move_toward(old, target, beat.speed)
		hitbox = Rect2(minf(old, f.b.x) - beat.width / 2, area.position.y, absf(old - f.b.x) + beat.width, beat.height)
		done = f.b.x == target
	elif id != "fan":
		hitbox = area
	var player = f.body(f.p, f.cfg)
	if not landed and (hitbox.intersects(player) or (id == "slam" and wave.intersects(player))):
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
		wave = Rect2()
		if index == pattern.beats.size():
			var link = not linked and randf() < cfg.normal.link
			gap = roundi(pattern.gap * cfg.normal.gap)
			if link:
				gap = int(cfg.min_gap)
			linked = link
			pattern = {}

func create_rig():
	return preload("res://rig.gd").new(true)

func trail(canvas,pos):
	var pose = preload("res://poses.gd")
	var key = pose.attack(id,index) if active else pose.attack(last,index-1)
	canvas.smear(pos,face,key,beat.width)

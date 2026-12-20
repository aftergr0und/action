extends "res://weapon.gd"

const poses = preload("res://poses.gd").MOVES
var level := 0
var chain := 0
var chain_until := 0
var counter_until := 0
var decay_at := 0
var charge_at := 0
var stats: Dictionary
var connected := false
var queued := false
var facing := 1

func _init():
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/katana.json"))

func cancel():
	super.cancel()
	chain = 0
	queued = false

func can_cancel():
	return move == "" or age >= stats.wind + stats.active + stats.end - config.cancel

func guarded(f, perfect: bool, automatic: bool):
	decay_at = f.time + int(config.decay)
	if perfect:
		energy = mini(energy + 1, int(config.capacity))
		counter_until = f.time + int(config.riposte)
		if automatic:
			start(f, "counter")

func start(f, id: String, extended := false):
	move = id
	stats = config.moves[id].duplicate()
	age = 0
	connected = false
	charging = false
	queued = false
	chain_until = f.time + int(config.combo)
	if not id.begins_with("j"):
		chain = 0
	if id == "counter":
		counter_until = 0
		f.face = 1 if f.b.x >= f.p.x else -1
		stats.travel = maxf(0, absf(f.b.x - f.p.x) - stats.offset)
	if id == "flash":
		level = energy
		stats.damage = config.skill_damage[energy - 1]
		if energy == config.capacity:
			stats.breaks = config.full_break
		if extended:
			stats.travel *= config.extension
		energy = 0
	facing = f.face

func input(f, keys: Dictionary):
	if f.time >= chain_until:
		chain = 0
	if keys.has("skill") and energy > 0:
		if charging and f.time - charge_at >= config.charge:
			start(f, "charged")
			queued = true
			return
		if move == "charged":
			if age < stats.wind + stats.active:
				queued = true
			else:
				start(f, "flash", true)
			return
		if move == "":
			start(f, "flash")
			return
	if move != "":
		return
	if charging:
		if not keys.has("held"):
			start(f, "charged" if f.time - charge_at >= config.charge else "draw")
	elif keys.has("heavy"):
		if chain == 2:
			start(f, "upper")
		else:
			charging = true
			charge_at = f.time
	elif keys.has("light"):
		if f.time < counter_until:
			start(f, "counter")
		else:
			chain = chain % 3 + 1
			start(f, "j" + str(chain))

func tick(f):
	box = Rect2()
	if energy > 0 and f.time >= decay_at:
		energy -= 1
		decay_at = f.time + int(config.decay)
	if move == "":
		return
	var stop = stats.wind + stats.active
	if age >= stats.wind and age < stop:
		var old = f.p.x
		var distance = stats.travel / stats.active
		if stats.get("instant",false):
			distance = stats.travel if age == stats.wind else 0
		f.p.x = f.bound(old + facing * distance, f.cfg.width)
		var tip = f.p.x + facing * stats.reach
		box = Rect2(minf(old, tip), f.p.y - f.cfg.height, absf(tip - old), f.cfg.height)
		if not connected and box.intersects(f.body(f.b, f.boss.cfg)):
			connected = true
			f.strike(stats.damage, stats.breaks)
	age += 1
	if queued and energy > 0 and age >= stop:
		start(f, "flash", true)
	elif age >= stop + stats.end:
		move = ""

func sheathed():
	return charging or (move in ["draw","charged","flash"] and age<=stats.wind)

func trail(canvas,pos,face):
	var tier = level if move=="flash" else 0
	for i in tier:
		canvas.hero.paint(canvas,pos-Vector2(face*15*(i+1),0),face,Color(2,2,2,0.45-i*0.11))
	canvas.smear(pos,face,move,stats.reach,tier)
	if tier or move in ["draw","charged"]:
		var r = 510 if tier else stats.reach
		canvas.lights.append([pos+Vector2(-face*r,-19+r*0.07),pos+Vector2(face*r,-19-r*0.07),Color(canvas.SILVER,0.3),9+tier*3])

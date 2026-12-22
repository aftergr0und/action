extends "res://weapon.gd"

const poses = preload("res://poses.gd").MOVES
var level := 0
var chain := 0
var chain_until := 0
var counter_until := 0
var decay_at := 0
var charge_at := 0
var stats: Dictionary
var contacts = []
var connected := false
var queued := false
var facing := 1

func _init():
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/katana.json"))
	links.learn(self,links.basics("katana"))

func answering(f,_keys):
	return f.time<counter_until

func cancel():
	super.cancel()
	chain = 0
	queued = false

func fill(f,amount):
	if energy<int(config.capacity): decay_at = f.time+int(config.decay)
	super.fill(f,amount)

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
	contacts.clear()
	connected = false
	charging = false
	queued = false
	chain_until = f.time + int(config.combo) + (int(config.still_window) if id=="j3" else 0)
	if config.calls.has(id) and (id != "flash" or extended):
		f.announce(config.calls[id])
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
	stats.damage *= f.sharpen() if id!="still" else 1.0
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
		if f.time < counter_until:
			counter_until = 0
			start(f, "scale")
		elif chain == 3:
			start(f, "still")
		elif chain == 2:
			start(f, "upper")
		elif not f.grounded:
			start(f, "fall")
			f.vy = config.fall_speed
		else:
			charging = true
			charge_at = f.time
	elif keys.has("light"):
		if f.time < counter_until:
			start(f, "counter")
		elif after_roll(f):
			start(f, "step")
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
	if move=="fall" and not f.grounded:
		hit_kind = move
		box = Rect2(f.p.x-22,f.p.y-f.cfg.height,44,f.cfg.height+8)
		f.strike_box(box,stats.air,0,contacts)
		return
	if move=="fall" and age==0: contacts.clear()
	if move=="still" and age==stats.wind: f.focus_until = f.time+int(config.focus_time)
	var stop = stats.wind + stats.active
	if age >= stats.wind and age < stop and stats.damage:
		var old = f.p.x
		var distance = stats.travel / stats.active
		if stats.get("instant",false):
			distance = stats.travel if age == stats.wind else 0
		f.p.x = f.bound(old + facing * distance, f.cfg.width)
		var tip = f.p.x + facing * stats.reach
		box = Rect2(minf(old, tip), f.p.y - f.cfg.height, absf(tip - old), f.cfg.height)
		if stats.get("both",false): box = Rect2(f.p.x-stats.reach,box.position.y,stats.reach*2,f.cfg.height)
		hit_kind = move
		if f.strike_box(box,stats.damage,stats.breaks,contacts):
			connected = true
	age += 1
	if queued and energy > 0 and age >= stop:
		start(f, "flash", true)
	elif age >= stop + stats.end:
		move = ""

func sheathed():
	return charging or (move=="still" and age>=stats.wind) or (move in ["draw","charged","flash"] and age<=stats.wind)

func paint_extra(c,f):
	if move=="fall" and not f.grounded:
		var tip = f.p+Vector2(6*f.face,6)
		for i in 5:
			c.fx.cut(c,tip-Vector2((i-2)*9,110-absi(i-2)*26),tip-Vector2((i-2)*3,0),10-absi(i-2)*3,tint)
		c.halo(tip,tint,16)
	if f.time<f.focus_until:
		var at = c.hero.world(f.p,f.face,c.hero.grip)
		for i in 4:
			var k = fposmod(f.time*0.035+i*0.25,1)
			var ray = Vector2.RIGHT.rotated(i*TAU/4+f.time*0.05)*(22*(1-k))
			c.draw_line(at+ray,at+ray*0.6,Color(1,1,1,k),1)
		c.halo(at,tint,9+3*sin(f.time*0.2))

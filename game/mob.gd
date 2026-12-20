extends "res://patterns.gd"

const M = preload("res://data/mobs.json").data
var kind
var lane = 0
var moving = false
var broken = false
func _init(stage,type,difficulty):
	super(difficulty)
	kind = stage*5+type
	var rules = preload("res://run.gd").C
	cfg.name = M.names[kind]
	cfg.height *= M.size[kind]
	cfg.width = roundf(cfg.width*M.size[kind])
	mod.damage *= M.damage
	cfg.beats.fan.speed *= M.shot_speed
	limit = M.limit[int(type>=3)]
	cfg.limit = limit
	cfg.beats.bash.merge({"color":"purple","parry":false},true)
	cfg.beats.fan.angles = [0] if kind in [1,7] else [-16,0,16]
	cfg.beats.fan.reflect = M.reflect
	if kind in [6,11]: cfg.beats.slam.wave = 0
	hp = roundf(rules.hp[int(type>=3)]*M.health[kind]*preload("res://data/difficulty.json").data[level].hp)
	cfg.hp = hp
	intro = 0
	phases = []

func choose(f=null):
	pattern = {"beats":M.moves[kind],"gap":M.twin_gap if kind==8 else preload("res://run.gd").C.gap}
	index = 0
	if kind==8 or (kind==7 and absf(f.p.x-f.b.x)>M.range):
		var side = 1 if f.p.x<240 else -1
		if kind==8: side = 1 if lane else -1
		f.b.x = f.bound(f.p.x+(M.twin_blink if kind==8 else M.blink)*side,cfg.width)

func approach(f):
	if kind in [5,14] and absf(f.b.x-f.p.x)>M.blink:
		face = 1 if f.p.x>=f.b.x else -1
		f.b.x = move_toward(f.b.x,f.p.x,cfg.speed/60)
		return true
	if kind==1 and absf(f.b.x-f.p.x)<M.range:
		var x = f.bound(f.b.x+signf(f.b.x-f.p.x)*cfg.speed/60,cfg.width)
		if x!=f.b.x:
			f.b.x = x
			return true
	return super(f)

func tick(f):
	if kind==8 and not id and not stun and not gap:
		for other in f.group:
			if other!=self and other.hp>0 and other.id: gap = 1
	var old = f.b
	super(f)
	moving = old.x!=f.b.x

func windup(f,t):
	if kind==11:
		f.b = Vector2(lerpf(origin,target,t*t*t),f.cfg.floor-M.flight*(1-t*t*t))
	elif kind==6:
		super(f,maxf(0,(t-0.35)/0.65))
	else:
		super(f,t)

func always(f):
	if kind==11 and not stun and not id:
		f.b.y = move_toward(f.b.y,f.cfg.floor-M.flight,2)
	if kind in [5,14] and not stun:
		f.b.y = f.cfg.floor-M.flight/2+sin(f.time*0.06)*10
	if kind==9:
		for z in zones:
			if not z.warn and z.rect.intersects(f.body(f.p,f.cfg)):
				f.bound_until = f.time+int(M.slow)

func pool(f):
	zone(Rect2(f.p.x-26,f.cfg.floor-10,52,10),M.pool,M.wait,M.life)

func prepare(f):
	super(f)
	if id=="rush":
		target = roundf(f.bound(f.p.x+face*M.overrun,cfg.width))
		area.position.x = minf(origin,target)-beat.width/2
		area.size.x = absf(target-origin)+beat.width
	if id=="fan":
		beat.color = "yellow" if kind==7 or (kind==1 and randf()<M.fire) else "blue"
		beat.parry = beat.color=="yellow"
		area = Rect2(f.b-Vector2(6,cfg.height/2+6),Vector2(12,12))

func fire(f):
	if kind in [6,9] or (kind==14 and not zones): pool(f)
	if id!="fan":
		super(f)
		return
	if kind==13:
		zone(Rect2(f.p.x-7,42,14,f.cfg.floor-42),beat,M.wait,1,{"drop":M.bolt})
		return
	var at = area.get_center()
	for angle in beat.angles:
		shoot(at,at.direction_to(f.p-Vector2(0,18)).rotated(deg_to_rad(angle))*beat.speed,beat.duplicate(),{"turn":M.turn} if kind==7 else {})

func damage_scale(slot):
	if kind in [5,6,7] and level=="hard": return 1.0-M.swamp_hard[slot]
	var table = M.normal_resistance if kind%5<3 else M.resistance
	return 1.0-table[kind/5][slot]

func deflect(f,power):
	if kind not in [2,12] or broken or stun: return false
	if f.weapon.hit_kind in ["charged","draw","upper","spin","pierce","sky"] or power>=M.shield or f.weapon.config.get("id")=="hammer" or (f.p.x-f.b.x)*face<0:
		broken = true
		f.events.append("crack")
		if kind==12: buildup(f,limit)
		return false
	f.events.append("clang")
	buildup(f,maxf(power,M.chip))
	return true

func scenery(canvas,f):
	match kind/5:
		0: super(canvas,f)
		1: preload("res://scenery.gd").lighthouse(canvas,f)
		2: preload("res://scenery.gd").summit(canvas,f)

func create_rig():
	return preload("res://mob_rig.gd").new(kind)

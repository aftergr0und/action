extends "res://patterns.gd"

const M = preload("res://data/mobs.json").data
var kind
var decoys = []
var broken = false
func _init(stage,type,difficulty):
	super(difficulty)
	kind = stage*5+type
	var rules = preload("res://run.gd").C
	cfg.name = M.names[kind]
	cfg.height *= M.size[kind]
	cfg.width = roundf(cfg.width*M.size[kind])
	mod.damage *= M.damage
	limit = M.limit[int(type>=3)]
	cfg.limit = limit
	cfg.beats.bash.merge({"color":"purple","parry":false},true)
	cfg.beats.fan.angles = [0] if kind in [1,7] else [-16,0,16]
	cfg.beats.fan.reflect = M.reflect
	if kind in [6,11]: cfg.beats.slam.wave = 0
	hp = roundf(rules.hp[int(type>=3)]*preload("res://data/difficulty.json").data[level].hp)
	cfg.hp = hp
	intro = 0
	phases = []

func choose(f=null):
	pattern = {"beats":M.moves[kind],"gap":preload("res://run.gd").C.gap}
	index = 0
	if kind in [7,8]:
		f.b.x = f.bound(f.p.x+M.range*(1 if f.p.x<240 else -1),cfg.width)
	if kind in [8,10]:
		decoys = [Vector2(f.cfg.arena-f.b.x,f.b.y)]
		if kind==10: decoys.append(Vector2(f.bound(f.b.x+face*60,cfg.width),f.b.y))

func approach(f):
	if kind==1 and absf(f.b.x-f.p.x)<M.range:
		var x = f.bound(f.b.x+signf(f.b.x-f.p.x)*cfg.speed/60,cfg.width)
		if x!=f.b.x:
			f.b.x = x
			return true
	return super(f)

func always(f):
	if kind in [5,14] and not stun:
		f.b.y = f.cfg.floor-M.flight/2+sin(f.time*0.06)*10
	if kind==9:
		for z in zones:
			if not z.warn and z.rect.intersects(f.body(f.p,f.cfg)):
				f.bound_until = f.time+int(M.slow)

func pool(f):
	zone(Rect2(f.p.x-54,f.cfg.floor-10,108,10),M.pool,M.wait,M.life)

func prepare(f):
	if kind==8 and index and decoys:
		var old = f.b
		f.b = decoys[0]
		decoys[0] = old
		origin = f.b.x
		face = 1 if f.p.x>=origin else -1
	super(f)
	if id=="fan":
		beat.color = "yellow" if kind==7 or (kind==1 and randf()<M.fire) else "blue"
		beat.parry = beat.color=="yellow"
		area = Rect2(f.b-Vector2(6,cfg.height/2+6),Vector2(12,12))
	if kind==9: pool(f)

func fire(f):
	if kind in [6,14]: pool(f)
	if id!="fan":
		super(f)
		return
	if kind==13:
		zone(Rect2(f.p.x-7,42,14,f.cfg.floor-42),beat,M.wait,1,{"drop":M.bolt})
		return
	var at = area.get_center()
	for angle in beat.angles:
		shoot(at,at.direction_to(f.p-Vector2(0,18)).rotated(deg_to_rad(angle))*beat.speed,beat.duplicate(),{"turn":M.turn} if kind==7 else {})

func deflect(f,power):
	if kind not in [2,12] or broken or stun: return false
	if power>=M.shield or f.weapon.config.get("id")=="hammer" or (f.p.x-f.b.x)*face<0:
		broken = true
		f.events.append("crack")
		if kind==12: buildup(f,limit)
		return false
	f.events.append("clang")
	buildup(f,power)
	return true

func scenery(canvas,f):
	match kind/5:
		0: super(canvas,f)
		1: preload("res://scenery.gd").lighthouse(canvas,f)
		2: preload("res://scenery.gd").summit(canvas,f)

func create_rig():
	return preload("res://mob_rig.gd").new(kind)

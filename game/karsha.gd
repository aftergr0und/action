extends "res://boss.gd"
# Karsha, the dune eater: hunts from under the sand. Lure her rising jaws into a stone pillar and she lies stunned.

const P = preload("res://karsha_rig.gd")
const FX = preload("res://karsha_fx.gd")
const CENTRE = 240.0
# 0 above the sand, 1 out of reach below it.
var depth := 0.0
var sink := 0.0
var pillars := []
var pits := []
var dazed := false
var kept := []
var pull_until := 0
var stood := 0.0
var chasing := 0
var caught := -1

func data_file():
	return "res://data/karsha.json"

func _init(difficulty := "normal"):
	super(difficulty)
	for x in cfg.pillars: pillars.append({"x":float(x),"hp":int(cfg.pillar_hp),"hit":-999})

func under(): return depth>=0.5

func grounded(f):
	depth = 0.0
	sink = 0.0
	pull_until = 0
	f.b.y = f.cfg.floor

func worth(_f):
	return [cfg.bare/cfg.vulnerable,1.0] if dazed else [1.0,1.0]

func always(f):
	if dazed and not stun:
		# A pillar does not use up her balance, it only interrupts her.
		dazed = false
		meter = kept[0]
		limit = kept[1]
	depth = move_toward(depth,sink,0.07)
	f.b.y = f.cfg.floor+(150 if under() else 0)
	if intro or f.time<2:
		stood = f.p.x
		return
	var moved = f.p.x-stood
	if f.grounded and f.p.y>=f.cfg.floor and hp>0:
		# Loose sand where a pillar fell, and sand that runs.
		if absf(moved)<4 and pits.any(func(x): return absf(x-f.p.x)<cfg.pit/2):
			f.p.x -= moved*cfg.mire
		if not stun and not roar:
			if f.time<pull_until and absf(CENTRE-f.p.x)>3: f.p.x += signf(CENTRE-f.p.x)*cfg.pull
			elif phase==3: f.p.x += drift(f)
		f.p.x = f.bound(f.p.x,f.cfg.width)
	stood = f.p.x

func drift(f):
	return cfg.flow*signf(sin(f.time*0.009)) if phase==3 else 0.0

func rest(f):
	if f.time>=pull_until: sink = 0.0
	if not under(): face = 1 if f.p.x>=f.b.x else -1

# Too far for teeth: she swims closer first.
func approach(f):
	if f.time<pull_until: return false
	if pattern.beats[0]=="bite" and (chasing or absf(f.p.x-f.b.x)>cfg.engage+34):
		chasing += 1
		var near_ = absf(f.p.x-f.b.x)<cfg.engage or chasing>90
		sink = 0.0 if near_ else 1.0
		if depth==1.0 and not near_: f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
		if not near_ or depth>0: return true
	chasing = 0
	return false

func hunting(): return id in ["burst","burst2"]
func locked(): return warn<=cfg.lock

func prepare(f):
	caught = f.hits
	match id:
		"burst","burst2","pit": sink = 1.0
		"jaws":
			sink = 1.0
			target = CENTRE
			area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
		"bite","bite2":
			area = Rect2(f.b.x if face>0 else f.b.x-beat.width,f.cfg.floor-beat.height,beat.width,beat.height)
			target = f.b.x+face*beat.width*0.8
		"rubble": shower(f,0)
		# Low on both sides: the sand will run out from under her.
		"wave": area = Rect2(f.b.x-105,f.cfg.floor-12,210,12)
		"tremor": area = Rect2(0,f.cfg.floor-beat.height,beat.width,beat.height)

func windup(f,_t):
	match id:
		"burst","burst2":
			if not locked():
				if depth==1.0: f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
				target = f.b.x
			else: area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
		"pit","jaws":
			if depth==1.0: f.b.x = CENTRE
		"tail","tail2","coil","arch":
			# Follows the player, then commits well before the flash.
			if warn>18: target = f.bound(f.p.x,beat.width*0.6)
			area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
		_:
			if id not in ["bite","bite2","tremor"]: face = 1 if f.p.x>=f.b.x else -1

func mouth(f):
	return Vector2(f.b.x+face*52,f.cfg.floor-76)

func fire(f):
	caught = f.hits
	match id:
		"burst","burst2","jaws","arch":
			f.b.x = f.bound(target,cfg.width)
			grounded(f)
		"pit": pull_until = f.time+int(beat.life)

func act(f):
	match id:
		"wave":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				for side in [-1,1]: shoot(Vector2(f.b.x+side*(cfg.width/2),f.cfg.floor-beat.tall/2-1),Vector2(side*beat.speed,0),beat)
		"spit":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				var kind = cfg.beats.bile if n==2 else beat
				var from = mouth(f)
				var to = Vector2(f.p.x+[0,1,0,-1][n]*beat.spread,f.cfg.floor-16)
				shoot(from,Vector2((to.x-from.x)/kind.flight,(to.y-from.y)/kind.flight-kind.fall*kind.flight/2),kind,{"fall":kind.fall})
		"rubble":
			if active==int(beat.wait)-10: shower(f,1)
		"pit": pass
		_: hitbox = area if active<=5 else Rect2()
	if id=="coil" and landed and f.hits>caught: f.bound_until = f.time+int(beat.hold)
	if id in ["burst","burst2","arch"] and active==4: smash(f)
	return not stun and active>=beat.get("active",1)

# Her own rush breaks the stone, and the stone stops her.
func smash(f):
	for p in pillars:
		if p.hp and absf(p.x-target)<beat.width/2+8:
			p.hp -= 1
			p.hit = f.time
			if not p.hp: pits.append(p.x)
			kept = [meter,limit]
			dazed = true
			shots.clear()
			zones.clear()
			reset_attack(f)
			stun = int(cfg.daze)
			# She falls towards the open middle, where all of her can be reached.
			face = 1 if p.x<CENTRE or p.x==CENTRE and f.p.x>=p.x else -1
			gap = 0
			collect()
			f.events.append("pillar")
			f.events.append("stun")
			return true
	return false

func shower(f,turn):
	var step = f.cfg.arena/beat.columns
	var open = randi_range(0,int(beat.columns-beat.open))
	for i in int(beat.columns):
		if i<open or i>=open+beat.open:
			zone(Rect2(step*(i+0.25+turn*0.5)-8,38,16,f.cfg.floor-38),beat,warn if turn==0 else beat.wait,0,{"drop":beat.speed,"cue":"fall"})

# Where someone who knows her waits while she circles below: beside a pillar.
func lure(f):
	if hunting() and not locked() or id=="arch" and warn>18:
		var whole = pillars.filter(func(p): return p.hp)
		whole.sort_custom(func(a,b): return absf(a.x-f.p.x)<absf(b.x-f.p.x))
		if whole: return whole[0].x
	return null

func create_rig(): return P.new()
func pose(f,_moving,death): return P.pose(self,f,death)
func scenery(canvas,f): preload("res://desert.gd").paint(canvas,f)

func omen(canvas,f):
	var T = preload("res://telegraph.gd")
	var ready = 1-float(warn)/duration if warn else 1.0
	if warn and hunting() and not locked() and depth>0.4:
		# Green and soft while she still follows; it turns into the real warning once she commits.
		FX.ripple(canvas,Vector2(f.b.x,f.cfg.floor),beat.width,T.COLORS.green,f.time)
	if f.time<pull_until or id=="pit" and warn:
		FX.funnel(canvas,Vector2(CENTRE,f.cfg.floor),ready if id=="pit" and warn else 1.0,f.time,T.COLORS.green)
	if id=="arch" and warn: FX.path(canvas,Vector2(f.b.x,f.cfg.floor-60),Vector2(target,f.cfg.floor),ready,f.time)

var belly := 0
var blows := 0
var pulse := -100

func weight(item,f):
	return super.weight(item,f)*(rule.weight if phase>=2 and "jaws" in item.beats else 1)

func swallow(f,data):
	if phase<2 or data!=cfg.beats.jaws: return false
	belly = int(rule.duration)
	blows = 0
	shots.clear()
	zones.clear()
	f.weapon.hurt()
	f.guard = -1
	f.drink_until = 0
	f.buffered = ""
	f.hits += 1
	f.combo = 0
	return true

func struggle(f,keys):
	if not belly: return false
	belly -= 1
	if keys.has("light") or keys.has("heavy"):
		pulse = f.time
		blows += 1
	if blows>=rule.hits or not belly:
		if blows>=rule.hits:
			hp = maxf(0,hp-rule.damage)
			reward(f,"escape","위벽 파괴  ·  피해 %d" % rule.damage)
			if belly>=rule.duration-rule.quick: reward(f,"quick","신속 탈출  ·  피해 %d" % rule.damage)
			f.events.append("crack")
		else:
			f.last_hurt = cfg.beats.jaws.damage*mod.damage/f.gear.defense
			f.hp = maxf(0,f.hp-f.last_hurt)
			f.taken.jaws = f.taken.get("jaws",0)+f.last_hurt
			f.events.append("hurt")
		var freed = blows>=rule.hits
		belly = 0
		f.p = Vector2(f.bound(pos.x+face*cfg.engage,f.cfg.width),f.cfg.floor)
		f.vy = 0
		f.immune_until = f.time+int(f.cfg.immune)
		reset_attack(f)
		gap = mod.link
		if freed: open_up(mod.open)
	return true

func decoration(c,f):
	preload("res://karsha_fx.gd").gimmick(c,f)

extends "res://boss.gd"
# Garon, the Rusted Knight.

var unarmed := false
var provoked := false

const poses = preload("res://poses.gd").BEATS

var plates := [0.0,0.0,0.0,0.0]
var broken := [-100,-100,-100,-100]

func wall():
	return id=="bash" and phase>=2 and "wall" not in awards

func break_wall(f):
	reward(f,"wall","방패 파괴  ·  3초 그로기")
	gimmick_stun(f,rule.wall)

func perfect(f,data):
	if wall() and data==beat: break_wall(f)

func part(f):
	var h = f.b.y-f.p.y
	return 3 if h>=rule.high else (1 if (f.p.x-f.b.x)*face>0 else 2) if h>=rule.middle else 0

func armor(f,amount):
	var i = part(f)
	if broken[i]>=0: return rule.weak
	plates[i] += rule.durability if f.weapon.hit_kind=="reactor_blast" else amount
	if plates[i]>=rule.durability:
		broken[i] = f.time
		reward(f,"armor",["가슴","앞 어깨","뒤 어깨","투구"][i]+" 파괴  ·  피해 ×1.5")
	return 1.0

func decoration(c,f):
	preload("res://garon_fx.gd").gimmick(c,f)

func choose(f=null):
	if fresh and phase==2 and cfg.patterns.back().name=="방패 벽":
		fresh = false
		pattern = cfg.patterns.back()
		previous = pattern.name
		recent.append(previous)
		if recent.size()>3: recent.pop_front()
		index = 0
	else:
		super(f)

func prepare(f):
	target = f.bound(origin+face*beat.get("step",0),cfg.width)
	if wall(): target = origin
	if beat.has("tall") or id in ["stance","throw","blast"]:
		provoked = false
		return
	var ground = f.cfg.floor
	var edge = target+face*(beat.width+(beat.step if wall() else 0))
	area = Rect2(minf(origin,edge),ground-beat.height-beat.get("base",0),absf(edge-origin),beat.height)
	match id:
		"spin": area = Rect2(origin-beat.width/2,ground-beat.height,beat.width,beat.height)
		"blades": area = Rect2()
		"rush","rush2":
			target = f.bound(f.cfg.arena if face>0 else 0,cfg.width)
			area = Rect2(minf(origin,target)-beat.width/2,ground-beat.height,absf(target-origin)+beat.width,beat.height)
		"slam":
			target = f.bound(f.p.x,cfg.width)
			area = Rect2(target-beat.width/2,ground-beat.height,beat.width,beat.height)
			wave = Rect2(0,ground-beat.wave,f.cfg.arena,beat.wave)
		"fan":
			area = Rect2(origin-beat.width/2,ground-beat.origin-beat.height/2,beat.width,beat.height)

func approach(f):
	if absf(f.p.x-f.b.x)>cfg.engage and pattern.beats[0] in ["cut","fast","duel","oath","thrust","bash","spin","stance","blast"]:
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = move_toward(f.b.x,f.p.x,cfg.speed/60.0)
		return true
	return false

func windup(f,t):
	if wall() and (f.p.x-f.b.x)*face<0:
		break_wall(f)
		return
	if not id.begins_with("rush"):
		f.b.x = lerpf(origin,target,t)
		if id=="slam":
			f.b.y = f.cfg.floor-4*beat.jump*t*(1-t)

func fire(f):
	if id=="throw":
		unarmed = true
		var dir = Vector2(face,0)
		shoot(f.b+Vector2(face*30,-28),dir*beat.speed,beat,{"back":{"dir":dir,"pull":beat.pull,"data":"throw_back"}})
	elif beat.has("tall"):
		shoot(Vector2(f.b.x+face*34,f.cfg.floor-beat.tall/2-1),Vector2(face*beat.speed,0),beat)
	elif id=="blades":
		for i in range(1,int(beat.count)+1):
			for side in [-1,1]:
				var x = f.b.x+side*(14+i*beat.spacing)
				if x>10 and x<f.cfg.arena-10:
					zone(Rect2(x-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height),beat,beat.wait+i*beat.stagger,10,{"cue":"blade"})
	if id=="fan":
		for angle in beat.angles:
			shoot(area.get_center(),Vector2(face,0).rotated(deg_to_rad(angle)*face)*beat.speed,beat)

func act(f):
	if id=="throw":
		unarmed = shots.any(func(x): return x.has("back"))
		return not unarmed or active>=180
	if id=="stance":
		if provoked:
			return true
		if active>=beat.active:
			# Nobody took the bait, so there is no counter.
			index += 1
			return true
		return false
	if id=="blast":
		if not landed and active<=3 and in_circle(f,f.b-Vector2(0,34),beat.radius):
			landed = true
			f.receive(beat)
		return active>=beat.active
	if id.begins_with("rush"):
		var old = f.b.x
		f.b.x = move_toward(old,target,beat.speed)
		hitbox = Rect2(minf(old,f.b.x)-beat.width/2,area.position.y,absf(old-f.b.x)+beat.width,beat.height)
		return f.b.x==target
	if id not in ["fan","blades"] and not beat.has("tall"):
		hitbox = area
	return active>=beat.get("active",1)

func cleared(_f):
	unarmed = false
	provoked = false

# The raised shield turns light hits into a counter; a heavy blow breaks it.
func deflect(f,buildup_):
	if wall():
		if (f.p.x-f.b.x)*face>=0:
			f.events.append("clang")
			return true
		break_wall(f)
	if id!="stance" or warn or provoked:
		return false
	if buildup_*f.gear.breaks>=beat.breaker:
		f.events.append("crack")
		id = ""
		pattern = {}
		active = 0
		gap = int(cfg.min_gap)+30
		buildup(f,beat.reward)
		return false
	provoked = true
	f.events.append("clang")
	return true

func omen(canvas,f):
	var T = preload("res://telegraph.gd")
	if id=="blast":
		T.circle(canvas,f.b-Vector2(0,34),beat.radius,warn,duration,f.time)
	elif id=="rift" and warn:
		T.crack(canvas,f.b.x+face*30,f.cfg.arena if face>0 else 0.0,f.cfg.floor,1-float(warn)/duration,"purple",warn)

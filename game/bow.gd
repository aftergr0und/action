extends "res://action_weapon.gd"

var arrows := []
var airborne := false
var rain_until := 0
var target := Vector2.ZERO
var aim := Vector2.ZERO
var kick_until := 0
var volley := 0
var volley_until := 0

func _init():
	super("bow")

func movement():
	return config.walk if move in ["shot1","shot2","strafe"] else super.movement()

func gravity(f):
	if move=="strafe" and f.vy>=0: return config.hover
	return 0.0 if charging and airborne else 1.0

func evaded(_f):
	energy = mini(config.capacity,energy+1)

func guarded(f,perfect,_automatic):
	if perfect:
		evaded(f)
	var side = 1 if f.p.x>=f.b.x else -1
	f.face = -side
	f.p.x = f.bound(f.p.x+side*config.kick,f.cfg.width)
	boost_until = f.time+int(config.boost)
	kick_until = f.time+int(config.kick_frames)

func roll_input(f,keys):
	if not keys.has("light"):
		return
	if not move:
		start(f,"retreat")
		facing = -f.roll_face
		f.face = facing

func input(f,keys):
	if move:
		return
	if charging:
		if f.time-charge_at>=(config.air_charge if airborne else config.charge):
			start(f,"sky" if airborne else "pierce")
		elif not keys.has("held"):
			cancel()
	elif keys.has("skill") and f.time>=ready_at:
		aim = f.aim.clamp(Vector2(0,36),Vector2(f.cfg.arena,f.cfg.floor))
		start(f,"rain")
	elif keys.has("heavy"):
		airborne = not f.grounded and not f.extra
		if f.time>=boost_until and volley>=config.volley and f.time<volley_until:
			volley = 0
			start(f,"scatter")
		elif energy or f.time<boost_until:
			if f.time>=boost_until:
				energy -= 1
			else:
				f.announce("차기 속사")
			boost_until = 0
			start(f,"sky" if airborne else "pierce")
		elif f.grounded and after_roll(f):
			start(f,"snap")
		else:
			charge_at = f.time
			charging = true
			if airborne:
				f.vy = 0
	elif keys.has("light") or keys.has("repeat_light"):
		if keys.has("light") and f.time<boost_until:
			boost_until = 0
			start(f,"boom")
		elif not f.grounded:
			start(f,"strafe")
		else:
			chain = chain%2+1
			start(f,"shot"+str(chain))
			volley = volley+1 if f.time<volley_until else 1
			volley_until = f.time+int(stats.wind+stats.active+stats.end+config.volley_window)

func shoot(at,velocity,id):
	arrows.append({"pos":at,"v":velocity,"id":id,"hit":false,"contacts":[]})

func attack(f):
	var origin = f.p-Vector2(0,config.origin)
	var velocity = Vector2(facing*config.speed,0)
	match move:
		"retreat":
			for angle in [-config.spread,0,config.spread]:
				shoot(origin,velocity.rotated(deg_to_rad(angle)),move)
		"scatter":
			for angle in config.fan: shoot(origin,velocity.rotated(deg_to_rad(angle)),move)
		"strafe":
			var to = origin.direction_to(f.b-Vector2(0,f.boss.cfg.height/2))
			if to.y<0.2 or to.x*facing<0: to = Vector2(facing,0.8).normalized()
			shoot(origin,to*config.speed,move)
		"rain":
			rain_until = f.time+int(config.rain_time)
			target = aim
			shoot(origin,Vector2.UP*config.speed,"signal")
		"sky","pierce":
			if move=="sky":
				velocity = origin.direction_to(f.b-Vector2(0,config.origin))*config.speed
			shoot(origin,velocity,move)
			f.p.x = f.bound(f.p.x-facing*config.recoil,f.cfg.width)
		_:
			shoot(origin,velocity,move)
	return true

func tick(f):
	super.tick(f)
	if f.time<rain_until and (rain_until-f.time)%int(config.interval)==0:
		var phase = (rain_until-f.time)/config.interval
		shoot(Vector2(target.x+sin(phase*2.4)*config.radius,36),Vector2.DOWN*config.fall,"rain")
	for arrow in arrows.duplicate():
		var old = arrow.pos
		arrow.pos += arrow.v
		var sweep = Rect2(old,arrow.v).abs().grow(config.thickness*(5 if arrow.id=="boom" else 1))
		if arrow.id!="signal":
			var data = config.moves[arrow.id]
			box = sweep
			hit_kind = arrow.id
			var close = absf(f.b.x-f.p.x)<=config.near
			if not f.strike_box(sweep,data.damage*(config.penalty if close else 1.0),data.breaks,arrow.contacts): continue
			arrow.hit = true
			if arrow.id=="boom":
				f.cast.push = int(config.knockback)
				f.cast.push_dir = 1 if arrow.v.x>0 else -1
			if arrow.id not in ["pierce","sky"]:
				arrows.erase(arrow)
		if not Rect2(0,0,f.cfg.arena,f.cfg.floor).has_point(arrow.pos):
			arrows.erase(arrow)

func spin_angle(_f):
	if move=="retreat":
		return TAU*age/(stats.active+stats.end)
	return 0.0

func paint_extra(canvas,f):
	Motion.arrows(self,canvas,f)
	if charging:
		var at = canvas.hero.world(f.p,f.face,canvas.hero.tip)
		var t = float(f.time-charge_at)/(config.air_charge if airborne else config.charge)
		canvas.halo(at,Motion.LIME,6+14*t)
		for i in 6:
			var dir = Vector2.RIGHT.rotated(i*TAU/6.0)
			var p = at+dir*(1-t)*22
			canvas.draw_line(p,p+dir*4,Motion.LIME,2)

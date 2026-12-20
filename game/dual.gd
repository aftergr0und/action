extends "res://action_weapon.gd"

var air_chain := false

func _init():
	super("dual")

func rate():
	return config.speed[2 if energy==config.capacity else (1 if energy>=config.threshold else 0)]

func movement():
	return super.movement()*(config.run if energy==config.capacity else 1.0)

func gravity(f):
	if not f.grounded and move and f.vy>=0:
		return config.extra_gravity if f.time-f.flip_at<config.stall else config.gravity
	return 1.0

func invulnerable():
	return move=="flurry"

func hurt():
	energy = maxi(0,energy-int(config.loss))
	cancel()

func evaded(f):
	boost_until = f.time+int(config.boost)
	energy = mini(config.capacity,energy+int(config.evade))

func roll_input(f,keys):
	if not keys.has("light"):
		return
	f.roll_at = f.time-int(f.cfg.roll)

func input(f,keys):
	if move:
		return
	if f.time>=chain_until or air_chain==f.grounded:
		chain = 0
	if keys.has("skill") and f.time>=ready_at:
		start(f,"flurry",rate())
		if energy==config.capacity:
			energy -= int(config.cost)
			stats.hits = config.enhanced_hits
		chain = 0
	elif keys.has("heavy"):
		start(f,"spin",rate())
		if chain==3 and f.grounded:
			f.announce("확장 회전")
			stats.active *= config.extension
			stats.hits *= config.extension
		if not f.grounded:
			f.vy = -minf(config.launch,sqrt(2*f.cfg.gravity*config.gravity*maxf(0,f.p.y-config.ceiling)))
		chain = 0
	elif keys.has("light"):
		if f.time<boost_until:
			start(f,"shadow",rate())
			boost_until = 0
			chain = 0
		else:
			air_chain = not f.grounded
			chain = chain%(4 if air_chain else 5)+1
			start(f,("a" if air_chain else "d")+str(chain),rate())

func tick(f):
	if move and age==stats.wind:
		if move=="shadow":
			f.p.x = f.bound(f.b.x-f.boss.face*config.behind,f.cfg.width)
			f.p.y = f.b.y
			f.vy = 0
			f.face = 1 if f.p.x<f.b.x else -1
			facing = f.face
		elif move=="flurry":
			var distance = facing*(f.b.x-f.p.x)
			var travel = minf(config.blink,distance+config.behind) if distance>=0 else config.blink
			f.p.x = f.bound(f.p.x+facing*travel,f.cfg.width)
	super.tick(f)

func spin_angle(_f):
	if move in ["a1","a2","a3","a4"]:
		var t = clampf(float(age)/(stats.wind+stats.active+1),0,1)
		return TAU*t*(1 if move in ["a1","a3"] else -1)
	return 0.0

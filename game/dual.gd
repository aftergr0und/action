extends "res://action_weapon.gd"

var air_chain := false
var rising := false

func _init():
	super("dual")

func rate():
	return config.speed[2 if energy==config.capacity else (1 if energy>=config.threshold else 0)]

func answering(f,keys):
	return super(f,keys) or keys.has("light") and f.time<boost_until

func movement():
	return super.movement()*(config.run if energy==config.capacity else 1.0)

func gravity(f):
	if move=="plunge":
		return 1.0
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

# Space in the middle of a ground chain carries it into the air.
func leap(f):
	var chained = move in ["d1","d2","d3","d4","d5"] or (not move and chain and f.time<chain_until and not air_chain)
	if not f.grounded or not chained: return false
	rising = true
	if not move: soar(f)
	return true

func soar(f):
	rising = false
	start(f,"soar",rate())
	f.grounded = false
	f.vy = -sqrt(2*f.cfg.gravity*config.soar_height)
	air_chain = true
	chain = 1

func cancel():
	super.cancel()
	rising = false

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
	elif keys.has("heavy") and air_chain and chain and not f.grounded:
		start(f,"plunge")
		f.vy = config.fall_speed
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
		if after_parry(f):
			start(f,"flow",rate())
			chain = 0
		elif f.rolls.size()>1 and after_roll(f):
			start(f,"cross",rate())
			boost_until = 0
			chain = 0
		elif f.time<boost_until:
			start(f,"shadow",rate())
			boost_until = 0
			chain = 0
		else:
			air_chain = not f.grounded
			chain = chain%(4 if air_chain else 5)+1
			start(f,("a" if air_chain else "d")+str(chain),rate())

func tick(f):
	if move=="plunge" and not f.grounded:
		if f.time%int(config.air_every)==0:
			var r = stats.reach*0.7
			box = Rect2(f.p.x-r,f.p.y-f.cfg.height,r*2,f.cfg.height+6)
			hit_kind = move
			if f.strike_box(box,stats.air,0.5): energy = mini(config.capacity,energy+int(config.heat))
		return
	if move=="cross" and age>=stats.wind and age<stats.wind+stats.active:
		f.p.x = f.bound(f.p.x+facing*config.moves.cross.travel/float(stats.active),f.cfg.width)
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
	if rising and (not move or age>=stats.wind+stats.active): soar(f)

func spin_angle(f):
	if move=="plunge" and not f.grounded:
		return TAU*(f.time%9)/9.0
	if move in ["a1","a2","a3","a4"]:
		var t = clampf(float(age)/(stats.wind+stats.active+1),0,1)
		return TAU*t*(1 if move in ["a1","a3"] else -1)
	return 0.0

func paint_extra(c,f):
	if move=="plunge" and not f.grounded:
		var at = f.p-Vector2(0,20)
		for i in 3:
			c.fx.sweep(c,at,Vector2(34-i*5,34-i*5),f.time*0.9+i*TAU/3,2.4,1,0,9,tint if i else Color.WHITE)
		for i in 3: c.fx.cut(c,at+Vector2((i-1)*16,-96),at+Vector2((i-1)*12,-10),3,tint)

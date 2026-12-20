extends "res://action_weapon.gd"

var queued_charge := false

func _init():
	super("hammer")

func evaded(f):
	boost_until = f.time+int(config.boost)

func roll_input(f,keys):
	if keys.has("heavy") and f.time<boost_until:
		queued_charge = true

func cancel():
	super.cancel()
	queued_charge = false

func hurt():
	if not charging:
		cancel()

func input(f,keys):
	if move:
		return
	if f.time>=chain_until:
		chain = 0
	if charging:
		level = 0
		for threshold in config.charge:
			if f.time-charge_at>=threshold:
				level += 1
		if not keys.has("held"):
			start(f,["tap","smash1","smash2","smash3"][level])
	elif keys.has("skill") and f.time>=ready_at:
		chain = 0
		level = 2
		start(f,"quake")
	elif keys.has("heavy") or queued_charge:
		queued_charge = false
		if energy==config.capacity:
			energy = 0
			level = 3
			start(f,"collapse")
		elif not f.grounded:
			level = 1
			start(f,"drop")
			f.vy = config.fall_speed
		else:
			charging = true
			if f.time<boost_until:
				f.announce("회피 차지")
			elif chain==2:
				f.announce("연계 차지")
			level = 2 if f.time<boost_until else (1 if chain==2 else 0)
			charge_at = f.time-int(config.charge[level-1] if level else 0)
		boost_until = 0
		chain = 0
	elif keys.has("light"):
		level = 0
		chain = chain%2+1
		start(f,"h"+str(chain))

func tick(f):
	if move=="drop" and not f.grounded:
		return
	super.tick(f)

func spin_angle(f):
	if move=="drop" and not f.grounded:
		return f.face*TAU*(f.time%10)/10.0
	return 0.0

func paint_extra(c,f):
	if charging or move=="collapse":
		var at = c.hero.world(f.p,f.face,c.hero.tip)
		var color = Color.WHITE if move=="collapse" else Motion.FIRE
		c.halo(at,color,9+level*4)
		for i in 3+level*3:
			var p = at+Vector2((i*7)%23-11,-(f.time+i*7)%25)
			c.draw_line(p,p+Vector2(1,4),color,2)
	if move=="collapse" and age>stats.wind:
		var ground = f.p+Vector2(f.face*35,0)
		for i in 5:
			var v = Vector2.RIGHT.rotated(0.3+i*0.65)
			var mid = ground+v*16
			c.draw_polyline(PackedVector2Array([ground,mid,mid+v.orthogonal()*5,ground+v*35]),Motion.FIRE,2)

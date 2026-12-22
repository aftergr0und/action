extends "res://action_weapon.gd"

var queued_charge := false
var paired := false
var crush_until := 0

func _init():
	super("hammer")

func answering(f,keys):
	return super(f,keys) or keys.has("heavy") and (energy==config.capacity or f.time<boost_until)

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

# The charge survives a dodge.
func roll(f):
	if charging: f.announce("차지 구르기")
	else: cancel()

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
			if paired: crush_until = f.time+int(stats.wind+stats.active+stats.end+config.crush_window)
			paired = false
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
		elif f.time<crush_until and f.grounded:
			crush_until = 0
			level = 2
			start(f,"crush")
		elif not f.grounded:
			level = 1
			start(f,"drop")
			f.vy = config.fall_speed
		else:
			charging = true
			paired = chain==1
			if f.time<boost_until:
				f.announce("회피 차지")
			elif chain==2:
				f.announce("연계 차지")
			level = 2 if f.time<boost_until else (1 if chain==2 else 0)
			charge_at = f.time-int(config.charge[level-1] if level else 0)
		boost_until = 0
		chain = 0
	elif keys.has("light"):
		level = 2
		if after_parry(f):
			chain = 0
			start(f,"bulwark")
		elif after_roll(f):
			chain = 0
			start(f,"uplift")
		else:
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

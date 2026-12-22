extends "res://action_weapon.gd"
# The wind archer: never stands still. Moving hits gather wind, close shots bite harder,
# and every heavy answer throws the archer somewhere else.

const QUICK = ["shot1","shot2","shot3","focus","tap","strafe","snap","scatter","boom","pierce","sky","retreat","dart"]
const SPINS = {"retreat":-1.0,"kick":-1.0,"flip":1.0,"pinwheel":-1.0}

var arrows := []
var airborne := false
# Sideways speed of a leap, per tick.
var drift := 0.0
var fade := 1.0
# Off the ground, where it last stood, and whether this flight's one kick is spent.
var aloft := false
var stood := 0.0
var kicked := false
# How far the body moved this tick; the legs run by it.
var slide := 0.0
var last_x = null
var gale_until := 0
var spare := false
var bounce := true
var landing_shot := -100
var glide := 1
var branded_until := 0
var stacks := 0
var volley := 0
var volley_until := 0
var now := 0

func _init():
	super("bow")

func side(f): return 1 if f.b.x>=f.p.x else -1
func gap(f): return absf(f.b.x-f.p.x)-f.boss.cfg.width/2
func gale(): return gale_until>now
func share(): return energy/float(config.capacity)

func movement():
	var speed = config.air_run if aloft else config.gale_speed if gale() else 1.0
	if charging: return config.walk*speed
	return 0.0 if move in ["kick","flip","downpour","pinwheel","gust","dart"] else speed

func nimble(): return move in QUICK and age>stats.wind
func can_cancel(): return nimble() or super.can_cancel()

func gravity(f):
	if f.grounded: return 1.0
	if charging and f.time-charge_at<config.hang: return config.air_charge_fall
	if move in ["strafe","downpour","focus"] and f.vy>=0: return config.hover
	return 1.0

func gather(amount):
	if not gale(): energy = mini(config.capacity,energy+int(amount))

func fill(_f,amount): gather(amount)
func brimming(): return gale()

func evaded(f):
	gather(config.perfect)
	boost_until = f.time+int(config.boost)
	f.hush_until = boost_until

func guarded(f,perfect,_automatic):
	if not perfect: return
	gather(config.perfect)
	boost_until = f.time+int(config.boost)
	f.face = side(f)
	facing = f.face
	loose(f,"snap")

func cancel():
	var kept = chain
	super.cancel()
	chain = kept

func start(f,id,rate=1.0):
	f.face = side(f)
	super.start(f,id,rate)
	glide = facing
	match id:
		"kick": kicked = not f.grounded
		"flip":
			f.vy = -config.flip
			drift = facing*clampf((absf(f.b.x-f.p.x)+f.boss.cfg.width/2+50)/(2*config.flip/f.cfg.gravity*60),2.5,config.flip_speed)
			fade = config.flip_fade
			spring(f)
		"pinwheel","downpour":
			f.vy = -config.rise
			spring(f)
		"retreat": landing_shot = f.time

# Off the ground there is still one jump left; in the air nothing gives a spent one back.
func spring(f):
	if f.grounded: f.extra = true
	f.grounded = false

func answering(f,_keys): return f.time<boost_until

func roll_input(f,keys):
	if keys.has("light") and not move: start(f,"retreat")

func input(f,keys):
	if charging:
		f.face = side(f)
		if keys.has("held") and (f.grounded or f.time-charge_at<config.hang): return
		var full = drawn(f)>=1
		airborne = not f.grounded
		if gale() and not full:
			start(f,"dart")
			var axis = int(keys.has("right"))-int(keys.has("left"))
			glide = axis if axis else -facing
		else: start(f,("sky" if airborne else "pierce") if full else "tap")
		return
	if move: return
	if keys.has("heavy"):
		airborne = not f.grounded
		if f.time<boost_until:
			boost_until = 0
			f.announce("바람 저격")
			start(f,"sky" if airborne else "pierce")
		elif f.time-landing_shot<config.after_flip:
			landing_shot = -100
			start(f,"snap")
		elif f.grounded and after_roll(f): start(f,"flip")
		elif gap(f)<=config.kick_near and not (kicked and not f.grounded): start(f,"kick")
		elif volley>=3 and f.time<volley_until:
			volley = 0
			start(f,"scatter")
		else:
			charge_at = f.time
			charging = true
			if airborne: f.vy *= 0.3
	elif keys.has("light") or keys.has("repeat_light"):
		if f.time<f.hush_until: start(f,"focus")
		elif keys.has("light") and f.time<boost_until:
			boost_until = 0
			start(f,"boom")
		elif not f.grounded: start(f,"strafe")
		else:
			chain = chain%3+1
			start(f,"shot"+str(chain))
			volley = volley+1 if f.time<volley_until else 1
			volley_until = f.time+int(stats.wind+stats.active+stats.end+config.volley_window)

func drawn(f): return clampf((f.time-charge_at)/float(config.air_charge if airborne else config.charge),0,1)

func skill(f,i):
	if branded_until>f.time and config.skills[i]=="brand":
		detonate(f)
		return
	if f.time<ready_at: return
	cancel()
	start(f,config.skills[i])
	ready_at = f.time+int(config.cooldowns[i])

# The branded arrow has drunk every hit since; now it goes off.
func detonate(f):
	branded_until = 0
	hit_kind = "detonate"
	box = f.body(f.b,f.boss.cfg)
	var data = config.moves.detonate
	if f.strike_box(box,data.damage+stacks*config.brand_stack,data.breaks):
		f.cast.log.append(["blow",13,center(f),true])
	stacks = 0

func center(f): return f.b-Vector2(0,f.boss.cfg.height*0.5)

func report(f):
	if move!="brand": super.report(f)

func shoot(at,velocity,id,more={}):
	var arrow = {"pos":at,"v":velocity,"id":id,"hit":false,"contacts":[],"power":1.0,"blank":false}
	arrow.merge(more,true)
	arrows.append(arrow)

# Straight ahead while that meets the boss, otherwise at its chest.
func aim_at(f,origin):
	var body = f.body(f.b,f.boss.cfg)
	if f.grounded and origin.y>body.position.y and origin.y<body.end.y: return Vector2(facing,0)
	return origin.direction_to(body.get_center())

func loose(f,id,more={}):
	var origin = f.p-Vector2(0,config.origin)
	var blank = gap(f)<=config.near
	more = more.duplicate()
	more.merge({"power":more.get("power",1.0)*(config.point_blank if blank else 1.0)*(config.gale_power if gale() else 1.0),"blank":blank},true)
	if blank and "blank" not in f.events: f.events.append("blank")
	shoot(origin,aim_at(f,origin).rotated(deg_to_rad(more.get("turn",0)))*config.speed,id,more)

func attack(f):
	var link = links.of(self).get("do",{})
	if link.get("melee",false): return super.attack(f)
	if link:
		for turn in link.fan: loose(f,move,{"turn":turn})
		return true
	match move:
		"kick":
			super.attack(f)
			f.vy = -config.kick_up
			drift = -facing*config.kick_back
			fade = config.fade
			spring(f)
		"retreat":
			for turn in [-config.spread,0,config.spread]: loose(f,move,{"turn":turn})
		"scatter":
			for turn in config.fan: loose(f,move,{"turn":turn})
		"shot3":
			for turn in [-3,3]: loose(f,move,{"turn":turn})
		"tap","dart": loose(f,move)
		"downpour": loose(f,move,{"turn":sin(hits*2.4)*config.pour})
		"pinwheel":
			var turn = facing*TAU*hits/stats.hits
			shoot(f.p-Vector2(0,24),Vector2.RIGHT.rotated(turn)*config.speed*0.5,move,{"home":7,"life":80,"power":config.gale_power if gale() else 1.0})
		"pierce","sky":
			loose(f,move)
			if airborne and bounce:
				# The string throws the archer back up, once a jump.
				bounce = false
				f.vy = minf(f.vy,-config.kickback)
			drift = -facing*config.recoil if airborne else 0.0
			fade = config.fade
			if not airborne: f.p.x = f.bound(f.p.x-facing*config.recoil*3,f.cfg.width)
		_: loose(f,move)
	return true

func tick(f):
	now = f.time
	slide = f.p.x-last_x if last_x!=null else 0.0
	last_x = f.p.x
	aloft = not f.grounded
	if f.grounded:
		stood = f.p.y
		kicked = false
		bounce = true
		spare = gale()
		drift = 0.0
	elif drift:
		f.shove += drift
		drift *= fade
	# However it got up there, the climb ends at a height the eye can follow.
	if aloft and f.vy<0 and f.p.y<stood-config.ceiling: f.vy *= config.ceiling_drag
	# Wind under the feet: one more jump.
	if spare and not f.extra and f.flip_at==f.time:
		spare = false
		f.extra = true
	if gale_until:
		energy = ceili(config.capacity*maxf(0,gale_until-f.time)/float(config.gale))
		if f.time>=gale_until:
			gale_until = 0
			energy = 0
	elif energy>=config.capacity:
		gale_until = f.time+int(config.gale)
		now = f.time
		spare = true
		f.announce("질풍")
		f.events.append("gale")
	if branded_until and f.time>=branded_until: detonate(f)
	if move in ["flip","gust","pinwheel","downpour"]:
		facing = side(f)
		f.face = facing
	if config.glide.has(move) and age>=stats.wind and age<stats.wind+stats.active: f.shove += glide*config.glide[move]*(config.air_glide if aloft else 1.0)
	super.tick(f)
	fly(f)

func fly(f):
	for arrow in arrows.duplicate():
		if arrow.has("home"):
			arrow.home -= 1
			arrow.life -= 1
			if arrow.home<=0: arrow.v = arrow.v.lerp(arrow.pos.direction_to(center(f))*config.speed,0.28)
		var old = arrow.pos
		arrow.pos += arrow.v
		var sweep = Rect2(old,arrow.v).abs().grow(config.thickness*(5 if arrow.id=="boom" else 1))
		if gale(): f.boss.shots = f.boss.shots.filter(func(x): return x.get("mine",false) or x.data.color!="blue" or not sweep.grow(4).intersects(x.rect))
		var data = config.moves[arrow.id]
		box = sweep
		hit_kind = arrow.id
		if f.strike_box(sweep,data.damage*arrow.power,data.breaks,arrow.contacts):
			arrow.hit = true
			gather((config.gain if data.breaks<3 else config.gain_heavy) if absf(slide)>0.4 or not f.grounded else config.gain_still)
			if arrow.id=="brand":
				branded_until = f.time+int(config.brand)
				stacks = 0
			elif branded_until>f.time: stacks = mini(stacks+1,int(config.brand_max))
			if arrow.id=="boom":
				f.cast.push = int(config.knockback)
				f.cast.push_dir = 1 if arrow.v.x>0 else -1
			if arrow.id not in ["pierce","sky","dart"] and not gale() or arrow.has("home"):
				arrows.erase(arrow)
				continue
		if arrow.get("life",1)<=0 or not arrow.has("home") and not Rect2(0,0,f.cfg.arena,f.cfg.floor).has_point(arrow.pos):
			arrows.erase(arrow)

func spin_angle(_f):
	if not SPINS.has(move): return 0.0
	var from = stats.wind if move=="kick" else 0
	return SPINS[move]*glide*TAU*smoothstep(0,1,clampf((age-from)/float(stats.wind+stats.active+stats.end-from),0,1))

func paint_extra(canvas,f):
	Motion.arrows(self,canvas,f)
	Motion.wind(self,canvas,f)

func hud(c):
	c.bar(6,22,66,7,share(),Motion.WHITE if gale() and c.f.time%16<8 else tint)
	if branded_until>c.f.time:
		for i in int(config.brand_max): c.overlay.draw_rect(Rect2(6+i*6.6,31,5,3),Color("ff944e") if i<stacks else c.INK)

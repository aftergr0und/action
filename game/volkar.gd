extends "res://boss.gd"
# Volkar, the Thunder Beast: strings fast attacks together, then has to pant.

const P = preload("res://volkar_rig.gd")
var effort := 0
var panting := false
var enraged := false
var corner := Vector2.ZERO
var mark := Vector2.ZERO
var start := Vector2.ZERO

func cleared(f):
	f.b.y = minf(f.b.y,f.cfg.floor)

func data_file():
	return "res://data/volkar.json"

func weight(item,f):
	return super.weight(item,f)*(4 if f and item.name=="하늘 사냥" and not f.grounded else 1)

func grounded(_f): pass

func fallen(f):
	f.b.y = move_toward(f.b.y,f.cfg.floor,9)
	panting = false

func rest(f):
	f.b.y = move_toward(f.b.y,f.cfg.floor,9)
	if not gap:
		panting = false

func approach(f):
	f.b.y = f.cfg.floor
	if absf(f.p.x-f.b.x)>cfg.engage and pattern.beats[0] in ["claw","bite","tail"]:
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
		return true
	return false

func finished(_f):
	effort += 1
	if pattern.get("long",false):
		gap = int(cfg.long_pant)
	elif effort>=cfg.tired:
		gap = int(cfg.pant)
	else:
		return
	effort = 0
	linked = 0
	panting = true

func prepare(f):
	var ground = f.cfg.floor
	match id:
		"claw","claw2","bite","bite2","bite3":
			target = f.bound(origin+face*beat.step,cfg.width)
			var edge = target+face*beat.width
			area = Rect2(minf(origin,edge),ground-beat.height,absf(edge-origin),beat.height)
		"dash","dash2":
			target = f.bound(f.cfg.arena if face>0 else 0,cfg.width)
			if absf(target-origin)<120:
				face = -face
				target = f.bound(f.cfg.arena if face>0 else 0,cfg.width)
			area = Rect2(minf(origin,target)-beat.width/2,ground-beat.height,absf(target-origin)+beat.width,beat.height)
		"tail": area = Rect2(origin-beat.width/2,ground-beat.height,beat.width,beat.height)
		"hunt":
			var height = minf(f.p.y,ground-42)
			target = f.bound(f.p.x,cfg.width)
			area = Rect2(target-beat.width/2,maxf(40,height-beat.height+14),beat.width,beat.height)
		"pounce":
			target = f.bound(f.p.x,cfg.width)
			area = Rect2(target-beat.width/2,ground-beat.height,beat.width,beat.height)
		"storm":
			ring = 0
		"dive":
			start = f.b
			corner = Vector2(54 if f.b.x<f.cfg.arena/2 else f.cfg.arena-54,ground-beat.jump)
			face = 1 if corner.x<f.cfg.arena/2 else -1
			mark = Vector2(f.p.x,ground)
		"burrow":
			start = f.b
			target = f.b.x

func windup(f,t):
	match id:
		"claw","claw2","bite","bite2","bite3": f.b.x = lerpf(origin,target,t)
		"pounce":
			var leap = clampf((t-0.4)/0.6,0,1)
			f.b.x = lerpf(origin,target,leap)
			f.b.y = f.cfg.floor-beat.jump*sin(leap*PI)
		"dive":
			# Up the wall first; the line locks on while it hangs there.
			var climb = smoothstep(0,0.5,t)
			f.b = start.lerp(corner,climb)
			if warn>14:
				mark = Vector2(f.bound(f.p.x,cfg.width),f.cfg.floor)
			target = mark.x
		"burrow":
			f.b.y = f.cfg.floor+90*smoothstep(0,0.35,t)
			if warn>24:
				target = move_toward(target,f.bound(f.p.x,cfg.width),4.5)
			else:
				area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
			if t>0.4:
				f.b.x = target
		"hunt":
			var leap = clampf((t-0.45)/0.55,0,1)
			f.b.x = lerpf(origin,target,leap)
			f.b.y = lerpf(f.cfg.floor,area.end.y,sin(leap*PI/2))

func fire(f):
	if id=="bolts":
		var count = int(beat.count)+(2 if enraged else 0)
		enraged = false
		for i in count:
			var offset = ceilf(i/2.0)*beat.spacing*(1 if i%2 else -1)
			var x = clampf(f.p.x+offset,beat.width/2,f.cfg.arena-beat.width/2)
			zone(Rect2(x-beat.width/2,36,beat.width,f.cfg.floor-36),beat,beat.wait+i*beat.stagger,9)
	elif id=="storm":
		enraged = true
	elif id=="charge":
		if phase>=2:
			for x in rule.pools: zone(pool(f,x),beat,maxi(beat.wait,mod.least_warning),beat.life)
		# One patch under the player, one somewhere else.
		var first = clampf(f.p.x-beat.width/2,0,f.cfg.arena-beat.width)
		var second = first+(beat.width+70)*(1 if first<f.cfg.arena/2-beat.width/2 else -1)
		for x in [first,clampf(second,0,f.cfg.arena-beat.width)]:
			zone(Rect2(x,f.cfg.floor-beat.height,beat.width,beat.height),beat,beat.wait,beat.life,{"cue":"curse_on"})
	elif id=="tempest":
		var columns = int(beat.columns)
		var step = f.cfg.arena/columns
		var here = clampi(int(f.p.x/step)+randi_range(-3,2),0,columns-2)
		var other = (here+randi_range(6,columns-8))%(columns-1)
		for i in columns:
			if i not in [here,here+1,other,other+1]:
				zone(Rect2(i*step,36,step,f.cfg.floor-36),beat,beat.wait,beat.life,{"quiet":i%3>0})
	elif id=="burrow":
		f.b = Vector2(target,f.cfg.floor+70)

func act(f):
	match id:
		"dash","dash2":
			var old = f.b.x
			f.b.x = move_toward(old,target,beat.speed)
			hitbox = Rect2(minf(old,f.b.x)-beat.width/2,area.position.y,absf(old-f.b.x)+beat.width,beat.height)
			if int(old/96)!=int(f.b.x/96):
				var spark = cfg.beats.spark
				zone(Rect2(roundf(old/96)*96-14,f.cfg.floor-34,28,34),spark,spark.warn,30)
			return f.b.x==target
		"bolts": return active>=beat.active and zones.is_empty()
		"orbs":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				shoot(Vector2(f.b.x+face*44,f.cfg.floor-40),Vector2(face*(beat.speed+(n%2)*beat.faster),-1),beat,{"bounces":1,"weight":beat.weight,"hop":beat.hop-n*0.3,"life":int(beat.life)})
		"dive":
			var old = f.b
			f.b = f.b.move_toward(mark,beat.speed)
			if f.b.distance_to(mark)<=beat.width and ground_dive(f): return true
			hitbox = Rect2(old-Vector2(beat.width/2,beat.height),Vector2(beat.width,beat.height)).merge(Rect2(f.b-Vector2(beat.width/2,beat.height),Vector2(beat.width,beat.height)))
			return f.b==mark
		"burrow":
			f.b.y = move_toward(f.b.y,f.cfg.floor,beat.rise)
			if active<=5:
				hitbox = area
		"charge","tempest": pass
		"field":
			if active%int(beat.every)==1 and active/int(beat.every)<beat.pulses:
				zone(Rect2(0,f.cfg.floor-beat.height,f.cfg.arena,beat.height),beat,beat.wait,beat.life,{"cue":"current"})
		"storm":
			ring = active*beat.speed
			var away = f.p-Vector2(0,18)-(f.b-Vector2(0,30))
			if not landed and absf(away.length()-ring)<11:
				var before = f.hits
				f.receive(beat)
				landed = f.dodge_grade()>0 or f.hits>before
				if f.hits>before:
					f.shove = signf(away.x)*beat.push*3
		_: hitbox = area
	return active>=beat.get("active",1)

func create_rig():
	return P.new()

func pose(f,moving,death):
	return P.pose(self,f,moving,death)

func scenery(canvas,f):
	preload("res://scenery.gd").summit(canvas,f)

func omen(canvas,f):
	var D = preload("res://telegraph.gd")
	if id=="dive" and warn:
		D.lane(canvas,f.b-Vector2(0,26),mark-Vector2(0,20),beat.height,warn,1-float(warn)/duration)
	elif id=="burrow" and warn and warn<duration*0.7:
		D.crack(canvas,target-beat.width/2,target+beat.width/2,f.cfg.floor,1.0,"purple",warn)
	if id!="storm":
		return
	var T = preload("res://telegraph.gd")
	var c = T.COLORS.purple
	var at = f.b-Vector2(0,30)
	if warn:
		if T.flash(warn):
			c = Color.WHITE
		for r in [34,48]:
			for i in 12:
				canvas.draw_arc(at,r+4*sin(f.time*0.2),i*TAU/12+f.time*0.03,i*TAU/12+0.3+f.time*0.03,5,c,3)
	else:
		canvas.draw_arc(at,ring,0,TAU,64,Color(Color.WHITE,0.8),2)
		canvas.draw_arc(at,maxf(1,ring-5),0,TAU,64,Color(c,0.85),7)

var electric := 0
var rod := 0.0

func perfect(f,data):
	if data==cfg.beats.orbs:
		electric = f.time+int(rule.charge)
		reward(f,"orb","전기 부여  ·  피해 +20%  그로기 +30%")

func worth(f):
	return [rule.damage,rule.stagger] if f.time<electric else [1.0,1.0]

func pool(f,x):
	return Rect2(x-rule.width/2,f.cfg.floor-cfg.beats.charge.height,rule.width,cfg.beats.charge.height)

func ground_dive(f):
	for x in rule.rods:
		if absf(mark.x-x)<=rule.radius:
			rod = x
			hp = maxf(0,hp-rule.shock)
			f.b = mark
			reward(f,"rod","피뢰침 감전  ·  피해 %d  ·  3초 기절" % rule.shock)
			gimmick_stun(f,rule.stun)
			return true
	return false

func decoration(c,f):
	preload("res://volkar_fx.gd").gimmick(c,f)

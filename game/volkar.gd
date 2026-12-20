extends "res://boss.gd"
# Volkar, the Thunder Beast: strings fast attacks together, then has to pant.

const P = preload("res://volkar_rig.gd")
var effort := 0
var panting := false
var enraged := false
var ring := 0.0

func data_file():
	return "res://data/volkar.json"

func weight(item,f):
	return item.weight*(4 if f and item.name=="하늘 사냥" and not f.grounded else 1)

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
	if absf(f.p.x-f.b.x)>cfg.engage and pattern.beats[0]=="claw":
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
		return true
	return false

func finished(_f):
	effort += 1
	if pattern.beats.size()>3:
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
		"claw","claw2":
			target = f.bound(origin+face*beat.step,cfg.width)
			var edge = target+face*beat.width
			area = Rect2(minf(origin,edge),ground-beat.height,absf(edge-origin),beat.height)
		"dash":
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
		"storm":
			ring = 0

func windup(f,t):
	match id:
		"claw","claw2": f.b.x = lerpf(origin,target,t)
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

func act(f):
	match id:
		"dash":
			var old = f.b.x
			f.b.x = move_toward(old,target,beat.speed)
			hitbox = Rect2(minf(old,f.b.x)-beat.width/2,area.position.y,absf(old-f.b.x)+beat.width,beat.height)
			if int(old/96)!=int(f.b.x/96):
				var spark = cfg.beats.spark
				zone(Rect2(roundf(old/96)*96-14,f.cfg.floor-34,28,34),spark,spark.warn,30)
			return f.b.x==target
		"bolts": return active>=beat.active and zones.is_empty()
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

func trail(canvas,pos):
	var move = id if active else last
	canvas.draw_set_transform(pos.round(),0,Vector2(face,1))
	match move:
		"claw","claw2","hunt":
			var up = move=="claw2"
			for i in 3:
				canvas.crescent(Vector2(22+i*9,-30),46-i*4,40 if up else -80,-70 if up else 46,Color("cfe9f2"),7)
		"dash":
			for i in 6:
				canvas.draw_line(Vector2(-118,-8-i*9),Vector2(-20-i*5,-8-i*9),Color("cfe9f2",0.7),2)
		"tail":
			for side in [-1,1]:
				canvas.crescent(Vector2(side*20,-10),104,180 if side<0 else 0,200 if side<0 else -20,Color("cfe9f2"),10)
	canvas.draw_set_transform(Vector2.ZERO)

func omen(canvas,f):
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

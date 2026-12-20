extends "res://boss.gd"
# Iella, the Lantern Witch: casts from the air, rests near the ground, falls when staggered.

const P = preload("res://iella_rig.gd")
var altitude := 0.0
var goal := 0.0
var casting := Vector2.ZERO
var vanish := 0

func data_file():
	return "res://data/iella.json"

func hover(f,height,rate=2.6):
	altitude = f.cfg.floor-f.b.y
	altitude = move_toward(altitude,height,rate)
	f.b.y = f.cfg.floor-altitude

func grounded(_f): pass

func fallen(f):
	hover(f,0,7)

func rest(f):
	vanish = maxi(0,vanish-1)
	face = 1 if f.p.x>=f.b.x else -1
	hover(f,cfg.low)
	# She keeps a short distance but never hides in a corner.
	var want = clampf(f.p.x+(58 if f.b.x>=f.p.x else -58),70,f.cfg.arena-70)
	f.b.x = move_toward(f.b.x,want,cfg.speed/60.0*0.7)

func prepare(f):
	goal = cfg.high
	target = f.cfg.arena/2
	match id:
		"homing": target = clampf(f.cfg.arena-f.p.x,90,f.cfg.arena-90)
		"curse":
			target = f.b.x
			goal = 44
			var third = f.cfg.arena/3
			var part = clampi(int(f.p.x/third),0,2)
			zone(Rect2(part*third,f.cfg.floor-beat.height,third,beat.height),beat,warn,beat.life,{"cue":"curse_on"})
		"scythe":
			vanish = 14
			var side = -f.face
			if f.p.x+side*beat.behind<20 or f.p.x+side*beat.behind>f.cfg.arena-20:
				side = -side
			f.b = Vector2(f.p.x+side*beat.behind,f.p.y if f.grounded else f.cfg.floor)
			face = -side
			origin = f.b.x
			target = f.b.x
			goal = f.cfg.floor-f.b.y
			area = Rect2(minf(f.b.x,f.b.x+face*beat.width),f.b.y-beat.height,beat.width,beat.height)
		"drain":
			goal = 8
			target = clampf(f.b.x,110,f.cfg.arena-110)
		"rain": wave_of_lanterns(f,0)

func wave_of_lanterns(f,turn):
	var step = f.cfg.arena/beat.columns
	var open = randi_range(0,int(beat.columns)-3)
	for i in int(beat.columns):
		if i>=open and i<open+3:
			continue
		var x = step*(i+0.5)
		zone(Rect2(x-7,38,14,f.cfg.floor-38),beat,warn if turn==0 else beat.wait,0,{"drop":beat.speed,"cue":"lantern"})

func windup(f,t):
	vanish = maxi(0,vanish-1)
	if id!="scythe":
		f.b.x = lerpf(origin,target,smoothstep(0,1,t))
		hover(f,goal,3.4)
		face = 1 if f.p.x>=f.b.x else -1

func fire(f):
	casting = f.b-Vector2(0,cfg.height*0.6)
	if id=="homing":
		for i in 3:
			var side = (i-1)*0.9
			shoot(casting,Vector2(sin(side),-cos(side))*beat.speed*(0.8+i*0.3),beat,{"turn":beat.steer,"life":beat.life+i*25})

func act(f):
	match id:
		"spiral","festival":
			hover(f,cfg.high+6*sin(active*0.06))
			casting = f.b-Vector2(0,cfg.height*0.6)
			if active%int(beat.every)==1:
				var count = active/int(beat.every)
				for arm in int(beat.arms):
					var dir = Vector2.RIGHT.rotated(deg_to_rad(count*beat.turn+arm*360.0/beat.arms))
					var data = cfg.beats.homing if beat.has("mix") and (count*int(beat.arms)+arm)%int(beat.mix)==0 else beat
					shoot(casting+dir*12,dir*beat.speed,data)
		"rain":
			hover(f,cfg.high)
			if active%int(beat.wait)==0 and active/int(beat.wait)<beat.waves:
				wave_of_lanterns(f,active/int(beat.wait))
		"drain":
			var core = f.b-Vector2(0,26)
			var gapx = core.x-f.p.x
			f.shove = signf(gapx)*minf(absf(gapx),beat.pull)
			hitbox = Rect2(core-Vector2(beat.core/2,24),Vector2(beat.core,50))
			return landed or active>=beat.active
		"scythe": hitbox = area
	return active>=beat.active

func create_rig():
	return P.new()

func pose(f,_moving,death):
	return P.pose(self,f,death)

func scenery(canvas,f):
	preload("res://scenery.gd").lighthouse(canvas,f)

func trail(canvas,pos):
	if id=="scythe" or (active==0 and last=="scythe"):
		canvas.draw_set_transform(pos.round(),0,Vector2(face,1))
		canvas.crescent(Vector2(8,-32),62,-120,48,Color("e6dca0"),16)
		canvas.draw_set_transform(Vector2.ZERO)

func omen(canvas,f):
	if id=="drain":
		var core = f.b-Vector2(0,26)
		var T = preload("res://telegraph.gd")
		var c = T.COLORS.purple
		if warn and T.flash(warn):
			c = Color.WHITE
		for arm in 4:
			var points = PackedVector2Array()
			for i in 22:
				var r = 18+i*(7.5 if warn==0 else 5.0)
				points.append((core+Vector2(r,0).rotated(arm*PI/2+i*0.22-f.time*0.13)*Vector2(1,0.45)).round())
			canvas.draw_polyline(points,Color(c,0.75),2)
		T.paint(canvas,"purple",Rect2(core-Vector2(beat.core/2,24),Vector2(beat.core,50)),warn,core,f.time)

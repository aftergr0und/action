extends "res://boss.gd"
# Iella, the Lantern Witch: casts from the air, rests near the ground, falls when staggered.

const P = preload("res://iella_rig.gd")
var altitude := 0.0
var goal := 0.0
var casting := Vector2.ZERO
var vanish := 0
var decoys := []
var angles := []
var ray := 0.0
var shaky := -1
var broken := []

func always(f):
	if relight and f.time>=relight:
		lit[lit.find(false)] = true
		relight = f.time+int(rule.relight) if lit.has(false) else 0
	for item in broken.duplicate():
		if f.time>=item.until:
			f.cfg.ledges.append(item.ledge)
			broken.erase(item)

func cleared(_f):
	decoys.clear()
	shaky = -1

func mirrored(_f):
	decoys.clear()

func lantern_at(f):
	return f.b-Vector2(0,cfg.height*0.6)

# Where a bouncing shot will go, for its preview line.
func path_of(f,angle,steps):
	var dir = Vector2.RIGHT.rotated(angle)
	var size = Vector2.ONE*beat.size
	var shot = {"rect":Rect2(lantern_at(f)+dir*12-size/2,size),"velocity":dir*beat.speed,"bounces":int(beat.bounces)}
	var out = PackedVector2Array([shot.rect.get_center()])
	for i in steps:
		if shot.has("bounces"):
			bounce(f,shot)
		shot.rect.position += shot.velocity
		out.append(shot.rect.get_center())
	return out

func ray_end(f):
	return lantern_at(f)+Vector2.RIGHT.rotated(ray)*520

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
	decoys.clear()
	match id:
		"blink":
			vanish = 14
			var away = 1 if f.p.x<f.cfg.arena/2 else -1
			f.b = Vector2(clampf(f.p.x+away*130,40,f.cfg.arena-40),f.cfg.floor-60)
			target = f.b.x
			origin = target
			goal = 60
		"clones":
			vanish = 14
			var spots = [90,240,390]
			spots.shuffle()
			f.b = Vector2(spots[0],f.cfg.floor-cfg.high)
			origin = f.b.x
			target = origin
			decoys = [Vector2(spots[1],f.b.y),Vector2(spots[2],f.b.y)]
		"bounce":
			angles = [-2.6,-0.5,0.55,2.55].map(func(x): return x+randf_range(-0.2,0.2))
		"beam":
			# The ray starts level on the side away from the player.
			ray = PI-0.1 if f.p.x>=f.cfg.arena/2 else 0.1
		"boomerang":
			target = clampf(f.b.x,60,f.cfg.arena-60)
			goal = 12
		"collapse":
			target = f.b.x
			shaky = -1
			for i in f.cfg.ledges.size():
				var ledge = f.cfg.ledges[i]
				if f.p.y==ledge[2] and f.p.x>=ledge[0] and f.p.x<=ledge[1]:
					shaky = i
			if shaky<0 and f.cfg.ledges:
				shaky = randi()%f.cfg.ledges.size()
		"homing": target = clampf(f.cfg.arena-f.p.x,90,f.cfg.arena-90)
		"curse":
			target = f.b.x
			goal = 44
			var third = f.cfg.arena/3
			var part = clampi(int(f.p.x/third),0,2)
			zone(Rect2(part*third,f.cfg.floor-beat.height,third,beat.height),beat,warn,beat.life,{"cue":"curse_on"})
		"scythe","grab":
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
		"glide":
			# Drift to the nearer side, then sweep across the whole arena.
			target = beat.edge if f.b.x<f.cfg.arena/2 else f.cfg.arena-beat.edge
			goal = 6
			area = Rect2(0,f.cfg.floor-beat.height-4,f.cfg.arena,beat.height)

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
	if id not in ["scythe","grab"]:
		f.b.x = lerpf(origin,target,smoothstep(0,1,t))
		hover(f,goal,3.4)
		face = 1 if f.p.x>=f.b.x else -1
		if id=="glide" and t>0.5:
			face = 1 if target<f.cfg.arena/2 else -1

func fire(f):
	casting = f.b-Vector2(0,cfg.height*0.6)
	match id:
		"bounce":
			for angle in angles:
				var dir = Vector2.RIGHT.rotated(angle)
				shoot(casting+dir*12,dir*beat.speed,beat,{"bounces":int(beat.bounces),"life":int(beat.life)})
		"chain":
			if not f.dodge_grade():
				f.bound_until = f.time+int(beat.hold)
				f.poison(beat.damage*mod.damage)
		"boomerang":
			var dir = casting.direction_to(f.p-Vector2(0,18))
			shoot(casting,dir*beat.speed,beat,{"back":{"dir":dir,"pull":beat.pull,"data":"boomerang"}})
		"collapse":
			if shaky>=0 and shaky<f.cfg.ledges.size():
				broken.append({"ledge":f.cfg.ledges[shaky],"until":f.time+int(beat.life)})
				f.cfg.ledges.remove_at(shaky)
			shaky = -1
	if id=="glide":
		origin = f.b.x
		target = f.cfg.arena-origin
		face = 1 if target>origin else -1
	if id=="homing":
		for i in 3:
			var side = (i-1)*0.9
			shoot(casting,Vector2(sin(side),-cos(side))*beat.speed*(0.8+i*0.3),beat,{"turn":beat.steer,"life":beat.life+i*25})

func act(f):
	match id:
		"spiral","spiral_back","festival":
			hover(f,cfg.high+6*sin(active*0.06))
			casting = f.b-Vector2(0,cfg.height*0.6)
			if active%int(beat.every)==1:
				var count = active/int(beat.every)
				for arm in maxi(1,int(beat.arms)-lit.count(false)):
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
		"scythe","grab": hitbox = area
		"clones":
			if active%int(beat.every)==1 and active/int(beat.every)<beat.volleys:
				var real = cfg.beats.mirror
				shoot(casting,casting.direction_to(f.p-Vector2(0,18))*real.speed,real)
				for spot in decoys:
					var at = spot-Vector2(0,cfg.height*0.6)
					shoot(at,at.direction_to(f.p-Vector2(0,18))*beat.speed,beat)
			if active>=beat.active:
				decoys.clear()
		"beam":
			hover(f,cfg.high)
			var start = PI-0.1 if ray>PI/2 and active==1 else (0.1 if active==1 else origin)
			origin = start
			ray = lerpf(start,PI-start,smoothstep(0,1,float(active)/beat.active))
			if not landed:
				var from = lantern_at(f)
				var body = f.body(f.p,f.cfg)
				var near = Geometry2D.get_closest_point_to_segment(body.get_center(),from,ray_end(f))
				if body.grow(beat.thick/2.0).has_point(near):
					var before = f.hits+f.dodges+f.parries
					f.receive(beat)
					if stun:
						return false
					landed = f.hits+f.dodges+f.parries>before or f.dodge_grade()>0
		"boomerang":
			return not shots.any(func(x): return x.has("back")) or active>=200
		"fan":
			hover(f,cfg.high-12)
			casting = f.b-Vector2(0,cfg.height*0.6)
			if active%int(beat.every)==1 and active/int(beat.every)<beat.volleys:
				# Odd and even volleys cover each other's gaps.
				var count = maxi(1,int(beat.count)-(active/int(beat.every))%2-lit.count(false))
				var aim = casting.direction_to(f.p-Vector2(0,18))
				for i in count:
					shoot(casting,aim.rotated(deg_to_rad((i-(count-1)/2.0)*beat.spread))*beat.speed,beat)
		"pillar":
			hover(f,cfg.high)
			if active%int(beat.every)==1 and active/int(beat.every)<beat.count:
				var x = clampf(f.p.x,beat.width/2,f.cfg.arena-beat.width/2)
				zone(Rect2(x-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height),beat,beat.wait,beat.life,{"cue":"flame"})
		"glide":
			var old = f.b.x
			f.b.x = move_toward(old,target,beat.speed)
			hitbox = Rect2(minf(old,f.b.x)-beat.width/2,area.position.y,absf(old-f.b.x)+beat.width,beat.height)
			if int(old/beat.drop)!=int(f.b.x/beat.drop):
				var wisp = cfg.beats.wisp
				shoot(Vector2(old,f.cfg.floor-58),Vector2.ZERO,wisp,{"delay":int(wisp.delay)})
			return f.b.x==target
		"ring":
			hover(f,cfg.high)
			casting = f.b-Vector2(0,cfg.height*0.6)
			if active%int(beat.every)==1 and active/int(beat.every)<beat.rings:
				# One opening per ring, somewhere near the player.
				var step = TAU/beat.count
				var start = casting.direction_to(f.p-Vector2(0,18)).angle()+randf_range(-0.9,0.9)+step*(beat.open+1)/2.0
				for i in maxi(1,int(beat.count)-int(beat.open)-lit.count(false)):
					var dir = Vector2.RIGHT.rotated(start+i*step)
					shoot(casting+dir*10,dir*beat.speed,beat)
	return active>=beat.active

func create_rig():
	return P.new()

func pose(f,_moving,death):
	return P.pose(self,f,death)

func scenery(canvas,f):
	preload("res://scenery.gd").lighthouse(canvas,f)

func omen(canvas,f):
	var P2 = preload("res://telegraph.gd")
	var ready = 1-float(warn)/duration if warn else 1.0
	match id:
		"bounce":
			if warn and warn<=40:
				for angle in angles:
					P2.dotted(canvas,path_of(f,angle,150),"blue",f.time)
		"beam": P2.beam(canvas,lantern_at(f),ray_end(f),ray,warn,ready,f.time,beat.thick)
		"chain":
			if warn:
				P2.links(canvas,lantern_at(f),lantern_at(f).lerp(f.p-Vector2(0,18),ready),"green",f.time)
		"collapse":
			if warn and shaky>=0 and shaky<f.cfg.ledges.size():
				var ledge = f.cfg.ledges[shaky]
				P2.crumble(canvas,ledge,ready,f.time)
	if f.time<f.bound_until:
		P2.links(canvas,lantern_at(f),f.p-Vector2(0,18),"green",f.time)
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

var lit := [true,true,true]
var relight := 0

func lamp(i):
	return Vector2(rule.x[i],rule.y)

func extinguish(f,i):
	lit[i] = false
	if not relight: relight = f.time+int(rule.relight)
	if lit.has(true):
		reward(f,"lamp","영혼 등불  ·  %d개 남음" % lit.count(true))
	else:
		reward(f,"dark","보호막 붕괴  ·  4초 그로기")
		gimmick_stun(f,rule.stun)

func contact(f,box):
	if not f.grounded:
		for i in 3:
			if lit[i] and box.grow(rule.r).has_point(lamp(i)):
				extinguish(f,i)
				return true
	return false

func redirect(f,shot):
	if phase<2 or shot.has("own") or shot.has("spent") or not lit.has(true): return false
	var at = shot.rect.get_center()
	var i = lit.find(true)
	for n in 3:
		if lit[n] and at.distance_to(lamp(n))<at.distance_to(lamp(i)): i = n
	shot.velocity = at.direction_to(lamp(i))*7
	shot.rect.position += shot.velocity
	if at.distance_to(lamp(i))<=rule.r:
		shot.spent = true
		extinguish(f,i)
	return true

func worth(f):
	return [1.0 if phase<2 or f.weapon.hit_kind=="reflect" else 1-rule.shield*lit.count(true),1.0]

func decoration(c,f):
	preload("res://iella_fx.gd").gimmick(c,f)

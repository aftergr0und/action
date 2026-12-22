extends RefCounted
# Black strokes with a pale edge, the echo that follows the player, and the dead it calls up.

static var brush = preload("res://fx_brush.gd").new()
const PALE = Color("d9d3ff")
const BLACK = Color("120f22")
const RED = Color("ff5f7a")
const VIOLET = Color("8d7ae0")
static var dead := {}

static func smoke(x,at,count,dir=Vector2.UP):
	x.spray(at,dir,count,4,1.6,BLACK,"smoke",34)
	x.spray(at,dir,count/2,8,1.0,PALE,"spark",20)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		"cut","cut2","cut3","mirror","mirror2","step","step2","lift_":
			var up = s.id in ["cut2","lift_","step2","mirror2"]
			var from = 1.3 if up else -2.6
			var turn = -3.0 if up else 3.0
			arc.call(4,-28,r+4,44,from,turn,20,BLACK)
			arc.call(4,-28,r,42,from,turn,11,PALE,0.1)
			arc.call(4,-28,r*0.86,34,from,turn,4,RED,0.2)
			if s.id in ["step","step2"]: arc.call(2,-24,r*0.8,30,-from,-turn,9,VIOLET,0.15)
			if first: smoke(x,o+Vector2(r*0.7*face,-24),10,Vector2(face,-0.3))
		"draw":
			for i in 3: x.cut(c,Vector2(c.f.boss.origin-face*20,ground.y-22+i*3),Vector2(c.f.boss.target+face*34,ground.y-26+i*3),[22,12,4][i]*(1-out),[BLACK,PALE,RED][i],fade)
			if first:
				for i in 6: smoke(x,Vector2(lerpf(c.f.boss.origin,c.f.boss.target,i/5.0),ground.y-12),4)
				x.flare(ground-Vector2(0,24),70,PALE,8)
		"cleave":
			arc.call(0,-34,r+6,66,-2.7,3.3,30,BLACK)
			arc.call(0,-34,r,62,-2.7,3.3,17,PALE,0.1)
			arc.call(0,-34,r*0.85,52,-2.6,3.1,6,RED,0.2)
			if first:
				x.slam(ground+Vector2(face*r*0.75,0),44,PALE)
				smoke(x,ground+Vector2(face*r*0.75,0),20)
		"whirl":
			var lap = s.age*0.75
			for i in 3: x.sweep(c,o+Vector2(0,-20-i*7),Vector2(r*(0.52-i*0.05)*face,17-i*3),lap+i*0.5,4.6,1.0,0.0,[24,14,5][i]*(1-out),[BLACK,PALE,RED][i],fade)
		"smash","quake","orgon":
			x.sweep(c,Vector2(ground.x,ground.y-4),Vector2(56 if s.id=="smash" else 250,14),PI,PI,1,out,20*(1-out),PALE,fade)
			if first:
				x.slam(ground,58,PALE)
				smoke(x,ground,30)
				if s.id!="smash":
					for i in 16: x.spray(Vector2(15+i*30,ground.y),Vector2.UP,3,6,0.4,BLACK if i%2 else VIOLET,"chip",26)
		"garon","serin":
			var g = c.f.boss
			var at = g.ghost
			if s.id=="garon":
				for i in 3: x.sweep(c,at-Vector2(0,34),Vector2((r*0.9)*g.ghost_face,58-i*6),-2.7,3.3,1,out,[28,15,5][i]*(1-out),[BLACK,PALE,Color("e08a4f")][i],fade)
				if first: x.slam(at+Vector2(g.ghost_face*r*0.6,0),46,Color("e08a4f"))
			else:
				for i in 3: x.sweep(c,at-Vector2(0,20+i*8),Vector2(r*0.5,17-i*3),s.age*0.8+i*2,4.5,1,0,[20,12,5][i]*(1-out),[VIOLET,PALE,Color.WHITE][i],fade)
			if first: smoke(x,at-Vector2(0,20),20)
		"arrows","downpour":
			if first:
				x.ring(o+Vector2(face*18,-26),26,PALE,11,1.0,3)
				smoke(x,o+Vector2(face*18,-26),8,Vector2(face,0))
		"echo","volkar","iella","pool":
			if first:
				x.ring(o-Vector2(0,40),40,PALE,16,1.0,4)
				x.flare(o-Vector2(0,40),70,VIOLET,10)
				smoke(x,o-Vector2(0,30),18)
		_: return false
	return true

# A copy of the player, made of smoke, a moment behind them.
static func phantom(c,f):
	var g = f.boss
	var hero = c.hero
	if g.id=="echo" and hero:
		var at = g.phantom()
		var ready = clampf(g.active/20.0,0,1) if not g.warn else (1-float(g.warn)/g.duration)*0.5
		var way = 1 if f.p.x>=at.x else -1
		if g.warn or at.distance_to(f.p)>10:
			hero.paint(c,at,way,Color(1.6,0.35,0.55,0.75*ready))
			hero.paint(c,at+Vector2(-way*4,0),way,Color(0.2,0.16,0.4,0.55*ready))
		for i in range(4,g.trail.size(),9): c.draw_rect(Rect2((g.trail[i]-Vector2(1,3)).round(),Vector2(2,2)),Color(RED,0.55*ready))
	for cut in g.cuts:
		var age = f.time-cut.at
		if age<34: continue
		var out = (age-34)/12.0
		if out>1: continue
		var low = Vector2(cut.x,f.cfg.floor-28)
		for i in 3: c.fx.sweep(c,low,Vector2(g.rule.reach*0.55*cut.face,32-i*3),-2.5,3.2,1,out,[22,12,4][i]*(1-out),[BLACK,PALE,RED][i],1-out*0.6)
		if age==34: smoke(c.fx,low,14)

# One of the fallen, seen as a silhouette while its attack is on.
static func memory(c,f):
	var g = f.boss
	var who = g.beat.who
	if not dead.has(who):
		var boss = load("res://"+{"garon":"patterns"}.get(who,who)+".gd").new()
		dead[who] = {"boss":boss,"rig":boss.create_rig()}
	var d = dead[who]
	var b = d.boss
	b.intro = 0
	b.id = g.beat.as_
	b.beat = b.cfg.beats[b.id]
	b.pattern = b.cfg.patterns[0]
	b.warn = g.warn
	b.duration = g.duration
	b.active = g.active
	b.pos = Vector2(g.ghost.x if who!="orgon" else f.cfg.arena/2,g.ghost.y)
	b.face = g.ghost_face
	b.target = f.p.x
	var stage_ = f.boss
	f.boss = b
	var pose = b.pose(f,false,0)
	f.boss = stage_
	d.rig.bake(pose,f.time,0,false,false)
	var ready = 1-float(g.warn)/g.duration if g.warn else 1.0
	var a = smoothstep(0,0.35,ready)*(1.0 if g.warn else clampf(1.4-g.active/24.0,0,1))
	for i in 5: brush.cloud(c,b.pos+Vector2((i-2)*20,-14-i%2*26),Vector2(64,50),BLACK,0.5*a)
	for off in [-3,3]: d.rig.paint(c,b.pos+Vector2(off,0),b.face,Color(0.7,0.55,1.6,0.35*a))
	d.rig.paint(c,b.pos,b.face,Color(0.32,0.26,0.62,0.93*a))

static func flying(c,item,tick,tone):
	var at = item.rect.get_center()
	var dir = item.velocity.normalized()
	brush.streak(c,at-dir*30,at,7,BLACK,0.85)
	brush.streak(c,at-dir*22,at,4,tone,0.9)
	c.draw_line(at-dir*12,at+dir*7,tone,3)
	c.draw_line(at-dir*10,at+dir*7,Color.WHITE,1)
	var n = dir.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at+dir*12,at+dir*3+n*5,at+dir*5,at+dir*3-n*5]),Color.WHITE)

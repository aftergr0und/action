extends RefCounted
# Moonlight: thin double crescents, petals, pools of shadow. "x" is fx.gd, "c" the scene, "s" the swing.

const MOON = Color("cfe0ff")
const WHITE = Color("fbfdff")
const VIOLET = Color("9a86e8")
const NIGHT = Color("3a3268")
const PETAL = Color("f4a9c8")
const INK = Color("181d30")
const GOLD = Color("fbb954")

static func crescent(c,at,r,angle,color,thick=0.55):
	var rim = PackedVector2Array()
	for i in 15: rim.append(at+Vector2.RIGHT.rotated(angle-1.9+i*3.8/14)*r)
	for i in 15:
		var a = 1.9-i*3.8/14
		rim.append(at+Vector2.RIGHT.rotated(angle)*(-r*thick*0.5)+Vector2.RIGHT.rotated(angle+a)*r*(1-thick*0.5*(1+cos(a))*0.55))
	c.draw_colored_polygon(rim,color)

static func petals(x,at,count,dir=Vector2.UP):
	x.spray(at,dir,count,4,1.1,PETAL,"ember",34)
	x.spray(at,dir,count/2,5,0.8,MOON,"spark",18)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		"moon1","dance1":
			arc.call(2,-30,r,40,-2.5,3.1,17,MOON)
			arc.call(0,-30,r*0.74,30,-2.3,2.9,8,VIOLET,0.2)
		"moon2","dance2":
			arc.call(2,-32,r,46,1.3,-3.2,17,MOON)
			arc.call(0,-32,r*0.74,34,1.2,-2.9,8,VIOLET,0.2)
		"half","dance3":
			arc.call(0,-26,r,24,-2.9,3.4,20,WHITE)
			arc.call(0,-26,r*0.8,18,-2.8,3.2,11,VIOLET,0.15)
		"half2","dance5":
			arc.call(0,-28,r,28,2.7,-3.3,20,WHITE)
			arc.call(0,-28,r*0.8,20,2.6,-3.1,11,VIOLET,0.15)
		"dance4":
			arc.call(4,-34,r*0.9,46,-2.6,3.0,15,MOON)
			arc.call(4,-28,r*0.9,46,1.2,-2.9,15,VIOLET,0.1)
		"dance6","oathmoon":
			arc.call(0,-40,r,60,-2.7,3.5,28,WHITE)
			arc.call(0,-40,r*0.82,50,-2.6,3.3,16,MOON,0.1)
			arc.call(0,-36,r*0.6,38,-2.4,3.0,9,VIOLET,0.2)
			if first:
				x.ring(o+Vector2(r*0.6*face,-30),56,WHITE,16,1.0,5)
				x.flare(o+Vector2(r*0.5*face,-30),90,MOON,10)
				petals(x,o+Vector2(r*0.6*face,-20),20)
		"whirl":
			var lap = s.age*0.75
			for i in 3: x.sweep(c,o+Vector2(0,-16-i*13),Vector2(r*(0.5-i*0.06)*face,13-i*2),lap+i*2.1,4.0,1.0,0.0,(17.0-i*4)*(1-out),[WHITE,MOON,VIOLET][i],fade)
			if live:
				for side in [-1,1]: petals(x,ground+Vector2(side*r*0.42,-8),3,Vector2(side,-0.8))
		"shade","shade2":
			arc.call(0,-34,r,50,-2.8,3.5,21,VIOLET)
			arc.call(0,-34,r*0.82,40,-2.6,3.2,10,WHITE,0.12)
			if first:
				x.ring(o-Vector2(0,26),34,VIOLET,13)
				x.spray(ground,Vector2.UP,16,4,0.9,NIGHT,"smoke",26)
		"cross","cross2":
			for i in 3: line.call(-96+i*10,-18-i*13,34,-24-i*9,[12,8,5][i],[MOON,WHITE,VIOLET][i])
			if first: petals(x,o-Vector2(0,24),14,Vector2(-face,-0.3))
		"feint":
			line.call(-20,-25,r+6,-26,13,WHITE)
			line.call(-30,-33,r-18,-28,5,VIOLET)
			line.call(-30,-17,r-18,-24,5,MOON)
			if first:
				x.ring(o+Vector2(r*face,-26),26,WHITE,12)
				x.spray(o+Vector2(r*face,-26),Vector2(face,0),16,8,0.35,MOON)
		"snare":
			for i in 3: line.call(6,-40+i*8,r,-18-i*5,7-i*2,[PETAL,MOON,VIOLET][i])
			if first: x.ring(o+Vector2(r*face*0.9,-22),24,PETAL,14)
		"chase":
			arc.call(0,-34,r*0.5,58,1.8,-4.6,20,MOON)
			arc.call(0,-34,r*0.38,44,1.7,-4.3,10,VIOLET,0.15)
			if first: petals(x,o,12,Vector2.DOWN)
		"wave1","wave2":
			arc.call(0,-28,46,42,-2.2,2.6,18,MOON)
			if first: x.ring(o+Vector2(34*face,-24),26,WHITE,11)
		"petals","orbs","lampmoon","pool","boltmoon":
			if first:
				var at = o-Vector2(0,44)
				x.ring(at,48,MOON,18)
				x.ring(at,30,PETAL,14)
				x.flare(at,80,MOON,12)
				petals(x,at,18)
		_: return false
	return true

# --- Drawn over the scene while a pattern runs.
# Where she will step out of the dark.
static func shadow(c,at,ready,tick):
	var wide = 13+13*ready
	for k in [[1.0,INK],[0.72,NIGHT]]:
		var rim = PackedVector2Array()
		for i in 24: rim.append(at+Vector2(cos(i*TAU/24)*wide*k[0],sin(i*TAU/24)*5*k[0]-1))
		c.draw_colored_polygon(rim,Color(k[1],0.85))
	for i in 5:
		var x = at.x+(i-2)*7
		var high = (10+7*sin(i*2.3+tick*0.2))*ready
		c.draw_line(Vector2(x,at.y-2),Vector2(x+3*sin(tick*0.13+i),at.y-4-high),Color(VIOLET,0.8),2)
	crescent(c,at-Vector2(0,30+10*ready),7,-PI/2+tick*0.06,Color(WHITE,ready))

static func ribbon(c,a,b,tick):
	for k in 2:
		var points = PackedVector2Array()
		for i in 25:
			var u = i/24.0
			points.append(a.lerp(b,u)+Vector2(0,sin(u*11+tick*0.5+k*2.2)*7*sin(PI*u)))
		c.draw_polyline(points,INK,6)
		c.draw_polyline(points,PETAL if k else MOON,3)

# Six moons over her head: lit for each perfect parry.
static func beads(c,at,steps,tick):
	for i in 6:
		var q = (at+Vector2((i-2.5)*13,-4*sin(PI*i/5))).round()
		c.draw_circle(q,6,INK)
		if i<steps.size():
			if steps[i]:
				c.draw_circle(q,4.5,GOLD)
				c.draw_circle(q,2.5,WHITE)
			else: c.draw_line(q-Vector2(2,2),q+Vector2(2,2),Color("8a8aa8"),2)
		else: crescent(c,q,4,0.0,Color(MOON,0.65+0.3*sin(tick*0.15+i)))

static func flying(c,at,v,high,tick,color):
	var angle = 0.0 if v.x>0 else PI
	for i in range(4,0,-1): crescent(c,at-Vector2(v.x*i*2.2,0),high*0.52,angle,Color(color,0.34-i*0.07))
	crescent(c,at,high*0.6,angle,INK)
	crescent(c,at,high*0.54,angle,color)
	crescent(c,at+Vector2(signf(v.x)*2,0),high*0.46,angle,WHITE,0.3)

static func gimmick(c,f):
	var g = f.boss
	var y = f.cfg.floor
	c.tile(0,y,480,270-y,Color("24304a"))
	for n in 30:
		c.tile(posmod(n*73+f.time/4,480),y+n%18*2,9+n%13,1,Color("667889"))
	if not g.reflection: g.reflection = g.create_rig()
	var r = g.reflection
	r.bake(g.preview(f),f.time,0,false,false)
	var dir = -g.face if g.moon==2 else g.face
	c.draw_set_transform(Vector2(g.mirror_x(),y),0,Vector2(dir,-0.52))
	c.draw_texture(r.texture,-r.ORIGIN,Color(1.3,1.5,1.7,0.85))
	c.draw_set_transform(Vector2.ZERO)
	if g.moon==1:
		c.tile(0,36,480,y-36,Color("050619ed"))
		var blade = c.knight
		c.draw_line(blade.world(f.b,g.face,blade.grip),blade.world(f.b,g.face,blade.tip),Color("d8e4ef"),2)
	var at = Vector2(429,71)
	c.draw_circle(at,16,Color("22233b"))
	if g.moon!=1:
		c.draw_circle(at,14,Color("eeddb5"))
		if g.moon==2: c.tile(429,57,14,28,Color("22233b"))
	else: c.draw_arc(at,14,0,TAU,32,Color("ad9983"))

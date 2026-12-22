extends "res://rig.gd"
# The dune eater: a chain of armoured rings that runs in and out of the sand, and a round mouth full of teeth.
# Pose (pixels from where she comes up, mirrored by the face): head, aim of the head, root of the neck,
# jaw 0..1, hump [from,to,height], tail [root,tip x,tip y], coil [middle,half width,height], rise 0..1.

const SAND = [Color("4d3535"),Color("94643f"),Color("cf9a5c"),Color("f7dc9e")]
const FLESH = [Color("3d1b2b"),Color("7c2f45"),Color("bd5352"),Color("ef9774")]
const BONE = [Color("8e7a68"),Color("e6d8b8"),Color("fffbe8")]
const EYE = Color("ffd25a")
static var plates := {}
static var bust: Image
var now := {}
var clock := 0

func _init():
	super(true)
	if plates.is_empty(): build()
	page.blend_rect(bust,Rect2i(Vector2i.ZERO,bust.get_size()),Vector2i(ORIGIN)+Vector2i(-bust.get_width()/2,2-bust.get_height()))
	tip = ORIGIN+Vector2(46,-84)
	grip = tip

static func pose(g,f,death):
	var t = f.time
	var b = sin(t*0.05)
	var p = {"head":Vector2(44+2*b,-82+3*b),"aim":14.0+3*b,"root":-12.0,"jaw":0.18+0.08*sin(t*0.11),"hump":[-96.0,-36.0,27+2*sin(t*0.05+1)],"tail":[-112.0,-128.0+4*sin(t*0.07),-34.0],"coil":[0.0,60.0,-40.0],"rise":1.0,"weak":0.0}
	if death:
		var k = death/8.0
		p.merge({"head":Vector2(70+14*k,lerpf(-70,-10,k)),"aim":8+20*k,"jaw":0.9-0.5*k,"hump":[-96.0,-36.0,27*(1-k*0.6)],"tail":[-112.0,-146.0,-30+26*k],"weak":1-k},true)
		return p
	if g.stun:
		p.merge({"head":Vector2(76,-19+2*sin(t*0.2)),"aim":12.0+2*sin(t*0.13),"root":-16.0,"jaw":0.75+0.1*sin(t*0.3),"weak":1.0,"hump":[-96.0,-38.0,18.0],"tail":[-112.0,-146.0,-9.0+3*sin(t*0.2)]},true)
		return p
	if g.roar:
		var shake = 2*sin(t*1.8)
		p.merge({"head":Vector2(10+shake,-112),"aim":-64.0,"jaw":1.0,"hump":[-104.0,-34.0,44.0+shake],"tail":[-118.0,-124.0,-62.0]},true)
		return p
	if g.reel:
		p.merge({"head":Vector2(-18,-96),"aim":-40.0,"jaw":0.6,"root":-16.0},true)
		return p
	p.rise = 1-g.depth
	if g.id=="": return p
	var on = g.warn==0
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var to = (g.target-g.pos.x)*g.face
	var up = minf(1,g.active/4.0)
	var back = clampf((g.active-5)/4.0,0,1)
	match g.id:
		"burst","burst2","jaws":
			if on: p.merge({"head":Vector2(lerpf(2,20,back),lerpf(-20,-116,up)),"aim":-88+40*back,"root":0.0,"jaw":1.0-0.7*smoothstep(0.5,1,up),"rise":1.0,"hump":[-60.0,-30.0,2.0],"tail":[-80.0,-90.0,-4.0]},true)
		"arch":
			if on: p.merge({"head":Vector2(6,lerpf(-70,-16,up)),"aim":78.0-40*back,"jaw":0.9-0.6*up,"root":-54.0},true)
			else: p.merge({"head":Vector2(26-18*ready,-82-30*ready),"aim":-10-40*ready,"jaw":0.3+0.4*ready},true)
		"bite","bite2":
			p.merge({"head":Vector2(8-14*ready,-88-6*ready),"aim":14.0-22*ready,"jaw":0.3+0.7*ready} if not on else {"head":Vector2(84,-25),"aim":10.0,"jaw":0.1 if g.active>2 else 0.8,"root":-4.0},true)
		"spit": p.merge({"head":Vector2(30-10*ready,-84-8*ready),"aim":-10-14*ready,"jaw":0.2+0.3*ready} if not on else {"head":Vector2(50+4*sin(g.active*0.37),-80),"aim":-22.0,"jaw":0.9},true)
		"wave","tremor": p.merge({"head":Vector2(20,-104-8*ready),"aim":-30-20*ready,"jaw":0.4} if not on else {"head":Vector2(62,-26),"aim":52.0,"jaw":0.2,"root":-8.0},true)
		"rubble": p.merge({"head":Vector2(26+5*sin(t*0.9),-104),"aim":-50.0+5*sin(t*0.7),"jaw":0.9,"hump":[-96.0,-36.0,32+5*sin(t*0.8)]},true)
		"tail","tail2":
			# The tail comes up beside the player and falls like a hammer.
			var side = 1.0 if to>0 else -1.0
			p.tail = [to-side*52,to-side*(44-26*ready),-40-66*ready] if not on else [to-side*52,to+side*36,-10.0]
			p.merge({"head":Vector2(34,-72),"aim":8.0},true)
		"coil":
			p.coil = [to,74-20*ready,30+46*ready] if not on else [to,38.0,72.0]
			p.merge({"hump":[-60.0,-30.0,4.0],"head":Vector2(36,-74),"aim":10.0,"jaw":0.5},true)
	return p

# --- Plates, drawn once.
func sheet(w,h,draw):
	var keep = page
	page = Image.create(w,h,false,Image.FORMAT_RGBA8)
	draw.call()
	var out = page
	page = keep
	return out

func build():
	plates.ring = sheet(56,56,func(): ring_(Vector2(28,30),1.0))
	plates.ring2 = sheet(56,56,func(): ring_(Vector2(28,30),0.8))
	plates.skull = sheet(72,72,func(): skull())
	plates.jaw = sheet(64,36,func(): jaw())
	plates.sting = sheet(48,36,func(): sting())
	bust = sheet(120,112,func(): portrait())
	for key in plates: plates[key] = ImageTexture.create_from_image(plates[key])

func portrait():
	for i in 13:
		var u = i/12.0
		var at = Vector2(60,112).bezier_interpolate(Vector2(34,78),Vector2(38,22),Vector2(66,38),u)
		var r = 19-4*u
		disc(at,r+2,INK)
		disc(at,r,SAND[1])
		disc(at+Vector2(-3,-3),r*0.72,SAND[2])
		spike(at+Vector2(-r*0.6,-r*0.6),at+Vector2(-r-5,-r-3),3.0,SAND[3])
	disc(Vector2(64,40),23,INK)
	disc(Vector2(64,40),21,SAND[1])
	disc(Vector2(61,36),16,SAND[2])
	disc(Vector2(68,43),16,INK)
	disc(Vector2(68,43),13,FLESH[1])
	for i in 12:
		var d = Vector2.RIGHT.rotated(i*TAU/12)
		spike(Vector2(68,43)+d*15,Vector2(68,43)+d*6,2.5,BONE[1],false)
	disc(Vector2(68,43),4,FLESH[0])
	for k in 3: disc(Vector2(52+k*6,24-k),1.5,EYE)

# One ring of the body, lying along +x with its back up: soft belly, overlapping shields, a ridge.
func ring_(c,size):
	var v = func(x,y): return c+Vector2(x,y)*size
	polygon([v.call(-15,-8),v.call(-8,17),v.call(10,18),v.call(16,-6)],INK)
	polygon([v.call(-13,-8),v.call(-7,15),v.call(9,16),v.call(14,-6)],FLESH[1])
	polygon([v.call(-5,0),v.call(-4,14),v.call(4,15),v.call(6,0)],FLESH[2])
	for x in [-6,0,6]: stroke(v.call(x,8),v.call(x+1,14),0,FLESH[0])
	spike(v.call(-4,-17),v.call(-13,-27),4.0*size,SAND[2])
	polygon([v.call(-17,-2),v.call(-14,-16),v.call(2,-22),v.call(17,-14),v.call(19,2),v.call(12,11),v.call(-10,10)],INK)
	polygon([v.call(-15,-2),v.call(-12,-14),v.call(2,-20),v.call(15,-13),v.call(17,1),v.call(11,9),v.call(-9,8)],SAND[0])
	polygon([v.call(-14,-3),v.call(-11,-14),v.call(2,-19),v.call(14,-12),v.call(12,1),v.call(-8,2)],SAND[1])
	polygon([v.call(-11,-13),v.call(2,-19),v.call(13,-12),v.call(8,-7),v.call(-7,-6)],SAND[2])
	stroke(v.call(-10,-13),v.call(2,-19),0,SAND[3])
	stroke(v.call(2,-19),v.call(12,-13),0,SAND[3])
	stroke(v.call(1,-6),v.call(2,7),0,SAND[0])
	stroke(v.call(-9,3),v.call(10,4),0,INK)

func skull():
	var v = func(x,y): return Vector2(30+x,38+y)
	for k in [[-10,-20,-24,-31,5.0],[2,-22,-8,-36,5.0],[-20,-8,-28,-16,4.0]]: spike(v.call(k[0],k[1]),v.call(k[2],k[3]),k[4],SAND[2])
	polygon([v.call(-26,2),v.call(-21,-16),v.call(-4,-25),v.call(14,-25),v.call(23,-14),v.call(23,16),v.call(12,25),v.call(-8,23),v.call(-22,15)],INK)
	polygon([v.call(-24,2),v.call(-19,-15),v.call(-4,-23),v.call(13,-23),v.call(21,-13),v.call(21,15),v.call(11,23),v.call(-7,21),v.call(-20,14)],SAND[0])
	polygon([v.call(-22,0),v.call(-18,-14),v.call(-4,-22),v.call(13,-22),v.call(20,-12),v.call(10,-2),v.call(-10,3)],SAND[1])
	polygon([v.call(-17,-14),v.call(-4,-22),v.call(12,-22),v.call(6,-13),v.call(-8,-9)],SAND[2])
	stroke(v.call(-16,-14),v.call(-4,-21),0,SAND[3])
	stroke(v.call(-4,-21),v.call(12,-21),0,SAND[3])
	polygon([v.call(-14,8),v.call(10,4),v.call(16,14),v.call(8,20),v.call(-6,18)],FLESH[1])
	for i in 4: stroke(v.call(-8+i*6,9),v.call(-6+i*6,17),0,FLESH[0])
	for k in [[-6,-8,2.5],[3,-10,2.0],[10,-9,1.5]]:
		disc(v.call(k[0],k[1]),k[2]+1.5,INK)
		disc(v.call(k[0],k[1]),k[2],EYE)

# One petal of the mouth, hinged on the left, teeth along its lower edge.
func jaw():
	for i in 6: spike(Vector2(13+i*7,20),Vector2(16+i*7,31-i*1.3),3.0,BONE[1])
	for i in 6: stroke(Vector2(13+i*7,21),Vector2(15+i*7,27-i),0,BONE[2])
	polygon([Vector2(3,11),Vector2(16,4),Vector2(38,5),Vector2(59,17),Vector2(50,23),Vector2(8,24)],INK)
	polygon([Vector2(5,12),Vector2(16,6),Vector2(37,7),Vector2(56,17),Vector2(48,21),Vector2(9,22)],SAND[0])
	polygon([Vector2(6,12),Vector2(16,6),Vector2(37,7),Vector2(53,16),Vector2(30,15)],SAND[2])
	stroke(Vector2(15,7),Vector2(37,8),0,SAND[3])
	polygon([Vector2(9,20),Vector2(30,17),Vector2(52,19),Vector2(47,21),Vector2(10,22)],FLESH[2])

func sting():
	polygon([Vector2(2,10),Vector2(20,5),Vector2(46,18),Vector2(20,29),Vector2(2,25)],INK)
	polygon([Vector2(4,12),Vector2(19,7),Vector2(43,18),Vector2(19,27),Vector2(4,23)],SAND[1])
	polygon([Vector2(4,12),Vector2(19,7),Vector2(43,18),Vector2(16,16)],SAND[3])
	for k in [[12,8,4,3],[12,27,4,32]]: spike(Vector2(k[0],k[1]),Vector2(k[2],k[3]),3.0,SAND[2])

# --- Drawing.
func bake(p,t,_angle,_drink,_short,_sheathed=false,_reach=0):
	now = p
	clock = t
	tip = ORIGIN+p.head+Vector2(0,150*(1-p.rise))
	grip = tip

func put(canvas,name_,at,angle,pivot,size,tint,flip=1.0):
	canvas.draw_set_transform(at.round(),angle,Vector2(size,size*flip))
	canvas.draw_texture(plates[name_],-pivot,tint)

# Rings along a list of points, from the far end to the near one.
func chain(canvas,points,first,last,tint,low,upside):
	for i in points.size()-1:
		var a = points[i]
		var b = points[i+1]
		if a.y>low+12 and b.y>low+12: continue
		var u = float(i)/maxi(1,points.size()-2)
		put(canvas,"ring" if i%2 else "ring2",a.lerp(b,0.5),(b-a).angle(),Vector2(28,30),lerpf(first,last,u)*(1.0 if i%2 else 1.16),tint,upside)
	canvas.draw_set_transform(Vector2.ZERO)

func curve(from,c1,c2,to,count):
	var out = []
	for i in count+1: out.append(from.bezier_interpolate(c1,c2,to,float(i)/count))
	return out

func hoop(x0,x1,ground,high):
	var out = []
	var n = clampi(int((absf(x1-x0)+high*1.6)/15),3,15)
	for i in n+1:
		var u = float(i)/n
		out.append(Vector2(lerpf(x0,x1,0.5-0.5*cos(u*PI)),ground+10-(high+10)*sin(u*PI)))
	return out

func paint(canvas,pos,face,tint,_outline := false):
	var low = canvas.f.cfg.floor
	var o = Vector2(roundf(pos.x),low)
	var hide = clampf(1-now.rise,0,1)
	var bend = float(face)
	var m = func(x,y): return o+Vector2(x*bend,y)
	var heaps = []
	var down = hide*110
	if now.hump[2]-down>4:
		var a = m.call(now.hump[0],0).x
		var b = m.call(now.hump[1],0).x
		chain(canvas,hoop(a,b,low,now.hump[2]-down),0.72,0.86,tint,low,bend)
		heaps.append_array([[a,17],[b,19]])
	var tail = [m.call(now.tail[0],0),m.call(now.tail[1],now.tail[2]+down)]
	if tail[1].y<low+4:
		var side = signf(tail[1].x-tail[0].x) if tail[1].x!=tail[0].x else 1.0
		var line = curve(tail[0]+Vector2(0,14),tail[0]+Vector2(0,now.tail[2]*0.8),tail[1]-Vector2(side*20,10 if now.tail[2]>-30 else -14),tail[1],7)
		chain(canvas,line,0.78,0.42,tint,low,side)
		put(canvas,"sting",tail[1],(line[7]-line[6]).angle(),Vector2(8,18),0.8,tint,side)
		heaps.append([tail[0].x,17])
	if now.coil[2]>0:
		var mid = m.call(now.coil[0],0).x
		chain(canvas,hoop(mid-now.coil[1],mid+now.coil[1],low,now.coil[2]),0.8,0.8,tint,low,1.0)
		heaps.append_array([[mid-now.coil[1],20],[mid+now.coil[1],20]])
	if hide<0.98:
		var drop = Vector2(0,hide*130)
		var root = m.call(now.root,16)+drop
		var head = m.call(now.head.x,now.head.y)+drop
		var dir = Vector2.RIGHT.rotated(deg_to_rad(now.aim))*Vector2(bend,1)
		var line = curve(root,root-Vector2(0,maxf(24,absf(now.head.y)*0.75)),head-dir*46,head-dir*12,9)
		chain(canvas,line,1.02,0.9,tint,low,bend)
		if head.y<low+20: skull_of(canvas,head,dir,tint,bend)
		if now.weak>0.1 and tint.a>=1:
			# The soft throat lies open.
			var at = line[7]+dir.orthogonal()*bend*8
			var beat = 0.6+0.4*sin(clock*0.25)
			canvas.draw_circle(at.round(),10,Color(FLESH[0],now.weak))
			canvas.draw_circle(at.round(),7,Color(Color("ff4a3a"),now.weak))
			canvas.draw_circle(at.round(),3+2*beat,Color(1,0.85,0.7,now.weak))
			canvas.halo(at,Color("ff5a3a"),22+8*beat)
		heaps.append([root.x,27])
	canvas.draw_set_transform(Vector2.ZERO)
	if tint.a<1: return
	# What is under the sand stays under it.
	for h in heaps:
		canvas.draw_rect(Rect2(h[0]-h[1]*1.7,low+2,h[1]*3.4,50),Color("b87c50"))
		for k in 3: canvas.draw_line(Vector2(h[0]-h[1]*(1.2-k*0.3),low+14+k*9),Vector2(h[0]+h[1]*(0.4+k*0.35),low+14+k*9),Color("8f5b41") if k%2 else Color("dba068"),1)
	for h in heaps: heap(canvas,h[0],low,h[1])
	if hide>0.3: heap(canvas,o.x+2*sin(clock*0.5),low,12+12*hide)

func skull_of(canvas,at,dir,tint,bend):
	# Mirrored art keeps its back up: the angle is measured with the flip already applied.
	var angle = dir.angle()
	var open_ = clampf(now.jaw,0,1)
	var side = dir.orthogonal()*bend
	for k in [-1,1]:
		put(canvas,"jaw",at+dir*8+side*k*13,angle+k*bend*open_*0.75,Vector2(8,17),0.8,Color(0.72,0.7,0.78)*tint,-k*bend)
	put(canvas,"skull",at,angle,Vector2(30,38),0.92,tint,bend)
	canvas.draw_set_transform((at+dir*16).round(),angle,Vector2(0.35+0.25*open_,1))
	var r = 13+9*open_
	for k in [[r+3,INK],[r+1,SAND[2]],[r-1,FLESH[2]],[r*0.74,FLESH[1]],[r*0.45,FLESH[0]]]: canvas.draw_circle(Vector2.ZERO,k[0],k[1]*tint)
	for layer in 2:
		for i in 12:
			var d = Vector2.RIGHT.rotated((i+layer*0.5)*TAU/12+clock*0.01*(layer*2-1))
			var far = r*(0.98-layer*0.28)
			canvas.draw_colored_polygon(PackedVector2Array([d*far+d.orthogonal()*2.4,d*far*(0.62-layer*0.1),d*far-d.orthogonal()*2.4]),BONE[1-layer]*tint)
	# The near petals close over the ring.
	for k in [-1,1]:
		put(canvas,"jaw",at+dir*6+side*k*11,angle+k*bend*(0.12+open_*0.95),Vector2(8,17),0.92,tint,-k*bend)
	canvas.draw_set_transform(Vector2.ZERO)
	if tint.a>=1: canvas.halo(at-side*8,EYE,7)

# Sand piled up around whatever comes out of it.
static func heap(canvas,x,low,r):
	var pile = PackedVector2Array([Vector2(x-r*1.5,low+3)])
	for i in 9:
		var a = PI+i*PI/8
		pile.append(Vector2(x+cos(a)*r*1.15,low+2+sin(a)*r*(0.36+0.08*((i*7)%3))).round())
	pile.append(Vector2(x+r*1.5,low+3))
	pile.append(Vector2(x+r*1.2,low+9))
	pile.append(Vector2(x-r*1.2,low+9))
	canvas.draw_colored_polygon(pile,Color("c9905a"))
	canvas.draw_polyline(pile.slice(0,11),Color("f3cf94"),1)
	canvas.draw_line(Vector2(x-r,low+6),Vector2(x+r*0.8,low+6),Color("a06c48"),2)

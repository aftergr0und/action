extends "res://rig.gd"
# A colossus seen from the front. Big plates are drawn once into small images; the arms then turn like real joints.
# Pose: hands "l" and "r" in pixels from the middle of the floor line, body lean, head, shutters, heat.

const BRASS = [Color("4a352c"),Color("8a6239"),Color("c39350"),Color("f1cf88")]
const IRON = [Color("232a3c"),Color("3f485e"),Color("68748c"),Color("a5b3c2")]
const HOT = Color("ff8a3c")
const GLASS = Color("ffe2a8")
const UPPER = 60.0
const FORE = 58.0
const SHOULDER = Vector2(56,-116)
const CORE = Vector2(0,-78)
static var plates := {}
static var bust: Image
var now := {}
var clock := 0

func _init():
	super(true)
	if plates.is_empty():
		build()
	# A still bust for menus.
	page.blend_rect(bust,Rect2i(Vector2i.ZERO,bust.get_size()),Vector2i(ORIGIN)+Vector2i(-bust.get_width()/2,2-bust.get_height()))
	tip = ORIGIN+Vector2(0,-150)

static func pose(g,f,death):
	var t = f.time
	var breath = 2*sin(t*0.045)
	var p = {"l":Vector2(-80,-30+breath),"r":Vector2(80,-30-breath),"lean":breath*0.5,"head":Vector2(0,breath*0.6),"tilt":0.0,"core":g.opening(f),"heat":g.meter/g.limit,"eye":0.7,"gear":1.0,"palm_l":0.0,"palm_r":0.0,"lost":1.0 if g.wrecked else 0.0}
	if death:
		var k = death/8.0
		p.merge({"lean":44*k,"head":Vector2(6*k,14*k),"tilt":24*k,"l":Vector2(-104,-12),"r":Vector2(96,-10),"core":1.0,"heat":1-k,"eye":1-k,"gear":0.0},true)
		return p
	if g.stun:
		p.merge({"lean":25+2*sin(t*0.4),"head":Vector2(0,15),"tilt":9.0,"l":Vector2(-74,-12),"r":Vector2(74,-12),"core":1.0,"heat":1.0,"eye":0.1,"gear":0.0},true)
		return p
	if g.roar:
		var shake = 3*sin(t*1.7)
		p.merge({"lean":-7.0,"head":Vector2(shake,-5),"l":Vector2(-128,-150+shake),"r":Vector2(128,-150-shake),"heat":1.0,"eye":1.5,"gear":4.0},true)
		return p
	if g.exposed(f):
		p.merge({"lean":17.0,"head":Vector2(0,7)},true)
	if g.reel:
		p.merge({"lean":-5.0,"head":Vector2(-9*g.hand,-3),"tilt":-9.0*g.hand,"l":Vector2(-112,-92),"r":Vector2(112,-92)},true)
		return p
	if g.id=="": return p
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var on = g.warn==0
	var tx = g.target-g.pos.x
	var act = "r" if g.hand>0 else "l"
	var rest_ = "l" if g.hand>0 else "r"
	# With one arm gone the other does all the work.
	if g.wrecked:
		act = "r"
		rest_ = "l"
	p.eye = 1.0
	match g.id:
		"smash":
			var y = lerpf(-120,-196,minf(1,ready*1.5)) if not on else -18.0
			p.merge({"l":Vector2(tx*0.8-24,y),"r":Vector2(tx*0.8+24,y),"lean":-7*ready if not on else 17.0,"head":Vector2(tx*0.05,-3 if not on else 8)},true)
			if on: p.merge({"l":Vector2(tx-24,y),"r":Vector2(tx+24,y)},true)
		"fist","fist2","fist3":
			p[act] = Vector2(tx*0.75,lerpf(-100,-178,minf(1,ready*1.6))) if not on else Vector2(tx,-18)
			p[rest_].y = -52
			p.lean = -3.0 if not on else 10.0
			p.head = Vector2(tx*0.06,-2 if not on else 6)
		"palm","palm_back":
			var edge = (g.area.end.x if g.hand>0 else g.area.position.x)-g.pos.x
			var inner = (g.area.position.x if g.hand>0 else g.area.end.x)-g.pos.x
			p[act] = Vector2(edge-g.hand*14,-20-14*(1-ready)) if not on else Vector2(lerpf(edge,inner,minf(1,g.active/4.0)),-17)
			p["palm_"+act] = 1.0
			p.lean = 6.0 if not on else 10.0
			p.head = Vector2(g.hand*7,3)
		"clap":
			var gap_ = lerpf(60,112,ready) if not on else 17.0
			p.merge({"l":Vector2(tx-gap_,-38),"r":Vector2(tx+gap_,-38),"palm_l":1.0,"palm_r":1.0,"lean":9.0,"head":Vector2(tx*0.05,5)},true)
		"seize":
			p[act] = Vector2(tx,-128-10*ready) if not on else Vector2(tx,-34)
			p["palm_"+act] = 1.0 if not on else 0.0
			p.lean = 2.0 if not on else 10.0
			p.head = Vector2(tx*0.06,2)
		"spin_low","spin_low2","spin_high":
			var y = -15.0 if g.id!="spin_high" else -84.0
			var side = cos(g.active*1.3)
			p.merge({"l":Vector2(-34-30*(1-ready),y-30),"r":Vector2(34+30*(1-ready),y-30),"lean":4.0,"gear":3.0} if not on else {"l":Vector2(-208*side,y),"r":Vector2(208*side,y),"lean":7.0,"gear":9.0},true)
		"gaze": p.merge({"head":Vector2((g.ray-g.pos.x)*0.05,5),"tilt":clampf((g.ray-g.pos.x)*0.05,-11,11),"eye":1.0+ready,"l":Vector2(-96,-22),"r":Vector2(96,-22),"lean":5.0},true)
		"cogs":
			var from = "l" if g.way>0 else "r"
			p[from] = Vector2((6.0 if g.way>0 else 474.0)-g.pos.x,-46 if not on else -30-12*absf(sin(g.active*0.17)))
			p.head = Vector2(-g.way*8,3)
		"steam": p.merge({"l":Vector2(-108,-16 if on else -70),"r":Vector2(108,-16 if on else -70),"lean":8.0 if on else 0.0,"heat":1.0},true)
		"missiles": p.merge({"l":Vector2(-96,-50),"r":Vector2(96,-50),"lean":-5.0-2*absf(sin(g.active*0.24)),"head":Vector2(0,5),"heat":0.8},true)
		"pendulum","pendulum2":
			p[act] = Vector2(g.hand*40,-190+26*ready) if not on else Vector2(g.hand*52,-112)
			p.head = Vector2(tx*0.05,-2)
		"overload":
			var shake = 2*sin(t*1.9)*ready
			p.merge({"l":Vector2(-14+shake,-84),"r":Vector2(14+shake,-72),"lean":8+3*ready,"head":Vector2(shake,8),"heat":ready,"eye":1+ready,"gear":1+6*ready} if not on else {"l":Vector2(-146,-120),"r":Vector2(146,-120),"lean":-4.0,"head":Vector2(0,-5),"heat":1.0,"eye":2.0,"gear":0.0},true)
		"jam": p.merge({"l":Vector2(-142,-96-22*ready if not on else -58),"r":Vector2(142,-96-22*ready if not on else -58),"lean":2.0},true)
		"bell":
			var ring = fposmod(g.active,g.beat.every)/g.beat.every if on else ready
			p.merge({"r":Vector2(64+18*sin(ring*TAU),-178),"l":Vector2(-70,-44),"head":Vector2(0,-4),"tilt":5*sin(ring*TAU)},true)
	return p

# --- Building the plates, once.
func armour(points,colors,grow=1.6):
	var mid = Vector2.ZERO
	for p in points: mid += p/points.size()
	polygon(points.map(func(p): return p+(p-mid).normalized()*grow),INK)
	polygon(points,colors[0])
	polygon(points.map(func(p): return p.lerp(mid,0.09)+Vector2(-0.6,-1.2)),colors[1])
	polygon(points.map(func(p): return p.lerp(mid,0.34)+Vector2(-2,-3)),colors[2])

func rivet(at):
	disc(at,1.5,BRASS[0])
	page.set_pixelv(Vector2i(at)-Vector2i(0,1),BRASS[3])

func wheel(at,r,teeth,colors,hole=0.3):
	for grow in [1.5,0.0]:
		var rim = []
		for i in teeth*4:
			rim.append(at+Vector2.RIGHT.rotated((i-0.5)*TAU/(teeth*4))*((r if i%4<2 else r*0.84)+grow))
		polygon(rim,INK if grow else colors[0])
	disc(at,r*0.74,colors[1])
	disc(at+Vector2(-1,-1),r*0.66,colors[2])
	disc(at,r*0.54,colors[0])
	for i in 5:
		var d = Vector2.RIGHT.rotated(i*TAU/5+0.3)
		tube(at,at+d*r*0.6,[r*0.09,r*0.09],colors[1])
	disc(at,r*hole,INK)
	disc(at,r*hole*0.7,colors[2])

func sheet(w,h,draw):
	var keep = page
	page = Image.create(w,h,false,Image.FORMAT_RGBA8)
	draw.call()
	var out = page
	page = keep
	return out

func build():
	plates.back = sheet(150,150,func():
		wheel(Vector2(75,75),70,18,IRON,0.2))
	plates.wheel = sheet(60,60,func(): wheel(Vector2(30,30),27,10,BRASS))
	plates.body = sheet(180,150,func(): trunk())
	plates.head = sheet(56,56,func(): skull())
	plates.shoulder = sheet(64,64,func(): pauldron())
	plates.upper = sheet(84,34,func(): upper_arm())
	plates.fore = sheet(84,40,func(): forearm())
	plates.fist = sheet(64,64,func(): fist())
	plates.palm = sheet(72,64,func(): palm())
	plates.shut = sheet(50,50,func(): shutter())
	plates.core = sheet(50,50,func(): furnace())
	bust = Image.create(200,186,false,Image.FORMAT_RGBA8)
	for spot in [["back",25,8],["body",10,36],["shut",75,82],["shoulder",12,36],["shoulder",124,36],["head",72,4]]:
		bust.blend_rect(plates[spot[0]],Rect2i(Vector2i.ZERO,plates[spot[0]].get_size()),Vector2i(spot[1],spot[2]))
	bust.resize(98,91,Image.INTERPOLATE_BILINEAR)
	for key in plates: plates[key] = ImageTexture.create_from_image(plates[key])

func trunk():
	var v = func(x,y): return Vector2(90+x,149+y)
	# Carriage on the rail, spine, ribs, chest.
	armour([v.call(-62,-15),v.call(62,-15),v.call(70,1),v.call(-70,1)],IRON)
	for i in 5: wheel(v.call(-52+i*26,-5),8,6,BRASS,0.3)
	for i in 4:
		var w = 27+i*4
		armour([v.call(-w,-23-i*9),v.call(w,-23-i*9),v.call(w-3,-14-i*9),v.call(3-w,-14-i*9)],IRON if i%2 else BRASS,1.0)
	for side in [-1,1]:
		tube(v.call(side*36,-18),v.call(side*46,-62),[4.0,4.0],INK,1)
		tube(v.call(side*36,-18),v.call(side*46,-62),[4.0,4.0],IRON[2])
		tube(v.call(side*35,-18),v.call(side*45,-62),[1.5,1.5],IRON[3])
	armour([v.call(-40,-56),v.call(40,-56),v.call(64,-92),v.call(68,-120),v.call(40,-137),v.call(-40,-137),v.call(-68,-120),v.call(-64,-92)],BRASS,2.0)
	# Breast plates on both sides of the furnace.
	for side in [-1,1]:
		armour([v.call(side*27,-62),v.call(side*38,-62),v.call(side*58,-94),v.call(side*61,-116),v.call(side*38,-129),v.call(side*27,-112)],IRON,1.0)
		for spot in [[34,-70],[52,-96],[55,-112],[38,-122],[31,-108]]: rivet(v.call(side*spot[0],spot[1]))
		for i in 3: stroke(v.call(side*36,-80-i*7),v.call(side*47,-84-i*7),0,INK)
	disc(v.call(0,-78),27,INK)
	disc(v.call(0,-78),25.5,BRASS[1])
	disc(v.call(-1,-79),24,BRASS[2])
	disc(v.call(0,-78),21,INK)
	for i in 12: rivet(v.call(0,-78)+Vector2.RIGHT.rotated(i*TAU/12)*23.5)
	# Collar and the pressure gauge.
	armour([v.call(-28,-134),v.call(28,-134),v.call(20,-146),v.call(-20,-146)],IRON,1.4)
	disc(v.call(0,-118),7,INK)
	disc(v.call(0,-118),5.5,GLASS)
	stroke(v.call(0,-118),v.call(3,-121),0,Color("9e4539"))
	for side in [-1,1]:
		stroke(v.call(side*44,-58),v.call(side*62,-92),0,BRASS[3])

func skull():
	var v = func(x,y): return Vector2(28+x,30+y)
	wheel(v.call(0,-12),14,9,BRASS,0.2)
	armour([v.call(-15,-9),v.call(-8,-18),v.call(8,-18),v.call(15,-9),v.call(17,5),v.call(11,18),v.call(-11,18),v.call(-17,5)],IRON,1.8)
	armour([v.call(-15,-9),v.call(-8,-18),v.call(8,-18),v.call(15,-9),v.call(13,-4),v.call(-13,-4)],BRASS,1.0)
	tube(v.call(-12,0),v.call(12,0),[4.0,5.0,4.0],INK)
	for i in 5: stroke(v.call(-8+i*4,9),v.call(-7+i*3.5,16),0,INK)
	stroke(v.call(0,-18),v.call(0,-5),1,BRASS[3])
	for side in [-1,1]:
		disc(v.call(side*17,3),4,INK)
		disc(v.call(side*17,3),3,BRASS[2])
	rivet(v.call(-9,-9))
	rivet(v.call(9,-9))

func pauldron():
	# A cut-stone boss instead of a ball: eight facets and a keel.
	var c = Vector2(32,32)
	wheel(c,29,12,IRON,0.2)
	var ring = func(r): return range(8).map(func(i): return c+Vector2.RIGHT.rotated((i+0.5)*TAU/8)*r)
	polygon(ring.call(23.5),INK)
	var outer = ring.call(22)
	var inner = ring.call(12)
	for i in 8:
		var k = (i+1)%8
		# Light falls from the upper left.
		var lit = -(outer[i]+outer[k]-c*2).normalized().dot(Vector2(0.6,0.8))
		polygon([outer[i],outer[k],inner[k],inner[i]],BRASS[3] if lit>0.8 else BRASS[2] if lit>0.1 else BRASS[1] if lit>-0.7 else BRASS[0])
	polygon(inner,BRASS[2])
	polygon([inner[3],inner[4],inner[5],c],BRASS[3])
	polygon([inner[7],inner[0],inner[1],c],BRASS[1])
	for i in 8: stroke(outer[i],inner[i],0,BRASS[0])
	for p in outer: rivet(p.lerp(c,0.22))

# Limbs lie along +x, the upper joint at x=12.
func upper_arm():
	armour([Vector2(8,10),Vector2(30,5),Vector2(52,5),Vector2(76,11),Vector2(76,24),Vector2(52,30),Vector2(30,30),Vector2(8,25)],IRON,1.6)
	stroke(Vector2(30,6),Vector2(52,6),0,IRON[3])
	for i in 4:
		tube(Vector2(24+i*11,7),Vector2(24+i*11,27),[1.0,1.0],BRASS[0])
		stroke(Vector2(25+i*11,8),Vector2(25+i*11,24),0,BRASS[2])

func forearm():
	armour([Vector2(8,12),Vector2(30,5),Vector2(62,5),Vector2(76,11),Vector2(76,29),Vector2(62,35),Vector2(30,35),Vector2(8,28)],BRASS,1.6)
	# A blade runs along the outside of the forearm.
	for c in [[1.5,INK],[0.0,IRON[2]]]: polygon([Vector2(20-c[0],7),Vector2(34,0-c[0]*0.5),Vector2(62+c[0],7)],c[1])
	armour([Vector2(28,9),Vector2(58,9),Vector2(66,14),Vector2(58,20),Vector2(28,20)],IRON,1.0)
	wheel(Vector2(12,20),11,8,IRON,0.3)
	for x in [26,42,58,70]: rivet(Vector2(x,29))
	stroke(Vector2(32,7),Vector2(60,7),0,BRASS[3])

func fist():
	armour([Vector2(6,18),Vector2(20,12),Vector2(44,10),Vector2(56,17),Vector2(58,32),Vector2(56,47),Vector2(44,54),Vector2(20,52),Vector2(6,46)],IRON,2.0)
	for i in 4:
		var y = 16+i*10
		armour([Vector2(38,y-4),Vector2(54,y-4),Vector2(60,y),Vector2(54,y+4),Vector2(38,y+4)],BRASS,1.2)
	armour([Vector2(14,36),Vector2(34,32),Vector2(42,38),Vector2(38,47),Vector2(18,48)],BRASS,1.2)
	for y in [20,32,44]: rivet(Vector2(14,y))

func palm():
	armour([Vector2(6,20),Vector2(22,12),Vector2(38,12),Vector2(42,32),Vector2(38,52),Vector2(22,52),Vector2(6,44)],IRON,2.0)
	for i in 4:
		var y = 15+i*11
		armour([Vector2(38,y-4),Vector2(54,y-5),Vector2(54,y+4),Vector2(38,y+4)],BRASS,1.2)
		armour([Vector2(54,y-4),Vector2(64,y-3),Vector2(68,y),Vector2(64,y+3),Vector2(54,y+4)],IRON,1.2)
	armour([Vector2(16,48),Vector2(30,50),Vector2(36,61),Vector2(27,62)],BRASS,1.2)
	disc(Vector2(24,32),6,INK)
	disc(Vector2(24,32),4.5,HOT)

func furnace():
	disc(Vector2(25,25),21,INK)
	disc(Vector2(25,25),19,Color("7a2c1d"))
	disc(Vector2(25,25),16,Color("d0521f"))
	disc(Vector2(25,25),12,HOT)
	disc(Vector2(25,25),8,GLASS)
	disc(Vector2(25,25),4.5,Color.WHITE)

# A ring of six leaves, like a camera iris.
func shutter():
	for i in 6:
		var a = i*TAU/6
		var d = Vector2.RIGHT.rotated(a)
		var e = Vector2.RIGHT.rotated(a+TAU/6)
		armour([Vector2(25,25)+d*1.5,Vector2(25,25)+d*20.5,Vector2(25,25)+(d+e).normalized()*21,Vector2(25,25)+e*20.5],BRASS if i%2 else IRON,0.0)
		stroke(Vector2(25,25),Vector2(25,25)+d*20,0,INK)
	disc(Vector2(25,25),5,INK)
	disc(Vector2(25,25),3.5,BRASS[2])

# --- Posing and drawing.
func bake(p,t,_angle,_drink,_short,_sheathed=false,_reach=0):
	now = p
	clock = t
	tip = ORIGIN+Vector2(p.head.x,-158+p.lean+p.head.y)
	grip = ORIGIN+p.r
	joints.clear()
	for side in [-1,1]: joints.append(arm(side))

func arm(side):
	var a = Vector2(side*SHOULDER.x,SHOULDER.y+now.lean)
	var b = now.r if side>0 else now.l
	var d = b-a
	# Beyond the reach of the two bones the wrist runs out on a piston.
	var span = clampf(d.length(),8,UPPER+FORE-2)
	var dir = d.normalized() if d.length()>1 else Vector2.DOWN
	var along = (UPPER*UPPER-FORE*FORE+span*span)/(2*span)
	var high = sqrt(maxf(0,UPPER*UPPER-along*along))
	var normal = dir.orthogonal()
	# Elbows point away from the body.
	if normal.x*side<0: normal = -normal
	var j = a+dir*along+normal*high
	return {"side":side,"a":a,"j":j,"w":a+dir*span,"b":b}

func eyes(pos):
	return pos.round()+Vector2(now.head.x,-150+now.lean+now.head.y)

func world(pos,_face,v):
	return pos.round()+(v-ORIGIN)

func part(canvas,name_,at,angle,pivot,tint,flip=1.0):
	canvas.draw_set_transform(at.round(),angle,Vector2(1,flip))
	canvas.draw_texture(plates[name_],-pivot,tint)

func paint(canvas,pos,_face,tint,_outline := false):
	var o = pos.round()
	var lean = Vector2(0,now.lean)
	var t = canvas.f.time
	var heat = clampf(now.heat,0,1)
	part(canvas,"back",o+lean+Vector2(0,-104),t*0.004*now.gear,Vector2(75,75),tint)
	# Pipes breathe steam when he runs hot.
	if tint.a>=1:
		for i in int(2+heat*7):
			var age = posmod(t*2+i*37,60)
			var side = -1 if i%2 else 1
			canvas.draw_circle(o+lean+Vector2(side*(50+i*2+age*0.25),-134-age*0.9),2+age*0.1,Color(0.9,0.93,0.92,0.34*(1-age/60.0)))
	for row in joints: limb_of(canvas,o,row,tint,false)
	part(canvas,"body",o+Vector2(0,lean.y*0.5),0,Vector2(90,149),tint)
	var core = o+CORE+Vector2(0,lean.y*0.5)
	var open_ = clampf(now.core,0,1)
	if open_>0.02:
		part(canvas,"core",core,0,Vector2(25,25),tint)
		part(canvas,"wheel",core,t*0.05,Vector2(30,30),Color(1,0.7,0.4,0.5)*tint)
	# The iris leaves slide outwards and turn.
	if open_<0.98:
		canvas.draw_set_transform(core,open_*1.2,Vector2.ONE*(1-open_*0.0))
		for i in 6:
			var d = Vector2.RIGHT.rotated((i+0.5)*TAU/6)
			var leaf = PackedVector2Array()
			for v in [Vector2.RIGHT.rotated(i*TAU/6)*lerpf(0,21,open_),Vector2.RIGHT.rotated(i*TAU/6)*21,d*21.5,Vector2.RIGHT.rotated((i+1)*TAU/6)*21,Vector2.RIGHT.rotated((i+1)*TAU/6)*lerpf(0,21,open_)]: leaf.append(v)
			if open_<0.9: canvas.draw_colored_polygon(leaf,(BRASS[1] if i%2 else IRON[1])*tint)
			canvas.draw_line(leaf[0],leaf[1],INK*tint,1)
			canvas.draw_line(leaf[1]*0.9,leaf[3]*0.9,(BRASS[3] if i%2 else IRON[3])*tint,1)
	part(canvas,"head",o+lean+Vector2(0,-150)+now.head,deg_to_rad(now.tilt),Vector2(28,30),tint)
	for side in [-1,1]:
		var eye = Vector2(side*7,0)
		canvas.draw_rect(Rect2(eye-Vector2(3,1),Vector2(6,3)),(HOT if now.eye<1.4 else Color.WHITE)*Color(1,1,1,clampf(now.eye,0,1)))
		canvas.draw_rect(Rect2(eye-Vector2(1,0),Vector2(3,1)),Color(1,1,0.9,clampf(now.eye,0,1)))
	for row in joints: limb_of(canvas,o,row,tint,true)
	canvas.draw_set_transform(Vector2.ZERO)
	if tint.a<1: return
	if now.eye>0.3:
		for side in [-1,1]: canvas.halo(eyes(pos)+Vector2(side*7,0),HOT,6+now.eye*5)
	if open_>0.2 or heat>0.6: canvas.halo(core,HOT,16+open_*26+heat*8+3*sin(t*0.3))

# The arm hangs in front of the chest, its shoulder wheel on top.
func limb_of(canvas,o,row,tint,front):
	if not front: return
	var gone = now.lost>0.5 and row.side<0
	if not gone:
		var up = row.j-row.a
		var low = row.w-row.j
		var rod = row.b-row.w
		part(canvas,"upper",o+row.a,up.angle(),Vector2(12,17),tint,1 if absf(up.angle())<PI/2 else -1)
		canvas.draw_set_transform(Vector2.ZERO)
		if rod.length()>6:
			for c in [[11.0,INK],[8.0,IRON[2]],[3.0,IRON[3]]]: canvas.draw_line(o+row.w-rod.normalized()*14,o+row.b,c[1]*tint,c[0])
			for i in int(rod.length()/14):
				var at = o+row.w+rod.normalized()*(i*14+6)
				var n = rod.normalized().orthogonal()*6
				canvas.draw_line(at-n,at+n,BRASS[0]*tint,3)
		part(canvas,"fore",o+row.j,low.angle(),Vector2(12,20),tint,1 if absf(low.angle())<PI/2 else -1)
		var open_ = now.palm_r if row.side>0 else now.palm_l
		var reach = (row.b-row.j).angle()
		part(canvas,"palm" if open_>0.5 else "fist",o+row.b,reach,Vector2(26,32),tint,-1 if row.side>0 else 1)
	part(canvas,"shoulder",o+row.a,canvas.f.time*0.01*now.gear*row.side,Vector2(32,32),tint)
	if gone and tint.a>=1:
		# Torn cables where the left arm was.
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 4:
			var a = o+row.a+Vector2(-12+i*4,16)
			var b = a+Vector2(-5+i*3+2*sin(canvas.f.time*0.1+i),16+i%2*8)
			canvas.draw_polyline(PackedVector2Array([a,a.lerp(b,0.5)+Vector2(3,0),b]),INK,4)
			canvas.draw_polyline(PackedVector2Array([a,a.lerp(b,0.5)+Vector2(3,0),b]),Color("b0583a"),2)
			if (canvas.f.time/3+i*5)%11==0: canvas.halo(b,HOT,12)

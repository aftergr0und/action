extends RefCounted
# Arena backdrops. Low contrast on purpose: fighters and warnings must stand out.

static func ledges(c,f,top,side,dark):
	for ledge in f.cfg.ledges:
		var x = ledge[0]
		var w = ledge[1]-x
		c.tile(x,ledge[2],w,9,dark)
		c.tile(x,ledge[2],w,2,top)
		c.tile(x+2,ledge[2]+3,w-4,3,side)
		for j in int(w/12):
			c.tile(x+5+j*12,ledge[2]+3,1,5,dark)
		for post in [x+7,x+w-10]:
			c.tile(post,ledge[2]+9,3,f.cfg.floor-ledge[2]-9,Color(dark,0.55))

static func ground(c,f,light,mid,dark):
	c.tile(-10,f.cfg.floor,500,50,dark)
	for row in 3:
		for i in 25:
			var x = i*21-row%2*10
			var y = f.cfg.floor+row*13
			c.tile(x,y,20,12,mid if row==0 else Color(mid,0.55))
			c.tile(x,y,20,1,light if row==0 else mid)
			c.tile(x+4,y+5,i%7+2,2,dark)

static func shadows(c,f):
	for foot in [f.p,f.b]:
		if foot.y>=f.cfg.floor:
			c.tile(foot.x-24,foot.y,48,2,Color(c.INK,0.6))
		else:
			c.tile(foot.x-12,f.cfg.floor,24,1,Color(c.INK,0.5))

static func lighthouse(c,f):
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.03)
	var near = roundf(-pan*0.09)
	for i in 14:
		c.tile(-10,30+i*15,500,15,Color("22444c").lerp(Color("6c8f8c"),i/14.0))
	c.draw_circle(Vector2(96+far,86),24,Color("a9c2ad",0.45))
	c.draw_circle(Vector2(104+far,82),21,Color("3f6467",0.8))
	for i in 18:
		var x = i*31-30+far
		var h = 30+(i*37)%44
		c.tile(x,196-h,3,h,Color("3d5d60"))
		for j in 4:
			c.tile(x-6+(j*7)%13,196-h+j*8,9,2,Color("3d5d60"))
	# The abandoned lighthouse leans over the water, its lamp still turning.
	var lx = 372+near
	for i in 13:
		var w = 24+i*1.6
		c.tile(lx-w/2,78+i*12,w,12,Color("4b6467") if i%3 else Color("5d7472"))
		c.tile(lx-w/2,78+i*12,2,12,Color("6f8885"))
	c.tile(lx-18,72,36,6,Color("3a4d52"))
	c.tile(lx-11,56,22,16,Color("6d7f74"))
	c.tile(lx-7,58,14,12,Color("d8cf9a"))
	for i in 5:
		c.tile(lx-13+i*2.5,56-i*4,26-i*5,4,Color("3a4d52"))
	var beam = sin(t*0.012)
	c.draw_colored_polygon(PackedVector2Array([Vector2(lx,64),Vector2(lx-420,64+beam*60-26),Vector2(lx-420,64+beam*60+30)]),Color("d8cf9a",0.09))
	for i in 9:
		var y = 196+i*4
		c.tile(-10,y,500,3,Color("31565a",0.8))
		for j in 7:
			c.tile(posmod(j*83+i*29+int(t*0.12),500)-10,y+1,18-i,1,Color("86a8a0",0.5))
	for i in 12:
		var x = i*43-10+near
		for j in 3:
			c.draw_line(Vector2(x+j*4,231),Vector2(x+j*5-3+2*sin(t*0.02+i),208-(i*7+j*5)%15),Color("2e4b48"),2)
	if f.boss.phase>=2:
		c.tile(0,30,480,201,Color("4b2d57",0.2+0.08*(f.boss.phase-2)))
	for i in 4:
		c.tile(-10,150+i*20+roundf(3*sin(t*0.02+i)),500,9,Color("9db5b5",0.07))
	ground(c,f,Color("7d8d7c"),Color("4c5a58"),Color("243338"))
	ledges(c,f,Color("a08d6c"),Color("6d604f"),Color("2c3136"))
	shadows(c,f)
	for i in 26:
		var x = posmod(i*97+int(t*(0.2+i%3*0.1)),500)-10
		var y = 60+(i*53)%165+roundf(5*sin(t*0.03+i))
		c.tile(x,y,1+i%2,1+i%2,Color("e3dba6",0.25+0.25*sin(t*0.05+i*2)))

static func summit(c,f):
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.03)
	var near = roundf(-pan*0.1)
	var flash = (t/7)%46==0 or (t/7)%71==3
	for i in 14:
		var sky = Color("39465a").lerp(Color("7d8ea3"),i/14.0)
		c.tile(-10,30+i*15,500,15,sky.lerp(Color("c9d8e2"),0.3) if flash else sky)
	for layer in 3:
		for i in 13:
			var x = posmod(i*71+int(t*(0.1+layer*0.12))+layer*37,620)-70
			var y = 40+layer*17+(i*13)%19
			c.draw_circle(Vector2(x,y),17+(i*5)%11,Color([Color("2e394c"),Color("3a475c"),Color("48566c")][layer],0.5))
	if flash:
		var x = 70+(t/7*53)%340
		var bolt = PackedVector2Array()
		for i in 8:
			bolt.append(Vector2(x+(i*29)%21-10,44+i*16))
		c.draw_polyline(bolt,Color("dbe9f0",0.5),2)
	for i in 9:
		var x = i*66-30+far
		var h = 52+(i*47)%58
		var peak = Vector2(x+33,212-h)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-22,214),peak,Vector2(x+88,214)]),Color("566377"))
		c.draw_colored_polygon(PackedVector2Array([peak,peak+Vector2(13,17),peak+Vector2(3,13),peak+Vector2(-7,20)]),Color("93a3b3"))
	for i in 8:
		var x = i*79-40+near
		var h = 22+(i*31)%30
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,232),Vector2(x+12,232-h),Vector2(x+25,228-h*0.7),Vector2(x+42,232)]),Color("434e60"))
		c.draw_line(Vector2(x+12,232-h),Vector2(x+20,232),Color("5d6a7d"),2)
	c.tile(0,36,480,195,Color("a9bac9",0.28))
	if f.boss.phase>=2:
		c.tile(0,30,480,201,Color("27324c",0.22+0.08*(f.boss.phase-2)))
	ground(c,f,Color("8b98a5"),Color("505b6b"),Color("262d3a"))
	shadows(c,f)
	for i in 70:
		var x = posmod(i*61-t*(3+i%3),520)-20
		var y = 36+posmod(i*37+t*(7+i%4),196)
		c.draw_line(Vector2(x,y),Vector2(x-3,y+7),Color("dde8ee",0.28),1)

# Inside the clock tower: a great dial behind glass, turning wheels, chains and the two lifts.
static func clocktower(c,f):
	var Cog = preload("res://orgon_fx.gd")
	var g = f.boss
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.03)
	var near = roundf(-pan*0.08)
	for i in 14:
		c.tile(-10,30+i*15,500,15,Color("262a3a").lerp(Color("4a4145"),i/14.0))
	# The dial, seen from inside, lets the evening in.
	var dial = Vector2(240+far,112)
	c.draw_circle(dial,86,Color("2a2430"))
	c.draw_circle(dial,80,Color("8d7a5e"))
	c.draw_circle(dial,74,Color("b39c72"))
	c.draw_circle(dial,50,Color("a18a65"))
	for i in 12:
		var d = Vector2.UP.rotated(i*TAU/12)
		c.draw_line(dial+d*56,dial+d*70,Color("4a3d3c"),5 if i%3==0 else 2)
		c.draw_line(dial,dial+d*80,Color("6b5a4c",0.5),1)
	var turn = g.turned*0.004 if g.get("turned")!=null else t*0.004
	c.draw_line(dial,dial+Vector2.UP.rotated(turn)*64,Color("3a3036"),4)
	c.draw_line(dial,dial+Vector2.UP.rotated(turn/12+2)*42,Color("3a3036"),6)
	c.draw_colored_polygon(PackedVector2Array([dial+Vector2(-70,20),dial+Vector2(60,-40),Vector2(420+far,232),Vector2(150+far,232)]),Color("e8c88a",0.07))
	# Brick piers and far wheels.
	for x in [-6,66,396,466]:
		c.tile(x+far,36,24,196,Color("332f3b"))
		c.tile(x+far,36,2,196,Color("4d4650"))
		for i in 12: c.tile(x+far,40+i*16,24,1,Color("26232e"))
	for k in [[44,66,30,12,1],[112,196,26,10,-1],[436,70,34,13,-1],[372,200,24,10,1],[10,150,24,9,1],[474,158,28,10,-1]]:
		Cog.cog(c,Vector2(k[0]+near,k[1]),k[2]+2,k[3],turn*4*k[4],Color("231f2a"),0)
		Cog.cog(c,Vector2(k[0]+near,k[1]),k[2],k[3],turn*4*k[4],Color("5b4a41"),0.3)
		c.draw_arc(Vector2(k[0]+near,k[1]),k[2]*0.6,0,TAU,24,Color("403431"),3)
	c.tile(0,36,480,195,Color("2a2836",0.3))
	# Beams carry the ceiling wheels the chain sickle can hook.
	c.tile(-10,36,500,9,Color("2b2530"))
	c.tile(-10,44,500,2,Color("5b4a41"))
	for spot in f.cfg.anchors:
		var at = Vector2(spot[0],spot[1])
		c.tile(at.x-2,45,4,at.y-45,Color("3a3036"))
		Cog.cog(c,at,13,8,turn*6,Color("1d1a24"),0)
		Cog.cog(c,at,11,8,turn*6,Color("8a6f4a"),0.35)
	if g.phase>=2:
		c.tile(0,30,480,201,Color("7a2f1e",0.14+0.07*(g.phase-2)+0.03*sin(t*0.08)))
	ground(c,f,Color("a5865a"),Color("54474a"),Color("26222b"))
	for i in 6:
		c.tile(i*80+14,f.cfg.floor+2,52,5,Color("1c1922"))
		for j in 9: c.tile(i*80+16+j*6,f.cfg.floor+2,2,5,Color("6d5c50"))
	# Rails and the two lifts.
	c.tile(0,f.cfg.floor-1,480,2,Color("6d5c50"))
	for ledge in f.cfg.ledges:
		var mid = (ledge[0]+ledge[1])/2
		for side in [-1,1]:
			c.tile(mid+side*30-1,45,2,ledge[2]-45,Color("7d6544",0.55))
			for i in int((ledge[2]-45)/9): c.tile(mid+side*30-2,47+i*9,4,4,Color("3a3036"))
		Cog.cog(c,Vector2(mid,ledge[2]+9),15,9,ledge[2]*0.12,Color("1d1a24"),0)
		Cog.cog(c,Vector2(mid,ledge[2]+9),13,9,ledge[2]*0.12,Color("a27c48"),0.3)
		var w = ledge[1]-ledge[0]
		c.tile(ledge[0],ledge[2],w,10,Color("1d1a24"))
		c.tile(ledge[0]+1,ledge[2]+3,w-2,5,Color("7d5c38"))
		c.tile(ledge[0],ledge[2],w,3,Color("e0b469"))
		for j in int(w/14): c.tile(ledge[0]+6+j*14,ledge[2]+5,2,2,Color("e0b469"))
	shadows(c,f)
	for i in 22:
		var x = posmod(i*83+int(t*(0.1+i%3*0.07)),500)-10
		var y = 230-posmod(i*47+t*(0.2+i%4*0.12),190)
		c.tile(x,y,1+i%2,1+i%2,Color("ffb45e",0.18+0.2*sin(t*0.06+i*2)) if g.phase>=2 or i%3==0 else Color("e8d7b0",0.25))

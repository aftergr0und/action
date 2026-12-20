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

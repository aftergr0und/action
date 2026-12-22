extends RefCounted
# Arenas past the moon bridge: a frozen summit, an observatory above the clouds, and a plain that mirrors whoever stands on it.
# Low contrast like the others: fighters and warnings must stand out.

const S = preload("res://scenery.gd")

static func rock(c,x,base,w,h,side,lit):
	var peak = Vector2(x+w*0.46,base-h)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x,base),peak,Vector2(x+w,base)]),side)
	c.draw_colored_polygon(PackedVector2Array([peak,peak+Vector2(w*0.12,h*0.34),peak+Vector2(w*0.03,h*0.26),peak+Vector2(-w*0.05,h*0.5),peak+Vector2(-w*0.17,h*0.4)]),lit)

static func anchors(c,f,rope,ring_):
	c.tile(-10,36,500,7,Color(rope,0.9))
	for spot in f.cfg.anchors:
		var at = Vector2(spot[0],spot[1])
		c.draw_line(Vector2(at.x,43),at-Vector2(0,6),Color("151a2a"),3)
		c.draw_arc(at,6,0,TAU,18,Color("151a2a"),4)
		c.draw_arc(at,6,0,TAU,18,ring_,2)

static func glacier(c,f):
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.02)
	var mid = roundf(-pan*0.05)
	var near = roundf(-pan*0.09)
	for i in 14: c.tile(-10,30+i*15,500,15,Color("0f1c33").lerp(Color("3c6383"),pow(i/13.0,1.2)))
	for i in 46: c.tile((i*113)%480,40+(i*67)%96,1,1,Color("e6f4ff",0.35+0.35*sin(t*0.04+i)))
	# Slow curtains of light.
	for k in 3:
		var band = []
		for i in 21:
			var x = i*25-10
			band.append(Vector2(x,62+k*17+12*sin(i*0.5+t*0.008+k*1.7)+5*sin(i*1.3-t*0.013)))
		for i in 20:
			c.draw_primitive(PackedVector2Array([band[i],band[i+1],band[i+1]+Vector2(6,50),band[i]+Vector2(6,50)]),PackedColorArray([Color([Color("4fd8b0"),Color("5aa8e0"),Color("8a7ae0")][k],0.34),Color([Color("4fd8b0"),Color("5aa8e0"),Color("8a7ae0")][k],0.34),Color("3c6383",0),Color("3c6383",0)]),PackedVector2Array())
	for i in 7: rock(c,i*78-40+far,216,110,62+(i*41)%50,Color("2c4a68"),Color("7ea4bd"))
	for i in 6: rock(c,i*96-60+mid,222,120,38+(i*29)%34,Color("233c58"),Color("6a93b0"))
	# The skeleton of an older dragon, long frozen in.
	for i in 7:
		var root = Vector2(292+i*15+mid,224)
		var rib = PackedVector2Array()
		for k in 8: rib.append(root+Vector2(sin(k/7.0*PI*0.8)*13,-(34+14*sin(i*0.5+0.3))*k/7.0))
		c.draw_polyline(rib,Color("1b304a"),5)
		c.draw_polyline(rib,Color("8fb3c6"),2)
	for i in 9:
		var x = i*62-20+near
		var h = 16+(i*37)%26
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-10,232),Vector2(x-2,232-h),Vector2(x+4,232-h*0.6),Vector2(x+14,232)]),Color("35607f"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-10,232),Vector2(x-2,232-h),Vector2(x,232)]),Color("6f9fba"))
	c.tile(0,43,480,188,Color("16294a",0.2))
	if f.boss.phase>=2: c.tile(0,30,480,201,Color("7fb7dc",0.07+0.05*(f.boss.phase-2)))
	anchors(c,f,Color("1d3350"),Color("9fd8ec"))
	for i in 18:
		var h = 5+(i*23)%15
		c.draw_colored_polygon(PackedVector2Array([Vector2(i*28-4,42),Vector2(i*28+8,42),Vector2(i*28+2,42+h)]),Color("6f9fba"))
	var low = f.cfg.floor
	c.tile(-10,low,500,50,Color("2b4d6e"))
	c.tile(-10,low,500,2,Color("e4f6ff"))
	for i in 26:
		c.tile(posmod(i*53,496)-8,low+3+(i*7)%30,12+i%17,1,Color("5e8fb1",0.8))
		if i%3==0: c.draw_polyline(PackedVector2Array([Vector2(i*19,low+3),Vector2(i*19+9,low+12),Vector2(i*19+5,low+24)]),Color("a9d6ea",0.5),1)
	S.shadows(c,f)
	var wind_ = 2.6 if f.boss.id=="blizzard" else 0.9
	for i in 80:
		var x = posmod(int(i*61-t*(1.1+i%4*0.5)*wind_),510)-15
		var y = 40+posmod(int(i*37+t*(0.7+i%3*0.4)),196)
		c.tile(x,y,1+i%2,1+i%2,Color("f2fbff",0.55 if i%3 else 0.85))

static func observatory(c,f):
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.02)
	var near = roundf(-pan*0.08)
	for i in 14: c.tile(-10,30+i*15,500,15,Color("100d26").lerp(Color("4a3a72"),pow(i/13.0,1.5)))
	for i in 110:
		var big = i%11==0
		c.tile((i*127)%480+far*0.4,40+(i*71)%150,1+int(big),1+int(big),Color("f3eaff" if i%4 else "ffe2b0",0.3+0.4*absf(sin(t*0.02+i))))
	# A slow river of stars.
	for i in 90:
		var u = i/90.0
		c.tile(u*520-20+far,150-84*sin(u*2.6)+((i*29)%27-13),2,1,Color("c9b2f2",0.3))
	# Rings of the great sphere turn behind everything.
	var hub_ = Vector2(240+far,128)
	for k in 4:
		var turn = t*0.0012*(k+1)*(1 if k%2 else -1)+k
		var points = PackedVector2Array()
		for i in 49: points.append(hub_+Vector2(cos(i*TAU/48)*(104-k*16),sin(i*TAU/48)*(104-k*16)*(0.3+0.17*k)).rotated(turn*0.5+k*0.7))
		c.draw_polyline(points,Color("241d44"),6)
		c.draw_polyline(points,Color("8f7ab8",0.75),2)
		for i in 12: c.draw_circle(points[i*4],2,Color("cdb6e8",0.7))
	c.draw_circle(hub_,17,Color("241d44"))
	c.draw_circle(hub_,14,Color("b79a6e",0.8))
	c.draw_circle(hub_-Vector2(4,4),6,Color("ecd9a6",0.7))
	# Clouds below, columns of the terrace in front of them.
	for i in 14: c.draw_circle(Vector2(posmod(int(i*47+t*0.05),540)-30,222+(i*13)%9),19+(i*7)%13,Color("6d5a98",0.5))
	for x in [18,98,366,446]:
		c.tile(x+near,58,15,174,Color("2a2350"))
		c.tile(x+near+1,58,4,174,Color("5a4c8c"))
		c.tile(x+near-4,52,23,8,Color("443a72"))
		c.tile(x+near-4,52,23,1,Color("9a88c8"))
		c.tile(x+near-3,224,21,8,Color("443a72"))
	if f.boss.phase>=2: c.tile(0,30,480,201,Color("5c1f63",0.10+0.07*(f.boss.phase-2)))
	anchors(c,f,Color("2a2350"),Color("e2c889"))
	var low = f.cfg.floor
	c.tile(-10,low,500,50,Color("2a2450"))
	c.tile(-10,low,500,2,Color("cbb7ee"))
	# Star chart inlaid in the floor.
	for k in 5: c.draw_arc(Vector2(240,low+118),104+k*22,-PI*0.86,-PI*0.14,40,Color("7564ac",0.8),1)
	for i in 22: c.tile((i*67)%476,low+5+(i*11)%30,2,2,Color("e2c889",0.35+0.4*absf(sin(t*0.03+i))))
	S.shadows(c,f)

static func mirror(c,f):
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.02)
	var mid = roundf(-pan*0.05)
	for i in 14: c.tile(-10,30+i*15,500,15,Color("34343f").lerp(Color("a4a4b0"),pow(i/13.0,1.4)))
	# A black sun with a pale rim.
	var sun = Vector2(240+far,104)
	for k in 5: c.draw_circle(sun,58-k*4,Color("e8e8f2",0.10))
	c.draw_circle(sun,38,Color("f0f0f8"))
	c.draw_circle(sun,35,Color("17171f"))
	for i in 14:
		var ray = Vector2.RIGHT.rotated(i*TAU/14+t*0.002)
		c.draw_line(sun+ray*44,sun+ray*(54+6*sin(t*0.03+i*2)),Color("f0f0f8",0.35),1)
	# What is left of the places already fought through, half sunk.
	for i in 9:
		var x = i*61-30+mid
		var h = 24+(i*43)%52
		var tone = Color("5a5a66") if i%2 else Color("6a6a76")
		c.draw_set_transform(Vector2(x,228),[-0.22,0.12,0.3,-0.1,0.18,-0.3,0.08,-0.16,0.24][i])
		match i%4:
			0:
				c.tile(0,-h,14,h+20,tone)
				c.tile(-3,-h-5,20,6,tone)
			1: c.draw_arc(Vector2(10,-h*0.4),h*0.42,0,TAU,20,tone,5)
			2:
				c.draw_colored_polygon(PackedVector2Array([Vector2(0,20),Vector2(8,-h),Vector2(16,20)]),tone)
			3:
				c.tile(0,-h,4,h+20,tone)
				c.tile(-8,-h+8,20,4,tone)
		c.draw_set_transform(Vector2.ZERO)
	for i in 5: c.tile(-10,186+i*9+roundf(2*sin(t*0.02+i)),500,4,Color("c4c4d0",0.16))
	if f.boss.phase>=2: c.tile(0,30,480,201,Color("0d0d18",0.22+0.12*(f.boss.phase-2)))
	anchors(c,f,Color("2c2c38"),Color("e6e6f0"))
	var low = f.cfg.floor
	c.tile(-10,low,500,50,Color("1d1d29"))
	c.tile(-10,low,500,1,Color("f4f4ff"))
	S.shadows(c,f)
	for i in 40:
		var x = posmod(int(i*83+t*0.15),500)-10
		c.tile(x,low+3+(i*13)%34,8+i%19,1,Color("6d6d7e",0.5))
	for i in 34:
		var age = posmod(int(i*41+t*0.5),220)
		c.tile((i*97)%480+6*sin(t*0.02+i),low-age,1+i%2,1+i%2,Color("101018",0.6*(1-age/220.0)))

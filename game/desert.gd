extends RefCounted
# Karsha's arena. Dusk over the dunes: a low sun, the ribs of something larger, and three old pillars that still stand.

const INK = Color("2f2033")

static func paint(c,f):
	var g = f.boss
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.02)
	var mid = roundf(-pan*0.05)
	var near = roundf(-pan*0.09)
	for i in 14: c.tile(-10,30+i*15,500,15,Color("3a2a55").lerp(Color("e88a58"),pow(i/13.0,1.3)))
	for k in 4: c.draw_circle(Vector2(338+far,172),62-k*8,Color("ffd79a",0.10))
	c.draw_circle(Vector2(338+far,172),34,Color("ffdca0"))
	for i in 5: c.tile(300+far,156+i*8,78,1+i/2,Color("e88a58",0.8))
	for i in 6: c.tile(posmod(i*97+int(t*0.03),560)-60,58+(i*29)%56,64+(i*17)%40,3,Color("f2a878",0.35))
	# Mountains, then three rows of dunes, lit from the right.
	for i in 8:
		var x = i*70-30+far
		var h = 30+(i*37)%34
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-20,214),Vector2(x+20,214-h),Vector2(x+44,214-h+5),Vector2(x+82,214)]),Color("7a4a68"))
	for row in 3:
		var shift = [far,mid,near][row]
		var back = [Color("9d5a66"),Color("a8634f"),Color("8a4d44")][row]
		var lit_ = [Color("c97b68"),Color("dd8f5e"),Color("b8703f")][row]
		for i in 5:
			var x = i*(128-row*6)-60+row*37+shift
			var y = 206+row*13
			var h = 22+(i*23+row*11)%16
			c.draw_colored_polygon(PackedVector2Array([Vector2(x-10,y+26),Vector2(x+62,y-h),Vector2(x+84,y-h+4),Vector2(x+150,y+26)]),back)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x+62,y-h),Vector2(x+84,y-h+4),Vector2(x+150,y+26),Vector2(x+96,y+26),Vector2(x+74,y-h+16)]),lit_)
	# Old ribs.
	for i in 6:
		var root = Vector2(60+i*17+mid,222)
		var high = 46+12*sin(i*0.8+0.5)
		var rib = PackedVector2Array()
		for k in 9: rib.append(root+Vector2(sin(k/8.0*PI*0.8)*17-k*1.2,-high*k/8.0))
		c.draw_polyline(rib,Color("5f3b4e"),5)
		c.draw_polyline(rib,Color("d9a98a"),2)
	if g.phase>=2: c.tile(0,30,480,201,Color("7c2f3a",0.12+0.08*(g.phase-2)))
	# Beams of a fallen temple: the chain sickle's anchors.
	c.tile(-10,36,500,8,Color("4a2f40"))
	c.tile(-10,43,500,2,Color("a8745c"))
	for i in 12: c.tile(i*44-6+(i*13)%9,36,2,8,INK)
	for spot in f.cfg.anchors:
		c.draw_line(Vector2(spot[0],45),Vector2(spot[0],spot[1]-6),INK,2)
		c.draw_arc(Vector2(spot[0],spot[1]),6,0,TAU,18,INK,4)
		c.draw_arc(Vector2(spot[0],spot[1]),6,0,TAU,18,Color("e0ab6a"),2)
	# The ground: packed sand with running ripples.
	var low = f.cfg.floor
	var run = t*g.drift(f)
	c.tile(-10,low,500,50,Color("b87c50"))
	c.tile(-10,low,500,2,Color("f6d297"))
	for row in 4:
		for i in 14:
			var x = posmod(i*38+row*17+int(run*(1+row*0.2)),530)-25
			c.draw_polyline(PackedVector2Array([Vector2(x,low+6+row*9),Vector2(x+9,low+4+row*9),Vector2(x+22,low+6+row*9)]),Color("8f5b41") if i%2 else Color("dba068"),1+i%2)
	for p in g.pillars: pillar(c,p,low,t)
	for x in g.pits:
		c.draw_set_transform(Vector2(x,low+3),0,Vector2(1,0.16))
		for k in 4: c.draw_circle(Vector2.ZERO,g.cfg.pit*0.62-k*7,[Color("8f5b41"),Color("a86e48"),Color("7a4a3a"),Color("4d3535")][k])
		c.draw_set_transform(Vector2.ZERO)
		for k in 5: c.tile(x-22+posmod(k*19+t,44),low+1+k%3,3,1,Color("f6d297"))
	preload("res://scenery.gd").shadows(c,f)
	for i in 60:
		var speed = 1.4+(i%4)*0.5+(1.6 if g.phase==3 else 0.0)
		c.tile(490-posmod(int(i*71+t*speed),510),60+(i*47)%172+3*sin(t*0.04+i),3+i%4,1,Color("ffe0ac",0.22 if i%3 else 0.5))

# A drum column, shorter and more cracked with every blow.
static func pillar(c,p,low,t):
	if not p.hp:
		for k in [[-22,7,12],[-6,5,10],[10,8,13],[24,4,8]]:
			c.tile(p.x+k[0]-1,low-k[1]-1,k[2]+2,k[1]+3,INK)
			c.tile(p.x+k[0],low-k[1],k[2],k[1]+2,Color("a5806c"))
			c.tile(p.x+k[0],low-k[1],k[2],2,Color("dcb896"))
		return
	var shiver = roundf(3*sin((t-p.hit)*1.6)*maxf(0,1-(t-p.hit)/26.0)) if t>=p.hit else 0.0
	var drums = int(p.hp)*2+1
	for i in drums:
		var w = 31 if i==0 else 28
		var x = p.x-w/2+(shiver if i else 0.0)+((i*5)%3-1 if p.hp<3 else 0)
		var y = low-(i+1)*17
		c.tile(x-1,y-1,w+2,19,INK)
		c.tile(x,y,w,17,Color("7d5a58"))
		c.tile(x+w*0.45,y,w*0.55,17,Color("b08a72"))
		c.tile(x+w*0.75,y,w*0.25,17,Color("e0b48c"))
		c.tile(x,y,w,1,Color("e9c49c"))
		for k in 3: c.tile(x+5+k*8,y+2,1,13,Color("5f4350",0.7))
	var top = low-drums*17
	if p.hp==3:
		c.tile(p.x-19+shiver,top-7,38,7,INK)
		c.tile(p.x-18+shiver,top-6,36,5,Color("b08a72"))
		c.tile(p.x-18+shiver,top-6,36,1,Color("f0cca4"))
	else:
		c.draw_colored_polygon(PackedVector2Array([Vector2(p.x-14,top),Vector2(p.x-8,top-8),Vector2(p.x-1,top-3),Vector2(p.x+6,top-10),Vector2(p.x+14,top)]),Color("b08a72"))
		for k in 4-int(p.hp):
			c.draw_polyline(PackedVector2Array([Vector2(p.x-8+k*9,low-8),Vector2(p.x-2+k*5,low-24),Vector2(p.x-9+k*8,low-38),Vector2(p.x+k*4,low-50)]),INK,2)

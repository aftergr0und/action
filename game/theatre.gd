extends RefCounted
# Marionetta's arena: the stage of a ruined theatre. Red curtains, torn scenery, footlights that still burn.

const INK = Color("1c1426")

static func paint(c,f):
	var g = f.boss
	var t = f.time
	var pan = f.p.x-240
	var far = roundf(-pan*0.02)
	var mid = roundf(-pan*0.05)
	for i in 14: c.tile(-10,30+i*15,500,15,Color("1f1830").lerp(Color("46304c"),i/13.0))
	# Painted backdrop: a moon and a paper town, hanging crooked.
	c.draw_circle(Vector2(318+far,96),30,Color("6f5a78"))
	c.draw_circle(Vector2(318+far,96),26,Color("8f7788"))
	c.draw_circle(Vector2(309+far,90),5,Color("7a6480"))
	for i in 11:
		var x = i*46-20+far
		var h = 34+(i*29)%46
		c.tile(x,222-h,38,h+10,Color("35274a"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-4,222-h),Vector2(x+19,206-h),Vector2(x+42,222-h)]),Color("2b203e"))
		for k in 2: c.tile(x+9+k*13,232-h,5,7,Color("a8744f",0.55) if (i+k)%3 else Color("231a34"))
	c.draw_line(Vector2(150+far,36),Vector2(172+far,120),INK,1)
	c.draw_colored_polygon(PackedVector2Array([Vector2(150+far,118),Vector2(196+far,106),Vector2(188+far,150),Vector2(160+far,158)]),Color("2a1f3b"))
	# Two beams of dusty light.
	for k in [[96,-1],[384,1]]:
		var x = k[0]+18*sin(t*0.006+k[0])
		c.draw_colored_polygon(PackedVector2Array([Vector2(k[0]-5,40),Vector2(k[0]+5,40),Vector2(x+46,231),Vector2(x-46,231)]),Color("ffe3a0",0.06))
	for i in 24: c.tile(posmod(i*83+int(t*0.12),480),50+posmod(i*37+int(t*0.07*(1+i%3)),175),1,1,Color("ffe3a0",0.4 if i%3 else 0.75))
	if g.phase>=2: c.tile(0,30,480,201,Color("a03048",0.06+0.04*(g.phase-2)))
	# Curtains: wings on both sides, swags above.
	for side in 2:
		for i in 5:
			var w = 17-i*2
			var x = (i*13-8+mid*0.4) if side==0 else 480-(i*13-8)-w+mid*0.4
			var hem = 231-i*9+3*sin(t*0.03+i+side*2)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x,36),Vector2(x+w,36),Vector2(x+w-2,hem),Vector2(x+w*0.5,hem-6),Vector2(x+1,hem)]),[Color("8c2438"),Color("6d1b30"),Color("a5303f"),Color("5a1729"),Color("7c2035")][i])
			c.tile(x+2,38,2,hem-46,Color("d0525a",0.5))
	for i in 7:
		var x = i*72-16
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,36),Vector2(x+72,36),Vector2(x+58,50),Vector2(x+36,57),Vector2(x+14,50)]),Color("7c2035") if i%2 else Color("932a3c"))
		c.draw_polyline(PackedVector2Array([Vector2(x,38),Vector2(x+14,50),Vector2(x+36,57),Vector2(x+58,50),Vector2(x+72,38)]),Color("d9a65c"),2)
	# Rail with lamps, and the sickle's anchors.
	for spot in f.cfg.anchors:
		c.draw_line(Vector2(spot[0],40),Vector2(spot[0],spot[1]-6),INK,2)
		c.draw_arc(Vector2(spot[0],spot[1]),6,0,TAU,18,INK,4)
		c.draw_arc(Vector2(spot[0],spot[1]),6,0,TAU,18,Color("d9a65c"),2)
	# Boards, worn pale in the middle.
	var low = f.cfg.floor
	c.tile(-10,low,500,50,Color("4a2f36"))
	c.tile(-10,low,500,2,Color("c58a5e"))
	for row in 4:
		c.tile(-10,low+3+row*9,500,8,Color("7a4a3e").lerp(Color("4a2f36"),row*0.25))
		for i in 9: c.tile(i*62-20+row*23,low+3+row*9,1,8,Color("33202b"))
		for i in 12: c.tile(i*43+row*11,low+6+row*9,9+i%5*3,1,Color("9a634b",0.6))
	for x in [58,291,402]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,low+9),Vector2(x+26,low+7),Vector2(x+34,low+13),Vector2(x+9,low+15)]),Color("1c1426"))
	# Footlights.
	for i in 9:
		var x = 24+i*54
		c.tile(x-5,low+30,10,6,INK)
		if i%4!=2: c.tile(x-3,low+29,6,2,Color("ffe3a0",0.7+0.3*sin(t*0.11+i)))
	preload("res://scenery.gd").shadows(c,f)
	for p in g.puppets:
		if p.live: c.tile(p.x-16,low,32,1,Color(INK,0.5))

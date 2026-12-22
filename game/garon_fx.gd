extends RefCounted

static func gimmick(c,f):
	var g = f.boss
	var neck = c.knight.world(f.b,g.face,c.knight.far_shoulder)
	for i in 4:
		var age = f.time-g.broken[i]
		if g.broken[i]>=0 and age>22: continue
		var p = neck+Vector2([0,9,-9,0][i]*g.face,[10,0,0,-10][i])
		if g.broken[i]>=0: p += Vector2(age*(1 if i%2 else -1),age*(age-8)*0.22).round()
		for j in 7:
			var w = 5-absi(j-2)
			c.tile(p.x-w,p.y+j-3,2*w+1,1,Color("241d2a"))
			c.tile(p.x-w+1,p.y+j-3,2*w-1,1,Color("f2cd93") if j==1 else Color("92553e"))
		if g.plates[i]>0: c.tile(p.x-2,p.y,ceili(5*g.plates[i]/g.rule.durability),1,Color("281d29"))
	if g.wall():
		var x = f.b.x+g.face*23
		var drop = roundi(24*(1-smoothstep(0,0.25,1.0-float(g.warn)/g.duration)))
		var y = f.b.y-drop
		for j in 6:
			c.tile(x-6,y-60+j*10,13,10,Color("342d36"))
			c.tile(x-5,y-59+j*10,11,8,Color("98684e"))
			c.tile(x-4,y-59+j*10,9,1,Color("ebca99"))
		for side in [-1,1]:
			c.tile(x+5*side,y-58,2,55,Color("c89c6e"))
			c.draw_line(Vector2(x,y-26),Vector2(x+5*side,y-35),Color("f7d7a0"),2)
		c.tile(x-10,y-4,21,4,Color("604443"))
		if not drop: c.tile(x-12,y-2,25,2,Color("302737"))


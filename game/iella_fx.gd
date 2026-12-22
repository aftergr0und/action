extends RefCounted

static func gimmick(c,f):
	var g = f.boss
	for i in 3:
		var p = g.lamp(i)
		for y in range(35,int(p.y)-9,4): c.tile(p.x-1,y,2,3,Color("716073"))
		c.tile(p.x-6,p.y-8,12,16,Color("362940"))
		for d in [-1,1]:
			c.tile(p.x-8,p.y+d*8,16,2,Color("b4976f"))
			c.tile(p.x-4,p.y+d*10,8,2,Color("654254"))
		if g.lit[i]:
			c.halo(p,Color("f69154"),20)
			c.tile(p.x-4,p.y-5,8,11,Color("dc7043"))
			c.tile(p.x-2,p.y-4+roundi(sin(f.time*0.2)),4,9,Color("ffdda1"))
			if g.phase>=2:
				var a = f.time*0.02+TAU*i/3
				c.draw_arc(f.b-Vector2(0,32),35,a,a+1.95,18,Color("e9ac77aa"),2)

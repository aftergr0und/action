extends RefCounted

static func gimmick(c,f):
	var g = f.boss
	var y = f.cfg.floor
	for x in g.rule.rods:
		c.tile(x-3,y-82,6,82,Color("28293b"))
		c.tile(x-1,y-89,2,86,Color("cbab83"))
		for n in 4:
			c.tile(x-6,y-72+n*5,12,3,Color("866255"))
			c.tile(x-5,y-72+n*5,10,1,Color("e2c08d"))
		c.tile(x-9,y-6,18,6,Color("494453"))
		if g.id=="dive" and absf(g.mark.x-x)<=g.rule.radius or g.stun and g.rod==x:
			c.halo(Vector2(x,y-88),Color("fbe8ab"),15)
			if g.stun:
				var tip = Vector2(x,y-89)
				for j in 3:
					var end = f.b+Vector2((j-1)*36,-29)
					var last = tip
					for k in 8:
						var next = tip.lerp(end,(k+1)/8.0)+Vector2(6*sin(k*7+f.time*0.4+j),0)
						c.draw_line(last,next,Color("ffe6ac"))
						last = next
			for n in 9:
				c.draw_line(Vector2(x+sin(n*4+f.time)*5,y-90+n*8),Vector2(x+sin((n+1)*4+f.time)*5,y-82+n*8),Color("ffe6ac"),2)
	for x in g.rule.pools:
		c.tile(x-g.rule.width/2,y-3,g.rule.width,3,Color("5c827f"))
		for n in 5: c.tile(x-36+n*14,y-3+n%2,8,1,Color("98bbb2"))
	if f.time<g.electric:
		var p = c.hero.world(f.p,f.face,c.hero.tip)
		for i in 5:
			var d = Vector2.RIGHT.rotated(i*1.26+f.time*0.14)
			c.draw_line(p+d*3,p+d.rotated(0.45)*11,Color("fbe7a7"))

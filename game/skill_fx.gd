extends RefCounted
# Weapon skills (0-15) and elements (16 and up) as they are drawn in a fight and at the dummy.

const T = preload("res://telegraph.gd")
const GOLD = Color("fbb954")
const JADE = Color("65efd9")
const SILVER = Color("c7dcd0")
const SKY = Color("9babb2")

static func draw(c,f):
	var cast = f.cast
	var fx = c.fx
	var id = cast.visual
	var age = f.time-cast.started
	var t = age*0.32
	var p = f.p-Vector2(0,21)
	var q = cast.impact
	var floor_y = f.cfg.floor
	var end = Vector2(q.x,floor_y)
	var d = Vector2(f.face,0)
	for field in cast.fields:
		for i in 7:
			var offset = Vector2((i-3)*14,-3-abs(sin(f.time*0.07+i))*9)
			T.star(c,field.at+offset,Color(cast.E.kinds[field.id].color),3)
	if cast.shield>f.time:
		for i in 6:
			c.draw_arc(p,34,i*PI/3+0.04,(i+1)*PI/3,2,GOLD,2)
	if cast.id==10:
		q = f.b-Vector2(0,30)
		for j in [-1,1]: fx.cut(c,q+Vector2(-18,18*j),q+Vector2(18,-18*j),5,Color("bc91dc"))
		c.draw_arc(q,22+sin(t)*3,t,t+TAU,4,Color("bc91dc"),2)
	if cast.id==15:
		for arrow in cast.arrows:
			fx.cut(c,arrow.at-d*34,arrow.at,5,JADE)
			T.star(c,arrow.at,SILVER,4)
	if id<0 or (age>21 and cast.id!=id and f.time-cast.landed>9): return
	var tint = cast.color() if id>=16 else [GOLD,Color("e89c66"),JADE,Color("b4d576")][id/4]
	var at = cast.at
	var fade = clampf((22-age)/6.0,0,1)
	match id:
		1:
			fx.sweep(c,at,Vector2(18,37),-1.55,3.1,1,0,10,tint,1,PI if d.x<0 else 0)
			for i in 3: fx.cut(c,at-Vector2(d.x*45,i*12-12),at+Vector2(10,i*12-12),2,tint)
		2:
			for i in [-1,1]: fx.cut(c,p+Vector2(16*i,-86),p+Vector2(13*i,24),6,tint,fade)
		3:
			for i in 3:
				var mid = cast.source+Vector2(d.x*i*18,-6)
				var ray = Vector2(51,32-i*32)
				fx.cut(c,mid-ray,mid+ray,7,tint,fade)
		5:
			for i in 2:
				fx.sweep(c,p,Vector2(51,15),t+i*PI,2.9,1,0,8,tint,1,-0.22)
			var side = Vector2(cos(t),sin(t)*0.32)
			c.draw_line(p,p+side*48,SILVER,3)
			c.draw_rect(Rect2(p+side*48-Vector2(6,9),Vector2(12,18)),tint)
		6:
			if f.grounded:
				for i in range(-4,5):
					if not i: continue
					var base = f.p+Vector2(i*22,0)
					fx.cut(c,base,base+Vector2(i*7,-75+abs(i)*12),17,tint)
			else: fx.sweep(c,p,Vector2(32,40),t,4,1,0,8,tint)
		7:
			fx.sweep(c,at,Vector2(18,18),t,4.7,1,0,5,tint)
			var side = Vector2.RIGHT.rotated(t*2)
			c.draw_line(at-side*13,at+side*8,SILVER,3)
			c.draw_line(at+side*8-side.orthogonal()*10,at+side*8+side.orthogonal()*10,GOLD,9)
		9,16,27:
			var mid = p if id==9 else q
			for i in 5:
				var radius = 45-i*3 if id==9 else 15+i*7
				fx.sweep(c,mid+Vector2(0,19-i*12),Vector2(radius,13),t+i*1.8,5,1,0,6,tint,1,0.2 if id==9 else -0.12)
				if id!=9: fx.cut(c,mid+Vector2(i*9-18,10),mid+Vector2(i*13-26,-45-i%2*20),9,tint,fade)
		11:
			for i in [-1,1]:
				fx.cut(c,cast.source-Vector2(25,18*i),p+Vector2(40,12*i),7,tint,fade)
				fx.cut(c,p+Vector2(-16,24*i),p+Vector2(23,-18*i),5,tint,fade)
		13,14:
			fx.cut(c,at-d*40,at,6,tint)
			if id==13:
				for i in 10:
					var ray = Vector2.RIGHT.rotated(i*TAU/10)
					fx.cut(c,at+ray*5,at+ray*(34+i%3*7),7,Color("ff944e"))
			else:
				for i in 3: fx.sweep(c,at+Vector2(0,-16*i),Vector2(26,10),t+i,TAU,1,0,4,SKY,1,0.3)
		17:
			for i in 8:
				var base = cast.source.lerp(p,i/8.0)+Vector2(0,18)
				fx.cut(c,base,base+Vector2(-18*d.x,-22-i%3*12),14,tint,fade)
		18:
			fx.cut(c,cast.source-d*10,q+d*40,16,tint,fade)
			for i in [-1,1]: fx.cut(c,q+Vector2(-14*d.x,i*19),q+d*40,7,tint,fade)
		19:
			for i in range(-4,5):
				var base = end+Vector2(i*14,0)
				fx.cut(c,base,base+Vector2(i*4,-27-i*i%3*19),14,tint,fade)
		20,21:
			for j in [-1,1]:
				var last = q-Vector2(0,135) if id==20 else cast.source
				for i in 8:
					var next = (q-Vector2(0,135)).lerp(q,(i+1)/8.0) if id==20 else cast.source.lerp(p,(i+1)/8.0)
					var offset = j*(5+sin(i*4+t)*10)
					next += Vector2(offset,0) if id==20 else Vector2(0,offset)
					c.draw_line(last,next,Color("79c5e4"),4)
					c.draw_line(last,next,tint,2)
					last = next
		22:
			for i in 14:
				var spot = q+Vector2(sin(i*4)*42,cos(i*2)*19+12-age)
				c.draw_circle(spot,10+i%6,Color(tint.darkened(0.35),0.68*fade))
				c.draw_arc(spot,9,PI,TAU,10,tint)
				T.star(c,spot,tint.lightened(0.5),3)
		23:
			for i in [-1,0,1]:
				var point = cast.source.lerp(q,0.68+i*0.28)+Vector2(0,14*i)
				fx.cut(c,point-d*33,point+d*10,6,tint,fade)
		24:
			for i in [-1,1]:
				for j in 4: fx.cut(c,p+Vector2(i*12,12-j*6),p+Vector2(i*(34+5*j),-j*14),6,tint,fade)
		25:
			for i in [-1,0,1]:
				var base = end+Vector2(i*19,0)
				fx.cut(c,base-Vector2(0,190),base,23 if i==0 else 6,tint,fade)
			fx.cut(c,q-Vector2(54,26),q+Vector2(54,-26),8,tint,fade)
			T.star(c,q-Vector2(0,26),tint,18)
		26:
			for i in 3:
				var x = cast.source.x+d.x*(age*9-i*22)
				fx.sweep(c,Vector2(x,floor_y-16),Vector2(16,26-i*4),-1.4,2.6,1,0,9-i*2,tint,fade,PI if d.x<0 else 0)

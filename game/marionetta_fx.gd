extends RefCounted
# Thread, steel, ribbons and stage props. "x" is fx.gd, "c" the scene, "s" the swing.

static var brush = preload("res://fx_brush.gd").new()
const THREAD = Color("ffe3a0")
const STEEL = Color("c9d8e6")
const ROSE = Color("f08aa0")
const LILAC = Color("c3b4ff")
const INK = Color("181d30")

static func paint(x,c,s,_arc,_line,first,_live,ground,r,face,o,fade,out):
	var g = c.f.boss
	if first: s.at = Vector2(g.target,ground.y)
	var at = s.get("at",ground)
	match s.id:
		"cleave","cleave2":
			var turn = 1 if s.id=="cleave" else -1
			x.sweep(c,o+Vector2(face*16,-32),Vector2(face*r*0.72,44),-2.1*turn,3.1*turn,1,out,26*(1-out),STEEL,fade)
			x.sweep(c,o+Vector2(face*16,-32),Vector2(face*r*0.56,33),-1.9*turn,2.9*turn,1,out,11*(1-out),Color.WHITE,fade)
			if first: x.spray(o+Vector2(face*r*0.7,-16),Vector2(face,-0.5*turn),14,7,0.7,STEEL,"spark",20)
		"crush":
			var hit = o+Vector2(face*r*0.55,0)
			x.sweep(c,o+Vector2(face*14,-28),Vector2(face*r*0.6,58),-2.3,2.8,1,out,28*(1-out),LILAC,fade)
			for i in 5: x.cut(c,hit+Vector2((i-2)*13,0),hit+Vector2((i-2)*20,-52+absi(i-2)*13),9*(1-out),STEEL if i%2 else Color.WHITE,fade)
			if first:
				x.slam(hit,46,STEEL)
				x.spray(hit,Vector2.UP,20,8,0.9,Color("8a5a3c"),"chip",34)
		"hop","union":
			var big = 1.5 if s.id=="union" else 1.0
			for i in 7:
				var u = (i-3)/3.0
				x.cut(c,at+Vector2(u*r*0.36,0),at+Vector2(u*r*(0.5+out*0.2),(-44+absf(u)*20)*big),(8+4*(i%2))*big*(1-out),ROSE if i%2 else THREAD,fade)
			x.sweep(c,at-Vector2(0,5),Vector2(r*0.55,12*big),PI,PI,1,out,18*(1-out),Color.WHITE,fade)
			if first:
				x.slam(at,44*big,ROSE)
				x.spray(at,Vector2.UP,int(22*big),8,1.2,Color("8a5a3c"),"chip",36)
				x.ring(at-Vector2(0,8),60*big,THREAD,16,0.5,5)
		"lunge","lunge2":
			var from = Vector2(g.origin,ground.y)
			for k in 3: x.cut(c,from+Vector2(0,-14-k*12),Vector2(at.x,at.y-18-k*8),[7,12,6][k]*(1-out),[ROSE,Color.WHITE,LILAC][k],fade)
			if first:
				x.spray(at-Vector2(0,22),Vector2(signf(at.x-from.x),-0.2),16,7,0.6,ROSE,"ember",24)
				x.ring(at-Vector2(0,24),30,LILAC,12,1.0,4)
		"whirl":
			for k in 3: x.sweep(c,o-Vector2(0,20+k*9),Vector2(r*(0.5-k*0.06),13),s.age*0.5+k*2.1,4.6,1,out,15*(1-out),[ROSE,Color.WHITE,LILAC][k],fade)
			if first: x.spray(o-Vector2(0,26),Vector2.UP,18,6,3.0,ROSE,"ember",26)
		"kick":
			x.cut(c,at+Vector2(-face*54,-62),at+Vector2(face*20,-8),17*(1-out),ROSE,fade)
			x.cut(c,at+Vector2(-face*46,-48),at+Vector2(face*14,-12),8*(1-out),Color.WHITE,fade)
			if first:
				x.ring(at-Vector2(0,18),36,LILAC,12,1.0,4)
				x.spray(at,Vector2(face,-0.6),14,6,0.8,ROSE)
		"hand","hand2":
			for i in 5:
				var a = at+Vector2((i-2)*17,0)
				x.cut(c,a+Vector2((i-2)*-6,-84),a,[8,12,15,12,8][i]*(1-out),LILAC if i%2 else Color.WHITE,fade)
			if first:
				x.slam(at,44,LILAC)
				x.spray(at,Vector2.UP,18,7,1.0,Color("8a5a3c"),"chip",32)
		"tie":
			for k in 4: x.sweep(c,at-Vector2(0,4+k*8),Vector2(20-k*2+out*8,6),k*1.7,5.0,1,out,6*(1-out),LILAC,fade)
			if first: x.ring(at-Vector2(0,14),28,LILAC,12,0.6,4)
		"balls","bombs":
			if first: x.spray(o+Vector2(face*16,-50),Vector2(face,-0.6),12,5,0.7,THREAD,"ember",22)
		"net","lights","needles":
			pass
		_: return false
	return true

# A cut string flies apart.
static func snapped(x,at,high):
	for i in 3:
		x.spray(Vector2(at.x,lerpf(60,high,i/2.0)),Vector2(0,-1 if i==0 else 1),8,5,3.0,THREAD,"ember",34)
	x.ring(Vector2(at.x,high-20),50,THREAD,18,1.0,5)
	x.flare(Vector2(at.x,high-10),54,THREAD,10)

static func way_out(canvas,x,width,low,tick):
	for side in [-1,1]:
		for i in 3:
			var at = Vector2(x+side*(width*0.5-8-fposmod(tick*0.6+i*12,36)),low-10)
			canvas.draw_polyline(PackedVector2Array([at+Vector2(side*5,-5),at,at+Vector2(side*5,5)]),Color(1,1,1,0.85),2)
	canvas.draw_rect(Rect2(x-width/2+3,low-2,width-6,2),Color(1,1,1,0.7))

static func shadow(canvas,f,x,ready):
	canvas.draw_set_transform(Vector2(x,f.cfg.floor+2),0,Vector2(1,0.22))
	canvas.draw_circle(Vector2.ZERO,28,Color(INK,0.8))
	canvas.draw_arc(Vector2.ZERO,28*ready,0,TAU,28,Color("a23be8"),5)
	canvas.draw_set_transform(Vector2.ZERO)
	for i in 4: canvas.draw_line(Vector2(x+(i-1.5)*13,lerpf(150,f.cfg.floor,ready)),Vector2(x+(i-1.5)*5,120),Color("c98bff",0.8),1)

static func landing(canvas,from,to,tick):
	for i in 8:
		if (i+tick/4)%3: canvas.draw_line(from.lerp(to,i/8.0),from.lerp(to,(i+0.6)/8.0),Color(THREAD,0.6),1)

# Thrown things keep the warning colour on their rim.
static func flying(canvas,item,tick,c):
	var at = item.rect.get_center().round()
	var v = item.velocity
	var r = item.rect.size.x/2
	match item.data.look:
		"ball":
			brush.streak(canvas,at-v*6,at,r*1.2,c,0.5)
			canvas.draw_circle(at,r+2,INK)
			canvas.draw_circle(at,r+1,c)
			canvas.draw_circle(at,r-2,Color.WHITE)
			for i in 3:
				var a = tick*0.12*signf(v.x)+i*TAU/3
				canvas.draw_colored_polygon(PackedVector2Array([at,at+Vector2.RIGHT.rotated(a)*(r-2),at+Vector2.RIGHT.rotated(a+0.5)*(r-1.6),at+Vector2.RIGHT.rotated(a+1.0)*(r-2)]),Color("e2443d") if i%2 else Color("e0714f"))
			canvas.draw_circle(at,2,Color("ffd98a"))
		"bomb":
			brush.cloud(canvas,at-v*3,Vector2.ONE*r*2.6,c,0.5)
			canvas.draw_circle(at,r+2,c)
			canvas.draw_circle(at,r,INK)
			canvas.draw_circle(at-Vector2(r*0.3,r*0.35),r*0.28,Color("8a8fb0"))
			# The fuse burns down.
			var d = Vector2.UP.rotated(0.5*sin(tick*0.1))
			canvas.draw_line(at+d*r,at+d*(r+6),Color("d3a268"),2)
			canvas.draw_circle(at+d*(r+7),4+sin(tick*0.9),Color("ff8a3c"))
			canvas.draw_circle(at+d*(r+7),2,Color.WHITE)
		"lamp":
			# A stage light torn from its rail.
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-r-1,r*0.7),at+Vector2(r+1,r*0.7),at+Vector2(r*0.6,-r-1),at+Vector2(-r*0.6,-r-1)]),INK)
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-r+2,r*0.5),at+Vector2(r-2,r*0.5),at+Vector2(r*0.45,-r+1),at+Vector2(-r*0.45,-r+1)]),Color("5b5566"))
			canvas.draw_rect(Rect2(at+Vector2(-r+1,r*0.5),Vector2(r*2-2,5)),c)
			canvas.draw_rect(Rect2(at+Vector2(-r+4,r*0.5+1),Vector2(r*2-8,3)),Color("fff3c4"))
			canvas.draw_line(at-Vector2(0,r),at-Vector2(0,r+14),INK,3)
			for i in 3: canvas.draw_line(at+Vector2((i-1)*r*0.7,-r-4),at+Vector2((i-1)*r*0.7,-r-18),Color(c,0.5),1)
		"needle":
			brush.streak(canvas,at-Vector2(0,34),at,5,THREAD,0.7)
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-9),at+Vector2(4,-9),at+Vector2(0,11)]),INK)
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-2.5,-8),at+Vector2(2.5,-8),at+Vector2(0,8)]),c)
			canvas.draw_line(at-Vector2(0,8),at+Vector2(0,5),Color.WHITE,1)

# The net springs shut: crossed threads the whole way up.
static func mesh(canvas,r,c,tick,age):
	canvas.draw_rect(r,Color(c,0.22))
	for k in 2:
		for i in range(-4,9):
			var x = r.position.x+i*r.size.x/4
			var a = Vector2(x,r.position.y)
			var b = Vector2(x+(1 if k else -1)*r.size.y*0.4,r.end.y)
			# Clip to the column.
			var t0 = 0.0
			var t1 = 1.0
			for edge in [r.position.x,r.end.x]:
				var d = b.x-a.x
				var u = (edge-a.x)/d
				if (edge==r.position.x)==(d>0): t0 = maxf(t0,u)
				else: t1 = minf(t1,u)
			if t1>t0: canvas.draw_line(a.lerp(b,t0),a.lerp(b,t1),Color.WHITE if (i+tick/2)%3==0 else c.lerp(Color.WHITE,0.4),2 if age>6 else 1)

static func gimmick(c,f):
	var g = f.boss
	var x = g.spot_x(f)
	for y in range(36,230,3):
		var w = roundi(g.rule.radius*y/230)
		c.tile(x-w,y,w*2,3,Color("ffe4ac30"))
	c.tile(x-g.rule.radius,229,g.rule.radius*2,2,Color("e6bb84"))
	for s in g.terrain(f):
		c.tile(s[0],s[2],s[1]-s[0],231-s[2],Color("473449aa"))
		c.tile(s[0],s[2],s[1]-s[0],3,Color("c59878"))
		for n in range(int(s[0]),int(s[1])-8,14): c.tile(n,s[2]-7,8,7,Color("7f6273"))
	if g.scene==1:
		for t in g.rule.trees:
			c.tile(t-17,78,34,153,Color("51313b99"))
			for n in 7:
				c.tile(t-17+n*5,95,2,136,Color("96645188"))
				var p = Vector2(t+cos(n)*27,82+sin(n)*15).round()
				c.draw_line(Vector2(t,146),p,Color("694551"),5)
				for k in 9:
					var w = 23-absi(k-4)*3
					c.tile(p.x-w,p.y-20+5*k,2*w,5,Color("415454") if k>1 else Color("617161"))
				c.tile(p.x-8,p.y-16,11,2,Color("919674"))
	elif g.scene==2:
		for n in 26:
			var at = Vector2(posmod(n*93-int(70*cos(TAU*f.time/g.rule.period)),480),58+n*6)
			c.draw_line(at,at+Vector2(26,3),Color("b5bfce88"))
	if g.curtain:
		var h = roundi(214*sin(PI*g.curtain/g.rule.curtain))
		for i in 24:
			c.tile(i*20,36,20,h,Color("61233f"))
			c.tile(i*20+3,36,8,h,Color("903552"))
			c.tile(i*20,36+h,20,3,Color("c4a06c"))

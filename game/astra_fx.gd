extends RefCounted
# Starlight: thin gold lines, four-pointed sparks and violet dust. "x" is fx.gd, "c" the scene, "s" the swing.

static var brush = preload("res://fx_brush.gd").new()
const GOLD = Color("ffe9a8")
const VIOLET = Color("b98cf5")
const ROSE = Color("f59ac1")
const WHITE = Color("fffaf0")
const NIGHT = Color("37276a")
const INK = Color("181d30")

static func spark(c,at,r,tone,turn=0.0):
	for i in 2:
		var d = Vector2.RIGHT.rotated(turn+i*PI/2)
		c.draw_colored_polygon(PackedVector2Array([at+d*r,at+d.orthogonal()*r*0.17,at-d*r,at-d.orthogonal()*r*0.17]),tone)

static func dust(x,at,count,dir=Vector2.UP):
	x.spray(at,dir,count,5,1.4,GOLD,"ember",34)
	x.spray(at,dir,count/2,7,1.0,VIOLET,"spark",20)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		"staff","warp":
			arc.call(4,-32,r,46,-2.6,3.1,18,GOLD)
			arc.call(2,-32,r*0.76,34,-2.4,2.9,9,VIOLET,0.2)
			if first: dust(x,o+Vector2(r*0.8*face,-20),12)
		"staff2","warp2":
			arc.call(4,-34,r,50,1.3,-3.1,18,GOLD)
			arc.call(2,-34,r*0.76,38,1.2,-2.9,9,VIOLET,0.2)
			if first: dust(x,o+Vector2(r*0.7*face,-52),12)
		"twirl":
			var lap = s.age*0.8
			for i in 3: x.sweep(c,o+Vector2(0,-18-i*12),Vector2(r*(0.5-i*0.05)*face,14-i*2),lap+i*2.1,4.2,1.0,0.0,(17.0-i*4)*(1-out),[GOLD,VIOLET,WHITE][i],fade)
			if live:
				for side in [-1,1]: dust(x,ground+Vector2(side*r*0.42,-12),3,Vector2(side,-0.6))
		"ray":
			for i in 3: line.call(16,-18,r,-18,[20,12,5][i]*(1+0.2*sin(s.age*2.0)),[VIOLET,GOLD,WHITE][i])
			for i in 6: spark(c,o+Vector2(face*(40+i*(r-40)/6.0),-18+7*sin(i*2.0+s.age)),(9-i)*fade,WHITE,s.age*0.3)
			if first: x.flare(o+Vector2(face*30,-20),80,GOLD,9)
		"meteor","meteor2":
			for i in 5: x.cut(c,Vector2(c.f.boss.target-70+(i-2)*10,ground.y-190),Vector2(c.f.boss.target+(i-2)*15,ground.y-6),(18-absi(i-2)*5)*(1-out),[VIOLET,ROSE,WHITE,GOLD,VIOLET][i],fade)
			if first:
				x.slam(Vector2(c.f.boss.target,ground.y),52,VIOLET)
				dust(x,Vector2(c.f.boss.target,ground.y),26)
				x.flare(Vector2(c.f.boss.target,ground.y-20),90,GOLD,9)
		"well","nova":
			var at = Vector2(c.f.boss.target if s.id=="well" else o.x,ground.y-48)
			for i in 3: x.sweep(c,at,Vector2.ONE*(r*(0.32 if s.id=="well" else 0.24)+i*16)*(0.7+out*0.5),i*1.3+s.age*0.3,5.4,1,out,(20-i*5)*(1-out),[VIOLET,GOLD,WHITE][i],fade)
			for i in 10:
				var ray = Vector2.RIGHT.rotated(i*TAU/10+0.2)
				x.cut(c,at+ray*18,at+ray*(r*0.45 if s.id=="well" else 190),9*(1-out),GOLD if i%2 else VIOLET,fade)
			if first:
				x.flare(at,150,WHITE,11)
				x.ring(at,110,GOLD,18,1.0,6)
				dust(x,at,34)
		"chart","chart2":
			if first: x.ring(o-Vector2(0,70),40,GOLD,14,1.0,4)
		"planets","fan","comet","starfall","nebula","beams":
			if first:
				var at = o+Vector2(face*18,-74)
				x.ring(at,42,GOLD,16,1.0,4)
				x.flare(at,70,VIOLET,10)
				dust(x,at,14)
		_: return false
	return true

# The constellation: faint while it is drawn, burning when it is done. The golden star asks to be cut.
static func chart(c,f):
	var g = f.boss
	var t = f.time
	var ready = 1-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var tone = preload("res://telegraph.gd").COLORS.purple
	var cut = g.severed()
	for i in g.stars.size()-1:
		var a = g.stars[i]
		var b = g.stars[i+1]
		var from = float(i)/(g.stars.size()-1)*0.45
		var u = clampf((ready-from)/0.2,0,1)
		if u<=0: continue
		var end = a.lerp(b,u)
		if cut:
			var gone = clampf((t-g.broken)/14.0,0,1)
			c.draw_line(a.lerp(b,gone*0.5),b.lerp(a,gone*0.5),Color(GOLD,1-gone),2)
			continue
		if g.warn:
			var near_ = preload("res://telegraph.gd").flash(g.warn)
			c.draw_line(a,end,Color(INK,0.6),5)
			c.draw_line(a,end,Color.WHITE if near_ else Color(tone,0.55+0.4*ready),3 if near_ else 2)
			for k in int(a.distance_to(end)/12):
				if (k+t/5)%3==0: c.draw_rect(Rect2((a+(end-a).normalized()*k*12).round()-Vector2.ONE,Vector2(3,3)),tone.lightened(0.5))
		elif g.active<12:
			var w = 1-g.active/12.0
			brush.streak(c,a,b,13*w,tone,0.9*w)
			c.draw_line(a,b,Color(Color.WHITE,w),3)
	for i in g.stars.size():
		if ready<float(i)/g.stars.size()*0.45: continue
		var at = g.stars[i].round()
		var mine = i==g.golden and not cut
		var r = (12+2*sin(t*0.25)) if mine else 7.0
		spark(c,at,r+2,INK,0.0)
		spark(c,at,r,Color("ffd24d") if mine else tone.lightened(0.55),0.0)
		c.draw_circle(at,2.5 if mine else 1.5,Color.WHITE)
		if mine: c.draw_arc(at,13+3*sin(t*0.12),t*0.06,t*0.06+4.4,18,Color("ffd24d"),2)

# Everything leans towards the dark before it bursts.
static func well(c,at,ready,t):
	c.draw_circle(at,10+17*ready,INK)
	c.draw_arc(at,12+18*ready,0,TAU,36,VIOLET,3)
	for i in 14:
		var u = fposmod(i*0.31+t*0.018,1.0)
		var a = i*TAU/14+u*2.4
		var p = at+Vector2(cos(a)*1.5,sin(a))*(96*(1-u)+14)
		var q = at+Vector2(cos(a+0.2)*1.5,sin(a+0.2))*(96*(1-u)+4)
		if p.y<230: c.draw_line(p,q,Color(GOLD if i%3==0 else VIOLET,u*0.9),2)

static func falling(c,at,ready,t):
	var top = at+Vector2(-86,-206).lerp(Vector2(-10,-60),ready*ready)
	for i in 4: brush.cloud(c,top+Vector2(-i*8,-i*18),Vector2.ONE*(34-i*5),[GOLD,ROSE,VIOLET,NIGHT][i],0.75-i*0.13)
	c.draw_circle(top,8+4*ready,INK)
	c.draw_circle(top,6+4*ready,ROSE)
	c.draw_circle(top+Vector2(2,2),3+2*ready,WHITE)

static func flying(c,item,tick,tone):
	var at = item.rect.get_center()
	var v = item.velocity
	var r = item.rect.size.x/2
	match item.data.look:
		"star":
			brush.streak(c,at-v*6,at,r,tone,0.65)
			spark(c,at,r+4,INK,tick*0.12)
			spark(c,at,r+2.5,tone,tick*0.12)
			c.draw_circle(at,r*0.45,Color.WHITE)
		"planet":
			brush.cloud(c,at,Vector2.ONE*r*4,tone,0.5)
			c.draw_circle(at,r+1.5,INK)
			c.draw_circle(at,r,tone)
			c.draw_circle(at-Vector2(1.5,1.5),r*0.45,tone.lightened(0.6))
			c.draw_set_transform(at,0.5,Vector2(1,0.3))
			c.draw_arc(Vector2.ZERO,r+4,0,TAU,24,WHITE,2)
			c.draw_set_transform(Vector2.ZERO)
		"comet":
			for i in 5: brush.cloud(c,at-v*(2+i*3),Vector2.ONE*(r*3.2-i*4),tone if i<3 else ROSE,0.6-i*0.1)
			brush.streak(c,at-v*13,at,r*1.3,tone,0.9)
			spark(c,at,r+6,INK,tick*0.05)
			spark(c,at,r+4,tone,tick*0.05)
			c.draw_circle(at,r*0.55,Color.WHITE)

# A shaft of starlight.
static func beam(c,r,tone,age):
	var k = 1-age/14.0
	for i in 3: c.draw_rect(r.grow_individual(-i*4,0,-i*4,0),Color([tone,tone.lightened(0.4),Color.WHITE][i],[0.4,0.6,0.9][i]*k))
	for i in 7: spark(c,Vector2(r.position.x+r.size.x*fposmod(i*0.37,1),r.position.y+r.size.y*fposmod(i*0.21+age*0.06,1)),6*k,WHITE)

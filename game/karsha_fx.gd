extends RefCounted

static var brush = preload("res://fx_brush.gd").new()
# Sand, stone and acid. "x" is fx.gd, "c" the scene, "s" the swing.

const SAND = Color("e0ab6a")
const PALE = Color("ffe9bd")
const DEEP = Color("94643f")
const STONE = Color("a5917f")
const ACID = Color("c9e86a")
const INK = Color("181d30")

static func eruption(x,at,size):
	x.slam(at,size,SAND)
	x.marks[-1].c = SAND
	x.spray(at,Vector2.UP,int(size*0.7),11,0.5,SAND,"chip",40)
	x.spray(at,Vector2.UP,int(size*0.4),7,0.9,PALE,"smoke",34)
	x.ring(at-Vector2(0,10),size*1.2,PALE,14,0.5,5)

static func paint(x,c,s,_arc,_line,first,_live,ground,r,face,o,fade,out):
	var g = c.f.boss
	if first: s.at = Vector2(g.target,ground.y)
	var at = s.get("at",ground)
	match s.id:
		"burst","burst2","jaws","arch":
			for i in 7:
				var u = (i-3)/3.0
				x.cut(c,at+Vector2(u*r*0.34,0),at+Vector2(u*r*(0.55+out*0.2),-118+absf(u)*46),[6,10,15,20,15,10,6][i]*(1-out),[DEEP,SAND,PALE,SAND,PALE,SAND,DEEP][i],fade)
			x.sweep(c,at-Vector2(0,4),Vector2(r*0.7,13),PI,PI,1,out,18*(1-out),PALE,fade)
			if first: eruption(x,at,64 if s.id=="jaws" else 50)
		"bite","bite2":
			for k in [-1,1]:
				x.sweep(c,o+Vector2(face*r*0.62,-28),Vector2(face*34,30),k*2.3,-k*2.0,1,out,15*(1-out),PALE if k>0 else SAND,fade)
			if first:
				x.ring(o+Vector2(face*r*0.8,-26),30,PALE,12,1.0,4)
				x.spray(o+Vector2(face*r*0.8,-24),Vector2(face,-0.3),16,7,0.8,SAND)
		"tail","tail2":
			x.sweep(c,at-Vector2(0,6),Vector2(r*0.5,96),-2.6,2.5,1,out,24*(1-out),SAND,fade)
			x.sweep(c,at-Vector2(0,6),Vector2(r*0.4,74),-2.5,2.4,1,out,10*(1-out),PALE,fade)
			if first: eruption(x,at,36)
		"coil":
			for k in 3:
				x.sweep(c,at-Vector2(0,16+k*18),Vector2(r*(0.52-out*0.2),12),k*1.3,5.0,1,out,12*(1-out),[SAND,PALE,DEEP][k],fade)
			if first:
				x.ring(at-Vector2(0,28),50,PALE,12,1.0,5)
				for side in [-1,1]: x.spray(at+Vector2(side*44,-20),Vector2(-side,-0.2),10,6,0.5,SAND,"chip",26)
		"tremor":
			x.sweep(c,Vector2(g.pos.x,ground.y-5),Vector2(260,11),PI,PI,1,out,15*(1-out),PALE,fade)
			if first:
				for i in 16: x.spray(Vector2(15+i*30,ground.y),Vector2.UP,4,6,0.4,SAND if i%2 else PALE,"chip" if i%2 else "smoke",26)
		"wave":
			if first: eruption(x,ground,30)
		"spit","rubble","pit":
			if first: x.spray(g.mouth(c.f),Vector2(face,-0.4),14,6,0.6,ACID if s.id=="spit" else SAND,"ember",24)
		_: return false
	return true

# A low mound that runs where she swims.
static func ripple(canvas,at,width,c,tick):
	for k in 3:
		var w = width*(0.5+k*0.22)+3*sin(tick*0.3+k)
		canvas.draw_set_transform(at+Vector2(0,1),0,Vector2(1,0.16))
		canvas.draw_arc(Vector2.ZERO,w*0.5,0,TAU,30,Color(c,0.95-k*0.28),4-k)
		canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_rect(Rect2(at.x-width/2,at.y-3,width,3),Color(c,0.45+0.25*sin(tick*0.35)))
	for i in 5:
		var age = posmod(tick*2+i*9,36)/36.0
		canvas.draw_rect(Rect2((at+Vector2((i-2)*13,-4-age*20)).round(),Vector2(2,2)),Color(PALE,1-age))

# The ant-lion's funnel: rings of sand sliding to the middle.
static func funnel(canvas,at,ready,tick,c):
	canvas.draw_set_transform(at+Vector2(0,6),0,Vector2(1,0.09))
	for i in 7:
		var r = 236*ready*(1-fposmod(i/7.0+tick*0.006,1.0))
		if r>6: canvas.draw_arc(Vector2.ZERO,r,0,TAU,48,Color(c,0.75),9)
	canvas.draw_circle(Vector2.ZERO,44*ready,Color(INK,0.8))
	canvas.draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		for i in 4:
			var x = at.x+side*(60+i*44-fposmod(tick*0.8,44))
			canvas.draw_polyline(PackedVector2Array([Vector2(x+side*6,at.y-9),Vector2(x,at.y-5),Vector2(x+side*6,at.y-1)]),Color(c,0.9*ready),2)

static func path(canvas,from,to,ready,tick):
	var last = from
	var high = from.lerp(to,0.5)-Vector2(0,90)
	for i in range(1,int(20*ready)+1):
		var p = from.bezier_interpolate(high,high,to,i/20.0)
		if (i+tick/4)%3: canvas.draw_line(last,p,Color(PALE,0.8),2)
		last = p

static func flying(canvas,item,tick,c):
	var at = item.rect.get_center()
	var v = item.velocity
	var r = item.rect.size.x/2
	match item.data.look:
		"dune":
			# A rolling crest of sand with the warning colour on its lip.
			var f = signf(v.x)
			var low = item.rect.end.y+1
			brush.cloud(canvas,at-Vector2(f*17,0),Vector2(82,46),SAND,0.8)
			for k in [[3.0,INK],[0.0,DEEP],[-3.0,SAND]]:
				var crest = PackedVector2Array([Vector2(at.x-f*(34+k[0]),low)])
				for i in 8:
					var u = i/7.0
					crest.append(Vector2(at.x+f*lerpf(-28,14+k[0],u),low-1-(item.rect.size.y+4+k[0])*pow(sin(u*PI*0.62),1.4)))
				crest.append(Vector2(at.x+f*(20+k[0]),low-item.rect.size.y*0.5))
				crest.append(Vector2(at.x+f*(10+k[0]),low))
				canvas.draw_colored_polygon(crest,k[1])
			canvas.draw_arc(Vector2(at.x+f*4,low-10),16,-PI/2-f*0.9,-PI/2+f*1.2,12,c,3)
			canvas.draw_arc(Vector2(at.x+f*4,low-11),16,-PI/2-f*0.5,-PI/2+f*1.0,12,Color.WHITE,1)
			for i in 5: canvas.draw_rect(Rect2(Vector2(at.x-f*(10+i*8),low-8-posmod(tick*2+i*11,22)).round(),Vector2(2,2)),Color(PALE,0.7))
		"acid":
			brush.streak(canvas,at-v*7,at,r*1.4,c,0.68)
			canvas.draw_circle(at,r+1.5,INK)
			canvas.draw_circle(at,r,c)
			canvas.draw_circle(at+Vector2(-r*0.25,-r*0.3),r*0.45,Color.WHITE)
			for i in 3: canvas.draw_circle(at+Vector2.RIGHT.rotated(tick*0.3+i*2.1)*r*0.9,r*0.3,c)
		"stone":
			var rock = PackedVector2Array()
			for i in 7: rock.append(at+Vector2.RIGHT.rotated(tick*0.09+i*TAU/7)*(r+1)*(0.85+0.25*((i*5)%3)/2.0))
			canvas.draw_colored_polygon(rock,INK)
			canvas.draw_colored_polygon(PackedVector2Array(Array(rock).map(func(p): return at+(p-at)*0.8)),STONE)
			rock.append(rock[0])
			canvas.draw_polyline(rock,c,2)
			for i in 3: canvas.draw_line(at-Vector2(i*5-5,r+3),at-Vector2(i*5-5,r+12),Color(c,0.5),1)

static func gimmick(c,f):
	var g = f.boss
	if not g.belly: return
	c.tile(0,0,480,270,Color("230f22"))
	for side in [-1,1]:
		for n in 48:
			var h = roundi(35+12*sin(n*0.62+f.time*0.09)+8*cos(n*1.42))
			var y = 56 if side<0 else 220-h
			c.tile(n*10,y,10,h,Color("652539"))
			c.tile(n*10+1,y,3,h,Color("833046"))
			c.tile(n*10,y+(h-5 if side<0 else 0),10,5,Color("a53d46"))
		for i in 12:
			var p = Vector2(240+side*(100+i*12),136)
			var h = roundi(58+13*cos(i*0.7+f.time*0.06))
			c.tile(p.x-6,p.y-h,12,h*2,Color("39152a"))
			for k in [-1,1]:
				c.tile(p.x-5,p.y+k*h,10,8,Color("8e3345"))
	var x = 265+roundi(5*sin(f.time*0.18))
	for i in 14:
		var w = 31-absi(i-7)*3
		c.tile(x-w-7,103+i*5,2*w+14,5,Color("9c2d42"))
		c.tile(x-w,103+i*5,2*w,5,Color("ffac81") if f.time-g.pulse<4 else Color("e44538"))
	for i in g.blows:
		var dir = Vector2.RIGHT.rotated(i*2.4)
		var edge = Vector2(x,138)+dir*24
		var bend = edge-dir.rotated(0.4)*10
		c.draw_line(edge,bend,Color("742439"),2)
		c.draw_line(bend,bend-dir.rotated(-0.45)*9,Color("742439"),2)
	c.halo(Vector2(x,138),Color("ec4b34"),42)
	c.hero.paint(c,Vector2(208,162),1,Color.WHITE)
	c.tile(150,188,180*g.belly/g.rule.duration,4,Color("efaf80"))
	c.draw_string(c.TEXT,Vector2(141,82),"약공격 · 강공격 연타   %d / %d" % [g.blows,g.rule.hits],HORIZONTAL_ALIGNMENT_LEFT,-1,12,c.GOLD)

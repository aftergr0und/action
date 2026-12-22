extends RefCounted
# Splinters of ice, frozen breath and the white storm. "x" is fx.gd, "c" the scene, "s" the swing.

static var brush = preload("res://fx_brush.gd").new()
const FROST = Color("cfeeff")
const WHITE = Color("fafeff")
const DEEP = Color("4aa3cf")
const NIGHT = Color("1f3e63")
const INK = Color("181d30")

static func shards(x,at,count,dir=Vector2.UP):
	x.spray(at,dir,count,8,0.8,FROST,"chip",34)
	x.spray(at,dir,count/2,5,1.1,WHITE,"smoke",28)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		"bite":
			for k in [-1,1]: x.sweep(c,o+Vector2(face*(r*0.62+20),-30),Vector2(face*34,28),k*2.2,-k*1.9,1,out,14*(1-out),WHITE if k>0 else FROST,fade)
			if first:
				x.ring(o+Vector2(face*(r*0.7+20),-28),30,FROST,12,1.0,4)
				shards(x,o+Vector2(face*(r*0.7+20),-26),14,Vector2(face,-0.4))
		"claw":
			for i in 3: arc.call(18+i*8,-34,r*0.85,48,-2.5+i*0.1,2.9,15-i*3,[WHITE,FROST,DEEP][i],i*0.08)
			if first: shards(x,o+Vector2(face*r*0.8,-14),12)
		"claw2":
			for i in 3: arc.call(18+i*8,-34,r*0.85,52,1.3-i*0.1,-2.9,15-i*3,[WHITE,FROST,DEEP][i],i*0.08)
			if first: shards(x,o+Vector2(face*r*0.7,-50),12)
		"tail":
			var lap = s.age*0.6
			for i in 3: x.sweep(c,o+Vector2(0,-10-i*7),Vector2(r*(0.52-i*0.05)*face,13-i*2),lap+i*1.9,3.6,1.0,0.0,(20.0-i*5)*(1-out),[FROST,WHITE,DEEP][i],fade)
			if live:
				for side in [-1,1]: x.spray(ground+Vector2(side*r*0.42,-3),Vector2(side,-0.7),3,6,0.5,FROST,"chip",24)
		"breath":
			# A rolling cone of frost that widens along the floor.
			var from = o+Vector2(face*42,-46)
			for i in 9:
				var u = (i+fposmod(s.age*0.35,1.0))/9.0
				var at = from+Vector2(face*(r-40)*u,28*u+4*sin(s.age*0.7+i*2))
				brush.cloud(c,at,Vector2(1.5,1)*(16+46*u),DEEP if i%3==0 else FROST,0.85*(1-out)*(1-u*0.45))
			for i in 5: x.cut(c,from,from+Vector2(face*(r-30),(i-1)*14+3*sin(s.age+i)),(9-i)*(1-out),WHITE if i%2 else FROST,fade)
			if live: x.spray(from,Vector2(face,0.35),5,12,0.35,WHITE,"chip",20)
		"dive","dive2":
			for i in 5: x.cut(c,ground+Vector2((i-2)*20-face*46,-104),ground+Vector2((i-2)*17,-4),(15-absi(i-2)*4)*(1-out),WHITE if i%2==0 else DEEP,fade)
			if first:
				x.slam(ground,54,FROST)
				shards(x,ground,30)
		"icicles","spikes","shards","shards2","orb":
			if first:
				var at = o+Vector2(face*52,-64)
				x.ring(at,38,FROST,15,1.0,4)
				x.flare(at,64,FROST,9)
				shards(x,at,12,Vector2(face,-0.3))
		"gust":
			for i in 3: x.sweep(c,o-Vector2(0,34),Vector2((44+i*20)*face,40-i*8),-2.6,5.2,1,out,(18-i*5)*(1-out),[WHITE,FROST,DEEP][i],fade)
			if first:
				for side in [-1,1]: x.spray(ground,Vector2(side,-0.25),14,8,0.3,WHITE,"smoke",28)
		"pool":
			if first: x.spray(o+Vector2(face*50,-30),Vector2(face,0.6),20,7,0.5,FROST,"smoke",28)
		"stomp":
			x.sweep(c,Vector2(ground.x,ground.y-4),Vector2(260,12),PI,PI,1,out,16*(1-out),WHITE,fade)
			if first:
				x.slam(ground,60,FROST)
				for i in 16: x.spray(Vector2(15+i*30,ground.y),Vector2.UP,3,6,0.4,FROST if i%2 else WHITE,"chip",26)
		"blizzard":
			var push = -signf(c.f.boss.pos.x-240)
			for i in 26:
				var y = 44+fposmod(i*61.0,184)
				var at = fposmod(i*97.0+s.age*34*push,560)-40
				x.cut(c,Vector2(at,y),Vector2(at+push*(60+i%4*22),y+6),(4+i%3*3)*fade,WHITE if i%3 else FROST,0.85*fade)
			for i in 8: brush.cloud(c,Vector2(fposmod(i*71.0+s.age*18*push,520)-20,70+i*19),Vector2(150,70),FROST,0.5*fade)
			if first:
				x.flare(Vector2(240,140),260,WHITE,12)
				for i in 10: shards(x,Vector2(24+i*48,ground.y),5)
		_: return false
	return true

static func crystal(c,at,dir,long,wide,tone):
	var n = dir.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at+dir*(long+2),at+n*(wide+1.5),at-dir*(long*0.7+2),at-n*(wide+1.5)]),INK)
	c.draw_colored_polygon(PackedVector2Array([at+dir*long,at+n*wide,at-dir*long*0.7,at-n*wide]),tone)
	c.draw_colored_polygon(PackedVector2Array([at+dir*long,at+n*wide*0.2,at-dir*long*0.6,at-n*wide]),tone.lerp(Color.WHITE,0.6))

static func flying(c,item,tick,tone):
	var at = item.rect.get_center()
	var v = item.velocity
	var r = item.rect.size.x/2
	match item.data.look:
		"icicle":
			brush.streak(c,at-v*5,at,r,tone,0.6)
			crystal(c,at,Vector2.DOWN,r*2.1,r*0.75,tone)
		"shard":
			var dir = v.normalized()
			brush.streak(c,at-v*4,at,r,tone,0.6)
			crystal(c,at,dir,r*1.9,r*0.7,tone)
		"frost":
			# A wall of driven snow with the warning colour in front.
			var way = signf(v.x)
			var low = item.rect.end.y
			for i in 6: brush.cloud(c,Vector2(at.x-way*i*8,at.y+sin(tick*0.4+i)*6),Vector2(34,item.rect.size.y*1.25-i*3),FROST,0.6-i*0.08)
			for i in 4:
				var y = low-4-i*item.rect.size.y/4.0
				crystal(c,Vector2(at.x+way*(4-absi(i-1)*3),y-3),Vector2(way,-0.35).normalized(),12,4,tone)
		"snow":
			for i in 5:
				var a = tick*0.09+i*TAU/5
				crystal(c,at+Vector2.RIGHT.rotated(a)*r*0.8,Vector2.RIGHT.rotated(a),r*0.9,3,tone)
			c.draw_circle(at,r*0.72,INK)
			c.draw_circle(at,r*0.6,tone)
			c.draw_circle(at-Vector2(2,2),r*0.28,Color.WHITE)

# Ice breaks out of the floor.
static func spikes(c,r,tone,age):
	var up = 1-0.55*maxf(0,4-age)/4
	for i in 5:
		var x = r.position.x+r.size.x*(0.1+0.2*i)
		var high = r.size.y*[0.55,0.85,1.0,0.8,0.5][i]*up
		var lean = (i-2)*5
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-7,r.end.y),Vector2(x+lean,r.end.y-high-3),Vector2(x+7,r.end.y)]),INK)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-5,r.end.y),Vector2(x+lean,r.end.y-high),Vector2(x+5,r.end.y)]),tone)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-5,r.end.y),Vector2(x+lean,r.end.y-high),Vector2(x-1,r.end.y)]),FROST)

# The pillars she raises before the white storm, and the calm behind them.
static func pillars(c,f):
	var g = f.boss
	var low = f.cfg.floor
	for p in g.ice:
		var age = f.time-p.born
		if p.broken>=0:
			if f.time-p.broken==0: shards(c.fx,Vector2(p.x,low-30),24)
			if f.time-p.broken>8: continue
		var up = smoothstep(0,16,age)
		if g.id=="blizzard":
			var lee = g.shade_of(p)
			var half = (g.rule.shade[1]-g.rule.shade[0])/2.0
			var beat_ = 0.5+0.5*sin(f.time*0.18)
			c.draw_rect(Rect2(lee-half,low-2,half*2,3),Color("7dffd0",0.55+0.35*beat_))
			for i in 3: c.draw_line(Vector2(lee-half+4+i*14,low-5),Vector2(lee-half+9+i*14,low-10-3*beat_),Color("7dffd0",0.5),2)
		for k in [[-13,46,6],[12,58,7],[0,88,11]]:
			var foot = Vector2(p.x+k[0],low+1)
			var top = foot-Vector2(-k[0]*0.35,k[1]*up)
			var w = k[2]
			# While it only just breaks the floor its outline would fold over itself and cannot be filled.
			var rise = k[1]*up
			if rise>8: c.draw_colored_polygon(PackedVector2Array([foot+Vector2(-w-2,0),top+Vector2(-w*0.6-1,8),top-Vector2(0,3),top+Vector2(w*0.6+1,8),foot+Vector2(w+2,0)]),INK)
			if rise>9: c.draw_colored_polygon(PackedVector2Array([foot+Vector2(-w,0),top+Vector2(-w*0.6,9),top,top+Vector2(w*0.6,9),foot+Vector2(w,0)]),Color("5fa9cf"))
			if rise>12: c.draw_colored_polygon(PackedVector2Array([foot+Vector2(-w,0),top+Vector2(-w*0.6,9),top,top+Vector2(-w*0.05,12),foot+Vector2(-w*0.1,0)]),Color("b5e6f7"))
			c.draw_line(top+Vector2(-w*0.3,10),foot+Vector2(-w*0.5,-6),WHITE,1)

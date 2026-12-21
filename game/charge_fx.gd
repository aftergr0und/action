extends RefCounted
# Charge gauntlets: arcs of current, pistons and shock fronts. "x" is fx.gd, "c" the scene, "s" the swing.

const VOLT = Color("9ff4ff")
const PALE = Color("e6fdff")
const WHITE = Color("fbffff")
const DEEP = Color("3f8fa6")
const HOT = Color("ff9a52")
const EMBER = Color("b5552e")
const INK = Color("181d30")
const STONE = Color("8a7f86")

# Attenuate bends at both contacts so moving arcs stay anchored.
static func bolt(c,a,b,wild,width,tint,alpha,t):
	if alpha<=0.02: return
	var distance = a.distance_to(b)
	if distance<1: return
	if distance<40:
		c.art.streak(c,a,b,width*2.2,tint,alpha)
		return
	var path = PackedVector2Array([a])
	var side = (b-a).normalized().orthogonal()
	var n = clampi(ceili(distance/10),6,22)
	var phase = t*0.33+a.x*0.03
	for i in range(1,n):
		var u = float(i)/n
		var bend = sin(i*1.41+phase)+0.48*sin(i*3.67-phase*1.2)
		var point = a.lerp(b,u)+side*bend*wild*sin(PI*u)*0.74
		path.append(point)
		if width>=3 and i==n/2:
			c.art.streak(c,point,point+(b-a)*0.18+side*signf(bend)*wild*1.6,3,tint,alpha*0.72)
	path.append(b)
	c.art.ribbon(c,path,width*2.2,tint,WHITE,alpha)
	c.draw_polyline(path,Color(tint,alpha*0.86),maxf(1,width*0.56))
	c.draw_polyline(path,Color(WHITE,alpha*0.88),1)

# Square sparks and a small ring where a light jab lands.
static func tap(x,c,s,at,go,out,fade,first):
	x.cut(c,at-go*26,at+go*8,7*(1-out),VOLT,fade)
	x.cut(c,at-go*18,at+go*11,3*(1-out),WHITE,fade)
	for side in [-1,1]: bolt(c,at,at+Vector2(go.x*(10+s.age*2),side*(9+s.age*2)),3,1.4,VOLT,fade*(1-out),s.age)
	if first:
		x.ring(at+go*4,15,VOLT,7,1.0,2)
		x.spray(at,go,4,5,0.8,VOLT)

# The pressure thrown forward when cells burn: power is the number of cells.
static func burst(x,c,s,at,go,r,power,out,fade,first):
	var tone = HOT if power>2 else VOLT
	x.cut(c,at-go*16,at+go*r,(20+power*9)*(1-out),VOLT,fade)
	x.cut(c,at-go*8,at+go*r*0.9,(8+power*4)*(1-out),WHITE,fade)
	for i in 2+power:
		var mid = at+go*(r*(i+1)/(2.0+power)+s.age*2)
		x.sweep(c,mid,Vector2(6+i*2+s.age*0.6,15+power*6+i*5+s.age),-1.5,3.0,1,out*0.8,6+power,[WHITE,VOLT,PALE,tone][i%4],fade,go.angle())
	for i in 2+power:
		var to = at+go.rotated((i-(1+power)*0.5)*0.35)*(r*1.1+s.age*2)
		bolt(c,at,to,6,2,VOLT if i%2 else PALE,fade*(1-out),s.age+i*3)
	if first:
		x.ring(at+go*8,26+power*16,WHITE,10+power*2,1.0,3+power)
		x.flare(at+go*10,34+power*18,tone,7+power)
		x.spray(at,go,10+power*7,8+power*2,0.6,VOLT,"spark",20)
		# Steam out of the back of the cuff.
		x.spray(at-go*22,-go+Vector2(0,-0.4),5+power*3,4,0.5,PALE,"smoke",20)

static func dome(x,c,s,ground,r,out,fade,first,tone):
	var grow = minf(1,s.age/5.0+0.3)
	for i in 3: x.sweep(c,ground,Vector2(r*grow*(1-i*0.17),r*0.8*grow*(1-i*0.15)),PI,PI,1,0,(26-i*8)*(1-out),[tone,WHITE,VOLT][i],fade)
	for i in 9:
		var dir = Vector2.LEFT.rotated(PI*i/8.0)
		bolt(c,ground+dir*12,ground+dir*r*grow*(0.8+0.25*(i%2)),9,3,VOLT if i%3 else tone,fade*(1-out*0.8),s.age+i*5)
	for side in [-1,1]:
		for i in 4:
			var far = (22+i*25)*grow
			x.cut(c,ground+Vector2(side*far,3),ground+Vector2(side*(far+14),-74+i*15),15*(1-out),[WHITE,VOLT,tone,VOLT][i],fade)
	if first:
		x.slam(ground,78,VOLT)
		x.marks[-1].c = tone
		for i in 3: x.ring(ground,r*0.7+i*38,[WHITE,VOLT,tone][i],15+i*5,0.24,7-i)
		x.ring(ground-Vector2(0,20),r,WHITE,16,1.0,5)
		x.flare(ground-Vector2(0,22),r*1.25,tone,11)
		x.spray(ground,Vector2.UP,34,11,1.2,VOLT)
		x.spray(ground,Vector2.UP,16,8,0.9,STONE,"chip",34)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var go = Vector2(face,0)
	var ahead = o+Vector2((r-8)*face,-27)
	match s.id:
		"e1": tap(x,c,s,ahead+Vector2(0,-3),go,out,fade,first)
		"e2": tap(x,c,s,ahead,go,out,fade,first)
		"e3": tap(x,c,s,ahead+Vector2(0,7),go.rotated(0.15*face),out,fade,first)
		"e4":
			arc.call(0,-30,r*0.9,24,1.7,-2.6,10,VOLT)
			tap(x,c,s,ahead+Vector2(0,-7),go.rotated(-0.3*face),out,fade,first)
		"flick":
			if live and s.age%4==0:
				var at = c.f.p+Vector2((r-6)*face,-20+(s.age%3)*4)
				x.ring(at,15,VOLT,7,1.0,2)
				x.spray(at,go,4,5,0.8,VOLT)
			for i in 3: x.cut(c,c.f.p+Vector2(8*face,-28+i*7),c.f.p+Vector2((r-(s.age+i)%3*7)*face,-25+i*7),4*(1-out),WHITE if i==1 else VOLT,fade)
		"cuff":
			arc.call(0,-28,r,17,-2.4,2.9,13,DEEP)
			arc.call(0,-28,r*0.8,13,-2.2,2.6,5,PALE)
		"jet","bodyblow","tackle":
			var at = o+Vector2(24*face,-16 if s.id=="bodyblow" else -25)
			for i in 3: x.cut(c,at+Vector2(-face*(44+i*7),i*6-6),at+Vector2(10*face,i*6-6),4*(1-out),VOLT,fade)
			tap(x,c,s,at,go,out,fade,first)
		"hammerfall","rebound":
			var at = c.f.p+Vector2(12*face,-8)
			burst(x,c,s,at,Vector2.DOWN,28,1,out,fade,first)
		"reactor_blast":
			var center = o+Vector2(26*face,-24)
			for i in 3:
				var radius = r*(0.44+i*0.18+0.22*out)
				x.sweep(c,ground,Vector2(radius,radius*0.76),PI,PI,1,0,(9-i*2)*(1-out),HOT,fade)
			burst(x,c,s,center,go,r-20,4,out,fade*0.7,first)
			if first:
				x.slam(ground,78,HOT)
				for i in 2: x.ring(ground,r+i*40,HOT,18+i*4,0.3,5-i)
		"piston","jolt":
			burst(x,c,s,o+Vector2(26*face,-25),go,r-18,1,out,fade,first)
		"cannon":
			burst(x,c,s,o+Vector2(26*face,-25),go,r-14,2,out,fade,first)
			for side in [-1,1]: x.cut(c,o+Vector2(30*face,-25+side*6),o+Vector2((r+14)*face,-25+side*(24+s.age)),7*(1-out),VOLT,fade)
		"nova","crater":
			var at = ground+Vector2(17*face,0) if s.id=="nova" else ground
			dome(x,c,s,at,r,out,fade,first,HOT)
		"surge":
			x.sweep(c,o-Vector2(0,26),Vector2(r*0.9,r*0.75),s.age*0.3,TAU*0.9,1,out*0.5,14*(1-out),VOLT,fade)
			for i in 8:
				var dir = Vector2.RIGHT.rotated(i*TAU/8+0.3)
				bolt(c,o-Vector2(0,26)+dir*10,o-Vector2(0,26)+dir*r,7,2,VOLT if i%2 else WHITE,fade*(1-out),s.age+i*4)
			if first:
				x.ring(o-Vector2(0,26),r,WHITE,13)
				x.flare(o-Vector2(0,26),72,VOLT,9)
		"volley":
			var beat = 10
			var n = int(s.age/beat)
			var t = fposmod(s.age/float(beat),1.0)
			var at = c.f.p+Vector2(24*face,[-27,-22,-31][mini(n,2)])
			if s.age<s.active:
				burst(x,c,{"age":t*8},at,go,r-12+n*8,mini(n,2),t,fade*0.7,false)
		"siphon":
			var at = c.f.p+Vector2(34*face,-30)
			if s.age<s.active:
				for i in 3:
					var pull = 1-fposmod(s.age*0.05+i/3.0,1.0)
					x.sweep(c,at+go*pull*26,Vector2(7+pull*9,12+pull*26),-1.7,3.4,1,0,5,[VOLT,WHITE,DEEP][i],fade*(1-pull)*1.4,go.angle())
				for i in 4:
					var from = at+go.rotated((i-1.5)*0.5)*(50+6*sin(s.age+i))
					bolt(c,from,at,6,1.4,VOLT,fade*0.8,s.age+i*3)
				c.halo(at,VOLT,16+3*sin(s.age*0.5))
			if first: x.ring(at,34,VOLT,10)
		"overdrive":
			dome(x,c,s,ground,r,out,fade,first,HOT)
			for i in 5: x.cut(c,ground+Vector2((i-2)*13,6),ground+Vector2((i-2)*21,-150+absi(i-2)*24),[6,11,24,11,6][i]*(1-out),[VOLT,HOT,WHITE,HOT,VOLT][i],fade)
		_: return false
	return true

static func state(c,f,w):
	var hero = c.hero
	var near = hero.world(f.p,f.face,hero.grip)
	var far = hero.world(f.p,f.face,hero.off)
	var mid = f.p-Vector2(0,24)
	var n = w.level
	var age = f.time-w.vent_at
	if age<20:
		if age==0:
			c.fx.ring(mid,44,HOT,12,1.0,5)
			c.fx.spray(mid,Vector2.UP,18,8,0.8,HOT,"spark",18)
		if age%3==0: c.fx.spray(near,Vector2.UP,2,3,0.5,STONE,"smoke",22)
	if w.surging():
		var left = minf(1,(w.surge_until-f.time)/40.0)
		c.halo(mid,VOLT,30+4*sin(f.time*0.35))
		for i in 3:
			var a = f.time*0.16+i*TAU/3
			bolt(c,mid+Vector2(cos(a)*20,sin(a)*24),mid+Vector2(cos(a+1.4)*20,sin(a+1.4)*24),4,1.5,VOLT,0.9*left,f.time+i)
	if not w.charging and not n: return
	var pulse = sin(f.time*0.35)
	c.halo(mid,HOT*(0.25+0.16*n),10+6*n+pulse)
	for hand in [near,far]:
		c.halo(hand,HOT*0.72,6+n*4+pulse)
		if n>=2:
			var ray = Vector2.RIGHT.rotated(f.time*0.26+hand.x)
			bolt(c,hand,hand+ray*(6+n*3),3,1.2,HOT,0.8,f.time)
		if w.perfect():
			var radius = 11+8*(1.0-w.hot/w.config.limit)
			c.draw_arc(hand,radius,0,TAU,24,HOT,2)
	for i in 4:
		var pos = near+Vector2((i*4-8)*f.face,-6)
		c.draw_rect(Rect2(pos-Vector2.ONE,Vector2(5,8)),INK)
		c.draw_rect(Rect2(pos,Vector2(3,6)),Color("ff793b") if i<n else INK)
	if w.perfect():
		for side in [-1,1]:
			var tip = mid+Vector2(side*25,0)
			c.draw_polyline(PackedVector2Array([tip+Vector2(side*6,-6),tip,tip+Vector2(side*6,6)]),HOT,3)
	elif n==4 and w.armed!="overdrive" and f.time%4==0:
		c.fx.spray(near,Vector2.UP,2,2.5,0.5,HOT,"smoke",18)

static func impact(a,c,at,dir,k,alpha):
	a.cloud(c,at,Vector2.ONE*40*k,VOLT,alpha*0.75)
	for i in 5:
		var to = at+dir.rotated((i-2)*0.65)*(30+6*(i%2))*k
		bolt(c,at,to,4*k,1.8*k,VOLT if i%2 else WHITE,alpha,i*3)
	a.streak(c,at-dir*20*k,at+dir*18*k,5*k,WHITE,alpha)

static func climax(a,c,s,q,ground,alpha,k,u):
	var face = s.face
	var go = Vector2(face,0)
	match int(s.id)%4:
		0:
			for i in 3: a.arc(c,q,Vector2(60+i*34,52+i*28)*k,s.age*0.2*(1-i%2*2)+i,4.8,k,u*0.5,16-i*3,[WHITE,VOLT,DEEP][i],alpha)
			for i in 9:
				var dir = Vector2.RIGHT.rotated(i*TAU/9+0.14)
				bolt(c,q+dir*24,q+dir*(120+i%3*26)*k,11,4,VOLT if i%3 else PALE,alpha*(1-smoothstep(0.12,0.62,u)),s.age+i*5)
			for i in 3:
				var v = smoothstep(8+i*3,34+i*3,s.age)
				var at = q+Vector2((i-1)*34,-84*k)*(1-v)
				var r = Vector2(5,10)*k
				a.cloud(c,at,Vector2(31,40),DEEP,alpha)
				a.arc(c,at,r,s.age*0.11+i,5.9,1,0,4,VOLT,alpha)
				a.streak(c,at-Vector2(0,10),at+Vector2(0,10),6,VOLT,alpha)
		1:
			for i in 7:
				var dir = go.rotated((i-3)*0.2)
				a.pass_cut(c,q-dir*46,q+dir*(210-absi(i-3)*22),s.age+3-absi(i-3)*2,28,22-absi(i-3)*5,[VOLT,WHITE,DEEP][i%3],alpha)
				bolt(c,q+dir*26,q+dir*(230-absi(i-3)*20)*k,10,3,VOLT if i%2 else PALE,alpha*(1-smoothstep(0.1,0.55,u)),s.age+i*7)
			for i in 3:
				var t = (s.age+3-i*6)/32.0
				if t<=0 or t>=1: continue
				a.arc(c,q+go*(16+202*t),Vector2(15+i*7,50+i*22)*k,-1.6,3.2,1,t*0.5,15-i*3,[WHITE,VOLT,HOT][i],alpha*sin(t*PI),0.0 if face>0 else PI)
		2:
			for i in 10:
				var dir = Vector2.RIGHT.rotated(i*TAU/10+0.2)
				bolt(c,q+dir*(174-138*smoothstep(0,0.68,u)),q+dir*12,12,4,VOLT if i%2 else WHITE,alpha,s.age+i*4)
			for i in 3: a.arc(c,q,Vector2(112-i*30,96-i*26)*(1.36-1.2*smoothstep(0,0.76,u)),-s.age*0.25+i*2,3.9,k,u*0.5,15-i*3,[DEEP,VOLT,WHITE][i],alpha)
			a.cloud(c,q,Vector2.ONE*(26+63*a.surge(s.age-17,24.0)),WHITE,alpha*0.8)
		3:
			a.pass_cut(c,ground+Vector2(0,8),ground-Vector2(0,250),s.age+5,33,54,HOT,alpha)
			a.shock(c,ground,s.age,191,HOT,alpha)
			a.streak(c,ground-Vector2(0,250),ground+Vector2(0,8),17*(1-u*0.85),WHITE,alpha)
			for i in 11:
				var x = (i-5)*25
				a.shard(c,ground+Vector2(x,4),(124-absi(i-5)*15)*a.surge(s.age+2-absi(i-5)*2.9,32.0),13,x*0.24,EMBER.darkened(0.5),HOT if i%2 else VOLT,alpha)
			for i in 8:
				var dir = Vector2.LEFT.rotated(PI*i/7.0)
				bolt(c,ground+dir*(20+145*u),ground+dir*190*k,14,4,VOLT if i%2 else WHITE,alpha,s.age+i*6)
			for i in 3: a.loop(c,ground,(84+i*54)*k,13+i*5,s.age*0.05+i,WHITE if i==1 else HOT,alpha,11-i*2)

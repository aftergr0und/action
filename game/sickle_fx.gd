extends RefCounted
# Chains and the flying sickle. "x" is fx.gd, "c" the scene, "s" the swing.

const ROSE = Color("f59ac1")
const PALE = Color("ffe3ef")
const WHITE = Color("f6fbff")
const DEEP = Color("8d4a72")
const STEEL = Color("c7dcd0")
const IRON = Color("8f9bb0")
const INK = Color("181d30")

# Linked rings along a line of points.
static func links(c,pts,alpha=1.0,tone=STEEL):
	if pts.size()<2 or alpha<=0.02: return
	var dense = PackedVector2Array()
	var left = 0.0
	for i in pts.size()-1:
		var d = pts[i+1]-pts[i]
		var far = d.length()
		while left<far:
			dense.append((pts[i]+d*(left/far)).round())
			left += 4
		left -= far
	if dense.size()<2: return
	c.draw_polyline(dense,Color(INK,alpha),4)
	for i in dense.size():
		if i%2: c.draw_rect(Rect2(dense[i]-Vector2(1,1),Vector2(2,2)),Color(IRON,alpha))
		else: c.draw_rect(Rect2(dense[i]-Vector2(2,1),Vector2(4,2)),Color(tone,alpha))

static func bow(a,b,sag):
	var out = PackedVector2Array()
	var side = (b-a).orthogonal().normalized()*sag
	for i in 15:
		var u = i/14.0
		out.append(a.lerp(b,u)+side*sin(PI*u))
	return out

# The sickle by itself, cutting edge towards "dir".
static func head(c,at,dir,face,size=1.0,tone=WHITE,alpha=1.0):
	var n = Vector2(-dir.y,dir.x)*face
	var outer = PackedVector2Array()
	var inner = PackedVector2Array()
	for i in 9:
		var t = i/8.0
		var p = at+dir*(10+10*sin(t*PI*0.75)-19*t*t)*size+n*20*t*size
		outer.append(p+(dir*0.8-n*0.2)*(3.4*(1-t))*size)
		inner.append(p-(dir*0.8-n*0.2)*(4.4*(1-t))*size)
	c.draw_line(at-dir*5*size,at+dir*11*size,Color(INK,alpha),5)
	c.draw_line(at-dir*5*size,at+dir*11*size,Color("8a5a52",alpha),3)
	var rim = outer.duplicate()
	for i in 9: rim.append(inner[8-i])
	rim.append(outer[0])
	c.draw_polyline(rim,Color(INK,alpha),3)
	for i in 8:
		c.draw_primitive(PackedVector2Array([outer[i],outer[i+1],inner[i+1],inner[i]]),PackedColorArray([Color(tone,alpha),Color(tone,alpha),Color(ROSE,alpha),Color(ROSE,alpha)]),PackedVector2Array())
	c.draw_polyline(outer,Color(WHITE,alpha),1)

# A whip stroke: the chain follows its head with a lag, like a real lash.
static func lash(x,c,o,r,ry,start,turn,s,out,fade,face,width=16.0,big=1.0):
	var t = clampf(float(s.age+1)/s.active,0,1)
	var u = maxf(0.74,1-pow(1-t,2.2))
	var r2 = Vector2(r*face,ry)
	x.sweep(c,o,r2,start,turn,u,0.9*smoothstep(0,1,out),width*(1-out*0.6),ROSE,fade)
	x.sweep(c,o,r2*0.93,start,turn,u,0.5+0.45*out,width*0.35,WHITE,fade)
	var pull = 1-0.75*smoothstep(0.25,1,out)
	var pts = PackedVector2Array([c.hero.world(s.p,face,c.hero.grip)])
	for i in range(1,13):
		var k = i/12.0
		var a = start+turn*maxf(0,u-(1-k)*0.34)
		pts.append(o+Vector2(cos(a),sin(a))*r2*(0.12+0.88*k)*pull)
	links(c,pts,fade)
	var a = start+turn*u
	var dir = (Vector2(-sin(a),cos(a))*r2*signf(turn)).normalized()
	head(c,pts[-1],dir.rotated(-0.5*face*signf(turn)),face*signf(turn),big)
	return pts[-1]

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var up = o+Vector2(0,-28)
	match s.id:
		"w1":
			var end = lash(x,c,up,r,34,-2.5,2.6,s,out,fade,face)
			if first: x.ring(end,12,WHITE,8)
		"w2": lash(x,c,up-Vector2(0,6),r,52,1.1,-2.3,s,out,fade,face)
		"w3":
			lash(x,c,up-Vector2(0,4),r,46,-2.9,3.1,s,out,fade,face,24,1.35)
			if first:
				x.ring(o+Vector2(r*0.9*face,-24),34,ROSE,12)
				x.flare(o+Vector2(r*0.9*face,-24),46,ROSE,7)
				x.spray(o+Vector2(r*0.9*face,-24),Vector2(face,-0.2),12,7,0.6,ROSE)
		"s1":
			pass
		"s2":
			pass
		"a1": lash(x,c,up,r,62,-1.7,2.5,s,out,fade,face)
		"a2": lash(x,c,up,r,64,1.3,-2.6,s,out,fade,face)
		"a3":
			x.sweep(c,up,Vector2(60*face,56),s.age*0.7*face,4.6*face,1,out,14,WHITE,fade)
			lash(x,c,up,r,78,-2.4,3.4,s,out,fade,face,24,1.3)
		"throw": pass
		"reap":
			line.call(-96,-30,r+20,-24,15,ROSE)
			arc.call(0,-30,r,46,-2.6,4.2,22,ROSE)
			arc.call(0,-30,r*0.8,38,-2.4,3.9,9,WHITE,0.15)
			if first:
				x.ring(o+Vector2(26*face,-30),50,ROSE,13)
				x.flare(o+Vector2(26*face,-30),64,ROSE,8)
				x.spray(ground,Vector2(face,-0.3),16,7,0.5,Color("b9b4b8"),"smoke",24)
		"wheel":
			for i in 3:
				x.sweep(c,up+Vector2(0,i*8-6),Vector2(r+6-i*12,24-i*5),s.age*0.7*face+i*2.1,3.9*face,1,out,(19-i*5)*(1-out*0.6),[ROSE,WHITE,DEEP][i],fade,(i-1)*0.22)
			if live: x.spray(up+Vector2(cos(s.age*0.7)*r,0),Vector2(0,-0.5),3,5,1.4,ROSE)
		"lash":
			# Blow after blow runs down the chain that ties the boss.
			var goal = c.f.b-Vector2(0,c.f.boss.cfg.height*0.5)
			var n = int(s.age*4/maxf(1,s.active))
			for k in range(maxi(0,n-1),mini(4,n+1)):
				var gone = clampf((s.age-(k+1)*s.active/4.0)/8.0,0,1)
				var tilt = [-0.7,0.6,-0.15,1.2][k]
				var dir = Vector2.RIGHT.rotated(tilt)
				x.cut(c,goal-dir*62,goal+dir*62,13*(1-gone),WHITE if k%2 else ROSE,1-gone)
			var hand = c.hero.world(s.p,face,c.hero.grip)
			links(c,bow(hand,goal,sin(s.age*1.3)*20*(1-out)),fade)
			if live and s.age%5==0: x.spray(goal,Vector2(face,-0.4),9,7,1.2,ROSE)
		"plumb":
			for i in 3: x.cut(c,o+Vector2((i-1)*15,-150),o+Vector2((i-1)*9,0),[7,14,7][i]*(1-out),[ROSE,WHITE,ROSE][i],fade)
			x.sweep(c,ground-Vector2(0,10),Vector2(r*1.2,18),0,TAU*0.97,1,out,14,ROSE,fade)
			links(c,bow(o+Vector2(8*face,-40),ground+Vector2(40*face,-4),-14),fade)
			head(c,ground+Vector2(40*face,-8),Vector2(0.3*face,1).normalized(),-face,1.4)
			if first:
				x.slam(ground,36,ROSE)
				x.marks[-1].c = ROSE
				x.flare(ground-Vector2(0,10),66,ROSE,9)
		"recoil":
			line.call(10,-34,r+30,-24,9,ROSE)
			var end = o+Vector2((r+14)*face,-24)
			links(c,bow(c.hero.world(c.f.p,face,c.hero.grip),o+Vector2((r+8)*(1-0.6*out)*face,-24),sin(s.age*0.9)*9),fade)
			head(c,o+Vector2((r+8)*(1-0.6*out)*face,-24),Vector2(face,0),face,1.2)
			if first:
				x.ring(end,30,WHITE,10)
				x.spray(end,Vector2(face,0),12,8,0.5,ROSE)
				x.spray(ground,Vector2(face,-0.2),10,5,0.4,Color("b9b4b8"),"smoke",20)
		"tempest":
			for i in 4:
				var a = s.age*0.5*face+i*TAU/4
				var ry = 20+i*3
				var mid = up+Vector2(0,(i-1.5)*17)
				var size = r*(0.72+0.12*i)
				x.sweep(c,mid,Vector2(size,ry),a,2.9*face,1,out,(17-i*2)*(1-out*0.5),[ROSE,WHITE,ROSE,DEEP][i],fade)
				var at = mid+Vector2(cos(a+2.9*face)*size,sin(a+2.9*face)*ry)
				var pts = PackedVector2Array()
				for k in 10: pts.append(mid+Vector2(cos(a+2.9*face*k/9.0)*size,sin(a+2.9*face*k/9.0)*ry))
				links(c,pts,fade)
				if i%2==0: head(c,at,Vector2(-sin(a+2.9*face)*face,0.1).normalized(),face,1.2)
			if live: x.spray(ground+Vector2(sin(s.age*1.7)*r,0),Vector2.UP,3,6,0.6,ROSE)
		"plummet":
			for i in 5: x.cut(c,o+Vector2((i-2)*10-60*face,-190),o+Vector2((i-2)*6,0),[5,9,19,9,5][i]*(1-out),[DEEP,ROSE,WHITE,ROSE,DEEP][i],fade)
			arc.call(0,-8,r*1.2,20,0.0,TAU*0.97,18,ROSE)
			if first:
				x.slam(ground,50,ROSE)
				x.marks[-1].c = ROSE
				x.flare(ground-Vector2(0,16),90,ROSE,10)
		"cage","ricochet":
			if s.id=="cage":
				links(c,bow(c.hero.world(c.f.p,face,c.hero.grip),c.f.b-Vector2(0,6),-26*(1-out)),fade)
				return true
			# Out, up, and back: three bounces around the boss.
			var body = c.f.b-Vector2(0,c.f.boss.cfg.height*0.5)
			var stops = [c.hero.world(c.f.p,face,c.hero.grip),body+Vector2(8*face,0),body+Vector2(70*face,-66),body,body+Vector2(-60*face,-74),body+Vector2(0,8),c.hero.world(c.f.p,face,c.hero.grip)]
			var u = clampf(s.age/float(s.active+6),0,0.999)*6
			var at = stops[int(u)].lerp(stops[int(u)+1],fmod(u,1.0))
			for k in 5:
				var v = maxf(0,u-0.16*(k+1))
				var q = stops[int(v)].lerp(stops[int(v)+1],fmod(v,1.0))
				var w = maxf(0,v-0.16)
				x.cut(c,stops[int(w)].lerp(stops[int(w)+1],fmod(w,1.0)),q,9-k*1.5,ROSE if k else WHITE,0.8-k*0.14)
			for k in 2: x.sweep(c,at,Vector2(21-k*5,21-k*5),s.age*1.1+k*PI,2.5,1,0,9-k*2,WHITE if k else ROSE)
			head(c,at,Vector2.RIGHT.rotated(s.age*1.1),1,1.3)
			links(c,bow(c.hero.world(c.f.p,face,c.hero.grip),at,sin(s.age*0.4)*22),0.85)
		_: return false
	return true

# What lasts between moves: the hooked, swinging, flying or tying chain, and the anchors.
static func state(c,f,w):
	var t = f.time
	var hand = c.hero.world(f.p,f.face,c.hero.grip)
	var body = w.chest(f)
	var near = w.anchor(f)
	for spot in f.cfg.get("anchors",[]):
		var at = Vector2(spot[0],spot[1])
		var lit = near==at and not w.move
		c.draw_line(at-Vector2(0,14),at-Vector2(0,5),INK,3)
		c.draw_arc(at,6,0,TAU,20,INK,5)
		c.draw_arc(at,6,0,TAU,20,ROSE if lit else IRON,2)
		if lit:
			c.halo(at,ROSE,13+3*sin(t*0.2))
			c.draw_arc(at,11+2*sin(t*0.2),0,TAU,24,Color(PALE,0.5),1)
	if w.move=="throw" and w.age>w.stats.wind:
		var out = clampf(float(w.age-w.stats.wind)/w.stats.active,0,1)
		var back = clampf((w.age-w.stats.wind-w.stats.active)/float(maxi(1,w.stats.end)),0,1)
		var at = hand.lerp(w.target,out*(1-back))
		links(c,bow(hand,at,sin(t*1.4)*12*(1-out)))
		head(c,at,(w.target-hand).normalized(),f.face,1.2)
		c.fx.cut(c,hand.lerp(at,0.4),at,5,ROSE,0.7)
	elif w.move=="swing":
		links(c,bow(hand,w.target,clampf(w.turn*60,-5,5)))
		head(c,w.target,Vector2(0,-1),f.face,1.0)
		c.halo(w.target,ROSE,16)
		for k in 3:
			var a = w.angle-w.turn*(k+1)*3
			c.hero.paint(c,w.target+Vector2(sin(a),cos(a))*w.length,f.face,Color(1.7,0.8,1.2,0.36-k*0.1))
	elif w.move=="fly":
		links(c,bow(hand,body,0))
		head(c,body,(body-hand).normalized(),f.face,1.2)
		for k in 4: c.hero.paint(c,f.p-Vector2(f.face*(k+1)*17,0),f.face,Color(1.8,0.8,1.3,0.5-k*0.11))
		for k in 5: c.fx.cut(c,f.p+Vector2(-f.face*(70+k%3*20),-6-k*9),f.p+Vector2(f.face*18,-6-k*9),4-k%2,ROSE if k%2 else WHITE,0.8)
	elif w.move=="plummet" and w.age==0:
		for k in 2: c.fx.sweep(c,f.p-Vector2(0,20),Vector2(34-k*8,34-k*8),t*0.8+k*PI,2.6,1,0,9,WHITE if k else ROSE)
		links(c,bow(hand,body,8),0.7)
	elif w.hook=="boss":
		links(c,bow(hand,body,3+sin(t*0.5)*2))
		head(c,body,(body-hand).normalized(),f.face,1.2)
		if w.press_at: c.halo(hand,ROSE,10+(t-w.press_at)*1.4)
	if w.hook=="bind":
		var wide = f.boss.cfg.width*0.62
		var high = f.boss.cfg.height
		var tight = 1+0.35*maxf(0,1-(w.hook_until-t)/8.0)
		links(c,bow(hand,body,2))
		for k in 4:
			var y = f.b.y-high*(0.2+0.2*k)
			var pts = PackedVector2Array()
			for i in 11: pts.append(Vector2(f.b.x+cos(PI*i/10.0)*wide*tight,y+sin(PI*i/10.0)*8+(i-5)*(1 if k%2 else -1)*0.9))
			links(c,pts)
		if t%6==0: c.fx.spray(body,Vector2.UP,3,4,PI,ROSE)
	if t<w.cage_until:
		# Posts of chain around the boss, front half drawn last.
		var show = clampf((w.cage_until-t)/20.0,0,1)
		var rx = f.boss.cfg.width*0.5+34
		for k in 3:
			var pts = PackedVector2Array()
			for i in 13:
				var a = PI*i/12.0
				pts.append(Vector2(f.b.x+cos(a)*rx,f.b.y-10-k*26+sin(a)*9))
			links(c,pts,0.9*show)
		for k in 5:
			var a = PI*(k+0.5)/5.0+0.14*sin(t*0.03)
			var foot = Vector2(f.b.x+cos(a)*rx,f.b.y-6+sin(a)*9)
			links(c,PackedVector2Array([foot,foot-Vector2(0,72)]),show)
			c.halo(foot-Vector2(0,72),ROSE,7)

static func climax(a,c,s,q,ground,alpha,k,u):
	var face = s.face
	match int(s.id)%4:
		0:
			for i in 5: a.arc(c,q+Vector2(0,30-i*26),Vector2((70+i*22)*k,17+i*4),s.age*0.34+i*1.1,5.0,k,u*0.65,21-i*3,[ROSE,WHITE,DEEP][i%3],alpha)
			for i in 8:
				var dir = Vector2.RIGHT.rotated(i*TAU/8+face*(s.age*0.065+k*1.4))
				var tip = q+dir*(22+132*a.surge(s.age+2-i%3*2,43.0))
				links(c,bow(q+dir*15,tip,face*27*sin(u*PI)),alpha*0.8)
				head(c,tip,dir.rotated(u*face),face,1.35,WHITE,alpha)
		1:
			a.star(c,ground-Vector2(0,14),12,24,135*k,12,ROSE,alpha)
			for i in 7:
				var x = (i-3)*34
				var h = a.surge(s.age+2-absi(i-3)*3,34.0)
				if h<=0: continue
				var tip = ground+Vector2(x*(1+h*0.5),-(132-absi(i-3)*24)*h)
				links(c,bow(ground+Vector2(x,4),tip,12*h*face),alpha)
				head(c,tip,Vector2(x*0.02,-1).normalized(),1 if i>2 else -1,1.55,WHITE,alpha)
			a.shock(c,ground,s.age,185,ROSE,alpha)
		2:
			# Chains shoot out of the ground and meet above the boss.
			var top = ground-Vector2(0,168-114*smoothstep(30,52,s.age))
			for i in 5:
				var x = (i-2)*40
				var late = smoothstep(0,14,s.age+4-absi(i-2)*3.6)
				links(c,bow(ground+Vector2(x,4),(ground+Vector2(x,4)).lerp(top+Vector2(x*0.25,0),late),x*(0.35+0.12*sin(s.age*0.32+i))),alpha)
			a.loop(c,ground,104*k,17,s.age*0.05,ROSE,alpha,7)
			for i in 3: a.loop(c,ground-Vector2(0,(30+i*44)*k),86-i*18,13,s.age*0.08+i,WHITE if i==1 else ROSE,alpha*k,4)
			a.star(c,top,8,10,60*k,6,WHITE,alpha*a.surge(s.age-10,30.0))
		3:
			for i in 3:
				var dir = Vector2.RIGHT.rotated([-0.75,0.75,0.0][i])*230
				var age = s.age+2-i*9
				if age<=0 or age>=26: continue
				var tip = a.pass_cut(c,q-dir,q+dir,age,26,20-i*3,[ROSE,WHITE,ROSE][i],alpha)
				head(c,tip,dir.normalized().rotated(age*0.35*face),face,2.1,WHITE,alpha)
			for i in 2: a.arc(c,q,Vector2(96-i*22,96-i*22)*k,s.age*0.32+i*PI,4.3,k,u*0.72,22-i*6,WHITE if i else ROSE,alpha)

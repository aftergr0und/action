extends RefCounted
# Punches: flying iron fists, pressure cones and pale blue flame. "x" is fx.gd, "c" the scene, "s" the swing.

const AZURE = Color("8fb8ff")
const PALE = Color("e2edff")
const WHITE = Color("f6fbff")
const DEEP = Color("4a5fae")
const STEEL = Color("c7dcd0")
const IRON = Color("7d8aa5")
const INK = Color("181d30")
const STONE = Color("8a7f86")

static func plate(c,row,color,grow=1.0):
	var points = PackedVector2Array()
	for p in row: points.append(Vector2(p[0],p[1])*grow)
	c.draw_colored_polygon(points,color)

# An armoured fist, knuckles first.
static func fist(c,at,dir,k,alpha=1.0,tone=IRON):
	if alpha<=0.02: return
	c.draw_set_transform(at.round(),dir.angle(),Vector2(k,k*(-1 if dir.x<0 else 1)))
	var cuff = [[-23,-10],[-19,-11],[-8,-6],[-8,6],[-19,11],[-23,10]]
	var hand = [[-9,-7],[-3,-10],[5,-10],[10,-7],[12,-2],[12,3],[9,8],[3,10],[-4,9],[-9,6]]
	for row in [cuff,hand]: plate(c,row,Color(INK,alpha),1.05 if k>2 else 1.18)
	plate(c,cuff,Color(tone.darkened(0.45),alpha))
	plate(c,[[-22,-9],[-19,-10],[-9,-5],[-9,-1],[-22,-3]],Color(tone,alpha))
	c.draw_line(Vector2(-19,-10),Vector2(-19,10),Color(AZURE,alpha),1.6)
	plate(c,hand,Color(tone.darkened(0.15),alpha))
	plate(c,[[-8,-6],[-3,-9],[5,-9],[8,-7],[2,-4],[-8,-2]],Color(STEEL,alpha))
	# Four knuckles with studs, and the thumb across them.
	for n in 4:
		var y = -6.6+n*4.2
		var x = [8,10.5,10.5,8][n]
		c.draw_line(Vector2(0,y+2.1),Vector2(x,y+2.1),Color(INK,alpha*0.8),0.9)
		plate(c,[[x-3,y-2],[x+1,y-1.8],[x+5,y],[x+1,y+1.8],[x-3,y+2]],Color(WHITE if n<2 else STEEL,alpha))
	plate(c,[[-5,4],[3,2],[7,4],[6,8],[0,9],[-5,8]],Color(INK,alpha),1.08)
	plate(c,[[-5,4],[3,2],[7,4],[6,7],[0,8],[-5,7]],Color(tone.lightened(0.12),alpha))
	c.draw_set_transform(Vector2.ZERO)

# Straight punch: a spike of pressure with rings riding on it.
static func jab(x,c,s,o,face,at,dir,power,out,fade,first):
	var tail = at-dir*(34+power*16)
	x.cut(c,tail,at+dir*(8+power*6),(9+power*5)*(1-out),AZURE,fade)
	x.cut(c,tail+dir*10,at+dir*(12+power*6),(3+power*2)*(1-out),WHITE,fade)
	var up = dir.orthogonal()
	for i in 1+power:
		var mid = at-dir*(i*11-s.age*1.6)
		x.sweep(c,mid,Vector2(5+s.age*0.8,13+power*5+s.age*1.4-i*3),-1.5,3.0,1,out*0.8,4+power,WHITE if i%2 else AZURE,fade*0.9,dir.angle())
	fist(c,at+dir*(4+s.age*0.6),dir,0.75+power*0.22,fade*(1-out))
	if first:
		x.ring(at+dir*8,14+power*13,WHITE if power<2 else AZURE,8+power*2,1.0,2+power)
		x.spray(at,dir,4+power*6,6+power*1.6,0.5,AZURE,"spark",14+power*3)
		if power>1: x.flare(at,34+power*14,AZURE,7)

# Many fists out of one pair of hands.
static func storm(x,c,s,o,face,r,n,out,fade,wild=1.0):
	for i in n:
		var t = fposmod(s.age*0.23+i*0.618,1.0)
		var spread = sin(i*12.9+floor(s.age*0.23+i*0.618)*4.1)
		var at = o+Vector2((6+t*(r+6))*face,-27+spread*17*wild)
		var dir = Vector2(face,spread*0.28*wild)
		x.cut(c,at-dir*26,at+dir*10,6*(1-t*0.5)*(1-out),AZURE if i%2 else WHITE,fade*(1-t*0.5))
		fist(c,at,dir.normalized(),0.62+t*0.35,fade*(1-t*t)*(1-out))

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var near = c.hero.world(s.p,face,c.hero.grip)
	var ahead = o+Vector2((r-6)*face,-29)
	var go = Vector2(face,0)
	match s.id:
		"p1": jab(x,c,s,o,face,ahead+Vector2(0,-2),go,0,out,fade,first)
		"p2": jab(x,c,s,o,face,ahead+Vector2(0,2),go,0,out,fade,first)
		"p3":
			arc.call(0,-32,r,20,-2.2,2.6,12,AZURE)
			jab(x,c,s,o,face,ahead+Vector2(-4*face,-4),Vector2(face,0.25).normalized(),0,out,fade,first)
		"p4":
			arc.call(2,-34,r*0.9,46,1.4,-2.9,18,AZURE)
			arc.call(2,-34,r*0.7,36,1.3,-2.7,7,WHITE,0.15)
			if first: x.spray(o+Vector2(r*0.7*face,-30),Vector2(0.2*face,-1),12,8,0.5,AZURE)
		"blow": jab(x,c,s,o,face,ahead+Vector2(2*face,2),go,1,out,fade,first)
		"iron","finish":
			jab(x,c,s,o,face,ahead+Vector2(6*face,2),go,3 if s.id=="iron" else 2,out,fade,first)
			for i in 5: line.call(r*0.6,-28+(i-2)*9,r+44-absi(i-2)*9,-28+(i-2)*13,5-absi(i-2),AZURE if i%2 else WHITE)
			if first:
				x.slam(ground+Vector2(r*0.5*face,0),24,AZURE)
				x.marks[-1].c = AZURE
		"cjab","cblow":
			if s.id=="cjab":
				arc.call(-4,-26,r*1.1,34,2.4,-3.0,20,AZURE)
				jab(x,c,s,o,face,ahead+Vector2(4*face,-4),Vector2(face,-0.2).normalized(),2,out,fade,first)
			else:
				arc.call(0,-36,r,62,1.6,-3.2,26,AZURE)
				arc.call(0,-36,r*0.75,50,1.5,-3.0,10,WHITE,0.12)
				fist(c,o+Vector2(20*face,-64-s.age*2),Vector2(0.2*face,-1).normalized(),1.15,fade*(1-out))
			if first:
				x.ring(ahead,46,Color("fbb954"),12,1.0,4)
				x.flare(ahead,60,AZURE,8)
		"flow","rush","barrage":
			storm(x,c,s,o+Vector2(0,16 if s.id=="barrage" else 0),face,r,7 if s.id=="rush" else 5,out,fade)
			if live and s.age%4==0:
				x.ring(ahead+Vector2(0,sin(s.age)*14),20,WHITE if s.age%8 else AZURE,8)
				x.spray(ahead,Vector2(face,-0.2),5,7,0.7,AZURE)
		"ascend","dragon":
			var up = c.f.p-Vector2(0,24)
			var big = 1.0 if s.id=="ascend" else 1.35
			for i in 4:
				x.sweep(c,up+Vector2(0,22+i*13),Vector2((34-i*5)*big*face,(13-i*2)*big),s.age*0.55+i*1.7,4.4,1,out,(15-i*2)*big,[WHITE,AZURE,AZURE,DEEP][i],fade)
			x.cut(c,Vector2(up.x,ground.y),up-Vector2(0,50*big),22*big*(1-out),AZURE,fade)
			x.cut(c,Vector2(up.x,ground.y),up-Vector2(0,44*big),8*big*(1-out),WHITE,fade)
			fist(c,up-Vector2(-5*face,34),Vector2(0.1*face,-1).normalized(),1.2*big,fade*(1-out))
			if first:
				x.slam(ground,36,AZURE)
				x.marks[-1].c = AZURE
				x.flare(up,80*big,AZURE,9)
				x.spray(ground,Vector2.UP,24,11,0.35,AZURE,"spark",28)
		"dunk":
			for i in 3: x.cut(c,o+Vector2((i-1)*13,-110),o+Vector2((i-1)*8,-4),[6,13,6][i]*(1-out),[AZURE,WHITE,AZURE][i],fade)
			fist(c,ground+Vector2(8*face,-9),Vector2(0.15*face,1).normalized(),1.2,fade*(1-out))
			if first:
				x.slam(ground,38,AZURE)
				x.marks[-1].c = AZURE
				x.flare(ground-Vector2(0,10),60,AZURE,8)
		"whitehot":
			var at = c.f.p
			storm(x,c,s,at,face,r+26,10,out,fade,1.25)
			for i in 3: x.cut(c,at+Vector2(-(30+i*16)*face,-12-i*13),at+Vector2(40*face,-12-i*13),6*(1-out),AZURE if i%2 else WHITE,fade*0.7)
			if live: x.spray(at+Vector2((r+10)*face,-28),Vector2(face,-0.2),3,9,0.8,AZURE)
		"stomp":
			for i in 4:
				var k = clampf((s.age+3-i*1.6)/5.0,0,1)
				x.sweep(c,ground-Vector2(0,3),Vector2((r*(0.45+i*0.22))*k,(8+i*3)*k),0,TAU*0.98,1,out,12-i*2,[WHITE,AZURE,AZURE,DEEP][i],fade)
			for i in 8:
				var px = (i-3.5)*r*0.27
				var high = (54-absf(i-3.5)*9)*(1-out)
				x.cut(c,ground+Vector2(px,3),ground+Vector2(px*1.25,-high),9*(1-out),AZURE if i%2 else WHITE,fade)
			if first:
				x.slam(ground,60,AZURE)
				x.marks[-1].c = AZURE
				x.spray(ground,Vector2.UP,26,9,1.0,STONE,"chip",40)
		"release":
			var k = minf(1,(s.age+2)/5.0)
			fist(c,o+Vector2((20+60*k)*face,-32),go,2.4+k*1.4,fade*(1-out))
			for i in 7: line.call(-40,-32+(i-3)*13,r+90-absi(i-3)*14,-32+(i-3)*18,11-absi(i-3)*2,AZURE if i%2 else WHITE)
			if first:
				for i in 3: x.ring(ahead,70+i*40,[WHITE,AZURE,DEEP][i],14+i*5,1.0,6-i)
				x.slam(ground,50,AZURE)
				x.marks[-1].c = AZURE
		_: return false
	return true

static func flame(c,at,high,t,alpha):
	for i in 4:
		var a = t*0.35+i*1.9
		var foot = at+Vector2(sin(a)*3,2)
		c.fx.cut(c,foot,foot+Vector2(sin(a*1.3)*5,-high*(0.6+0.4*absf(sin(a*0.7)))),5-i,[AZURE,WHITE,AZURE,DEEP][i],alpha)

static func state(c,f,w):
	var near = c.hero.world(f.p,f.face,c.hero.grip)
	var far = c.hero.world(f.p,f.face,c.hero.off)
	if w.frenzied:
		flame(c,near,20,f.time,0.95)
		flame(c,far,17,f.time+9,0.75)
		c.halo(f.p-Vector2(0,24),AZURE,32+4*sin(f.time*0.3))
	if w.charging:
		var part = minf(1,(f.time-w.charge_at)/float(w.config.charge))
		for i in 8:
			var dir = Vector2.RIGHT.rotated(i*TAU/8+f.time*0.05)
			var far_ = 30*(1-fposmod(f.time*0.06+i*0.21,1.0))
			c.fx.cut(c,near+dir*(far_+10),near+dir*far_,2.4,AZURE if i%2 else WHITE,part)
		c.halo(near,AZURE,10+part*16)
		if part==1: flame(c,near,26,f.time,1)
		if f.time-w.charge_at==int(w.config.charge):
			c.fx.ring(near,40,WHITE,11)
			c.fx.flare(near,44,AZURE,8)
			c.sound_requested.emit("combo_milestone")
	elif not w.move and (f.time<w.counter_until or f.time-f.perfect_at<w.config.after_parry):
		# The fists light up while a counter is there for the taking.
		for at in [near,far]: c.halo(at,Color("fbb954"),13+3*sin(f.time*0.6))
		c.draw_arc(near,9+2*sin(f.time*0.6),0,TAU,18,Color("fbb954"),2)
	if f.time-f.roll_at<f.cfg.roll:
		for i in 3: c.fx.sweep(c,f.p-Vector2(0,20+i*8),Vector2(22*f.roll_face,9),2.0,2.3,1,0,4,AZURE if i%2 else WHITE,0.5)

static func impact(a,c,at,dir,k,alpha):
	var side = dir.orthogonal()
	a.cloud(c,at,Vector2.ONE*42*k,AZURE,alpha*0.78)
	fist(c,at,dir,k*0.65,alpha*0.34,AZURE)
	for i in 4:
		var tip = at+(dir*(10-absf(i-1.5)*2)+side*(i-1.5)*3.2)*k
		a.streak(c,tip-dir*25*k,tip,3.4*k,AZURE,alpha)
		a.arc(c,tip-dir*k,Vector2(1.3,1.6)*k,-1.5,3,1,0,1.2*k,WHITE,alpha,dir.angle())
	a.arc(c,at,Vector2(11,7)*k,-1.7,3.4,1,0,2.5*k,AZURE,alpha,dir.angle())

static func climax(a,c,s,q,ground,alpha,k,u):
	var face = s.face
	var go = Vector2(face,0)
	match int(s.id)%4:
		0:
			for i in 9:
				var y = sin(i*2.4)*64
				var d = (s.age+4-i*2.5)/14.0
				if d<=0 or d>=1: continue
				var at = q+Vector2((d*190-90)*face,y)
				a.streak(c,at-go*70,at,9*(1-u),AZURE if i%2 else WHITE,alpha)
				fist(c,at,go,1.0+d*0.8,alpha*(1-d*0.6))
			impact(a,c,q+go*(102*smoothstep(11,24,s.age)-32),go,3.6*k,alpha*a.surge(s.age-9,31.0))
			a.star(c,q+Vector2(80*face,0),10,20,110*k,12,WHITE,alpha)
		1:
			for i in 4: a.arc(c,ground-Vector2(0,(20+i*44)*k+u*46),Vector2((96-i*15)*k,20-i*2),s.age*0.35+i*1.2,4.8,k,u*0.65,24-i*3,[AZURE,WHITE,AZURE,DEEP][i],alpha)
			a.streak(c,ground+Vector2(0,4),ground-Vector2(0,230*k),46*(1-u*0.6),AZURE,alpha)
			a.streak(c,ground+Vector2(0,4),ground-Vector2(0,210*k),17*(1-u*0.6),WHITE,alpha)
			impact(a,c,ground-Vector2(0,182*k+u*28),Vector2(0,-1),3.4,alpha*(1-u))
		2:
			for i in 11:
				var x = (i-5)*25
				a.shard(c,ground+Vector2(x,4),(104-absi(i-5)*15)*a.surge(s.age+2-absi(i-5)*2.45,32.0),11,x*0.24,DEEP.darkened(0.5),AZURE if i%2 else PALE,alpha)
			for i in 3: a.loop(c,ground,(80+i*50)*(0.5+0.5*smoothstep(-4,7,s.age-i*2)),12+i*5,s.age*0.05+i,WHITE if i==1 else AZURE,alpha,10-i*2)
			a.shock(c,ground,s.age,238,AZURE,alpha)
		3:
			for i in 9:
				var dir = go.rotated((i-4)*0.21)
				a.pass_cut(c,q-dir*40,q+dir*(270-absi(i-4)*20),s.age+3-absi(i-4)*2,32,25-absi(i-4)*5,[AZURE,WHITE,DEEP][i%3],alpha)
			impact(a,c,q+go*(112*k-58+u*54),go,5.2*k,alpha*(1-u))
			for i in 3: a.arc(c,q+go*(32+i*22+u*138),Vector2(22+i*5,74+i*20)*k,-1.6,3.2,1,u*0.5,14-i*3,WHITE if i==0 else AZURE,alpha,0.0 if face>0 else PI)

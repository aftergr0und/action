extends RefCounted
# Staff work: bamboo-coloured rings of wind, long kicks and a staff that grows. "x" is fx.gd, "c" the scene, "s" the swing.

const CANE = Color("f0cf9a")
const PALE = Color("fff6e0")
const WHITE = Color("fbfdff")
const DEEP = Color("a9744a")
const WOOD = Color("c08a55")
const IRON = Color("7d8aa5")
const INK = Color("181d30")
const STONE = Color("8a7f86")

# The staff itself, drawn larger than life.
static func pole(c,a,b,k,alpha):
	if alpha<=0.02 or a.distance_to(b)<4: return
	var d = (b-a).normalized()
	c.art.streak(c,a-d*9,b+d*9,14*k,CANE,alpha*0.75)
	c.draw_line(a-d*2,b+d*2,Color(INK,alpha*0.74),4*k+2)
	c.draw_line(a,b,Color(WOOD.darkened(0.2),alpha),3.6*k)
	var up = d.orthogonal()
	if up.y>0: up = -up
	c.draw_line(a+up*k*1.2,b+up*k*1.2,Color(CANE,alpha),1.6*k)
	for end in [[a,d],[b,-d]]:
		c.draw_line(end[0],end[0]+end[1]*10*k,Color(IRON,alpha),3.8*k)
		c.draw_line(end[0]+up*k*1.2,end[0]+end[1]*10*k+up*k*1.2,Color(PALE,alpha),1.4*k)
		c.draw_line(end[0]+end[1]*12*k,end[0]+end[1]*14*k,Color(CANE,alpha),3.8*k)

# A straight kick: a wedge of pressed air in front of the sole, so the stretched leg stays in view.
static func kick(x,c,at,dir,power,s,out,fade,first):
	var up = dir.orthogonal()
	x.cut(c,at-dir*6,at+dir*(34+power*12),(15+power*5)*(1-out),CANE,fade)
	x.cut(c,at-dir*2,at+dir*(40+power*12),(6+power*2)*(1-out),WHITE,fade)
	for i in 2+power:
		var mid = at+dir*(22-i*8+s.age*1.8)
		x.sweep(c,mid,Vector2(7+s.age*0.9,19+power*7+s.age*1.7-i*4),-1.5,3.0,1,out*0.8,6+power*1.5,WHITE if i%2 else CANE,fade,dir.angle())
	for side in [-1,1]: x.cut(c,at-dir*24+up*side*(15+power*3),at+dir*(16+power*10)+up*side*(8+power*2),4*(1-out),PALE,fade)
	if first:
		x.ring(at+dir*8,24+power*14,WHITE,9+power*2,1.0,2+power)
		x.spray(at,dir,9+power*6,7+power*1.5,0.6,CANE,"spark",18)
		x.flare(at+dir*18,24+power*9,CANE,6)

static func dust(x,at,n=10):
	x.spray(at,Vector2.UP,n,4,1.1,STONE,"smoke",22)
	x.spray(at,Vector2.UP,n,7,0.8,STONE,"chip",28)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var go = Vector2(face,0)
	match s.id:
		"jab1","jab2","jab3","jab4","jab5","pole_pierce":
			var y = -[36,46,26,41,35][int(s.id.right(1))-1] if s.id.begins_with("jab") else -35
			line.call(14,y,r,y,4,CANE)
			line.call(28,y,r+3,y,2,WHITE)
		"low1","low2","low3","slide","pole_whirl":
			if first: dust(x,ground+go*r*0.6)
		"shield":
			x.sweep(c,o+go*18+Vector2.UP*34,Vector2(24,32),s.age*0.8,4.2,1,out,5,CANE,fade)
		"pole_rise":
			line.call(10,-26,r,-30,5,CANE)
			if first: x.spray(o+go*34,Vector2.UP,8,6,0.7,PALE)
		"plant","pole_plunge":
			if first: x.slam(ground+go*24,32,CANE)
		# The ends of the staff draw these themselves (see fx.follow).
		"t1","t2": pass
		"t3":
			for i in 2: x.sweep(c,o+Vector2(0,-30),Vector2((r-i*9)*face,15-i*3),-2.4,4.6,1,out,(11-i*4)*(1-out),WHITE if i else CANE,fade,0.06*face)
		"t4","fell":
			var big = s.id=="fell"
			arc.call(0,-34,r,60 if big else 52,-2.7,3.2,30 if big else 24,CANE)
			arc.call(0,-34,r*0.86,50 if big else 42,-2.6,3.0,10,WHITE,0.1)
			var at = ground+Vector2(r*0.72*face,0)
			if first:
				x.slam(at,38 if big else 25,CANE)
				x.marks[-1].c = CANE
				x.flare(at-Vector2(0,10),76 if big else 50,CANE,9)
				x.spray(at,Vector2(face*0.3,-1),20 if big else 12,8,0.9,CANE)
				dust(x,at)
			if big:
				for side in [-1,1]: x.cut(c,at,at+Vector2(side*(70+s.age*4),-2),12*(1-out),CANE,fade)
		"halo","ward","gyre":
			var wide = s.id=="gyre"
			var mid = o+Vector2(15*face,-29) if s.id=="ward" else c.f.p-Vector2(0,28)
			var turn = s.age*0.75*face
			for i in 3:
				var size = Vector2(r*(1-i*0.14),(20-i*3) if wide else r*0.86*(1-i*0.14))
				x.sweep(c,mid+Vector2(0,(i-1)*9 if wide else 0),size,turn+i*TAU/3,2.5,1,0,(12-i*2)*(1-out),[CANE,WHITE,CANE][i],fade,(i-1)*0.1 if wide else 0.0)
			if wide:
				for i in 4:
					var up = fposmod(s.age*0.05+i*0.25,1.0)
					x.sweep(c,mid+Vector2(0,30-up*74),Vector2(r*(0.35+up*0.75),9+up*6),turn*1.3+i*1.6,3.4,1,0,7*(1-up)*(1-out),CANE if i%2 else PALE,fade)
			if live and s.age%3==0:
				var at = mid+Vector2(cos(turn),sin(turn)*(0.3 if wide else 0.86))*r
				x.spray(at,Vector2(-sin(turn),cos(turn))*face,3,5,0.5,CANE)
		"v1": kick(x,c,o+Vector2((r-8)*face,-38),Vector2(face,-0.08).normalized(),1,s,out,fade,first)
		"v2":
			x.sweep(c,o+Vector2(0,-37),Vector2(r*face,19),-2.9,5.2,1,out,18*(1-out),CANE,fade,-0.1*face)
			x.sweep(c,o+Vector2(0,-37),Vector2(r*0.82*face,14),-2.7,4.9,1,out,7*(1-out),WHITE,fade,-0.1*face)
			kick(x,c,o+Vector2((r-10)*face,-37),go,0,s,out,fade,first)
		"v3":
			kick(x,c,o+Vector2((r-4)*face,-41),Vector2(face,-0.12).normalized(),3,s,out,fade,first)
			for i in 4: line.call(34,-40+(i-1.5)*13,r+36-absf(i-1.5)*14,-42+(i-1.5)*17,6,CANE if i%2 else WHITE)
			if first: dust(x,ground,8)
		"vault":
			if first: dust(x,ground+Vector2(16*face,0),12)
			arc.call(22,-8,64,110,-2.9,1.9,8,CANE)
		"alight":
			x.sweep(c,ground-Vector2(0,9),Vector2(r*1.1*face,12),-0.4,5.6,1,out,17*(1-out),CANE,fade)
			x.sweep(c,ground-Vector2(0,9),Vector2(r*0.85*face,9),-0.3,5.2,1,out,7*(1-out),WHITE,fade)
			if first:
				x.slam(ground,30,CANE)
				x.marks[-1].c = CANE
				x.ring(ground,62,CANE,14,0.22,4)
				dust(x,ground)
		"perch":
			if first:
				x.ring(ground,30,CANE,12,0.25)
				dust(x,ground,6)
		"heel":
			for i in 3: x.cut(c,o+Vector2((i*13-20)*face,-118),o+Vector2((i*9+4)*face,-3),[7,16,7][i]*(1-out),[CANE,WHITE,CANE][i],fade)
			if first:
				x.slam(ground+Vector2(12*face,0),38,CANE)
				x.marks[-1].c = CANE
				x.flare(ground-Vector2(0,12),66,CANE,8)
				dust(x,ground+Vector2(12*face,0),12)
		"spring":
			arc.call(0,-44,r,66,1.5,-3.2,22,CANE)
			arc.call(0,-44,r*0.74,50,1.4,-3.0,8,WHITE,0.12)
			for i in 3: line.call(-8+i*11,4,2+i*13,-70-i*14,7-i*2,PALE if i%2 else CANE)
			if first: dust(x,ground)
		"trip":
			for i in 3: x.sweep(c,ground-Vector2(0,5+i*3),Vector2((r+8-i*9)*face,11-i*2),-3.0,5.6,1,out,(19-i*6)*(1-out),[CANE,WHITE,DEEP][i],fade)
			if first:
				x.ring(ground+Vector2(r*0.7*face,-5),46,WHITE,12,0.3,4)
				x.spray(ground+Vector2(r*0.7*face,0),Vector2(face*0.4,-1),16,8,0.5,STONE,"chip",34)
				x.flare(ground+Vector2(r*0.7*face,-10),60,CANE,8)
		"meteor":
			for i in 5: x.cut(c,o+Vector2((i-2)*15,-190+absi(i-2)*26),o+Vector2((i-2)*8,-3),[7,12,26,12,7][i]*(1-out),[CANE,PALE,WHITE,PALE,CANE][i],fade)
			for side in [-1,1]:
				for i in 4:
					var far = (18+i*21)*minf(1,s.age/3.0+0.4)
					x.cut(c,ground+Vector2(side*far,3),ground+Vector2(side*(far+12),-52+i*11),11*(1-out),CANE if i%2 else WHITE,fade)
			if first:
				x.slam(ground,74,CANE)
				x.marks[-1].c = CANE
				for i in 3: x.ring(ground,74+i*36,[WHITE,CANE,DEEP][i],14+i*5,0.22,6-i)
				dust(x,ground,18)
		"extend":
			# The staff grows out to its full reach with every thrust.
			var beat = s.age/maxf(1,s.active/5.0)
			var n = mini(4,int(beat))
			var t = minf(1,beat-n)
			var long = r*sin(PI*minf(1,0.25+t*0.8)) if s.age<s.active else 0.0
			var y = -29+[0,-9,7,-4,0][n]
			var from = c.f.p+Vector2(12*face,y)
			var to = from+Vector2(long*face,[0,-5,4,-2,0][n])
			pole(c,from,to,1.25,fade)
			for i in 3: x.sweep(c,to-Vector2(i*24*face,0),Vector2(5+i*2,20-i*4),-1.5,3.0,1,0.2,6-i,WHITE if i==0 else CANE,fade*(1-t))
			x.cut(c,from-Vector2(30*face,0),to+Vector2(26*face,0),7*(1-t),PALE,fade)
			if live and t<0.12:
				x.ring(from+Vector2(r*face,0),30,WHITE,9)
				x.spray(from+Vector2(r*face,0),go,5,8,0.5,CANE)
		"carousel":
			var mid = c.f.p-Vector2(0,30)
			var turn = s.age*0.45*face
			for i in 4:
				x.sweep(c,mid+Vector2(0,(i-1.5)*7),Vector2(r*(1.08-i*0.1),17-i*2),turn+i*PI/2,2.3,1,0,(15-i*2)*(1-out),[CANE,WHITE,CANE,PALE][i],fade,0.08*(i-1.5))
			if live and s.age%4==0: x.spray(mid+Vector2(cos(turn)*r,0),Vector2(-sin(turn),-0.2),4,6,0.6,CANE)
		_: return false
	return true

# Flow on the body: ribbons of wind round the waist, lights at both ends of the staff.
static func state(c,f,w):
	if w.flowing():
		var fade = 1.0
		for k in 3:
			var at = f.p-Vector2(0,6+k*15)
			c.fx.sweep(c,at,Vector2(25-k*3,7),f.time*0.2+k*TAU/3,2.6,1,0,4,[CANE,WHITE,CANE][k],0.8*fade)
		c.halo(f.p-Vector2(0,24),CANE,30+3*sin(f.time*0.25))
		if not w.planted():
			for v in [c.hero.tip,c.hero.grip*2-c.hero.tip]: c.halo(c.hero.world(f.p,f.face,v),CANE,9)
	if not w.move and f.time-f.perfect_at<w.config.after_parry:
		c.halo(c.hero.world(f.p,f.face,c.hero.tip),Color("fbb954"),14+3*sin(f.time*0.6))

static func impact(a,c,at,dir,k,alpha):
	a.cloud(c,at,Vector2.ONE*38*k,CANE,alpha*0.7)
	a.streak(c,at-dir*34*k,at+dir*20*k,9*k,CANE,alpha)
	a.streak(c,at-dir*22*k,at+dir*24*k,3.4*k,WHITE,alpha)
	a.arc(c,at,Vector2(9,17)*k,-1.6,3.2,1,0,4*k,WHITE,alpha,dir.angle())

static func climax(a,c,s,q,ground,alpha,k,u):
	var face = s.face
	var go = Vector2(face,0)
	match int(s.id)%4:
		0:
			for i in 5:
				var y = 38-i*23-54*u
				a.arc(c,q+Vector2(0,y),Vector2((56+i*22)*k,15+i*3),(s.age*0.22+k)*face+i*1.08,4.6,k,u*0.7,19-i*2,[CANE,WHITE,DEEP,CANE,PALE][i],alpha)
			for i in 10:
				var dir = Vector2.RIGHT.rotated(i*TAU/10+s.age*0.05)
				a.pass_cut(c,q+dir*40,q+dir*(128+i%3*20),s.age-i,25,9,CANE if i%2 else WHITE,alpha)
			var turn = Vector2(cos(s.age*0.5),sin(s.age*0.5)*0.4)*92
			pole(c,q-turn,q+turn,1.2,alpha*(1-smoothstep(0.08,0.47,u)))
		1:
			a.pass_cut(c,ground-Vector2(0,250),ground+Vector2(0,8),s.age+4,24,48,CANE,alpha)
			a.shock(c,ground,s.age-4,203,CANE,alpha)
			a.streak(c,ground-Vector2(0,250),ground+Vector2(0,8),14*(1-u*0.8),WHITE,alpha)
			for i in 11:
				var x = (i-5)*24
				a.shard(c,ground+Vector2(x,4),(112-absi(i-5)*15)*a.surge(s.age-3-absi(i-5)*2,29.0),12,x*0.22,DEEP.darkened(0.5),CANE if i%2 else PALE,alpha)
			for i in 3: a.loop(c,ground,(80+i*52)*k,12+i*5,s.age*0.05+i,WHITE if i==1 else CANE,alpha,10-i*2)
		2:
			pole(c,q-go*190,q+go*(132*a.surge(s.age+3,28.0)),2.0,alpha*(1-smoothstep(0.14,0.58,u)))
			for i in 9:
				var dir = go.rotated((i-4)*0.2)
				a.pass_cut(c,q-dir*30,q+dir*(230-absi(i-4)*22),s.age+3-absi(i-4)*3,21,17-absi(i-4)*3.5,[CANE,WHITE,DEEP][i%3],alpha)
			for i in 3: a.arc(c,q+Vector2((40+i*26)*face,0),Vector2(16+i*6,58+i*20)*k,-1.6,3.2,1,u*0.5,13-i*3,WHITE if i==0 else CANE,alpha,0.0 if face>0 else PI)
		3:
			for i in 4:
				a.arc(c,q+Vector2(0,(i-1.5)*20),Vector2((128-i*14)*k,26-i*3),-2.9*face+i*0.5+s.age*0.17*face,5.2,k,u*0.72,20-i*4,[CANE,WHITE,CANE,PALE][i],alpha,0.12*(i-1.5))
			var kick = Vector2(cos(s.age*0.26)*face,sin(s.age*0.26)*0.24)
			impact(a,c,q+kick*(84*k),kick.normalized(),2.5*k,alpha*(1-u))
			for i in 8:
				var dir = Vector2.RIGHT.rotated(i*TAU/8+0.2)
				a.streak(c,q+dir*40,q+dir*150*k,6*(1-u),WHITE if i%2 else CANE,alpha*(1-smoothstep(0.08,0.52,u)))

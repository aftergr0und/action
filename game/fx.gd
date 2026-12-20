extends RefCounted
# Everything an attack throws into the air: blade arcs, sparks, shock rings, floor marks, flares.
# View only. Uses its own random numbers so that fights stay reproducible.

const INK = Color("181d30")
const WHITE = Color("f6fbff")
const STEEL = Color("c7dcd0")
const ICE = Color("89cdf8")
const FIRE = Color("f48b39")
const GOLD = Color("fbb954")
const JADE = Color("65efd9")
const LIME = Color("b5df75")
const RUST = Color("d9814a")
const CREAM = Color("f2e2a0")
const ASH = Color("a89fbd")
const BOLT = Color("cfe9f2")
const STONE = Color("8a7f86")
const DUST = Color("b9b4b8")
const LINGER = 9
const MOST = 200
const ACCENT = {"녹슨 기사 가론":RUST,"등불 마녀 이엘라":CREAM,"천둥 짐승 볼카르":BOLT}
var rng := RandomNumberGenerator.new()
var swings := []
var bits := []
var rings := []
var marks := []
var flares := []
var trails := []
var known := []
var calm := false
var clock := -1

func spray(at,dir,count,speed,spread,c,kind="spark",life=16):
	if calm:
		count = ceili(count*0.4)
	for i in mini(count,MOST-bits.size()):
		var v = dir.rotated(rng.randf_range(-spread,spread))*speed*rng.randf_range(0.35,1.0)
		bits.append({"p":at,"v":v,"c":c,"kind":kind,"life":life+rng.randi_range(-4,4),"age":0,"size":rng.randi_range(1,3)})

func ring(at,r,c,life=14,flat=1.0,width=3.0):
	rings.append({"p":at,"r":r,"c":c,"life":life,"age":0,"flat":flat,"w":width})

func flare(at,r,c,life=7):
	flares.append({"p":at,"r":r,"c":c,"life":life,"age":0})

# Cracks and scorches stay on the floor for a couple of seconds.
func mark(at,size,kind="crack"):
	var lines = []
	for side in [-1,1]:
		for j in 3:
			var p = Vector2.ZERO
			var line = PackedVector2Array([p])
			for k in 4:
				p += Vector2(side*size*rng.randf_range(0.14,0.3),rng.randf_range(-1,1.4)+j*1.3)
				line.append(p.round())
			lines.append(line)
	marks.append({"p":at.round(),"size":size,"kind":kind,"lines":lines,"age":0,"life":150})
	if marks.size()>10:
		marks.pop_front()

func slam(at,size,c=DUST):
	ring(at,size*1.5,WHITE,13,0.28,4)
	ring(at,size*2.1,c,18,0.22,2)
	mark(at,size)
	spray(at,Vector2.UP,int(size*0.35),5.5,1.1,STONE,"chip",30)
	for side in [-1,1]:
		spray(at,Vector2(side,-0.15),int(size*0.22),4.5,0.25,c,"smoke",22)

func swing(who,id,pos,face,active,reach,extra={}):
	var s = {"who":who,"id":id,"p":pos,"face":face,"active":maxi(2,active),"reach":reach,"age":0,"shed":-1,"level":0,"hits":1,"o":Vector2.ZERO}
	s.merge(extra,true)
	swings.append(s)

func step(a):
	var f = a.f
	var g = f.boss
	calm = g.warn>0 and g.warn<18
	for s in swings.duplicate():
		if a.freeze:
			break
		s.age += 1
		if s.has("holds") and s.age<s.active and g.id!=s.holds:
			s.active = s.age
		if s.age<=s.active:
			s.p = f.p if s.who=="hero" else f.b
		elif s.age>s.active+LINGER:
			swings.erase(s)
	for list in [rings,flares,marks,trails]:
		for item in list.duplicate():
			item.age += 1
			if item.age>=item.life:
				list.erase(item)
	for b in bits.duplicate():
		b.age += 1
		if b.age>=b.life:
			bits.erase(b)
			continue
		b.p += b.v
		match b.kind:
			"chip":
				b.v.y += 0.32
				if b.p.y>f.cfg.floor and b.v.y>0 and b.p.x>0:
					b.p.y = f.cfg.floor
					b.v *= Vector2(0.6,-0.35)
			"smoke": b.v *= 0.86
			"ember": b.v = b.v*0.94+Vector2(sin(b.age*0.4+b.size)*0.08,-0.07)
			"mote": pass
			_:
				b.v = b.v*0.91+Vector2(0,0.1)
	if not a.knight or a.freeze or f.time==clock:
		return
	clock = f.time
	gather(a,f,g)
	if g.id=="beam" and not g.warn and f.time%2:
		# The ray scorches whatever floor it crosses.
		var from = g.lantern_at(f)
		var dir = Vector2.RIGHT.rotated(g.ray)
		if dir.y>0.05:
			var hit = from+dir*(f.cfg.floor-from.y)/dir.y
			if hit.x>0 and hit.x<f.cfg.arena:
				spray(hit,Vector2.UP,4,5,0.8,ICE,"spark",14)
				spray(hit,Vector2.UP,1,2,0.6,DUST,"smoke",20)
	shots(f,g)
	wind(a,f,g)

# Light streams into the weapon while a boss readies an attack.
func gather(a,f,g):
	if g.warn<14 or g.id=="" or f.time%2:
		return
	var tip = a.knight.world(f.b,g.face,a.knight.tip)
	var ready = 1-float(g.warn)/g.duration
	var c = ACCENT.get(g.cfg.name,WHITE)
	var from = Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(20,34)
	bits.append({"p":tip+from,"v":-from/13.0,"c":c,"kind":"mote","life":13,"age":0,"size":1+int(ready*2)})
	if g.id in ["burrow","dive","rush","rush2","dash","dash2","pounce"]:
		spray(Vector2(f.b.x-g.face*20,minf(f.b.y,f.cfg.floor)),Vector2(-g.face,-0.4),2,2.4,0.5,DUST,"smoke",16)

# A shot that disappears bursts instead of blinking out.
func shots(f,g):
	for shot in known:
		if not g.shots.any(func(x): return is_same(x,shot)):
			var at = shot.rect.get_center()
			if at.x>0 and at.x<f.cfg.arena:
				var c = WHITE if shot.get("mine",false) else tone(shot.data.color)
				spray(at,Vector2.UP,7,3,PI,c,"spark",12)
				ring(at,14,c,9,1.0,2)
	for item in g.zones:
		if item.warn or item.has("struck") or item.data.color=="green":
			continue
		item.struck = true
		var foot = Vector2(item.rect.get_center().x,item.rect.end.y)
		var c = tone(item.data.color)
		match item.data.get("look","bolt"):
			"blade":
				spray(foot,Vector2.UP,5,6,0.6,STONE,"chip",28)
				spray(foot,Vector2.UP,3,5,0.5,RUST,"ember",22)
			"flame":
				spray(foot,Vector2.UP,12,5,0.4,c,"ember",26)
				ring(foot,26,c,12,0.25)
			"current":
				for i in 12:
					spray(Vector2(20+i*40,foot.y-4),Vector2.UP,1,4,0.8,BOLT,"arc",10)
			_:
				ring(foot,30,WHITE,12,0.25)
				spray(foot,Vector2.UP,5,6,1.0,BOLT,"arc",12)
				spray(foot,Vector2.UP,3,5,0.8,STONE,"chip",26)
				flare(foot-Vector2(0,20),46,BOLT,7)
				mark(foot,15,"scorch")
				marks[-1].c = BOLT
	known = g.shots.duplicate()
	for shot in known:
		if f.time%3==0 and shot.velocity.length()>2 and not shot.data.has("look"):
			spray(shot.rect.get_center(),-shot.velocity.normalized(),1,0.8,0.4,tone(shot.data.color),"ember",12)

static func tone(kind):
	return preload("res://telegraph.gd").COLORS[kind].lerp(Color.WHITE,0.25)

# Afterimages for anything that crosses the arena fast.
func wind(a,f,g):
	var old = a.boss_at
	if old.distance_to(f.b)>5 and g.active and old.distance_to(f.b)<60:
		trails.append({"p":old,"face":g.face,"age":0,"life":9,"c":ACCENT.get(g.cfg.name,WHITE)})
		if f.b.y>=f.cfg.floor-8:
			spray(Vector2(f.b.x-g.face*g.cfg.width/2,f.cfg.floor),Vector2(-g.face,-0.35),3,3.5,0.4,DUST,"smoke",18)
			spray(Vector2(f.b.x,f.cfg.floor),Vector2(-g.face,-0.7),2,5,0.5,ACCENT.get(g.cfg.name,WHITE),"spark",14)
	a.boss_at = f.b

# ---------------------------------------------------------------- drawing

func back(c):
	for m in marks:
		var fade = minf(1,(m.life-m.age)/50.0)
		if m.kind=="scorch":
			c.draw_set_transform(m.p+Vector2(0,3),0,Vector2(1,0.16))
			c.draw_circle(Vector2.ZERO,m.size,Color(INK,0.5*fade))
			c.draw_set_transform(Vector2.ZERO)
		for line in m.lines:
			var points = PackedVector2Array()
			for p in line:
				points.append(m.p+Vector2(0,2)+p)
			c.draw_polyline(points,Color(INK,0.85*fade),2)
			if m.age<26:
				c.lights.append([points,Color(m.get("c",GOLD),0.5*(1-m.age/26.0)),2])
	for t in trails:
		c.knight.paint(c,t.p,t.face,Color(t.c.r*1.4,t.c.g*1.4,t.c.b*1.4,0.42*(1-float(t.age)/t.life)))

func front(c):
	for s in swings:
		paint(c,s)
	for r in rings:
		var t = float(r.age)/r.life
		var size = r.r*(1-pow(1-t,3))
		c.draw_set_transform(r.p.round(),0,Vector2(1,r.flat))
		c.draw_arc(Vector2.ZERO,maxf(1,size),0,TAU,48,Color(INK,0.5*(1-t)),r.w*(1-t)+2)
		c.draw_arc(Vector2.ZERO,maxf(1,size),0,TAU,48,Color(r.c,1-t*t),maxf(1,r.w*(1-t)))
		c.draw_set_transform(Vector2.ZERO)
	for b in bits:
		var t = float(b.age)/b.life
		var at = b.p.round()
		match b.kind:
			"smoke": c.draw_circle(at,1.5+b.size*(0.6+t*1.6),Color(b.c,0.5*(1-t)))
			"chip":
				c.tile(at.x-1,at.y-1,b.size+1,b.size+1,INK)
				c.tile(at.x,at.y,b.size,b.size,Color(b.c,minf(1,2-2*t)))
			"ember","mote":
				c.tile(at.x,at.y,b.size,b.size,Color(b.c,1-t*0.7 if b.kind=="ember" else 0.3+t*0.7))
				c.lights.append([at,2.0+b.size*0.6,Color(b.c,0.14)])
			"arc":
				var side = b.v.orthogonal().normalized()*4
				c.draw_polyline(PackedVector2Array([at,at-b.v*1.2+side,at-b.v*2.2-side,at-b.v*3.2]),Color(b.c,1-t),1)
			_:
				c.draw_line(at,(b.p-b.v*2.2).round(),Color(WHITE if t<0.3 else b.c,1-t*t),2 if b.size==3 and t<0.4 else 1)
	for s in flares:
		var t = 1-float(s.age)/s.life
		c.lights.append(["soft",s.p,s.r*(0.8+0.3*t),Color(s.c,0.6*t)])

# Blade arc: thick in the middle, thin at both ends, solid at the edge and clear inside.
func sweep(c,o,r,start,turn,head,tail,width,tint,alpha=1.0,tilt=0.0):
	if head-tail<0.03 or alpha<=0.02:
		return
	var n = 18
	width = minf(width,absf(r.y)*1.1)
	var edge = PackedVector2Array()
	var normal = PackedVector2Array()
	var thick = PackedFloat32Array()
	for i in n+1:
		var u = float(i)/n
		var a = start+turn*lerpf(tail,head,u)
		var d = (Vector2(cos(a),sin(a))*r).rotated(tilt)
		edge.append(o+d)
		# True outward direction, so flat spins stay as thick in front as at the sides.
		normal.append(Vector2(cos(a)/r.x,sin(a)/r.y).normalized().rotated(tilt))
		thick.append(width*sin(PI*pow(u,1.5)))
	var shade = Color(INK,0.5*alpha)
	var clear = Color(tint,0)
	for i in n:
		var u = float(i+1)/n
		var p = edge[i]
		var q = edge[i+1]
		var np = normal[i]
		var nq = normal[i+1]
		var tp = thick[i]
		var tq = thick[i+1]
		c.draw_primitive(PackedVector2Array([p+np*1.5,q+nq*1.5,q-nq*tq*0.7,p-np*tp*0.7]),PackedColorArray([shade,shade,shade,shade]),PackedVector2Array())
		var body = Color(tint,(0.45+0.55*u)*alpha)
		c.draw_primitive(PackedVector2Array([p,q,q-nq*tq,p-np*tp]),PackedColorArray([body,body,Color(tint,0.12*alpha),Color(tint,0.12*alpha)]),PackedVector2Array())
		var core = Color(WHITE,u*alpha)
		c.draw_primitive(PackedVector2Array([p,q,q-nq*tq*0.22,p-np*tp*0.22]),PackedColorArray([core,core,core,core]),PackedVector2Array())
		# The glow swells and thins with the blade.
		var glow = Color(tint,0.34*u*alpha)
		c.lights.append([PackedVector2Array([p,q,q+nq*tq*0.7,p+np*tp*0.7]),PackedColorArray([glow,glow,clear,clear])])
		c.lights.append([PackedVector2Array([p,q,q-nq*tq*1.1,p-np*tp*1.1]),PackedColorArray([glow,glow,clear,clear])])
	# Loose hairs of light beside the main arc.
	for k in 2:
		var hair = PackedVector2Array()
		for i in range(4+k*3,n+1):
			hair.append((edge[i]+normal[i]*([4.0,-1.35*width][k])).round())
		c.draw_polyline(hair,Color(tint,0.55*alpha),1)

# A straight cut, pointed at both ends.
func cut(c,a,b,width,tint,alpha=1.0):
	if width<0.4 or alpha<=0.02:
		return
	var mid = a.lerp(b,0.62)
	var side = (b-a).normalized().orthogonal()
	for part in [[width+3,Color(INK,0.5*alpha)],[width,Color(tint,alpha)],[width*0.45,Color(WHITE,alpha)]]:
		var s = side*part[0]/2
		var k = PackedColorArray([part[1],part[1],part[1],part[1]])
		c.draw_primitive(PackedVector2Array([a,mid+s,b,mid-s]),k,PackedVector2Array())
	var wide = side*(width*1.6+4)
	var glow = Color(tint,0.4*alpha)
	for s in [-1,1]:
		c.lights.append([PackedVector2Array([a,mid,b,mid+wide*s]),PackedColorArray([glow,glow,glow,Color(tint,0)])])

func paint(c,s):
	var t = clampf(float(s.age+1)/s.active,0,1)
	# Most of the arc is there on the frame that hits, because hit-stop holds exactly that frame.
	var head = maxf(0.74,1-pow(1-t,2.2))
	var out = clampf(float(s.age-s.active*0.6)/(LINGER+s.active*0.4),0,1)
	if s.has("holds"):
		out = clampf(float(s.age-s.active)/LINGER,0,1)
	var tail = 0.96*smoothstep(0,1,out)
	var fade = 1-out*out
	var face = s.face
	var o = s.p+s.o
	var live = s.age<=s.active and s.shed!=s.age
	s.shed = s.age
	var first = not s.has("begun")
	s.begun = true
	# Arc in the fighter's own frame: forward is 0, up is -PI/2.
	var arc = func(x,y,rx,ry,start,turn,width,tint,late=0.0,tilt=0.0):
		var h = clampf((head-late)/(1-late),0,1)
		var center = o+Vector2(x*face,y)
		sweep(c,center,Vector2(rx*face,ry),start,turn,h,tail,width*(1-out*0.6),tint,fade,tilt*face)
		if live and h>0.1:
			var a = start+turn*h
			var tip = center+(Vector2(cos(a),sin(a))*Vector2(rx*face,ry)).rotated(tilt*face)
			var along = (Vector2(-sin(a),cos(a))*Vector2(rx*face,ry)*signf(turn)).normalized()
			spray(tip,along,3,5,0.5,tint,"spark",13)
	var line = func(x1,y1,x2,y2,width,tint):
		var a = o+Vector2(x1*face,y1)
		var b = o+Vector2(x2*face,y2)
		cut(c,a.lerp(b,tail*0.8),a.lerp(b,head),width*(1-out),tint,fade)
	var ground = Vector2(o.x,c.f.cfg.floor)
	var r = s.reach
	if s.who=="boss":
		boss_swing(c,s,arc,line,first,live,ground,r,face,o,fade,out)
		return
	match s.id:
		# Katana: thin, cold, exact.
		"j1": arc.call(0,-28,r,30,1.25,-2.2,13,ICE)
		"j2": arc.call(0,-33,r,46,-1.95,2.75,15,ICE)
		"j3":
			line.call(-14,-30,r+16,-31,9,ICE)
			line.call(0,-38,r-6,-34,2,STEEL)
			line.call(0,-23,r-10,-28,2,STEEL)
			if first:
				ring(o+Vector2(r*face,-31),15,WHITE,10)
				spray(o+Vector2(r*face,-31),Vector2(face,0),9,6,0.4,ICE)
		"upper":
			arc.call(0,-38,r,60,1.15,-3.2,18,ICE)
			arc.call(0,-38,r*0.7,42,1.0,-2.9,8,STEEL,0.2)
		"counter":
			arc.call(0,-34,r,44,2.1,-3.8,18,ICE)
			arc.call(0,-34,r*0.86,50,-2.3,3.3,12,GOLD,0.3,0.25)
		"draw","charged":
			line.call(-r*0.7,-24,r+34,-34,10 if s.id=="draw" else 15,ICE)
			if s.id=="charged":
				line.call(-r*0.4,-40,r+10,-20,5,STEEL)
			if first:
				ring(o+Vector2(20*face,-29),30,ICE,12,0.5)
		"flash":
			for i in 2+s.level*2:
				var k = clampf((float(s.age)-i*1.1)/3.0,0,1)
				var slant = [-0.05,0.09,-0.16,0.2,-0.26,0.05,0.3,-0.34][i]
				var d = Vector2(330*face,0).rotated(slant*face)
				var mid = o+Vector2(60*face,-30-((i*7)%16-8))
				cut(c,mid-d,(mid-d).lerp(mid+d,k),(9+s.level*2 if i==0 else 4.0)*(1-out),ICE if i%2 else WHITE,fade)
			if first:
				flare(o+Vector2(50*face,-30),90,ICE,10)
				for i in 8:
					spray(o+Vector2((i*34-40)*face,-30),Vector2(face,-0.2),3,6,0.6,ICE,"spark",20)
		# Hammer: heavy, hot, dirty.
		"h1":
			arc.call(0,-32,r,42,-2.6,3.5,22,FIRE)
			if live: spray(o+Vector2(r*0.8*face,-20),Vector2(face,-0.3),2,3,0.8,FIRE,"ember",22)
		"h2":
			arc.call(0,-32,r,40,1.0,-3.8,22,FIRE)
			if live: spray(o+Vector2(r*0.8*face,-34),Vector2(-face,-0.5),2,3,0.8,FIRE,"ember",22)
		"tap","smash1","smash2","smash3","collapse","drop","quake":
			var power = {"tap":0,"drop":2,"quake":3,"smash1":1,"smash2":2,"smash3":3,"collapse":5}[s.id]
			var hot = WHITE if s.id=="collapse" else FIRE
			arc.call(0,-34,54,54,-2.7,3.1,20+power*4,hot)
			if power>1:
				arc.call(0,-34,40,40,-2.7,3.0,10+power*2,GOLD,0.15)
			if first:
				var at = ground+Vector2(36*face,0)
				slam(at,18+power*7,FIRE if power>2 else DUST)
				marks[-1].c = FIRE
				flare(at,30+power*12,FIRE,9)
				spray(at,Vector2.UP,6+power*4,7,1.0,FIRE,"ember",34)
				if power>3:
					mark(at,60,"scorch")
			if s.id=="quake":
				for side in [-1,1]:
					for i in 9:
						var x = side*(18+i*maxf(12,(r-18)/9.0))
						var k = clampf((s.age-i*1.3)/4.0,0,1)*(1-out)
						var high = k*(16+absf(sin(i*3.6))*30)
						if high<1:
							continue
						var foot = ground+Vector2(x,0)
						var peak = foot+Vector2(side*5,-high)
						c.draw_colored_polygon(PackedVector2Array([foot-Vector2(8,0),peak-Vector2(0,2),foot+Vector2(8,0)]),INK)
						c.draw_colored_polygon(PackedVector2Array([foot-Vector2(5,0),peak,foot+Vector2(4,0)]),STONE)
						c.draw_line(foot+Vector2(2,0),peak,FIRE,2)
						c.lights.append([foot,peak,Color(FIRE,0.3*(1-out)),9])
						if live and s.age==int(i*1.3)+1:
							spray(foot,Vector2(side*0.4,-1),5,5,0.5,STONE,"chip",30)
							spray(foot,Vector2.UP,3,4,0.6,FIRE,"ember",26)
		# Dual blades: thin, doubled, never still.
		"d1":
			line.call(-10,-30,r+12,-33,8,JADE)
			line.call(-4,-24,r,-27,3,WHITE)
		"d2":
			arc.call(0,-30,r,34,-1.9,2.6,12,JADE)
			arc.call(0,-30,r*0.75,26,-1.7,2.4,6,WHITE,0.2)
		"d3":
			line.call(-6,-54,r+8,-8,9,JADE)
			line.call(-6,-6,r+8,-56,9,JADE)
			if first: ring(o+Vector2(r*0.55*face,-31),18,JADE,10)
		"d4","spin":
			var laps = s.age*0.62
			for i in 3:
				sweep(c,o+Vector2(0,-30+i*7-7),Vector2((r-i*4)*face,13+i*4),laps+i*TAU/3,2.3,1.0,0.0,9.0*(1-out),JADE if i!=1 else WHITE,fade,(i-1)*0.12)
			if live: spray(o+Vector2(r*cos(laps)*face,-26),Vector2(-sin(laps),-0.3),2,4,0.5,JADE)
		"d5":
			arc.call(0,-30,r,48,-2.4,3.0,14,JADE)
			arc.call(8,-28,r*0.85,42,-2.2,2.8,10,WHITE,0.2)
			if first: ring(ground+Vector2(r*0.7*face,0),26,JADE,12,0.25)
		"a1": arc.call(0,-26,r,30,-0.8,3.2,11,JADE)
		"a2": arc.call(0,-28,r,34,1.2,-3.6,12,JADE)
		"a3":
			arc.call(0,-26,r,36,-1.9,4.0,12,JADE)
			arc.call(0,-26,r*0.7,24,1.2,-4.0,7,WHITE,0.1)
		"a4":
			arc.call(0,-28,r,48,-2.8,4.4,17,JADE)
			line.call(0,-66,r*0.7,10,7,WHITE)
		"flurry":
			var body = c.f.b-Vector2(0,c.f.boss.cfg.height*0.55)
			for i in 5:
				var k = s.age*3+i
				var dir = Vector2.RIGHT.rotated(sin(k*12.9)*PI)*(26+(k*7)%22)
				var at = body+Vector2(sin(k*7.1)*16,cos(k*5.3)*14)
				cut(c,at-dir,at+dir,(5.0-i*0.7)*(1-out),JADE if i%2 else WHITE,fade*(1-i*0.14))
			if live:
				spray(body,Vector2.UP,3,6,PI,JADE)
			for i in 4:
				var d = 1 if i%2 else -1
				c.hero.paint(c,c.f.b+Vector2(d*(25+i*5),-12+sin(s.age+i)*16),-d,Color(0.3,2,2,0.5*fade))
		"shadow":
			line.call(-30,4,62,-74,15,JADE)
			line.call(-20,-60,54,-4,7,WHITE)
			for i in 3:
				c.hero.paint(c,o+Vector2((38+i*15)*face,0),face,Color(0.3,2,2,(0.45-i*0.12)*fade))
			if first: flare(o+Vector2(10*face,-30),60,JADE,9)
		# Bow: a snap of air at the string.
		"shot1","shot2","pierce","sky","retreat","rain":
			var big = s.id in ["pierce","sky","rain"]
			if first:
				var at = c.hero.world(s.p,face,c.hero.tip)
				var dir = Vector2.UP if s.id=="rain" else Vector2(face,0)
				ring(at,24 if big else 11,LIME,12 if big else 8,1.0,4 if big else 2)
				if big:
					ring(at+dir*12,15,WHITE,10)
					flare(at,44,LIME,8)
				spray(at,dir,14 if big else 5,7 if big else 4,0.5 if big else 0.8,LIME)
				spray(at,-dir,4,2.5,0.6,DUST,"smoke",14)

func head_of(s):
	return 1-pow(1-clampf(float(s.age+1)/s.active,0,1),2.2)

func boss_swing(c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		# Garon: broad steel with rust burning off it.
		"cut": arc.call(0,-36,r,50,-2.4,3.0,24,RUST)
		"fast": arc.call(0,-33,r,38,-3.0,3.6,19,RUST)
		"reverse":
			arc.call(0,-36,r,56,1.1,-3.0,23,RUST)
		"riposte":
			arc.call(0,-34,r,46,-2.9,3.4,26,GOLD)
			arc.call(0,-34,r*0.75,34,-2.7,3.1,10,STEEL,0.2)
		"rise":
			arc.call(0,-42,r,76,1.3,-3.1,28,RUST)
			arc.call(0,-42,r*0.72,56,1.2,-2.8,12,STEEL,0.2)
			if first: spray(ground+Vector2(30*face,0),Vector2(0.3*face,-1),14,7,0.4,STONE,"chip",34)
		"chop","slam":
			arc.call(0,-40,r*0.95 if s.id=="chop" else 56.0,66,-2.6,3.1,28,RUST)
			arc.call(0,-40,r*0.66 if s.id=="chop" else 40.0,46,-2.5,3.0,12,STEEL,0.15)
			if first:
				var at = ground+Vector2((r*0.75 if s.id=="chop" else 14.0)*face,0)
				slam(at,40 if s.id=="slam" else 24)
				marks[-1].c = RUST
				flare(at,64 if s.id=="slam" else 40,GOLD,9)
				spray(at,Vector2.UP,10,7,0.9,RUST,"ember",30)
			if s.id=="slam" and live:
				for side in [-1,1]:
					spray(ground+Vector2(side*s.age*34,0),Vector2(side*0.4,-1),5,4,0.4,DUST,"smoke",20)
		"duel":
			arc.call(0,-36,r,44,-2.9,3.3,30,GOLD)
			line.call(-10,-36,r+26,-34,11,STEEL)
			if first:
				flare(o+Vector2(r*0.6*face,-34),80,GOLD,10)
				spray(o+Vector2(r*0.7*face,-34),Vector2(face,0),18,8,0.5,GOLD)
		"thrust":
			line.call(-6,-25,r+18,-25,14,STEEL)
			line.call(10,-33,r-8,-28,3,RUST)
			line.call(10,-17,r-12,-22,3,RUST)
			if first:
				ring(o+Vector2(r*0.9*face,-25),18,WHITE,10)
				spray(o+Vector2(r*face,-25),Vector2(face,0),12,7,0.35,RUST)
		"bash":
			for i in 3:
				arc.call(8+i*9,-34,30,40,-1.15,2.3,10-i*2,STEEL if i==0 else RUST,i*0.12)
			if first:
				ring(o+Vector2(40*face,-34),34,WHITE,11)
				spray(o+Vector2(40*face,-34),Vector2(face,0),14,7,0.9,GOLD)
		"spin":
			var lap = s.age*0.8
			for i in 2:
				sweep(c,o+Vector2(0,-20),Vector2(r*0.5*face,14-i*3),lap+i*PI,2.9,1.0,0.0,16.0*(1-out),RUST if i==0 else STEEL,fade)
			if live:
				for side in [-1,1]:
					spray(ground+Vector2(side*r*0.45,0),Vector2(side,-0.4),2,4,0.4,RUST)
					spray(ground+Vector2(side*r*0.3,0),Vector2(side,-0.2),1,3,0.3,DUST,"smoke",18)
		"stance":
			# A wall of light before the shield: striking it is a mistake.
			var beat_ = 0.6+0.4*sin(s.age*0.35)
			for i in 3:
				sweep(c,o+Vector2((8+i*5)*face,-34),Vector2(28*face,38),-1.25,2.5,1.0,0.0,(9.0-i*3)*beat_,GOLD if i==0 else STEEL,fade)
			if live and s.age%5==0:
				spray(o+Vector2(36*face,-34+rng.randi_range(-26,26)),Vector2(0,-1),1,1.5,0.3,GOLD,"ember",22)
		"throw_back":
			# The blade slaps back into his hand.
			if first:
				var palm = o+Vector2(18*face,-34)
				ring(palm,26,STEEL,11)
				flare(palm,44,GOLD,8)
				spray(palm,Vector2(-face,-0.3),12,6,0.8,GOLD)
		"blink":
			if first:
				ring(o-Vector2(0,30),36,CREAM,14)
				spray(o-Vector2(0,30),Vector2.UP,14,3,PI,ASH,"smoke",28)
				spray(o-Vector2(0,30),Vector2.UP,10,4,PI,CREAM,"ember",30)
		"crescent","throw":
			arc.call(0,-34,46,52,1.2 if s.id=="crescent" else -2.6,-2.6 if s.id=="crescent" else 2.8,20,STEEL)
			if first: ring(o+Vector2(44*face,-30),24,STEEL,10)
		"rift":
			arc.call(0,-26,50,40,2.0,-2.6,20,RUST)
			if first: slam(ground+Vector2(38*face,0),18,RUST)
		"blast":
			if first:
				var at = o-Vector2(0,34)
				for k in 3:
					ring(at,r*(1.0-k*0.24),[GOLD,RUST,WHITE][k],16+k*3,1.0,7-k*2)
				flare(at,r*1.2,GOLD,12)
				spray(at,Vector2.UP,40,9,PI,RUST,"ember",30)
				spray(at,Vector2.UP,20,8,PI,GOLD)
				mark(ground,60,"scorch")
			var heart = o-Vector2(0,34)
			for i in 18:
				var dir = Vector2.RIGHT.rotated(i*TAU/18+0.13*sin(i*5.0))
				var far = r*(0.72+0.28*absf(sin(i*2.7)))*maxf(0.6,head_of(s))
				cut(c,heart+dir*r*0.15*(1+out*3),heart+dir*far,(15.0-(i%3)*4)*(1-out),[FIRE,GOLD,RUST][i%3],fade)
		"blades":
			if first:
				slam(ground+Vector2(16*face,0),26,RUST)
				flare(ground,50,RUST,9)
		"rush","rush2","dash","dash2","dive","glide":
			var v = c.f.b-s.get("last",c.f.b)
			s.last = c.f.b
			var back_ = -v.normalized() if v.length()>1 else Vector2(-face,0)
			var tint = ACCENT.get(c.f.boss.cfg.name,WHITE)
			var high = c.f.boss.cfg.height
			var side = back_.orthogonal()
			for i in 6:
				var length = (70+(i*37+s.age*23)%60)*(1-out)
				var at = o-Vector2(0,high*0.5)+side*(i-2.5)*high/6.0-back_*(16-i*4)
				cut(c,at+back_*length,at,3.5 if i%2 else 2.0,tint,0.75*fade)
			# Compressed air in front.
			arc.call(16,-high*0.5,34,high*0.55,-1.2,2.4,10,WHITE)
		# Iella: lantern light hardened into a blade.
		"scythe":
			arc.call(0,-34,r,58,-2.7,3.5,26,CREAM)
			arc.call(0,-34,r*0.74,42,-2.5,3.2,12,ASH,0.15)
			if live: spray(o+Vector2(r*0.6*face,-30),Vector2(face,-0.5),3,3,0.9,CREAM,"ember",26)
		"grab":
			for i in 4:
				arc.call(6,-34,r*(1-i*0.13),46-i*9,-1.5+i*0.05,1.5-i*0.1,9,ASH if i%2 else CREAM,i*0.06)
				arc.call(6,-34,r*(1-i*0.13),46-i*9,1.5-i*0.05,-1.5+i*0.1,9,ASH if i%2 else CREAM,i*0.06)
			if first: ring(o+Vector2(r*0.6*face,-34),30,CREAM,10)
		"spiral","spiral_back","festival","homing","rain","fan","pillar","ring","clones","bounce","curse","chain","collapse","boomerang","beam","drain":
			if first:
				var at = c.knight.world(c.f.b,c.f.boss.face,c.knight.tip)
				ring(at,34,CREAM,14)
				ring(at,20,WHITE,9,1.0,2)
				flare(at,60,CREAM,12)
				spray(at,Vector2.UP,16,4,PI,CREAM,"ember",30)
				spray(at,Vector2.UP,7,2.5,PI,ASH,"smoke",26)
			if s.id=="boomerang":
				arc.call(0,-34,56,50,-2.7,3.3,20,CREAM)
		# Volkar: claws and current.
		"claw","claw2","hunt":
			var up = s.id=="claw2"
			for i in 4:
				arc.call(26+i*7,-30,r*0.74-i*6,50-i*5,1.1 if up else -2.2,-2.7 if up else 2.9,11,BOLT if i%2==0 else WHITE,i*0.05)
			if first:
				var at = o+Vector2(r*0.7*face,-28)
				spray(at,Vector2(face,-0.4 if up else 0.3),10,7,0.7,BOLT,"arc",12)
				spray(at,Vector2(face,-0.3),8,6,0.8,BOLT)
				mark(ground+Vector2(r*0.6*face,0),16)
		"bite":
			for side in [-1,1]:
				arc.call(44,-32,r*0.6,30,side*2.2,-side*2.1,15,BOLT)
				for i in 4:
					var x = 44+18+i*10
					var gap_ = 16*(1-clampf(s.age/3.0,0,1))
					line.call(x,-32+side*(22+gap_-20),x-3,-32+side*(gap_),5,WHITE)
			if first:
				ring(o+Vector2(72*face,-32),22,WHITE,9)
				spray(o+Vector2(72*face,-32),Vector2(face,0),12,6,PI,BOLT,"arc",12)
		"tail":
			for i in 2:
				arc.call(0,-12,r*0.5-i*12,15-i*4,2.7,-5.4 if i==0 else -5.0,17-i*6,BOLT if i==0 else WHITE)
			if live:
				for side in [-1,1]:
					spray(ground+Vector2(side*r*0.4,0),Vector2(side,-0.5),3,5,0.4,DUST,"smoke",20)
					spray(ground+Vector2(side*r*0.4,0),Vector2(side,-0.8),2,5,0.5,STONE,"chip",26)
		"pounce","burrow":
			if first:
				slam(ground,44)
				marks[-1].c = BOLT
				flare(ground-Vector2(0,16),74,BOLT,10)
				spray(ground,Vector2.UP,18,9,0.7,STONE,"chip",40)
				spray(ground-Vector2(0,10),Vector2.UP,12,7,1.2,BOLT,"arc",14)
		"bolts","storm","tempest","charge","field","orbs":
			if first:
				var at = c.knight.world(c.f.b,c.f.boss.face,c.knight.tip)
				ring(at,44,BOLT,14)
				flare(at,70,BOLT,11)
				spray(at,Vector2.UP,16,7,1.4,BOLT,"arc",16)

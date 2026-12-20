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
const Pose = preload("res://poses.gd")
const LINGER = 9
const MOST = 200
const ACCENT = {"녹슨 기사 가론":RUST,"등불 마녀 이엘라":CREAM,"천둥 짐승 볼카르":BOLT,"태엽 거신 오르곤":FIRE,"달그림자 검무희 세린":Color("cfe0ff")}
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

# How wide a body looks while it turns on its heel.
static func facing(turn):
	var c = cos(turn*TAU)
	return signf(c)*maxf(0.45,absf(c)) if c else 0.45

# The blade leaves its own shape in the air: everything between the last pose and this one, measured off the real arm.
const EDGE = {"katana":ICE,"hammer":FIRE,"dual":Color("65efd9"),"great":Color("c9ced9"),"sickle":Color("f59ac1"),"knuckle":Color("8fb8ff")}
var ribbon := []
var last_pose := []
var last_go := []
var ribbon_at := -1
func follow(a,pose,go,spin):
	var f = a.f
	var w = f.weapon
	if f.time==ribbon_at: return
	ribbon_at = f.time
	for item in ribbon.duplicate():
		item.age += 1
		if item.age>item.life: ribbon.erase(item)
	var id = w.config.get("id","katana")
	var before = last_pose
	var was = last_go
	last_pose = pose.duplicate()
	last_go = go
	if not EDGE.has(id) or not w.move or w.sheathed() or spin or before.size()!=pose.size() or w.get("thrown")==true: return
	var s = w.stats
	# Heavy heads start to fall just before they strike.
	var lead = 2 if id in ["hammer","great"] and pose[4]-before[4]>20 else 0
	if id in ["katana","dual","sickle"] and pose[4]>before[4]: lead = 1
	if w.age<=s.wind-lead or w.age>s.wind+s.active+s.end*0.4: return
	var turn = absf(pose[4]-before[4])
	var to = go[2] if go[2]>=was[2] else 1.0
	if turn<3 and absf(to-was[2])<0.02 and id!="knuckle": return
	var n = clampi(ceili(turn/9.0+absf(to-was[2])*24),2,26)
	var inner = 0.3 if id=="katana" else 0.55 if id=="great" else 0.5 if id=="dual" else 0.6 if id=="sickle" else 0.0
	var life = 7+int(minf(5,turn/40.0))
	for side in 2 if id=="dual" else 1:
		var strip = []
		for i in n+1:
			var t = float(i)/n
			var g = a.hero.ghost(Pose.chain(before,pose,t,t,t))
			var hand = g[1+side*2]
			var tip = g[2+side*2]
			var yaw = lerpf(was[2],to,t)*TAU
			var base = f.p+Vector2(lerpf(was[0],go[0],t)*f.face,-lerpf(was[1],go[1],t))
			var place = func(v):
				var d = v-a.hero.ORIGIN
				return base+Vector2(d.x*cos(yaw)*f.face,minf(d.y+absf(d.x)*sin(yaw)*0.22,0))
			var root = hand.lerp(tip,inner)
			if id=="hammer": root = tip-(tip-hand).normalized()*12
			elif id=="knuckle": root = hand+(g[0]-hand).limit_length(9)
			strip.append([place.call(root),place.call(tip+(tip-hand).normalized()*(10 if id=="hammer" else 2))])
		ribbon.append({"from":0.0 if w.age<=s.wind+1 and (ribbon.is_empty() or ribbon[-1].age>0 and ribbon[-1].move!=w.move) else 1.0,"move":w.move,"strip":strip,"age":0,"life":life,"c":EDGE[id]})

func trail(c):
	for item in ribbon:
		# Thins toward the edge as it fades.
		var t = float(item.age)/item.life
		for i in item.strip.size()-1:
			var p = item.strip[i]
			var q = item.strip[i+1]
			var u = float(i+1)/item.strip.size()
			# A crescent: a hair at the start of the cut, the full blade at its end.
			var wide = lerpf(item.from,1,u)
			var show = (1-t)*(1-t*0.3)*lerpf(0.45,1,wide)
			var pa = p[0].lerp(p[1],1-(1-t*0.8)*pow(lerpf(item.from,1,u-1.0/item.strip.size()),1.3)*0.9)
			var qa = q[0].lerp(q[1],1-(1-t*0.8)*pow(wide,1.3)*0.9)
			if (q[1]-p[1]).length()>70: continue
			quad(c,[pa,p[1],q[1],qa],Color(item.c,0.04*show),Color(item.c,0.9*show))
			c.draw_line(p[1]+(p[1]-pa).normalized(),q[1]+(q[1]-qa).normalized(),Color(INK,0.55*show),2)
			quad(c,[pa.lerp(p[1],0.72),p[1],q[1],qa.lerp(q[1],0.72)],Color(WHITE,0.25*show),Color(WHITE,show))
			c.lights.append([PackedVector2Array([pa,p[1],q[1],qa]),PackedColorArray([Color(item.c,0),Color(item.c,0.16*show),Color(item.c,0.16*show),Color(item.c,0)])])

func quad(c,points,near,far):
	var v = PackedVector2Array(points)
	for tri in [[0,1,2],[0,2,3]]:
		c.draw_primitive(PackedVector2Array(tri.map(func(i): return v[i])),PackedColorArray(tri.map(func(i): return near if i in [0,3] else far)),PackedVector2Array())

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
	trail(c)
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
		normal.append((Vector2(cos(a)*r.y,sin(a)*r.x)*signf(r.x*r.y)).normalized().rotated(tilt))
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
	var own = c.f.weapon.get("FX")
	if own and own.paint(self,c,s,arc,line,first,live,ground,r,face,o,fade,out): return
	match s.id:
		# Katana: thin, cold, exact.
		# The plain cuts are drawn by the blade itself (see follow).
		"j1","j2": pass
		"j3":
			if first:
				ring(ground+Vector2(r*face,-6),20,WHITE,10,0.4)
				spray(ground+Vector2(r*face,-4),Vector2(face*0.6,-1),9,6,0.5,ICE)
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
		"step":
			# One straight bite through the whole dash.
			line.call(-r*3.2,-26,r+20,-26,15,ICE)
			line.call(-r*2.6,-37,r-4,-31,4,WHITE)
			line.call(-r*2.6,-14,r-4,-21,4,STEEL)
			for i in 3:
				c.hero.paint(c,o-Vector2((24+i*22)*face,0),face,Color(0.5,1.2,2.4,(0.5-i*0.14)*fade))
			if first:
				ring(o+Vector2((r+14)*face,-26),30,ICE,12)
				spray(ground,Vector2(-face,-0.4),10,6,0.4,DUST,"smoke",20)
			if live: spray(o+Vector2(r*face,-26),Vector2(-face,-0.2),4,7,0.4,ICE)
		"fall":
			for i in 5:
				var x = (i-2)*15
				line.call(x,-150+absi(i-2)*34,x*0.5,0,13 if i==2 else 5,WHITE if i==2 else ICE)
			if first:
				slam(ground,44,ICE)
				marks[-1].c = ICE
				flare(ground-Vector2(0,10),90,ICE,10)
				spray(ground,Vector2.UP,22,8,1.1,ICE)
			for side in [-1,1]:
				for i in 3:
					var far = (18+i*17)*minf(1,s.age/3.0+0.4)
					cut(c,ground+Vector2(side*far,0),ground+Vector2(side*(far+10),-34+i*9),8*(1-out),ICE,fade)
		"still":
			# The blade goes home: one thin glint and everything holds its breath.
			if first:
				ring(o+Vector2(-4*face,-26),46,WHITE,16,1.0,2)
				ring(o+Vector2(-4*face,-26),30,ICE,12)
				flare(o+Vector2(-4*face,-26),50,ICE,10)
			line.call(-40,-26,34,-26,3,WHITE)
			line.call(-3,-60,-3,6,3,ICE)
		"scale":
			arc.call(0,-36,r,62,-2.7,3.6,28,GOLD)
			arc.call(0,-36,r*0.8,50,2.2,-4.2,16,ICE,0.1)
			arc.call(0,-36,r*0.6,36,-2.5,3.4,10,WHITE,0.2)
			for i in 7:
				# Scales peel back from the cut.
				var a = -1.9+i*0.5
				var at = o+Vector2(cos(a)*r*0.95*face,-36+sin(a)*56)
				cut(c,at,at+Vector2(cos(a+0.8)*face,sin(a+0.8))*22,9*(1-out),GOLD if i%2 else ICE,fade)
			if first:
				slam(ground+Vector2(40*face,0),30,GOLD)
				flare(o+Vector2(34*face,-30),100,GOLD,11)
				spray(o+Vector2(34*face,-30),Vector2(face,-0.3),30,9,1.0,GOLD)
		# Hammer: heavy, hot, dirty.
		"uplift":
			arc.call(0,-44,r,78,1.5,-3.4,30,FIRE)
			arc.call(0,-44,r*0.7,56,1.4,-3.1,14,GOLD,0.15)
			for i in 4:
				line.call(14+i*13,2,20+i*12,-54-i*17,7-i,FIRE if i%2 else GOLD)
			if first:
				mark(ground+Vector2(26*face,0),26)
				flare(ground+Vector2(28*face,-20),56,FIRE,9)
				spray(ground+Vector2(28*face,0),Vector2(0.2*face,-1),20,9,0.35,STONE,"chip",38)
				spray(ground+Vector2(28*face,0),Vector2(0.1*face,-1),12,8,0.4,FIRE,"ember",34)
		"crush":
			for n in 2:
				var hit_at = n*s.active/2
				var k = s.age-hit_at
				if k<0: continue
				var gone = clampf((k-3)/8.0,0,1)
				sweep(c,o+Vector2(0,-34),Vector2((54+n*8)*face,56+n*8),-2.7,3.1,maxf(0.74,minf(1,(k+1)/4.0)),gone,(24+n*8)*(1-gone*0.6),WHITE if n else FIRE,1-gone)
				if k==0 and s.get("slammed",-1)!=n:
					s.slammed = n
					var at = ground+Vector2((34+n*14)*face,0)
					slam(at,30+n*18,FIRE)
					marks[-1].c = FIRE
					flare(at,60+n*34,FIRE,10)
					spray(at,Vector2.UP,14+n*12,8+n*2,0.9,FIRE,"ember",36)
		"bulwark":
			# A wall of hot iron pushed forward.
			for i in 4:
				arc.call(4+i*9,-36,40,58-i*4,-1.35,2.7,20-i*4,[WHITE,GOLD,FIRE,RUST][i],i*0.08)
			if first:
				slam(ground+Vector2(44*face,0),46,GOLD)
				marks[-1].c = GOLD
				for i in 3: ring(o+Vector2((36+i*12)*face,-34),40+i*18,[WHITE,GOLD,FIRE][i],14+i*4,1.0,6-i)
				flare(o+Vector2(44*face,-34),120,GOLD,12)
				spray(o+Vector2(44*face,-34),Vector2(face,0),34,10,0.8,FIRE)
		"h1":
			if live: spray(o+Vector2(r*0.8*face,-20),Vector2(face,-0.3),2,3,0.8,FIRE,"ember",22)
		"h2":
			if first:
				slam(ground+Vector2(44*face,0),24,DUST)
				flare(ground+Vector2(44*face,-6),40,FIRE,8)
				spray(ground+Vector2(44*face,0),Vector2(0,-1),10,7,0.9,FIRE,"ember",26)
		"tap","smash1","smash2","smash3","collapse","drop","quake":
			var power = {"tap":0,"drop":2,"quake":3,"smash1":1,"smash2":2,"smash3":3,"collapse":5}[s.id]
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
			pass
		"d2":
			pass
		"d3":
			if first: ring(o+Vector2(r*0.55*face,-31),18,JADE,10)
		"d4","spin":
			var laps = s.age*0.62
			for i in 3:
				sweep(c,o+Vector2(0,-30+i*7-7),Vector2((r-i*4)*face,13+i*4),laps+i*TAU/3,2.3,1.0,0.0,9.0*(1-out),JADE if i!=1 else WHITE,fade,(i-1)*0.12)
			if live: spray(o+Vector2(r*cos(laps)*face,-26),Vector2(-sin(laps),-0.3),2,4,0.5,JADE)
		"d5":
			if first: ring(ground+Vector2(r*0.7*face,0),26,JADE,12,0.25)
		"a1","a2","a3": pass
		"a4":
			if first: ring(o+Vector2(r*0.6*face,-24),20,JADE,10)
		"soar":
			arc.call(0,-40,r,72,1.4,-3.3,14,JADE)
			arc.call(6,-36,r*0.75,56,1.2,-3.0,8,WHITE,0.15)
			line.call(-12,4,-4,-62,6,JADE)
			line.call(12,4,16,-74,6,WHITE)
			if first:
				ring(ground,40,JADE,13,0.25)
				spray(ground,Vector2.UP,10,7,0.5,JADE)
				spray(ground,Vector2.UP,8,3,1.2,DUST,"smoke",20)
		"plunge":
			for i in 6:
				var a = i*TAU/6+s.age*0.5
				var at = ground-Vector2(0,10)
				cut(c,at,at+Vector2(cos(a)*r*1.2,sin(a)*20),8*(1-out),JADE if i%2 else WHITE,fade)
			arc.call(0,-12,r*1.15,20,0.0,TAU*0.97,16,JADE)
			if first:
				slam(ground,34,JADE)
				marks[-1].c = JADE
				flare(ground-Vector2(0,12),66,JADE,9)
				spray(ground,Vector2.UP,20,7,1.2,JADE)
		"cross":
			# Two long cuts that meet where the enemy stands.
			var back_x = -r*1.6
			line.call(back_x,-64,r+10,4,16,JADE)
			line.call(back_x,4,r+10,-64,16,WHITE)
			line.call(back_x,-58,r,-2,5,WHITE)
			line.call(back_x,-2,r,-58,5,JADE)
			for i in 4:
				c.hero.paint(c,o-Vector2((18+i*20)*face,0),face,Color(0.3,2,2,(0.5-i*0.11)*fade))
			if first:
				ring(o+Vector2(-r*0.3*face,-30),46,JADE,13)
				flare(o+Vector2(-r*0.3*face,-30),80,JADE,10)
			if live: spray(o-Vector2(0,28),Vector2(-face,0),5,7,0.8,JADE)
		"flow":
			# Six reverse-grip cuts, each from a new side.
			var n = clampi(int(s.age*6/maxf(1,s.active)),0,5)
			for k in range(maxi(0,n-2),n+1):
				var gone = clampf((s.age-(k+1)*s.active/6.0)/7.0,0,1)
				var side = 1 if k%2 else -1
				sweep(c,o+Vector2(8*face,-30),Vector2((r-4+k*2)*face,40-k%3*11),-2.2*side,4.1*side,1,gone,(14+k)*(1-gone),[JADE,WHITE][k%2],1-gone,(k-2.5)*0.22)
			if live and s.age%4==0:
				var at = o+Vector2(r*0.7*face,-30)
				spray(at,Vector2(face,-0.2+0.4*(n%2)),8,7,0.7,JADE)
				ring(at,14+n*4,WHITE if n==5 else JADE,9)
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
		"shot1","shot2","pierce","sky","retreat","rain","snap","scatter","strafe","boom":
			var big = s.id in ["pierce","sky","rain","snap","scatter","boom"]
			if s.id=="scatter":
				for i in 5:
					var v = Vector2(face,0).rotated(deg_to_rad(-22+i*11))
					cut(c,o-Vector2(0,33)+v*18,o-Vector2(0,33)+v*(70+(2-absi(i-2))*16),7*(1-out),LIME if i%2 else WHITE,fade)
			elif s.id=="boom":
				arc.call(14,-32,24,34,-1.4,2.8,12,FIRE)
				if first:
					flare(o+Vector2(24*face,-32),76,FIRE,10)
					spray(o+Vector2(24*face,-32),Vector2(face,0),16,8,0.5,FIRE,"ember",24)
			elif s.id=="snap" and first:
				spray(ground,Vector2(-face,-0.4),8,5,0.4,DUST,"smoke",18)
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
	var own = c.f.boss.get("FX")
	if own and own.paint(self,c,s,arc,line,first,live,ground,r,face,o,fade,out): return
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
		"chop","late","slam":
			arc.call(0,-40,56.0 if s.id=="slam" else r*0.95,66,-2.6,3.1,28,RUST)
			arc.call(0,-40,40.0 if s.id=="slam" else r*0.66,46,-2.5,3.0,12,STEEL,0.15)
			if first:
				var at = ground+Vector2((14.0 if s.id=="slam" else r*0.75)*face,0)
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

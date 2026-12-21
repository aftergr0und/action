extends "res://fx_brush.gd"
# Every skill on screen. Weapon skills are slot*4+skill, elements 100 and up.
# Each plays in four layers: light gathers, a flash, the body of the skill, then what it leaves behind.
# View only: the fight never reads anything here.

const S = preload("res://settings.gd")
const INK = Color("12131f")
const STONE = Color("6b6270")
const JADE = Color("65efd9")
const LIME = Color("c8f07a")
const TINT = {0:Color("a9dcff"),1:Color("cfe4ff"),2:Color("ffe9b0"),3:Color("7f9dff"),
	4:Color("ff8a3c"),5:Color("ffb25a"),6:Color("ff6a3a"),7:Color("ffd257"),
	8:Color("65efd9"),9:Color("a6ffe9"),10:Color("c58cf0"),11:Color("d6fff0"),
	12:Color("c8f07a"),13:Color("ff944e"),14:Color("a6f0c0"),15:Color("e2ff9a"),
	16:Color("ffd36b"),17:Color("ffe3a0"),18:Color("ffd36b"),19:Color("fff0c0"),
	20:Color("f59ac1"),21:Color("ffb3d3"),22:Color("e78cc0"),23:Color("ffd0e4"),
	24:Color("a8c8ff"),25:Color("8fb8ff"),26:Color("8fb8ff"),27:Color("d6e4ff"),
	28:Color("f0cf9a"),29:Color("ffe6bd"),30:Color("f0cf9a"),31:Color("fff0d2"),
	32:Color("9ff4ff"),33:Color("c9f9ff"),34:Color("9ff4ff"),35:Color("ffb27a")}
# Newer weapons draw their own climax.
const ARMS = {4:preload("res://great_fx.gd"),5:preload("res://sickle_fx.gd"),6:preload("res://knuckle_fx.gd"),7:preload("res://staff_fx.gd"),8:preload("res://charge_fx.gd")}
# Share of the light left while the boss winds up: its warning must read through any effect.
const HUSH = 0.35
# Ticks each blow stays visible.
const STAY = {0:44,1:38,2:48,3:38,4:46,5:40,6:50,7:38,8:38,9:44,10:42,11:36,
	12:48,13:48,14:42,15:36,16:48,17:44,18:48,19:50,20:46,21:44,22:52,23:48,
	24:40,25:44,26:46,27:46,28:46,29:48,30:40,31:44,32:48,33:44,34:46,35:52,
	116:68,118:54,120:44,122:62,125:56,126:62,127:56}
var shows := []
var blows := []
var veil := 0.0
var veil_goal := 0.0
var rays := 0
var ray_at := Vector2.ZERO
var ray_tint := WHITE
var clock := 0

func tint(f,id):
	if id<100: return TINT[id]
	for kind in f.cast.E.kinds.values():
		if int(kind.art)==id: return Color(kind.color).lerp(WHITE,0.12)
	return WHITE

func begin(a,id,at):
	var c = tint(a.f,id)
	shows.append({"id":id,"c":c,"p":at,"face":a.f.face,"age":0})
	if shows.size()>4: shows.pop_front()
	veil_goal = 0.62
	if id in [4,6,16,18,21,26,29,35]: a.fx.ring(at,46,c,12,0.34)
	a.sound_requested.emit("swing" if id<100 else "lantern")

# last marks the blow that deserves the whole screen.
func blow(a,id,at,last):
	var c = tint(a.f,id)
	var f = a.f
	var floor_at = Vector2(at.x,f.cfg.floor)
	blows.append({"id":id,"c":c,"p":at,"from":f.p-Vector2(0,21),"face":f.face,"age":0,"last":last,"n":blows.size()%6,"level":f.weapon.get("level") if id==0 else 3})
	if blows.size()>8: blows.pop_front()
	a.fx.flare(at,84 if last else 44,c,7 if last else 5)
	a.fx.spray(at,Vector2(f.face,-0.5).normalized(),18 if last else 6,10 if last else 6,1.15,c,"spark",24)
	if not last:
		a.jolt("weak",Vector2(f.face,0))
		a.freeze = maxi(a.freeze,3)
		return
	a.punch = int(a.feel.zoom_ticks)
	if id:	# Flash Strike keeps its own stop per level of energy.
		a.freeze = maxi(a.freeze,int(a.feel.climax))
		a.invert = maxi(a.invert,2)
	a.split = int(a.feel.split)
	a.jolt("skill")
	a.shockwave(at)
	a.sound_requested.emit("hit_skill")
	rays = 9
	ray_at = at
	ray_tint = c
	veil_goal = 0.75
	if id in [2,4,5,6,13,16,18,19,21,22,25,26,27,29,35,116,120,125]:
		a.fx.slam(floor_at,54,c)
		a.fx.mark(floor_at,56,"scorch" if id in [6,13,116,120] else "crack")
		a.fx.marks[-1].c = c
	if id in [2,4,6,16,18,118]: a.fx.spray(floor_at,Vector2.UP,19,10,0.75,STONE if id!=118 else c,"chip",46)
	if id in [4,6,13,116]: a.fx.spray(floor_at,Vector2.UP,21,9,0.72,c,"ember",50)
	if id in [4,6,13]:
		for side in [-1,1]: a.fx.spray(floor_at,Vector2(side,-0.2),12,6,0.3,Color("b9b4b8"),"smoke",34)
	if id==120: a.fx.spray(floor_at,Vector2.UP,14,9,1.1,WHITE,"arc",18)
	if id in [118,126,127]: a.fx.spray(at,Vector2(f.face,-0.6),18,9,0.72,WHITE,"spark",30)

func step(a):
	clock += 1
	rays = maxi(0,rays-1)
	veil = move_toward(veil,veil_goal,0.16 if veil_goal>veil else 0.05)
	# Keep visual time advancing through hit-stop without advancing combat.
	if not a.freeze: veil_goal = maxf(0,veil_goal-0.055)
	for s in shows.duplicate():
		s.age += 1
		if s.age>=16: shows.erase(s)
	for s in blows.duplicate():
		s.age += 1
		if s.age>=(STAY[s.id] if s.last else 14): blows.erase(s)

# Between the scenery and the fighters, so both stay bright. Nearly gone while a blow is about to land.
func back(c,f):
	var calm = 0.35 if f.boss.warn>0 and f.boss.warn<24 else 1.0
	if veil>0.01: c.draw_rect(Rect2(-40,-20,560,320),Color(INK,veil*calm))
	for s in blows:
		if s.last: behind(c,f,s)
	if rays:
		for i in 16:
			var dir = Vector2.RIGHT.rotated(i*TAU/16+sin(i*7.7)*0.09+ray_at.x*0.01)
			var near = 102+absf(sin(i*3.1))*52+(9-rays)*12
			streak(c,ray_at+dir*520,ray_at+dir*near,7+i%3*4,ray_tint.lerp(WHITE,0.4 if i%2 else 0.0),0.42*rays/9.0)

	draw_blows(c,f,true)

func front(c,f):
	fields(c,f)
	lasting(c,f)
	for s in shows: gather(c,f,s)
	draw_blows(c,f,false)
	var white = [0.16,0.08,0.0][S.flash]
	if rays>6 and white and not f.boss.warn: c.draw_rect(Rect2(-40,-20,560,320),Color(ray_tint.lerp(WHITE,0.6),white*(rays-6)))

func draw_blows(c,f,background):
	for s in blows:
		if background != (s.last and (s.id>=100 or s.id in [2,4,6,13,16,18,20,21,22,25,26,27,29,35])): continue
		var opacity = HUSH if f.boss.warn>0 else 1.0
		if not s.last:
			small(c,s,s.p,Vector2(s.face,0),opacity*(1-smoothstep(3,14,s.age)))
			continue
		var u = s.age/float(STAY[s.id])
		var alpha = opacity*(1-smoothstep(0.38,1,u))
		var k = 1-pow(maxf(0,1-(s.age+2)/15.0),3)
		match s.id:
			0: flash_cut(c,s,s.age,opacity)
			116: fire_spiral(c,s,s.age,opacity,f.cfg.floor)
			126: breaker(c,s,s.age,opacity,f.cfg.floor)
			_: body(c,f,s,alpha,k,u)

# Added light peaks for two frames of a climax, then drops so the fighters show through the rest of it.
func light():
	var top = [1.0,0.5,0.25][S.flash]
	return top if rays>6 else minf(top,0.3) if blows.any(func(s): return s.last and s.age<10) else 1.0

# ---------------------------------------------------------------- shapes

func star(c,at,n,near,far,width,tint_,alpha,turn=0.0):
	for i in n:
		var dir = Vector2.RIGHT.rotated(i*TAU/n+turn+sin(i*4.3)*0.09)
		# Uneven and thin, or a burst reads as a flower.
		streak(c,at+dir*(near+far*0.1),at+dir*far*(0.55+0.6*absf(sin(i*2.3+1))),width*(0.24+0.3*absf(sin(i*1.7))),tint_ if i%3 else WHITE,alpha)

func loop(c,at,rx,ry,turn,tint_,alpha,width,tilt=0.0):
	arc(c,at,Vector2(rx,ry),turn,5.2,1,0,width,tint_,alpha,tilt)

func disc(c,at,r,color,alpha):
	if r>0.5: c.draw_circle(at.round(),r,Color(color,alpha))

func glow(c,at,r,color,alpha):
	c.lights.append(["soft",at,r,Color(color,alpha)])

func poly(c,points,fill,rim,alpha):
	var line = PackedVector2Array(points)
	c.draw_colored_polygon(line,Color(fill,alpha))
	line.append(points[0])
	c.draw_polyline(line,Color(rim,alpha),1)

# Crystal or rock standing on its foot.
func shard(c,foot,high,wide,lean,dark,light,alpha):
	if high<2: return
	var tip = foot+Vector2(lean,-high)
	var normal = (tip-foot).normalized().orthogonal()
	var mid = foot.lerp(tip,0.46)
	var base = Color(dark,0)
	var rim = Color(light,alpha*0.92)
	for side in [-1,1]:
		var edge = mid+normal*side*wide*0.84
		var fill = Color(dark.lerp(light,0.32 if side<0 else 0.8),alpha*0.88)
		c.draw_primitive(PackedVector2Array([foot+normal*side*wide,edge,tip,foot]),PackedColorArray([base,fill,rim,base]),PackedVector2Array())
		c.draw_line(edge,tip,Color(light,alpha*0.66),1)
	streak(c,foot,tip,wide*0.56,light,alpha)
	cloud(c,foot-Vector2(0,high*0.16),Vector2(wide*6,high*0.85),light,alpha*0.62)

func blade(c,tip,long,wide,tint_,alpha):
	var top = tip-Vector2(0,long)
	var fill = tint_.lerp(WHITE,0.5)
	poly(c,[tip,tip+Vector2(wide,-wide*2.2),top+Vector2(wide,0),top-Vector2(wide,0),tip-Vector2(wide,wide*2.2)],fill,tint_,alpha)
	c.draw_line(tip-Vector2(0,wide*2),top,Color(tint_.darkened(0.2),alpha),1)
	c.draw_rect(Rect2(top-Vector2(wide*2.6,wide*0.9),Vector2(wide*5.2,wide*0.9)),Color(tint_.darkened(0.15),alpha))
	c.draw_rect(Rect2(top-Vector2(wide*0.4,wide*3.4),Vector2(wide*0.8,wide*2.6)),Color(tint_.darkened(0.3),alpha))
	disc(c,top-Vector2(0,wide*3.8),wide*0.7,tint_,alpha)
	glow(c,tip-Vector2(0,long*0.5),long*0.6,tint_,0.3*alpha)

func jag(c,a,b,wild,width,tint_,alpha,seed_):
	var points = PackedVector2Array([a])
	var side = (b-a).normalized().orthogonal()
	for i in range(1,19):
		var t = i/19.0
		var bend = sin(i*1.32+seed_*5.3)+sin(i*3.51+seed_)*0.38
		points.append(a.lerp(b,t)+side*bend*wild*sin(PI*t))
		if i%5==0 and width>5:
			var branch = points[-1]+side*signf(bend)*wild*1.7
			streak(c,points[-1],branch+(b-a)*0.13,3,tint_,alpha)
	points.append(b)
	ribbon(c,points,width*1.4,tint_,WHITE,alpha*0.74)
	c.draw_polyline(points,Color(tint_,alpha),width*0.6)
	c.draw_polyline(points,Color(WHITE,alpha),maxf(1,width*0.28))
	c.lights.append([points,Color(tint_,0.35*alpha),width+10])
	return points

func chain(c,a,b,tint_,alpha):
	var n = maxi(2,int(a.distance_to(b)/7))
	var turn = (b-a).angle()
	for i in n:
		var at = a.lerp(b,(i+0.5)/n)
		c.draw_set_transform(at.round(),turn,Vector2(1,0.65 if i%2 else 0.2))
		c.draw_arc(Vector2.ZERO,4,0,TAU,10,Color(INK,alpha),4)
		c.draw_arc(Vector2.ZERO,4,0,TAU,10,Color(tint_ if i%2 else WHITE,alpha),2)
	c.draw_set_transform(Vector2.ZERO)
	c.lights.append([PackedVector2Array([a,b]),Color(tint_,0.2*alpha),9])

func hammer(c,at,turn,k,tint_,alpha):
	var axis = Vector2.RIGHT.rotated(turn)
	var side = axis.orthogonal()
	c.draw_line(at-axis*15*k,at+axis*9*k,Color("966c6c",alpha),3*k)
	var head = at+axis*10*k
	poly(c,[head-side*11*k-axis*5*k,head+side*11*k-axis*5*k,head+side*11*k+axis*5*k,head-side*11*k+axis*5*k],Color("4a5268"),tint_,alpha)
	for s in [-1,1]: c.draw_line(head+side*s*11*k-axis*5*k,head+side*s*11*k+axis*5*k,Color(tint_,alpha),2*k)

# ---------------------------------------------------------------- layer 1: gathering

func gather(c,f,s):
	if s.id in [0,116,126]:
		var age = s.age
		var t = minf(1,age/(3.0 if s.id==0 else 8.0))
		if t>=1: return
		var dir = Vector2(s.face,0)
		var tip = c.hero.world(f.p,f.face,c.hero.tip if s.id==0 else c.hero.off)
		var alpha = HUSH if f.boss.warn>0 else 1.0
		if s.id==0:
			streak(c,tip-dir*(10+45*t),tip+dir*(10+45*t),3+5*t,s.c,alpha)
			streak(c,tip-Vector2(0,20),tip+Vector2(0,20),4,s.c,alpha)
		else:
			var foot = Vector2(f.b.x,f.cfg.floor)
			var p = tip.lerp(foot,t)+Vector2(0,-sin(PI*t)*26)
			for i in 3:
				var line = PackedVector2Array()
				for j in 13:
					var v = t*j/12.0
					line.append(tip.lerp(foot,v)+Vector2(0,-sin(PI*v)*(16+i*10)))
				if t>0: ribbon(c,line,6,s.c,WHITE,alpha)
			glow(c,p,21,s.c,alpha*0.55)
			arc(c,foot,Vector2(54,10)*(1.4-t),t*5,5,1,0,6,s.c,alpha*t)
		return
	var t = s.age/16.0
	var fade = (HUSH if f.boss.warn>0 else 1.0)*(1-smoothstep(0.42,1,t))
	var tip = c.hero.world(f.p,f.face,c.hero.off if s.id>=100 else c.hero.tip)
	var focus = f.b-Vector2(0,f.boss.cfg.height*0.5) if s.id>=100 else tip
	var target = tip.lerp(focus,smoothstep(0,0.55,t))
	var radius = 4+48*pow(1-t,3)
	for i in 4:
		var angle = s.face*(i*PI/2+t*5)
		var end = target+Vector2.RIGHT.rotated(angle)*radius
		streak(c,end+Vector2.RIGHT.rotated(angle-0.5*s.face)*radius*0.65,end,4,s.c,fade)
	arc(c,target,Vector2(radius,radius*0.7),t*7,4.2,1,0,6,s.c,fade)
	glow(c,target,18+18*t,s.c,0.58*fade)
	if s.id>=100:
		var foot = Vector2(f.b.x,f.cfg.floor)
		arc(c,foot,Vector2(64,12)*(0.3+minf(1,t*2)),t*6,5.7,1,0,6,s.c,fade)

func seal(r,turn,n):
	var points = PackedVector2Array()
	for i in n+1: points.append(Vector2.RIGHT.rotated(turn+i*TAU/n)*r)
	return points

# ---------------------------------------------------------------- things that last: flight, fields, shields

func fields(c,f):
	var hush = HUSH if f.boss.warn>0 else 1.0
	for field in f.cast.fields:
		var left = minf(1,(field.until-f.time)/30.0)
		if field.id=="fire":
			for i in 11:
				var foot = Vector2(field.at.x+(i-5)*11,f.cfg.floor+1)
				flame(c,foot,(12+absf(sin(f.time*0.13+i*1.9))*20)*left,6,f.time*0.2+i,0.9*hush)
			glow(c,Vector2(field.at.x,f.cfg.floor-8),62,FIRE,0.35*left*hush)
		else:
			var tone = Color(f.cast.E.kinds[field.id].color)
			for i in 10:
				var at = Vector2(field.at.x+sin(i*2.4+f.time*0.015)*56,f.cfg.floor-8-i%4*9-sin(f.time*0.05+i)*4)
				cloud(c,at,Vector2(58,44)*left,tone.darkened(0.28),0.62*hush)
				c.draw_arc(at,2+i%4,0.3,4.3,12,Color(tone,0.6*hush*left),1)
	if f.cast.shield>f.time:
		var tone = tint(f,125)
		var at = f.p-Vector2(0,21)
		for i in 6:
			var turn = i*TAU/6+f.time*0.02
			c.draw_arc(at,37,turn+0.06,turn+TAU/6-0.06,6,Color(tone,0.9),3)
			streak(c,at+Vector2.RIGHT.rotated(turn)*30,at+Vector2.RIGHT.rotated(turn)*45,5,WHITE,0.8)
		glow(c,at,52,tone,0.28)

func lasting(c,f):
	var cast = f.cast
	var id = cast.id
	var t = clock*0.3
	var p = f.p-Vector2(0,21)
	var d = Vector2(cast.dir,0)
	if id<0 or not TINT.has(id): return
	var tone = TINT[id]
	match id:
		1:
			for k in 4:
				var at = cast.at-d*k*17
				arc(c,at,Vector2((30-k*3)*d.x,60-k*9),-1.5,3.0,1,0,20-k*4,tone if k else WHITE,1-k*0.24)
			for i in 5: streak(c,cast.at-d*(96+i%2*26)+Vector2(0,(i-2)*17),cast.at+Vector2(0,(i-2)*17),3,GOLD if i%2 else tone,0.8)
			glow(c,cast.at,84,tone,0.5)
		2:
			if not f.grounded:
				blade(c,f.p+Vector2(8*f.face,10),150,9,tone,0.95)
				for i in [-2,-1,1,2]: streak(c,f.p+Vector2(i*17,-190),f.p+Vector2(i*13,-16),6,tone,0.8)
		5:
			for k in 3: arc(c,p+Vector2(0,k*7-7),Vector2(82-k*9,25-k*3),t*1.3+k*2.1,3.6,1,0,19-k*4,[tone,WHITE,EMBER][k],1,(k-1)*0.12)
			for k in 5:
				var turn = t*1.3-k*0.42
				hammer(c,p+Vector2(cos(turn)*72,sin(turn)*20),atan2(sin(turn)*0.35,cos(turn)),1.2,tone,0.9-k*0.19)
			glow(c,p,86,tone,0.4)
		6:
			if not f.grounded:
				for k in 5: streak(c,p+Vector2((k-2)*10,110 if f.vy<0 else -120),p+Vector2((k-2)*4,0),10-absi(k-2)*2,[EMBER,tone,WHITE,tone,EMBER][k],0.9)
				disc(c,p,17+sin(t)*3,tone,0.45)
				glow(c,p,74,tone,0.6)
		7:
			for k in 4: hammer(c,cast.at-((d if not cast.returning else -d)*k*15),t*2.1-k*0.5,1.5,tone,1-k*0.25)
			for k in 2: loop(c,cast.at,30+k*8,30+k*8,-t*2+k*PI,tone if k else WHITE,0.8,7)
			glow(c,cast.at,58,tone,0.55)
		9:
			tornado(c,Vector2(f.p.x,f.cfg.floor),130,34,92,t,tone,WHITE,1.0)
			for k in 9:
				var turn = t*1.5+k*TAU/9
				var at = p+Vector2(cos(turn)*(52+k%3*15),sin(turn)*17-k%3*27+16)
				streak(c,at-Vector2(-sin(turn),cos(turn)*0.35)*20,at+Vector2(-sin(turn),cos(turn)*0.35)*20,6,WHITE if k%2 else JADE)
		10:
			# The eye closes as the three seconds run out.
			var q = f.b-Vector2(0,f.boss.cfg.height*0.55)
			var k = clampf((f.time-cast.since)/float(cast.K.mark),0,1)
			var r = lerpf(46,24,k)+sin(t*(1+k*3))*2
			c.draw_arc(q,r,t*0.3,t*0.3+TAU,40,Color(tone,0.9),2)
			c.draw_arc(q,r+5,-PI/2,-PI/2+TAU*k,40,WHITE,3)
			c.draw_polyline(Transform2D(0,q)*seal(r,t*0.2,3),Color(tone,0.8),1)
			c.draw_polyline(Transform2D(0,q)*seal(r,-t*0.2+0.5,3),Color(tone,0.8),1)
			for i in 6:
				var dir = Vector2.RIGHT.rotated(i*TAU/6-t*0.25)
				streak(c,q+dir*(r+30-k*14),q+dir*(r+4-k*10),6,tone)
			glow(c,q,50+k*20,tone,0.3+k*0.4)
		11:
			for i in 11:
				var y = (i-5)*7.0
				var far = 60+(i*37+f.time*19)%70
				streak(c,p+Vector2(0,y)-d*far,p+Vector2(0,y)+d*(34-absf(y)*0.6),7-absi(i-5),WHITE if i%3==0 else JADE)
			for k in 3: arc(c,p+d*(20-k*16),Vector2((17-k*2)*d.x,44-k*8),-1.45,2.9,1,0,13-k*3,tone,0.95-k*0.25)
			for k in 4: c.hero.paint(c,f.p-d*(k+1)*19,f.face,Color(0.5,2.2,2,0.55-k*0.12))

func tornado(c,foot,high,low,top,t,tone,hot,alpha):
	for j in 5:
		var path = PackedVector2Array()
		for i in 49:
			var h = i/48.0
			var angle = t*0.8+j*2.4-h*10+sin(h*8+j+t*0.3)*0.24
			var r = lerpf(low,top,h*h)*(0.77+0.22*sin(j*3.7))
			path.append(foot+Vector2(cos(angle)*r+sin(t*0.6-h*6)*h*15,-high*h+sin(angle)*r*0.29))
		ribbon(c,path,19+j%3*5,tone,hot,alpha*0.87)
		c.draw_polyline(path.slice(9+j*2,36+j*2),Color(hot,alpha*0.8),1)

# ---------------------------------------------------------------- behind the fighters

func behind(c,f,s):
	var alpha = (HUSH if f.boss.warn>0 else 1.0)*(1-smoothstep(0.35,1.0,s.age/float(STAY[s.id])))
	var spread = smoothstep(-3,12,s.age)
	var floor_y = f.cfg.floor
	match s.id:
		1,3:
			# The moon it is named after.
			var at = s.p-Vector2(20*s.face,18)
			disc(c,at,74*spread,s.c,0.28*alpha)
			disc(c,at,66*spread,WHITE,0.38*alpha)
			if s.id==1: disc(c,at-Vector2(24*s.face,8)*spread,58*spread,INK,0.75*alpha)
			arc(c,at,Vector2.ONE*(74*spread+s.age),s.age*0.08,5.7,1,0,6,s.c,alpha)
		125:
			streak(c,Vector2(s.p.x,-110),Vector2(s.p.x,floor_y+90),124,s.c,alpha*0.65)
			for i in 2:
				for k in 6:
					var side = i*2-1
					var root = s.p-Vector2(0,26)
					streak(c,root,root+Vector2(side*(58+k*13),-64+k*21)*smoothstep(k,14+k,s.age),13-k,s.c.lerp(WHITE,0.5),alpha)
		120:
			for i in 8:
				cloud(c,Vector2(s.p.x-98+i*28,31+sin(i*3.4+s.age*0.1)*9),Vector2(110,74),INK,alpha)
		10:
			cloud(c,s.p,Vector2.ONE*(190-105*spread),INK,alpha)
			arc(c,s.p,Vector2.ONE*(82-60*spread),s.age*0.18,5.7,1,0,9,s.c,alpha)

# Head leads the tail, so a passing slash clears its starting point first.
func pass_cut(c,start,end,age,duration,width,tone,alpha):
	var v = clampf(age/duration,0,1)
	var tip = start.lerp(end,1-pow(maxf(0,1-v*1.85),2))
	if v>0 and v<1:
		streak(c,start.lerp(end,smoothstep(0.18,1,v)),tip,width*(1-v*0.65),tone,alpha)
	return tip

func surge(age,duration):
	return smoothstep(0,0.24,age/duration)*(1-smoothstep(0.44,1,age/duration))

func shock(c,at,age,radius,tone,alpha):
	if age<0 or age>28: return
	var t = age/28.0
	var edge = radius*(1-pow(1-t,3))
	for side in [-1,1]:
		var p = at+Vector2(edge*side,0)
		streak(c,at.lerp(p,t),p,11*(1-t),tone,alpha)
		cloud(c,p-Vector2(0,6+12*t),Vector2(50,25+20*t),tone,alpha*sin(t*PI)*0.64)
	arc(c,at,Vector2(edge,edge*0.14),t*2,5.9,1,0,8,tone,alpha*(1-t))

# ---------------------------------------------------------------- layer 3: the body

func body(c,f,s,alpha,k,u):
	var q = s.p
	var d = Vector2(s.face,0)
	var ground = Vector2(q.x,f.cfg.floor)
	var tone = s.c
	var turn = 0.105*s.age+0.6*(1-exp(-s.age*0.22))
	if s.id<100 and ARMS.has(int(s.id)/4):
		ARMS[int(s.id)/4].climax(self,c,s,q,ground,alpha,k,u)
		return
	match s.id:
		1:
			for i in 3:
				var t = (s.age+3-i*3)/26.0
				if t<=0 or t>=1: continue
				arc(c,q+d*(72*t-i*14),Vector2((62+i*13)*s.face,82+i*9),-1.7+i*0.1,3.4,smoothstep(-0.12,0.4,t),smoothstep(0.28,1,t),26-i*7,[WHITE,tone,GOLD][i],alpha)
			for i in [-1,1]: pass_cut(c,q+Vector2(-76,i*52),q+Vector2(88,-i*40),s.age-8-i*3,22,9,tone,alpha)
		2:
			blade(c,ground+Vector2(0,4-124*(1-smoothstep(-4,6,s.age))),200,15,tone,alpha*(1-smoothstep(14,35,s.age)))
			shock(c,ground,s.age-5,147,tone,alpha)
			for i in 6:
				var x = [-92,-58,-28,30,62,96][i]
				var age = s.age-4-absf(x)*0.13
				if age>=0: blade(c,ground+Vector2(x,3-155*(1-smoothstep(0,8,age))),70+absi(i*31%40),6,tone,alpha*surge(age,26.0))
			streak(c,ground+Vector2(0,60),ground-Vector2(0,320),64,tone,alpha*0.62*(1-u))
		3:
			for i in 3:
				var t = (s.age+4-i*5)/25.0
				if t<=0 or t>=1: continue
				arc(c,q+d*(t-0.5)*44+Vector2(0,(i-1)*9),Vector2((92-i*12)*s.face,(58-i*7)),[-2.5,2.2,-2.0][i],[4.0,-4.2,4.4][i],smoothstep(0,0.38,t),smoothstep(0.27,1,t),23-i*4,[tone,WHITE,GOLD][i],alpha,(i-1)*0.38)
			for i in 4: c.hero.paint(c,Vector2(s.from.x,f.p.y)+d*(i*26-34+70*k),s.face,Color(0.6,0.9,2.4,(0.5-i*0.1)*alpha))
		4,6:
			var big = s.id==6
			for i in range(-6,7):
				var late = surge(s.age+2-absi(i)*(1.7 if big else 2.4),31.0)
				var high = ((128-absi(i)*13) if big else (40+absi(i*17%34)+(22 if i%2 else 0)))*late
				shard(c,ground+Vector2(i*(17 if big else 25),2),high,10 if big else 8,i*(6 if big else 3),STONE.darkened(0.25),FIRE if i%2 else Color("a5837c"),alpha)
			for i in 9:
				var x = (i-4)*(22 if big else 36)
				flame(c,ground+Vector2(x,2),(96 if big and i%2==0 else 46)*surge(s.age-absi(i-4)*3,32.0),9,turn*4+i,alpha)
			if big:
				for i in 3: streak(c,ground,ground+Vector2((i-1)*26,-215*k),34-absi(i-1)*13,[EMBER,WHITE,FIRE][i],alpha*(1-u))
				for i in 7:
					var rock = ground+Vector2(sin(i*2.1)*88,-40-i%4*26-s.age*(1.5+i%3)+s.age*s.age*0.07)
					shard(c,rock,13+i%3*5,6,3,STONE.darkened(0.2),FIRE,alpha)
			shock(c,ground,s.age,230 if not big else 150,GOLD,alpha)
		5:
			for i in 3: arc(c,q+Vector2(0,i*10-10),Vector2(112-i*14,36-i*6)*(0.6+0.6*k),turn*2.3+i*2,5.4,k,u*u,25-i*6,[tone,WHITE,EMBER][i],alpha,(i-1)*0.15)
			star(c,q,10,18,96*k,15,tone,alpha*(1-u),turn)
			hammer(c,q+Vector2(cos(turn*2.3)*91,sin(turn*2.3)*32)*k,turn*2.3,1.4,tone,alpha*(1-u))
		7:
			star(c,q,12,14,104*k,17,tone,alpha*(1-u),0.2)
			for i in 3: streak(c,q-d*(s.age*4+i*12),q-d*(s.age*7+34)+Vector2(0,(i-1)*13),6,tone,alpha)
			for i in 3: c.draw_arc(q,26+i*15+s.age*2,turn*(i*2-2),turn*(i*2-2)+5,40,Color([WHITE,tone,FIRE][i],alpha),5-i)
			for i in 5: jag(c,q,q+Vector2.RIGHT.rotated(i*TAU/5+0.5)*96*k,9,3,tone,alpha*(1-smoothstep(0.12,0.56,u)),i+s.age/3)
		8:
			for i in [-1,1]:
				var age = s.age-2-i*4
				pass_cut(c,q+Vector2(-150,i*96),q+Vector2(150,-i*96),age,24,22,JADE if i>0 else WHITE,alpha)
				pass_cut(c,q+Vector2(-120,i*110),q+Vector2(120,-i*74),age-4,23,7,WHITE,alpha)
			for i in 6:
				var v = (s.age-i*2)/21.0
				if v<0 or v>=1: continue
				var at = q+Vector2.RIGHT.rotated(i*TAU/6+0.3)*(100-178*v)*Vector2(1.3,0.62)
				c.hero.paint(c,at+Vector2(0,20),-1 if at.x>q.x else 1,Color(0.3,2,2,0.47*alpha*sin(v*PI)))
		9:
			star(c,q,14,24,128*k,15,JADE,alpha,turn)
			for i in 5:
				var t = (s.age+6-i*3)/36.0
				if t<=0 or t>=1: continue
				arc(c,q+Vector2(0,32-t*138),Vector2(48+96*t,12+25*t),turn*3+i,5.2,k,t*t,16,WHITE if i%2 else tone,alpha*sin(PI*t))
		10:
			for i in 8:
				var dir = Vector2.RIGHT.rotated(i*TAU/8+0.2)
				var age = s.age-i*2
				if age<0: continue
				pass_cut(c,q-dir*140,q+dir*140,age,24,16 if i%2==0 else 8,tone if i%2==0 else WHITE,alpha)
				c.hero.paint(c,q+dir*(126-102*smoothstep(0,11,age))+Vector2(0,21),1 if dir.x<0 else -1,Color(1.1,0.4,1.6,0.5*alpha*surge(age,19.0)))
		11:
			for i in 9: pass_cut(c,q+Vector2(-190,(i-4)*13)*Vector2(s.face,1),q+Vector2((150-absi(i-4)*16)*s.face,(i-4)*8),s.age+3-absi(i-4)*2,25,13-absi(i-4)*2,WHITE if i%3==0 else JADE,alpha)
			for i in 4: arc(c,q+d*(i*22-60+u*165),Vector2((25+i*3)*s.face,62+i*7),-1.5,3.0,k,u*0.5,15-i*2,tone,alpha)
		12:
			for i in 16:
				var x = q.x+((i*43)%157-78)
				var end = Vector2(x,ground.y-(i%3)*5)
				var age = s.age+6-i*2
				pass_cut(c,end-Vector2(26*s.face,252),end,age,16,9,WHITE if i%3==0 else tone,alpha)
				if age>=8 and age<22:
					var v = (age-8)/14.0
					arc(c,end,Vector2(23,6)*v,0,5.9,1,0,5,tone,alpha*(1-v))
					glow(c,end,22,tone,alpha*(1-v)*0.54)
		13:
			var r = 96*(1-pow(maxf(0,1-(s.age+1)/17.0),3))
			# Fire curls outward and turns to smoke from the rim in.
			for i in 22:
				var far = 0.35+0.65*absf(sin(i*1.9+0.4))
				var puff = q+Vector2.RIGHT.rotated(i*2.4)*r*far*Vector2(1.1,0.85)-Vector2(0,s.age*far*1.3)
				var heat = clampf(1.25-u*2.2-far*0.45,0,1)
				var tint_ = Color("2b2430").lerp(EMBER,minf(1,heat*3)).lerp(GOLD,maxf(0,heat*1.6-0.6))
				cloud(c,puff,Vector2.ONE*r*(0.62+0.42*absf(sin(i*3.7)))*(1+u),tint_,0.84*alpha)
				if heat>0.3: flame(c,puff,r*heat*0.52,7,turn+i,alpha*heat)
			disc(c,q,r*0.34*(1-u*3),WHITE,alpha)
			for i in 9:
				var dir = Vector2.RIGHT.rotated(i*2.4+0.5)
				var out = r*(0.9+0.5*absf(sin(i*2.9)))+s.age*2
				streak(c,q+dir*out*0.7,q+dir*out+Vector2(0,s.age*0.4),5,GOLD if i%2 else FIRE,alpha)
			glow(c,q,130,FIRE,0.5*alpha*(1-u))
		14:
			for i in 6:
				var from = [Vector2(-130,-120),Vector2(130,-120),Vector2(-160,-10),Vector2(160,-10),Vector2(-80,60),Vector2(80,60)][i]
				# Every arrow of the wheel comes home.
				var v = clampf((s.age+2-i*3)/18.0,0,1)
				if v<=0 or v>=1: continue
				var path = PackedVector2Array()
				for j in 13:
					var t = lerpf(maxf(0,v-0.54),v,j/12.0)
					path.append(q+from.rotated(t*1.45)*(1-t))
				ribbon(c,path,9,tone,WHITE,alpha)
				disc(c,path[-1],2,WHITE,alpha)
			for i in 3: loop(c,q,lerpf(30,92,k)-i*14,lerpf(24,70,k)-i*11,turn*2+i,WHITE if i==1 else tone,alpha,9)
			star(c,q,8,26,88*k,9,tone,alpha*(1-u))
		15:
			for i in 3:
				var y = (i-1)*15
				pass_cut(c,q-d*280+Vector2(0,y),q+d*280+Vector2(0,y),s.age+3-i*5,22,17 if i==1 else 7,WHITE if i==1 else tone,alpha)
			for i in 5: loop(c,q+d*(i*34-148+u*220),9,38-absi(i-2)*8,turn*4,tone,alpha,9)
			star(c,q,8,12,74*k,10,tone,alpha)
		118:
			# The lance, then the winter it carried.
			pass_cut(c,s.from-d*30,q+d*150,s.age+3,20,35,tone,alpha)
			pass_cut(c,s.from,q+d*165,s.age+1,18,12,WHITE,alpha)
			for i in 11:
				var lean = (i-5)*11
				shard(c,ground+Vector2((i-5)*15,2),(120-absi(i-5)*15)*surge(s.age-2-absi(i-5)*2.1,36.0),10,lean,tone.darkened(0.3),WHITE,alpha)
			for i in 6:
				var dir = Vector2.RIGHT.rotated(i*TAU/6+PI/6+u*0.46)
				var age = s.age-7-i
				pass_cut(c,q,q+dir*106,age,26,8,WHITE,alpha)
				for j in [-1,1]: pass_cut(c,q+dir*48,q+dir*48+dir.rotated(j*0.8)*38,age-5,18,5,tone,alpha)
				var t = clampf((age-12)/22.0,0,1)
				var p = q+dir*(48+82*t)+Vector2(0,82*t*t-30*t)
				streak(c,p,p-dir.rotated(t*3)*12,5,WHITE,alpha*sin(t*PI))
		120:
			var live = s.age/4
			var flash = maxf(0,1-(s.age%12)/10.0)*(1-smoothstep(20,36,s.age))
			jag(c,Vector2(q.x+14,-10),ground,17,12*flash+2,tone,alpha*(0.26+0.74*flash),live)
			for side in [-1,1]:
				jag(c,Vector2(q.x+side*74,-10),ground+Vector2(side*(56+live%3*9),0),10,4*(1-u)+1,tone,alpha*(1-smoothstep(0.15,0.64,u)),live+side)
				jag(c,q-Vector2(0,60),q+Vector2(side*104,-12+side*20),8,3,tone,alpha*(1-smoothstep(0.08,0.50,u)),live+3)
				jag(c,ground,ground+Vector2(side*150*k,-5),7,4,WHITE,alpha*surge(s.age-2,29.0),live+5)
			shock(c,ground,s.age-3,158,tone,alpha)
			star(c,ground-Vector2(0,6),12,6,92*k,13,tone,alpha*flash,turn)
			glow(c,ground-Vector2(0,70),170,tone,0.6*alpha)
		122:
			for i in 22:
				var phase = (s.age+2-i%13)/float(32+i%6*3)
				if phase<0 or phase>=1: continue
				var at = ground+Vector2(sin(i*2.4+phase*0.94)*(28+67*phase)*k,-phase*(74+i%4*13))
				var fade = alpha*sin(phase*PI)
				cloud(c,at,Vector2(84,82)*(0.72+phase*0.53),tone.darkened(0.66),fade)
				cloud(c,at-Vector2(4,7),Vector2(65,66),tone,fade*0.65)
				var pop = smoothstep(0.62,0.84,phase)
				c.draw_arc(at,2+phase*6+pop*8,phase*6,phase*6+4.6,16,Color(tone.lightened(0.5),fade*(1-pop)),1)
				if pop>0: star(c,at,5,4,22*pop,4,tone,fade*pop)
			c.Glyph.paint(c,"venom",q-Vector2(0,36+54*k+u*12),Color(tone.lightened(0.3),alpha*surge(s.age,57.0)),5)
			glow(c,q,120,tone,0.4*alpha)
		125:
			# A pillar of judgement with a blade of light inside.
			for i in 5:
				pass_cut(c,Vector2(q.x+(i-2)*19,-110),ground+Vector2((i-2)*13,36),s.age+3-absi(i-2)*3,36,60 if i==2 else 13,GOLD,alpha)
			shock(c,ground,s.age-6,136,GOLD,alpha)
			for i in 2: arc(c,q-Vector2(0,36+30*k),Vector2.ONE*(36+8*i)*k,turn*(1 if i else -1),TAU,k,u*u,5,GOLD if i else WHITE,alpha)
			for i in 4:
				var dir = Vector2.RIGHT.rotated(i*TAU/4)
				streak(c,q-Vector2(0,30)-dir*6,q-Vector2(0,30)+dir*(122 if i%2==0 else 92)*k,21,WHITE,alpha)
			for i in 9:
				var at = Vector2(q.x+sin(i*2.7)*110,220-fposmod(i*13+s.age*2.8,184))
				streak(c,at-Vector2(6,4),at+Vector2(6,3+sin(s.age*0.2+i)*4),5,WHITE,alpha)
			glow(c,q,180,tone,0.6*alpha)
		127:
			var lift = smoothstep(17,54,s.age)
			tornado(c,ground-Vector2(0,lift*144),k*(172-116*lift),34+lift*60,106+lift*28,turn*2.8,tone,WHITE,alpha)
			for i in 18:
				var lap = turn*2.4+i*2.4
				var h = (s.age-i%9)*4.6
				if h<0: continue
				var at = ground+Vector2(cos(lap)*(34+h*0.45),-h)
				streak(c,at-Vector2(7,3),at+Vector2(7,-3).rotated(lap),5,LIME if i%3 else WHITE,alpha)
			for side in [-1,1]: arc(c,q-Vector2(0,lift*144),Vector2(128*side,74)*k,-1.2,3.2,k,u*u,17,tone,alpha,0.3*side)

func flash_cut(c,s,t,alpha):
	var dir = Vector2(s.face,0)
	var at = Vector2(s.p.x,s.from.y-7)
	var lead = 1-pow(maxf(0,1-(t+2)/10.0),3)
	var tail = smoothstep(5,28,t)
	var tip = at+dir*lerpf(-150,260,lead)
	var root = at+dir*lerpf(-225,232,tail)
	var power = alpha*(1-smoothstep(6,28,t))
	streak(c,root,tip,(17+4*s.level)*power,s.c,power)
	glow(c,tip,44,s.c,power*0.8)
	for i in 1+s.level*2:
		var age = t-3-i*3
		if age<0 or age>18: continue
		var forward = dir.rotated([0.21,-0.38,0.49,-0.16,0.09,-0.53,0.36][i])
		var center = at+Vector2(0,sin(i*4.6)*10)
		var reach = 146+i%3*31
		var head = 1-pow(maxf(0,1-age/9.0),2)
		var end = center+forward*reach*(2*head-1)
		var start = center+forward*reach*(2*smoothstep(4,18,age)-1)
		var fade = alpha*(1-smoothstep(5,18,age))
		streak(c,start,end,9-i%3*2,s.c,fade)
		streak(c,end-forward.orthogonal()*10,end+forward.orthogonal()*10,4,WHITE,fade)
	for i in 24:
		var age = t-i%8-4
		if age<0: continue
		var v = dir.rotated(sin(i*4.7)*1.18)*(2+i%6)
		var point = at+v*age+Vector2(0,0.078*age*age)
		if point.y>at.y+28: continue
		streak(c,point-v*2,point,3,s.c,alpha*(1-smoothstep(8,30,age)))

func fire_spiral(c,s,t,alpha,floor_y):
	var base = Vector2(s.p.x,floor_y)
	var rise = 1-pow(maxf(0,1-(t+2)/24.0),2)
	var lift = smoothstep(24,62,t)
	var fade = alpha*(1-smoothstep(31,63,t))
	for i in 12:
		var age = t-i*1.25
		if age<0: continue
		var v = clampf(age/45.0,0,1)
		var at = base+Vector2((23+44*v)*sin(i*4.1+v*6),-190*v)
		cloud(c,at,Vector2(60,84)*(0.6+v),EMBER,fade*sin(v*PI)*0.85)
	for i in 4:
		var path = PackedVector2Array()
		var height = maxf(0,rise-0.052*i)
		if height<=lift: continue
		for j in 57:
			var h = lerpf(lift,height,j/56.0)
			var angle = t*0.25+i*PI/2-h*9.6+0.25*sin(8*h+i*2+t*0.14)
			var radius = (24+45*h+13*sin(h*5.1+t*0.12))*(1+lift*0.62)
			path.append(base+Vector2(radius*cos(angle)+s.face*h*h*24,-h*180+sin(angle)*radius*0.22))
		ribbon(c,path,(19+i%2*9)*(1-lift),EMBER,FIRE,fade)
		ribbon(c,path.slice(5,52),7,FIRE,Color("fff2b1"),fade)
	for i in 11:
		var v = (t-absf(i-5)*0.9+2)/32.0
		if v<=0 or v>=1: continue
		var h = (78+sin(i*2.1)*26)*sin(v*PI)
		flame(c,base+Vector2((i-5)*(8+v*6),0),h,11,t*0.23+i,alpha)
	for i in 36:
		var v = (t-i%19)/float(30+i%5*5)
		if v<0 or v>=1: continue
		var angle = i*2.4+7*v
		var r = 26+v*(38+i%6*7)
		var p = base+Vector2(cos(angle)*r+s.face*v*v*36,-v*(126+i%7*16))
		streak(c,p,p+Vector2(-sin(angle)*9,-8),3+i%3,GOLD,alpha*sin(v*PI))
	glow(c,base-Vector2(0,63*rise+102*lift),116,FIRE,0.56*fade)

func breaker(c,s,t,alpha,floor_y):
	var side = signf(s.p.x-s.from.x)
	if side==0: side = s.face
	var rise = 1-pow(maxf(0,1-(t+4)/21.0),2)
	var curl = smoothstep(5,24,t)
	var crash = smoothstep(18,33,t)
	var fade = alpha*(1-smoothstep(25,43,t))
	var height = 126*rise*(1-crash*0.95)
	var x = s.p.x+side*(-43+51*rise+43*curl+31*crash)
	var crest = Vector2(x,floor_y-height)
	var forward = Vector2(side,0)
	var start = Vector2(s.from.x-36*side+side*crash*94,floor_y)
	if fade>0:
		for i in 6:
			var path = PackedVector2Array()
			var top = crest+Vector2(-3*side,height*0.052)*i
			var foam = Color(s.c,0.67*fade)
			var deep = Color(s.c.darkened(0.64),0.26*fade)
			for j in 37:
				var v = j/36.0
				var p = start.bezier_interpolate(start+forward*98,top-forward*(42+24*curl),top,v)
				p.y += sin(9*v+i*0.67-t*0.21)*sin(v*PI)*6*rise
				if not i and j:
					var last = path[-1]
					c.draw_primitive(PackedVector2Array([last,p,Vector2(p.x,floor_y),Vector2(last.x,floor_y)]),PackedColorArray([foam,foam,deep,deep]),PackedVector2Array())
				path.append(p)
			for j in range(1,23):
				var angle = j/22.0*(0.38+curl*3.95)
				var r = (33-i*2)*(1-crash*0.91)
				path.append(top+Vector2(side*sin(angle),1-cos(angle))*r)
			ribbon(c,path,15-i,s.c.darkened(0.24),s.c.lightened(0.64),fade)
			var first = int(fposmod(t*1.7+i*12,46))
			ribbon(c,path.slice(first,first+13),4,s.c,WHITE,fade)
			cloud(c,path[-1],Vector2(48,34),WHITE,fade*0.82)
		glow(c,crest,70,s.c,0.4*fade)
	for i in 44:
		var birth = 7+i%22
		var age = t-birth
		if age<0: continue
		var impact = smoothstep(18,33,birth)
		var lift = 1-pow(maxf(0,1-(birth+4)/21.0),2)
		var p = Vector2(s.p.x+side*(-43+51*lift+43*smoothstep(5,24,birth)+31*impact+sin(i*3.8)*20),floor_y-126*lift*(1-0.95*impact)+4)
		var v = Vector2(side*(1+sin(i*7.3)*3.5),-1-i%5*0.63-impact*2)
		p += v*age+Vector2(0,0.21*age*age)
		if p.y>=floor_y: continue
		streak(c,p-(v+Vector2(0,0.42*age))*1.8,p,3+i%3,WHITE if i%3 else s.c,alpha*(1-smoothstep(16,30,age)))
	for i in 4:
		var v = (t-22-i*4)/26.0
		if v<0 or v>=1: continue
		var p = Vector2(s.p.x+side*(72+v*39),floor_y-2)
		var width = 18+145*(1-pow(1-v,3))
		arc(c,p,Vector2(width,5+9*v),i*1.4,5.9,1,0,9,s.c,alpha*sin(PI*v))
		cloud(c,p,Vector2(width*1.6,44*(1-v)),s.c,alpha*(1-v)*0.8)

# Blows before the last one: quick, but still of the same family.
func small(c,s,q,d,alpha):
	var turn = s.n*1.1
	var t = s.age/14.0
	match s.id:
		12,18,21,29,35:
			pass_cut(c,q-Vector2(12*s.face,120),q+Vector2(0,30),s.age+2,15,10,s.c,alpha)
		14,17,20,23,28,31:
			arc(c,q,Vector2(68*s.face,34),turn,4.6,minf(1,0.3+t*2),t*t,14,s.c,alpha,0.4*sin(turn))
		24,30:
			pass_cut(c,q-d*88,q+d*46,s.age+2,15,10,s.c,alpha)
		3: arc(c,q,Vector2(80*s.face,48),-2.4 if s.n%2 else 2.1,4.0 if s.n%2 else -4.0,1,s.age/20.0,19,s.c,alpha,(s.n%3-1)*0.35)
		8,9:
			var dir = Vector2.RIGHT.rotated(turn*2.2)
			pass_cut(c,q-dir*82,q+dir*82,s.age+2,15,13,s.c,alpha)
		5:
			star(c,q,7,10,54,11,s.c,alpha,turn)
			c.draw_arc(q,20+s.age*4,0,TAU,36,Color(WHITE,alpha),2)
		15:
			pass_cut(c,q-d*170,q+d*190,s.age+2,15,13,s.c,alpha)
			c.draw_arc(q,12+s.age*3,0,TAU,30,Color(WHITE,alpha),3)
		_: star(c,q,8,8+24*t,32+54*t,11,s.c,alpha,turn)

extends RefCounted
# Every skill on screen. Weapon skills are slot*4+skill, elements 100 and up.
# Each plays in four layers: light gathers, a flash, the body of the skill, then what it leaves behind.
# View only: the fight never reads anything here.

const S = preload("res://settings.gd")
const INK = Color("12131f")
const WHITE = Color("f6fbff")
const GOLD = Color("ffd27a")
const FIRE = Color("ff8a3c")
const EMBER = Color("d8432b")
const STONE = Color("6b6270")
const JADE = Color("65efd9")
const LIME = Color("c8f07a")
const TINT = {0:Color("a9dcff"),1:Color("cfe4ff"),2:Color("ffe9b0"),3:Color("7f9dff"),
	4:Color("ff8a3c"),5:Color("ffb25a"),6:Color("ff6a3a"),7:Color("ffd257"),
	8:Color("65efd9"),9:Color("a6ffe9"),10:Color("c58cf0"),11:Color("d6fff0"),
	12:Color("c8f07a"),13:Color("ff944e"),14:Color("8fd0ff"),15:Color("e2ff9a"),
	16:Color("ffd36b"),17:Color("ffe3a0"),18:Color("ffd36b"),19:Color("fff0c0"),
	20:Color("f59ac1"),21:Color("ffb3d3"),22:Color("e78cc0"),23:Color("ffd0e4"),
	24:Color("a8c8ff"),25:Color("8fb8ff"),26:Color("8fb8ff"),27:Color("d6e4ff")}
# Newer weapons draw their own climax.
const ARMS = {4:preload("res://great_fx.gd"),5:preload("res://sickle_fx.gd"),6:preload("res://knuckle_fx.gd")}
# Share of the light left while the boss winds up: its warning must read through any effect.
const HUSH = 0.35
# Ticks each blow stays visible.
const STAY = {2:34,4:34,6:40,10:34,13:38,14:40,16:40,17:38,18:42,19:46,20:38,21:40,22:46,23:40,24:38,25:40,26:42,27:46,116:44,118:40,120:30,122:54,125:44,126:38,127:44}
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
	a.fx.ring(at,46,c,12)
	a.sound_requested.emit("swing" if id<100 else "lantern")

# last marks the blow that deserves the whole screen.
func blow(a,id,at,last):
	var c = tint(a.f,id)
	var f = a.f
	var floor_at = Vector2(at.x,f.cfg.floor)
	blows.append({"id":id,"c":c,"p":at,"from":f.p-Vector2(0,21),"face":f.face,"age":0,"last":last,"n":blows.size()%6,"level":f.weapon.get("level") if id==0 else 3})
	if blows.size()>8: blows.pop_front()
	a.fx.flare(at,84 if last else 44,c,7 if last else 5)
	a.fx.spray(at,Vector2.UP,30 if last else 10,10 if last else 6,PI,c,"spark",24)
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
	a.fx.ring(at,120,c,20,1.0,6)
	a.fx.ring(at,84,WHITE,14,1.0,3)
	if id in [2,4,5,6,13,16,18,19,21,22,25,26,27,116,120,125]:
		a.fx.slam(floor_at,54,c)
		a.fx.mark(floor_at,56,"scorch" if id in [6,13,116,120] else "crack")
		a.fx.marks[-1].c = c
	if id in [2,4,6,16,18,118]: a.fx.spray(floor_at,Vector2.UP,30,10,0.8,STONE if id!=118 else c,"chip",46)
	if id in [4,6,13,116]: a.fx.spray(floor_at,Vector2.UP,34,9,0.9,c,"ember",50)
	if id in [4,6,13]:
		for side in [-1,1]: a.fx.spray(floor_at,Vector2(side,-0.2),12,6,0.3,Color("b9b4b8"),"smoke",34)
	if id==120: a.fx.spray(floor_at,Vector2.UP,26,9,1.3,WHITE,"arc",18)
	if id in [118,126,127]: a.fx.spray(at,Vector2(f.face,-0.6),30,9,0.9,WHITE,"spark",30)

func step(a):
	clock += 1
	rays = maxi(0,rays-1)
	veil = move_toward(veil,veil_goal,0.16 if veil_goal>veil else 0.05)
	if a.freeze: return
	veil_goal = maxf(0,veil_goal-0.055)
	for list in [shows,blows]:
		for s in list.duplicate():
			s.age += 1
			if s.age>=(16 if list==shows else STAY.get(s.id,26) if s.last else 14): list.erase(s)

# Between the scenery and the fighters, so both stay bright. Nearly gone while a blow is about to land.
func back(c,f):
	var calm = 0.35 if f.boss.warn>0 and f.boss.warn<24 else 1.0
	if veil>0.01: c.draw_rect(Rect2(-40,-20,560,320),Color(INK,veil*calm))
	for s in blows:
		if s.last: behind(c,f,s)
	if rays:
		for i in 26:
			var dir = Vector2.RIGHT.rotated(i*TAU/26+sin(i*7.7)*0.1+clock*0.4)
			var near = 92+absf(sin(i*3.1+clock))*60
			c.fx.cut(c,ray_at+dir*520,ray_at+dir*near,9+i%3*5,ray_tint.lerp(WHITE,0.4 if i%2 else 0.0),0.42*rays/9.0)

func front(c,f):
	fields(c,f)
	lasting(c,f)
	for s in shows: gather(c,f,s)
	for s in blows:
		var stay = float(STAY.get(s.id,26) if s.last else 14)
		var alpha = 1-smoothstep(0.45,1.0,s.age/stay)
		if f.boss.warn>0: alpha *= HUSH
		if alpha>0.02: body(c,f,s,alpha,minf(1,0.62+s.age*0.1),s.age/stay)
	var white = [0.16,0.08,0.0][S.flash]
	if rays>6 and white and not f.boss.warn: c.draw_rect(Rect2(-40,-20,560,320),Color(ray_tint.lerp(WHITE,0.6),white*(rays-6)))

# Added light peaks for two frames of a climax, then drops so the fighters show through the rest of it.
func light():
	var top = [1.0,0.5,0.25][S.flash]
	return top if rays>6 else minf(top,0.3) if blows.any(func(s): return s.last and s.age<10) else 1.0

# ---------------------------------------------------------------- shapes

func star(c,at,n,near,far,width,tint_,alpha,turn=0.0):
	for i in n:
		var dir = Vector2.RIGHT.rotated(i*TAU/n+turn+sin(i*4.3)*0.22)
		# Uneven and thin, or a burst reads as a flower.
		c.fx.cut(c,at+dir*near,at+dir*far*(0.55+0.6*absf(sin(i*2.3+1))),width*(0.3+0.35*absf(sin(i*1.7))),tint_ if i%3 else WHITE,alpha)

func loop(c,at,rx,ry,turn,tint_,alpha,width,tilt=0.0):
	c.fx.sweep(c,at,Vector2(rx,ry),turn,5.2,1,0,width,tint_,alpha,tilt)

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
	poly(c,[foot-Vector2(wide,0),foot+Vector2(lean*0.35-wide*0.8,-high*0.55),tip,foot+Vector2(lean*0.4+wide*0.75,-high*0.45),foot+Vector2(wide,0)],dark,INK,alpha)
	c.draw_colored_polygon(PackedVector2Array([foot+Vector2(lean*0.35-wide*0.8,-high*0.55),tip,foot+Vector2(lean*0.2,0)]),Color(light,alpha))

# A sword of light, point down at the given place.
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
	for i in range(1,9):
		points.append((a.lerp(b,i/9.0)+side*(sin(i*2.6+seed_*5.3)+(0.6 if i%2 else -0.6))*wild*0.8).round())
	points.append(b)
	c.draw_polyline(points,Color(INK,0.6*alpha),width+3)
	c.draw_polyline(points,Color(tint_,alpha),width)
	c.draw_polyline(points,Color(WHITE,alpha),maxf(1,width*0.45))
	c.lights.append([points,Color(tint_,0.35*alpha),width+10])
	return points

func flame(c,foot,high,wide,t,alpha):
	var sway = sin(t)*wide*0.5
	for k in 3:
		var h = high*(1-k*0.27)
		var w = wide*(1-k*0.28)
		c.draw_colored_polygon(PackedVector2Array([foot-Vector2(w,0),foot+Vector2(-w*0.7,-h*0.4),foot+Vector2(sway,-h),foot+Vector2(w*0.75,-h*0.35),foot+Vector2(w,0)]),Color([EMBER,FIRE,GOLD][k],alpha))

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
	var t = s.age/16.0
	var tip = c.hero.world(f.p,f.face,c.hero.tip) if s.id<100 else c.hero.world(f.p,f.face,c.hero.off)
	var out = 1-smoothstep(0.55,1.0,t)
	for i in 12:
		var dir = Vector2.RIGHT.rotated(i*TAU/12+sin(i*5.0)*0.25)
		var far = 76*pow(1-fposmod(t*1.7+i*0.11,1.0),1.5)
		c.fx.cut(c,tip+dir*(far+20),tip+dir*far,3,s.c if i%2 else WHITE,out)
	var r = lerpf(34,9,smoothstep(0,0.6,t))
	c.draw_arc(tip,r,s.age*0.4,s.age*0.4+4.6,24,Color(s.c,out),2)
	c.draw_arc(tip,r*0.6,-s.age*0.6,-s.age*0.6+4.0,20,Color(WHITE,out),1)
	disc(c,tip,3+5*t,WHITE,out)
	glow(c,tip,30+24*t,s.c,0.6*out)
	if s.id>=100:
		# A seal opens under the caster.
		c.draw_set_transform(Vector2(f.p.x,f.cfg.floor),0,Vector2(1,0.24))
		var wide = 46*minf(1,0.4+t*2)
		for k in 2: c.draw_arc(Vector2.ZERO,wide-k*9,0,TAU,40,Color(s.c,out),3-k)
		for k in 2: c.draw_polyline(seal(wide-9,s.age*0.07+k*PI/3,3),Color(s.c,out),2)
		c.draw_set_transform(Vector2.ZERO)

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
				disc(c,at,(9+i%3*4)*left,tone.darkened(0.5),0.34*hush)
				disc(c,at-Vector2(3,3),(3+i%2*2)*left,tone,0.5*hush)
	if f.cast.shield>f.time:
		var tone = tint(f,125)
		var at = f.p-Vector2(0,21)
		for i in 6:
			var turn = i*TAU/6+f.time*0.02
			c.draw_arc(at,37,turn+0.06,turn+TAU/6-0.06,6,Color(tone,0.9),3)
			c.fx.cut(c,at+Vector2.RIGHT.rotated(turn)*30,at+Vector2.RIGHT.rotated(turn)*45,5,WHITE,0.8)
		glow(c,at,52,tone,0.28)

func lasting(c,f):
	var cast = f.cast
	var id = cast.id
	var t = f.time*0.3
	var p = f.p-Vector2(0,21)
	var d = Vector2(cast.dir,0)
	if id<0 or not TINT.has(id): return
	var tone = TINT[id]
	match id:
		1:
			for k in 4:
				var at = cast.at-d*k*17
				c.fx.sweep(c,at,Vector2((30-k*3)*d.x,60-k*9),-1.5,3.0,1,0,20-k*4,tone if k else WHITE,1-k*0.24)
			for i in 5: c.fx.cut(c,cast.at-d*(96+i%2*26)+Vector2(0,(i-2)*17),cast.at+Vector2(0,(i-2)*17),3,GOLD if i%2 else tone,0.8)
			glow(c,cast.at,84,tone,0.5)
		2:
			if not f.grounded:
				blade(c,f.p+Vector2(8*f.face,10),150,9,tone,0.95)
				for i in [-2,-1,1,2]: c.fx.cut(c,f.p+Vector2(i*17,-190),f.p+Vector2(i*13,-16),6,tone,0.8)
		5:
			for k in 3: c.fx.sweep(c,p+Vector2(0,k*7-7),Vector2(82-k*9,25-k*3),t*1.3+k*2.1,3.6,1,0,19-k*4,[tone,WHITE,EMBER][k],1,(k-1)*0.12)
			for k in 5:
				var turn = t*1.3-k*0.42
				hammer(c,p+Vector2(cos(turn)*72,sin(turn)*20),atan2(sin(turn)*0.35,cos(turn)),1.2,tone,0.9-k*0.19)
			glow(c,p,86,tone,0.4)
		6:
			if not f.grounded:
				for k in 5: c.fx.cut(c,p+Vector2((k-2)*10,110 if f.vy<0 else -120),p+Vector2((k-2)*4,0),10-absi(k-2)*2,[EMBER,tone,WHITE,tone,EMBER][k],0.9)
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
				c.fx.cut(c,at-Vector2(-sin(turn),cos(turn)*0.35)*20,at+Vector2(-sin(turn),cos(turn)*0.35)*20,6,WHITE if k%2 else JADE)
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
				c.fx.cut(c,q+dir*(r+30-k*14),q+dir*(r+4-k*10),6,tone)
			glow(c,q,50+k*20,tone,0.3+k*0.4)
		11:
			for i in 11:
				var y = (i-5)*7.0
				var far = 60+(i*37+f.time*19)%70
				c.fx.cut(c,p+Vector2(0,y)-d*far,p+Vector2(0,y)+d*(34-absf(y)*0.6),7-absi(i-5),WHITE if i%3==0 else JADE)
			for k in 3: c.fx.sweep(c,p+d*(20-k*16),Vector2((17-k*2)*d.x,44-k*8),-1.45,2.9,1,0,13-k*3,tone,0.95-k*0.25)
			for k in 4: c.hero.paint(c,f.p-d*(k+1)*19,f.face,Color(0.5,2.2,2,0.55-k*0.12))
		13,14:
			for k in 3: c.fx.cut(c,cast.at-d*(100-k*18)+Vector2(0,(k-1)*8),cast.at,12 if k==1 else 4,tone if k else WHITE)
			loop(c,cast.at,9,20,t*2,WHITE,0.9,5)
			if id==13:
				disc(c,cast.at,10+sin(t*3)*2,FIRE,1)
				disc(c,cast.at,5,WHITE,1)
			else:
				for k in 2: chain(c,cast.at-d*8,cast.at-d*70+Vector2(0,sin(t+k*PI)*20),tone,0.9)
			glow(c,cast.at,54,tone,0.7)
		15:
			for arrow in cast.arrows:
				c.fx.cut(c,arrow.at-d*190,arrow.at+d*14,17,tone)
				c.fx.cut(c,arrow.at-d*110,arrow.at+d*16,7,WHITE)
				for k in 3: loop(c,arrow.at-d*(22+k*30),5,15-k*2,t*2,JADE,0.8-k*0.2,4)
				glow(c,arrow.at,54,tone,0.7)

func tornado(c,foot,high,low,top,t,tone,hot,alpha):
	for i in 9:
		var k = i/8.0
		var at = foot+Vector2(sin(t*0.7+i*0.8)*9*k,-k*high-5)
		var r = lerpf(low,top,k*k)
		c.fx.sweep(c,at,Vector2(r,7+r*0.17),t*1.6+i*1.4,4.4,1,0,12+k*7,hot if i%3==1 else tone,alpha)

# ---------------------------------------------------------------- behind the fighters

func behind(c,f,s):
	var alpha = 1-smoothstep(0.35,1.0,s.age/float(STAY.get(s.id,26)))
	var floor_y = f.cfg.floor
	match s.id:
		1,3:
			# The moon it is named after.
			var at = s.p-Vector2(20*s.face,18)
			disc(c,at,74,s.c,0.28*alpha)
			disc(c,at,66,WHITE,0.5*alpha)
			if s.id==1: disc(c,at-Vector2(24*s.face,8),58,INK,0.75*alpha)
			c.draw_arc(at,74+s.age,0,TAU,60,Color(s.c,alpha),2)
		125:
			for k in 3: c.draw_rect(Rect2(s.p.x-62+k*18,-20,124-k*36,floor_y+20),Color(s.c.lerp(WHITE,k*0.4),0.3*alpha))
			for i in 2:
				for k in 6:
					var side = i*2-1
					var root = s.p-Vector2(0,26)
					c.fx.cut(c,root,root+Vector2(side*(58+k*13),-64+k*21),13-k,s.c.lerp(WHITE,0.5),alpha)
		120:
			for i in 5:
				c.draw_circle(Vector2(s.p.x-84+i*42,30+i%2*7),34,Color(INK,0.8*alpha))
				c.draw_arc(Vector2(s.p.x-84+i*42,30+i%2*7),34,0.3,PI-0.3,16,Color(s.c,0.7*alpha),2)
		10:
			disc(c,s.p,78,INK,0.8*alpha)
			c.draw_arc(s.p,78,0,TAU,60,Color(s.c,alpha),3)

# ---------------------------------------------------------------- layer 3: the body

func body(c,f,s,alpha,k,u):
	var q = s.p
	var d = Vector2(s.face,0)
	var ground = Vector2(q.x,f.cfg.floor)
	var tone = s.c
	var turn = s.age*0.16
	if not s.last:
		small(c,s,q,d,alpha)
		return
	if s.id<100 and ARMS.has(int(s.id)/4):
		ARMS[int(s.id)/4].climax(self,c,s,q,ground,alpha,k,u)
		return
	match s.id:
		0:
			# One cut from edge to edge; the rest arrive after it.
			var y = s.from.y-6
			for i in 1+s.level*3:
				var late = clampf((s.age-i*0.7)/2.0+0.5,0,1)
				var slant = [0.0,0.16,-0.2,0.42,-0.5,0.08,-0.34,0.6,-0.75,0.3][i%10]
				var half = Vector2(300,0).rotated(slant)
				var mid = Vector2(q.x,y+sin(i*2.3)*9)
				c.fx.cut(c,mid-half,mid-half+half*2*late,(20+s.level*6 if i==0 else 8)*(1-u*0.6),tone if i%2 else WHITE,alpha)
			for i in 14:
				var at = Vector2(q.x-190+i*29,y+sin(i*4.1)*34-s.age*0.6)
				c.fx.cut(c,at-Vector2(4,3),at+Vector2(5,4),4,tone,alpha)
		1:
			for i in 3: c.fx.sweep(c,q-d*i*9,Vector2((62+i*13)*s.face,82+i*9),-1.7+i*0.1,3.4,k,u*0.5,26-i*7,[WHITE,tone,GOLD][i],alpha)
			for i in [-1,1]: c.fx.cut(c,q+Vector2(-76,i*52),q+Vector2(88,-i*40),9,tone,alpha)
		2:
			blade(c,ground+Vector2(0,4),214*k,17,tone,alpha)
			for i in 6:
				var x = [-92,-58,-28,30,62,96][i]
				blade(c,ground+Vector2(x,3),(70+absi(i*31%40))*clampf((s.age+3-i%3)/4.0,0,1),6,tone,alpha)
			for i in 2: c.draw_rect(Rect2(ground.x-30+i*12,-20,60-i*24,260),Color(tone if i==0 else WHITE,0.28*alpha*(1-u)))
		3:
			for i in 3:
				c.fx.sweep(c,q+Vector2(0,(i-1)*9),Vector2((92-i*12)*s.face,(58-i*7)),[-2.5,2.2,-2.0][i],[4.0,-4.2,4.4][i],k,u*0.4,23-i*4,[tone,WHITE,GOLD][i],alpha,(i-1)*0.38)
			for i in 4: c.hero.paint(c,Vector2(s.from.x,f.p.y)+d*(i*26-18),s.face,Color(0.6,0.9,2.4,(0.5-i*0.1)*alpha))
		4,6:
			var big = s.id==6
			for i in range(-6,7):
				var late = clampf((s.age+4-absi(i)*(0.7 if big else 1.0))/3.0,0,1)
				var high = ((128-absi(i)*13) if big else (40+absi(i*17%34)+(22 if i%2 else 0)))*late
				shard(c,ground+Vector2(i*(17 if big else 25),2),high,10 if big else 8,i*(6 if big else 3),STONE.darkened(0.25),FIRE if i%2 else Color("a5837c"),alpha)
			for i in 9:
				var x = (i-4)*(22 if big else 36)
				flame(c,ground+Vector2(x,2),(96 if big and i%2==0 else 46)*k*(1-u),9,turn*4+i,alpha)
			if big:
				for i in 3: c.fx.cut(c,ground,ground+Vector2((i-1)*26,-215*k),34-absi(i-1)*13,[EMBER,WHITE,FIRE][i],alpha*(1-u))
				for i in 7:
					var rock = ground+Vector2(sin(i*2.1)*88,-40-i%4*26-s.age*(1.5+i%3)+s.age*s.age*0.07)
					shard(c,rock,13+i%3*5,6,3,STONE.darkened(0.2),FIRE,alpha)
			for side in [-1,1]: c.fx.cut(c,ground,ground+Vector2(side*(230 if not big else 150)*k,0),12,GOLD,alpha)
		5:
			for i in 3: c.fx.sweep(c,q+Vector2(0,i*10-10),Vector2(112-i*14,36-i*6),turn*3+i*2,5.4,k,0,25-i*6,[tone,WHITE,EMBER][i],alpha,(i-1)*0.15)
			star(c,q,10,18,96*k,15,tone,alpha,turn)
		7:
			star(c,q,12,14,104*k,17,tone,alpha,0.2)
			for i in 3: c.draw_arc(q,26+i*15+s.age*2,turn*(i*2-2),turn*(i*2-2)+5,40,Color([WHITE,tone,FIRE][i],alpha),5-i)
			for i in 5: jag(c,q,q+Vector2.RIGHT.rotated(i*TAU/5+0.5)*86,9,3,tone,alpha,i+s.age/3)
		8:
			for i in [-1,1]:
				c.fx.cut(c,q+Vector2(-150,i*96),q+Vector2(150,-i*96),27*(1-u*0.5),JADE if i>0 else WHITE,alpha)
				c.fx.cut(c,q+Vector2(-120,i*110),q+Vector2(120,-i*74),7,WHITE,alpha)
			for i in 6:
				var at = q+Vector2.RIGHT.rotated(i*TAU/6+0.3)*(58+s.age*2)*Vector2(1.3,0.8)
				c.hero.paint(c,at+Vector2(0,20),-1 if at.x>q.x else 1,Color(0.3,2,2,0.6*alpha))
		9:
			star(c,q,14,24,128*k,15,JADE,alpha,turn)
			for i in 4: loop(c,q+Vector2(0,24-i*24),66+i*18,17+i*3,turn*5+i,WHITE if i%2 else tone,alpha,15)
		10:
			for i in 8:
				var dir = Vector2.RIGHT.rotated(i*TAU/8+0.2)
				var late = clampf((s.age+3-i*0.5)/2.0,0,1)
				c.fx.cut(c,q-dir*140,q-dir*140+dir*280*late,19 if i%2==0 else 9,tone if i%2==0 else WHITE,alpha)
				c.hero.paint(c,q+dir*(64+s.age*3)+Vector2(0,21),1 if dir.x<0 else -1,Color(1.1,0.4,1.6,0.6*alpha))
		11:
			for i in 9: c.fx.cut(c,q+Vector2(-190,(i-4)*13)*Vector2(s.face,1),q+Vector2((150-absi(i-4)*16)*s.face,(i-4)*8),13-absi(i-4)*2,WHITE if i%3==0 else JADE,alpha)
			for i in 4: c.fx.sweep(c,q+d*(i*27-30),Vector2((25+i*3)*s.face,62+i*7),-1.5,3.0,k,u*0.5,15-i*2,tone,alpha)
		12:
			for i in 3: c.draw_rect(Rect2(q.x-34+i*9,-20,68-i*18,f.cfg.floor+20),Color(tone.lerp(WHITE,i*0.4),0.22*alpha))
			star(c,q,10,10,70*k,11,tone,alpha,turn)
			for i in 9:
				var x = q.x+(i-4)*17
				c.fx.cut(c,Vector2(x-10,-30),Vector2(x,f.cfg.floor-absi(i*23%40)),7,WHITE if i%3==0 else tone,alpha)
		13:
			var r = 96*(1-pow(1-minf(1,0.55+s.age*0.07),3))
			# Fire curls outward and turns to smoke from the rim in.
			for i in 22:
				var far = 0.35+0.65*absf(sin(i*1.9+0.4))
				var puff = q+Vector2.RIGHT.rotated(i*2.4)*r*far*Vector2(1.1,0.85)-Vector2(0,s.age*far*1.3)
				var heat = clampf(1.25-u*2.2-far*0.45,0,1)
				var tint_ = Color("2b2430").lerp(EMBER,minf(1,heat*3)).lerp(GOLD,maxf(0,heat*1.6-0.6))
				disc(c,puff,r*(0.2+0.16*absf(sin(i*3.7)))*(1-u*0.35),tint_,0.9*alpha)
				if heat>0.3: disc(c,puff-Vector2(2,3),r*0.11,GOLD,alpha)
			disc(c,q,r*0.34*(1-u*3),WHITE,alpha)
			for i in 9:
				var dir = Vector2.RIGHT.rotated(i*2.4+0.5)
				var out = r*(0.9+0.5*absf(sin(i*2.9)))+s.age*2
				c.fx.cut(c,q+dir*out*0.7,q+dir*out+Vector2(0,s.age*0.4),5,GOLD if i%2 else FIRE,alpha)
			glow(c,q,130,FIRE,0.5*alpha*(1-u))
		14:
			for i in 6:
				var from = [Vector2(-130,-120),Vector2(130,-120),Vector2(-160,-10),Vector2(160,-10),Vector2(-80,60),Vector2(80,60)][i]
				chain(c,q+from,q,tone,alpha)
			for i in 3: loop(c,q+Vector2(0,(i-1)*22),lerpf(70,31,k),11,turn*3+i,WHITE if i==1 else tone,alpha,9)
			c.Glyph.paint(c,"lock",q,Color(WHITE,alpha),5)
			star(c,q,8,26,88*k,9,tone,alpha*(1-u))
		15:
			for i in 3:
				var y = (i-1)*15
				c.fx.cut(c,Vector2(q.x-340*s.face,q.y+y),Vector2(q.x+340*s.face,q.y+y),19 if i==1 else 9,WHITE if i==1 else tone,alpha)
			for i in 5: loop(c,q+d*(i*34-68),9,38-absi(i-2)*8,turn*4,tone,alpha,9)
			star(c,q,8,12,74*k,10,tone,alpha)
		116:
			# A twister of fire that reaches the sky.
			tornado(c,ground,206*k,27,94,turn*6,FIRE,GOLD,alpha)
			for i in 7: flame(c,ground+Vector2((i-3)*21,2),(68+absf(sin(turn*5+i*2))*46)*(1-u*0.7),13,turn*6+i,alpha)
			for i in 3: c.fx.cut(c,ground+Vector2((i-1)*15,0),ground+Vector2((i-1)*36,-224*k),27-absi(i-1)*10,[EMBER,WHITE,FIRE][i],alpha*(1-u))
			glow(c,q,140,FIRE,0.55*alpha)
		118:
			# The lance, then the winter it carried.
			c.fx.cut(c,s.from-d*30,q+d*150,42*(1-u*0.5),tone,alpha)
			c.fx.cut(c,s.from,q+d*165,17,WHITE,alpha)
			for i in 11:
				var lean = (i-5)*11
				shard(c,ground+Vector2((i-5)*15,2),(120-absi(i-5)*15)*clampf((s.age+4-absi(i-5)*0.5)/3.0,0,1),10,lean,tone.darkened(0.3),WHITE,alpha)
			for i in 6:
				var dir = Vector2.RIGHT.rotated(i*TAU/6+PI/6)
				c.fx.cut(c,q,q+dir*94*k,9,WHITE,alpha)
				for j in [-1,1]: c.fx.cut(c,q+dir*48*k,q+dir*48*k+dir.rotated(j*0.8)*28,5,tone,alpha)
		120:
			var live = s.age/2
			jag(c,Vector2(q.x+14,-10),ground,17,15*(1-u)+2,tone,alpha,live)
			for side in [-1,1]:
				jag(c,Vector2(q.x+side*74,-10),ground+Vector2(side*(56+live%3*9),0),13,6*(1-u)+1,tone,alpha,live+side)
				jag(c,q-Vector2(0,60),q+Vector2(side*104,-12+side*20),12,4,tone,alpha,live+3)
				jag(c,ground,ground+Vector2(side*150,-5),7,4,WHITE,alpha,live+5)
			star(c,ground-Vector2(0,6),12,6,92*k,13,tone,alpha*(1-u),turn)
			glow(c,ground-Vector2(0,70),170,tone,0.6*alpha)
		122:
			for i in 20:
				var rise = s.age*(0.5+i%3*0.24)
				var at = q+Vector2(sin(i*2.4)*86*k,cos(i*1.7)*42+20-rise)
				disc(c,at,(17+i%5*4)*k,Color("1f2b1c"),0.7*alpha)
				disc(c,at,(14+i%5*4)*k,tone.darkened(0.45),0.75*alpha)
				disc(c,at-Vector2(5,5),(5+i%3*2)*k,tone,0.7*alpha)
			c.Glyph.paint(c,"venom",q-Vector2(0,20+s.age*0.8),Color(tone.lightened(0.3),alpha),9)
			for i in 8:
				var at = ground+Vector2((i-4)*21,0)
				c.fx.cut(c,at,at+Vector2(sin(i*3)*10,-50*k),8,tone,alpha)
			glow(c,q,120,tone,0.4*alpha)
		125:
			# A pillar of judgement with a blade of light inside.
			for i in 3: c.draw_rect(Rect2(q.x-(44-i*14)*(1-u*0.6),-20,(88-i*28)*(1-u*0.6),f.cfg.floor+20),Color([tone,GOLD,WHITE][i],[0.4,0.6,0.95][i]*alpha))
			for i in 2: loop(c,ground-Vector2(0,4),92+i*28,16+i*5,turn*(2-i*4),WHITE if i else tone,alpha,10)
			c.draw_arc(q-Vector2(0,66),36,0,TAU,48,Color(WHITE,alpha),4)
			c.draw_arc(q-Vector2(0,66),44,0,TAU,48,Color(tone,alpha),2)
			for i in 4:
				var dir = Vector2.RIGHT.rotated(i*TAU/4)
				c.fx.cut(c,q-Vector2(0,30)-dir*6,q-Vector2(0,30)+dir*(122 if i%2==0 else 92)*k,21,WHITE,alpha)
			for i in 14:
				var at = Vector2(q.x+sin(i*2.7)*110,30+(i*31+s.age*2)%190)
				c.fx.cut(c,at-Vector2(6,4),at+Vector2(6,3+sin(s.age*0.2+i)*4),5,WHITE,alpha)
			glow(c,q,180,tone,0.6*alpha)
		126:
			# A wall of water rolls through and breaks over the boss.
			var x = lerpf(s.from.x,q.x+30*s.face,minf(1,0.55+s.age*0.05))
			for i in 4:
				var high = (126-i*20)*k*(1-u*0.5)
				var at = Vector2(x-i*27*s.face,f.cfg.floor+2)
				var deep = [tone.darkened(0.15),tone.darkened(0.3),tone.darkened(0.45),tone.darkened(0.55)][i]
				poly(c,[at-Vector2(52*s.face,0),at+Vector2(-34*s.face,-high*0.55),at+Vector2(-4*s.face,-high*0.96),at+Vector2(30*s.face,-high),at+Vector2(54*s.face,-high*0.76),at+Vector2(27*s.face,-high*0.7),at+Vector2(17*s.face,-high*0.4),at+Vector2(36*s.face,0)],deep,WHITE if i==0 else tone,alpha*(0.95-i*0.1))
				c.fx.sweep(c,at+Vector2(22*s.face,-high*0.72),Vector2(33*s.face,high*0.3),-2.6,3.4,1,0,11,WHITE,alpha)
			for i in 16:
				var at = Vector2(x+(i*13%96-30)*s.face,f.cfg.floor-40-(i*29)%90-s.age*1.2+s.age*s.age*0.06)
				disc(c,at,2+i%4,WHITE if i%2 else tone,alpha)
			for i in 3: c.fx.cut(c,Vector2(x-170*s.face,f.cfg.floor-7-i*12),Vector2(x+70*s.face,f.cfg.floor-4-i*16),8-i*2,WHITE if i==1 else tone,alpha)
		127:
			tornado(c,ground,190*k,36,118,turn*7,tone,WHITE,alpha)
			for i in 18:
				var lap = turn*5+i*2.4
				var h = (i*37+s.age*4)%180
				var at = ground+Vector2(cos(lap)*(34+h*0.45),-h)
				c.fx.cut(c,at-Vector2(7,3),at+Vector2(7,-3).rotated(lap),5,LIME if i%3 else WHITE,alpha)
			for side in [-1,1]: c.fx.sweep(c,q,Vector2(128*side,74),-1.2,3.2,k,u*0.4,17,tone,alpha,0.3*side)

# Blows before the last one: quick, but still of the same family.
func small(c,s,q,d,alpha):
	var turn = s.n*1.1
	match s.id:
		3: c.fx.sweep(c,q,Vector2(80*s.face,48),-2.4 if s.n%2 else 2.1,4.0 if s.n%2 else -4.0,1,s.age/20.0,19,s.c,alpha,(s.n%3-1)*0.35)
		8,9:
			var dir = Vector2.RIGHT.rotated(turn*2.2)
			c.fx.cut(c,q-dir*82,q+dir*82,13,s.c,alpha)
		5:
			star(c,q,7,10,54,11,s.c,alpha,turn)
			c.draw_arc(q,20+s.age*4,0,TAU,36,Color(WHITE,alpha),2)
		15:
			c.fx.cut(c,q-d*170,q+d*190,13,s.c,alpha)
			c.draw_arc(q,12+s.age*3,0,TAU,30,Color(WHITE,alpha),3)
		_: star(c,q,8,10,58,11,s.c,alpha,turn)

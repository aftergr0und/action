extends RefCounted
# Brass, sparks and steam. "x" is fx.gd, "c" the scene, "s" the swing.

const BRASS = Color("e0a95a")
const HOT = Color("ff8a3c")
const PALE = Color("ffe2a8")
const WHITE = Color("fffaf0")
const STEAM = Color("dfe6e4")
const IRON = Color("5d6880")
const INK = Color("181d30")
const STONE = Color("8a7f86")

static func cog(c,at,r,teeth,angle,color,hole=0.35):
	var rim = PackedVector2Array()
	for i in teeth*4:
		var a = angle+i*TAU/(teeth*4)
		rim.append(at+Vector2.RIGHT.rotated(a)*(r if i%4<2 else r*0.8))
	c.draw_colored_polygon(rim,color)
	if hole:
		c.draw_circle(at,r*hole,INK)
		c.draw_circle(at,r*hole*0.55,color.lightened(0.35))

static func impact(x,at,size):
	x.slam(at,size,BRASS)
	x.marks[-1].c = HOT
	x.flare(at-Vector2(0,8),size*1.8,HOT,9)
	x.spray(at,Vector2.UP,int(size*0.4),8,0.9,HOT,"ember",30)
	x.spray(at,Vector2.UP,int(size*0.3),8,1.0,STONE,"chip",36)

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var g = c.f.boss
	if first: s.at = Vector2(g.target,ground.y)
	var at = s.at
	match s.id:
		"smash","fist","fist2","fist3","seize":
			var big = s.id=="smash"
			for i in (5 if big else 3):
				var off = (i-(2 if big else 1))*(26 if big else 24)
				x.cut(c,at+Vector2(off*0.7,-150),at+Vector2(off,-6),([8,15,24,15,8] if big else [9,18,9])[i]*(1-out),[BRASS,HOT,PALE,HOT,BRASS][i] if big else BRASS,fade)
			x.sweep(c,at-Vector2(0,4),Vector2(r*0.62,12),PI,PI,1,out,18*(1-out),HOT,fade)
			if first:
				impact(x,at,58 if big else 34)
				x.ring(at-Vector2(0,20),r*0.7,WHITE,12,0.6,5)
				if big:
					for side in [-1,1]: x.spray(at+Vector2(side*50,-4),Vector2(side,-0.4),12,9,0.5,STEAM,"smoke",30)
		"palm","palm_back":
			var dir = -g.hand if first else s.dir
			s.dir = dir
			var width = r
			for i in 4:
				var y = -5-i*8
				x.cut(c,Vector2(at.x-dir*width*0.5,ground.y+y),Vector2(at.x+dir*width*(0.5-i*0.04),ground.y+y),(15-i*2)*(1-out),[PALE,BRASS,HOT,BRASS][i],fade)
			x.sweep(c,Vector2(at.x+dir*width*0.36,ground.y-18),Vector2(26*dir,24),-1.5,3.0,1,out,15,WHITE,fade)
			if live:
				for i in 3: x.spray(Vector2(at.x+dir*width*(i*0.3-0.3),ground.y),Vector2(dir,-0.5),4,7,0.4,STONE if i%2 else HOT,"chip" if i%2 else "spark",22)
		"clap":
			for side in [-1,1]:
				x.sweep(c,at+Vector2(side*12,-34),Vector2(34*side,40),-1.4,2.8,1,out,18*(1-out),BRASS if side>0 else HOT,fade)
				x.cut(c,at+Vector2(side*96,-34),at+Vector2(side*6,-34),13*(1-out),PALE,fade)
			if first:
				x.ring(at-Vector2(0,34),58,WHITE,12,1.0,6)
				x.ring(at-Vector2(0,34),40,HOT,16,1.0,4)
				x.flare(at-Vector2(0,34),90,HOT,9)
				x.spray(at-Vector2(0,34),Vector2.UP,26,9,PI,PALE)
		"spin_low","spin_low2","spin_high":
			var y = ground.y-(14 if s.id!="spin_high" else 82)
			for i in 3:
				x.sweep(c,Vector2(g.pos.x,y),Vector2((250-i*28),(16-i*3)),s.age*0.5+i*0.4,5.2,1,out,[22,14,8][i]*(1-out*0.7),[BRASS,HOT,WHITE][i],fade)
			for side in [-1,1]: x.cut(c,Vector2(g.pos.x+side*60,y),Vector2(g.pos.x+side*260,y),12*(1-out),PALE,fade)
			if live:
				for side in [-1,1]: x.spray(Vector2(g.pos.x+side*(90+s.age*26),y),Vector2(side,-0.3),5,6,0.6,HOT)
		"pendulum","pendulum2":
			x.sweep(c,Vector2(at.x,40),Vector2(160*g.way,ground.y-70),2.3,-1.4,1,out,26*(1-out),BRASS,fade)
			if first:
				x.ring(at-Vector2(0,28),52,WHITE,12,1.0,5)
				x.flare(at-Vector2(0,28),74,HOT,8)
				x.spray(at-Vector2(0,20),Vector2(-g.way,-0.4),22,9,0.6,HOT)
		"overload":
			var heart = g.heart()
			if first:
				for k in 4: x.ring(heart,r*(1.06-k*0.2),[WHITE,PALE,HOT,BRASS][k],14+k*4,1.0,8-k*2)
				x.flare(heart,r*1.5,HOT,14)
				x.spray(heart,Vector2.UP,50,11,PI,HOT,"ember",34)
				x.spray(heart,Vector2.UP,26,7,PI,STEAM,"smoke",34)
				x.mark(ground,70,"scorch")
			for i in 20:
				var dir = Vector2.RIGHT.rotated(i*TAU/20+0.16*sin(i*5.0))
				x.cut(c,heart+dir*r*(0.2+out*0.5),heart+dir*r*(0.74+0.26*absf(sin(i*2.7))),(17-(i%3)*4)*(1-out),[HOT,PALE,BRASS][i%3],fade)
		"gaze","cogs","steam","missiles","jam","bell":
			if first:
				var from = c.knight.world(c.f.b,1,c.knight.tip)
				x.ring(from,38,PALE,14)
				x.flare(from,66,HOT,11)
				x.spray(from,Vector2.UP,14,5,PI,HOT,"ember",28)
				for side in [-1,1]: x.spray(c.f.b+Vector2(side*56,-120),Vector2(side*0.4,-1),9,5,0.4,STEAM,"smoke",34)
		_: return false
	return true

# --- Drawn over the scene while a pattern runs.
static func gaze(c,eyes,at,way,warn,ready,tick):
	var T = preload("res://telegraph.gd")
	var blue = T.COLORS.blue
	if warn:
		c.draw_line(eyes,at,Color.WHITE if T.flash(warn) else Color(blue,0.3+0.5*ready),1+2*int(T.flash(warn)))
		for i in 9:
			var x = at.x+way*(14+i*14+posmod(tick,14))
			c.draw_polyline(PackedVector2Array([Vector2(x-way*5,at.y-12),Vector2(x,at.y-7),Vector2(x-way*5,at.y-2)]),Color(blue,0.95-i*0.09),2)
		c.draw_arc(at,13+8*(1-ready),PI,TAU,14,blue,3)
		return
	var pulse = 1+0.25*sin(tick*0.9)
	for part in [[7.0,INK],[5.0,blue],[2.0,Color.WHITE]]: c.draw_line(eyes,at-Vector2(0,2),part[1],part[0]*pulse)
	# Only the burning spot hurts: it is wide and bright.
	for k in [[15.0,28.0,INK],[13.0,25.0,blue],[8.0,18.0,blue.lerp(Color.WHITE,0.5)],[4.0,11.0,Color.WHITE]]:
		var rim = PackedVector2Array([at+Vector2(-k[0],0)])
		for i in 7: rim.append(at+Vector2(-k[0]+k[0]*(i+0.5)/3.5,-k[1]*(0.55+0.45*absf(sin(i*2.1+tick*0.8)))))
		rim.append(at+Vector2(k[0],0))
		c.draw_colored_polygon(rim,k[2])
	for i in 5: c.draw_rect(Rect2((at+Vector2(-way*(8+i*9),-posmod(tick*2+i*13,24))).round(),Vector2(2,2)),HOT)

static func weight(c,low,way,t,tick):
	# Swings on a chain from the ceiling; the low point is where it strikes.
	var root = Vector2(low.x,36)
	var angle = way*1.25*(1-pow(minf(t,1),2.2)) if t<=1 else -way*(t-1)*3.0
	var length = low.y-root.y
	var at = root+Vector2(0,length).rotated(angle)
	var n = int(length/8)
	for i in n:
		var p = root.lerp(at,(i+0.5)/n).round()
		c.draw_rect(Rect2(p-Vector2(3,2),Vector2(5,5)),INK)
		c.draw_rect(Rect2(p-Vector2(2,1),Vector2(3,3)),IRON.lightened(0.25) if i%2 else BRASS)
	c.draw_circle(at,18,INK)
	c.draw_circle(at,16,Color("8f6a3c"))
	c.draw_circle(at-Vector2(3,4),11,Color("c99a55"))
	c.draw_circle(at-Vector2(6,7),4,PALE)
	c.draw_arc(at,12,tick*0.02,tick*0.02+TAU,20,Color("5a4030"),2)
	for i in 6: c.draw_circle(at+Vector2.RIGHT.rotated(i*TAU/6)*13,1.5,INK)

# The safe beat: the hand reaches twelve when the bell shakes the floor.
static func dial(c,at,ready,tick):
	var T = preload("res://telegraph.gd")
	var purple = T.COLORS.purple
	var hot = ready>0.74
	c.draw_circle(at,27,Color(INK,0.85))
	c.draw_arc(at,25,0,TAU,40,BRASS,3)
	c.draw_arc(at,20,-PI/2,-PI/2+TAU*ready,40,Color.WHITE if hot else purple,5)
	for i in 12: c.draw_line(at+Vector2.UP.rotated(i*TAU/12)*14,at+Vector2.UP.rotated(i*TAU/12)*16,PALE,1)
	c.draw_line(at,at+Vector2.UP.rotated(TAU*ready)*17,Color.WHITE,3)
	c.draw_circle(at,3,HOT)
	for side in [-1,1]: c.draw_arc(at,33+6*ready,(0.0 if side>0 else PI)-0.5,(0.0 if side>0 else PI)+0.5,8,Color(purple,ready),2)

# Brackets round the open core.
static func aim(c,at,tick,left):
	var r = 31+2*sin(tick*0.25)
	var tone = Color("fbb954") if left>45 or tick%10<5 else Color.WHITE
	for i in 4:
		var a = tick*0.02+i*PI/2
		c.draw_arc(at,r,a,a+0.7,8,INK,5)
		c.draw_arc(at,r,a,a+0.7,8,tone,3)

static func gimmick(c,f):
	var g = f.boss
	if g.phase>=2:
		var p = g.key_at()
		c.tile(minf(p.x,f.b.x),p.y-4,g.rule.key[0],9,INK)
		c.tile(minf(p.x,f.b.x),p.y-3,g.rule.key[0],6,BRASS)
		var angle = f.time*(-0.15 if g.rewind else 0.02)
		for i in 8:
			var tooth = (p+Vector2.RIGHT.rotated(angle+i*TAU/8)*15).round()
			c.tile(tooth.x-3,tooth.y-3,7,7,INK)
			c.tile(tooth.x-2,tooth.y-2,5,5,BRASS)
		c.draw_circle(p,15,INK)
		c.draw_circle(p,13,BRASS)
		c.draw_circle(p,9,IRON)
		for i in 3:
			var a = i*TAU/3+angle
			c.draw_circle((p+Vector2.RIGHT.rotated(a)*6).round(),3,HOT if i<g.turns else PALE)
	if g.minute>=0:
		var r = g.blade(f)
		var p = r.get_center()
		var pivot = Vector2(f.cfg.arena/2,f.cfg.floor)
		c.draw_line(pivot,p,INK,9)
		c.draw_line(pivot,p,BRASS,5)
		c.draw_line(pivot,p,PALE,1)
		c.draw_circle(pivot,8,IRON)
		c.draw_circle(pivot,4,BRASS)
		c.draw_line(Vector2(p.x,f.cfg.floor),p,BRASS,6)
		c.draw_rect(Rect2(r.position,Vector2(r.size.x,7)),INK)
		c.draw_rect(Rect2(r.position+Vector2.ONE,Vector2(r.size.x-2,4)),BRASS)
		c.draw_circle(p,8,IRON)
		c.draw_circle(p,5,PALE)

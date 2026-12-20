extends "res://rig.gd"

const M = preload("res://data/mobs.json").data
const LIFE = preload("res://run.gd").C.death
const EYE = Color("fff0b0")
var canvas
var k
var dye
var rim
var dark
var wind
var hit
var stride
var clock
var fade

func _init(_type):
	super(true)
	tip = Vector2(12,-27)

func line(a,b,w,col):
	canvas.draw_line(a,b,INK,w+2)
	canvas.draw_line(a,b,col,w)

func disc(at,r,col):
	canvas.draw_circle(at,r+1,INK)
	canvas.draw_circle(at,r,col)
	canvas.draw_line(at+Vector2(-r*0.6,-r*0.6),at+Vector2(0,-r+1),col.lightened(0.48),1)

func plate(points,col):
	var path = PackedVector2Array(points)
	canvas.draw_colored_polygon(path,col)
	path.append(path[0])
	canvas.draw_polyline(path,INK,1.6)
	canvas.draw_line(path[0],path[1],col.lightened(0.6),1)

func paint(c,pos,face,tint,_outline=false):
	draw_enemy(c,c.f.boss,pos,face,tint)

func draw_enemy(c,g,at=null,side=0,tint=null):
	canvas = c
	k = g.kind
	clock = c.f.time+g.lane*13
	var age = c.f.time-g.died if g.hp<=0 and g.died>=0 else 0
	if g.hp<=0 and c.get("panel")=="wave": age += LIFE-c.transition
	if age>=LIFE: return
	fade = float(age)/LIFE
	var pain = clampf(1-(c.f.time-g.hurt_at)/9.0,0,1) if not age else 0.0
	dye = Color(M.colors[k])*(c.lit(g.pos) if tint==null else tint)
	if k==8 and g.lane: dye = Color("8199c7")
	dye = dye.lightened(pain*0.7)
	dark = dye.darkened(0.52)
	rim = dye.lightened(0.58)
	wind = pow(1-float(g.warn)/g.duration,2) if g.warn else 0.0
	hit = 1.0 if g.active else clampf(1-(c.f.time-g.finish)/10.0,0,1)
	stride = sin(clock*0.32) if g.moving else 0.12*sin(clock*0.12)
	var facing = g.face if not side else side
	var size = M.size[k]*1.5
	var tilt = -pain*0.48+0.35*int(g.stun>0)
	var anchor = g.pos if at==null else at
	if k==11: tilt += hit*0.52-wind*0.25
	if k==6: tilt -= wind*0.42
	if k==13 and g.id=="fan": tilt -= wind*0.58
	if k==12 and (g.active or g.stun):
		tilt = clock*0.4 if g.active else PI
		anchor.y -= 15*size
	if age:
		tilt += fade*[1.5,-1.7,1,1.9,-0.6,4,0.6,-2,2.5,PI,-1,3,5,-1.7,6][k]
		anchor.y -= fade*(42 if k in [5,7,8,14] else 3)
		size *= 1-fade*0.85
		for i in 9:
			var d = Vector2.RIGHT.rotated(i*2.4+k+fade*k)
			var end = anchor+Vector2(0,-18)+d*fade*40
			if k<5: end.y += 50*fade*fade
			if k==4 and i%3==0: c.draw_rect(Rect2(end,Vector2(8,6)),dye)
			if k==9: c.draw_line(anchor+Vector2(0,-12),end,rim,1)
			if k==12: c.draw_arc(end,5,PI,TAU,5,dye,3)
			if k==11: c.draw_line(end,end+Vector2(5,-9),rim,3)
			if k in [5,6,7,8,9]: c.draw_arc(end,2+i%4,0,TAU,9,rim)
			elif k in [11,14,13]: c.T.star(c,end,rim,3)
			else: c.draw_line(end,end+d*(4+i%5),rim if i%2 else dye,2)
	c.draw_set_transform(anchor.round(),facing*tilt,Vector2(facing,1)*size)
	var thrust = hit*10-wind*7
	if k<5 or k in [7,8]: human(g,thrust)
	elif k in [10,13]: wolf(thrust)
	elif k==11: eagle(thrust)
	elif k==9: spider(thrust)
	elif k==6: frog(thrust)
	elif k==12: turtle(g)
	else: spirit(thrust)
	c.draw_set_transform(Vector2.ZERO)

func human(g,u):
	var mage = k in [7,8]
	var bulk = 10 if k==4 else (5 if k in [1,7,8] else 7)
	var crouch = abs(stride)*2+wind*4+hit*3+int(g.stun>0)*8
	var hip = Vector2(0,-21+crouch)
	var chest = hip+Vector2(u*0.55+2,-13+sin(clock*0.14))
	var head = chest+Vector2(1,-8)
	for d in [-1,1]:
		var foot = Vector2(d*(7+stride*7+hit*4),-2-maxf(0,d*sin(clock*0.32+PI/2))*abs(stride)*4)
		var knee = hip.lerp(foot,0.5)+Vector2(3+crouch/2,-1)
		line(hip,knee,bulk*0.72,dark)
		line(knee,foot,bulk*0.64,dye if d>0 else dark)
		line(foot,foot+Vector2(4,0),3,dark)
	var tail = Vector2(-15+sin(clock*0.16)*3-u,-4)
	if mage or k==3:
		plate([chest,hip+Vector2(11,16),tail,tail+Vector2(6,-12)],dark)
		line(hip,tail+Vector2(4,-1),2,dye)
	plate([chest+Vector2(-bulk,-2),chest+Vector2(bulk,-2),hip+Vector2(4,3),hip+Vector2(-5,3)],dye)
	line(hip-Vector2(5,1),hip+Vector2(5,-1),2,Color("ba905e"))
	disc(head,4 if k!=4 else 5,dark if mage else dye)
	line(head,head+Vector2(4,0),1,EYE)
	var grip = chest+Vector2(9+u,6-hit*6-wind*11)
	if mage:
		var peak = head+Vector2(-12 if k==7 else 3,-20+2*sin(clock*0.12))
		plate([peak,head+Vector2(8,-3),head+Vector2(-10,-2)],dye)
		line(head-Vector2(13,2),head+Vector2(12,-3),2,rim)
		if k==8:
			line(head+Vector2(5,-7),head+Vector2(13,-13),2,EYE)
			disc(head+Vector2(-7,-5),2,EYE)
			line(head-Vector2(5,0),tail+Vector2(2,-7),3,rim)
		var orb = grip+Vector2(u,-13)
		line(grip+Vector2(-5,19),orb,2,dark)
		disc(orb,3+wind*3,EYE)
	elif k==1:
		plate([head+Vector2(-4,-5),head+Vector2(4,-1),chest-Vector2(8,0)],dark)
		var bow = grip+Vector2(13,-3)
		line(grip-Vector2(7,0),bow,4,dark)
		for d in [-1,1]:
			var end = bow+Vector2(-4,d*10)
			line(bow,end,2,dye)
			canvas.draw_line(end,grip-Vector2(wind*6,1),rim)
		line(grip,bow+Vector2(6,0),1,EYE)
	else:
		if k==3: line(head-Vector2(1,5),head+Vector2(-13,-9+stride*3),4,Color("e0af60"))
		if k==0: line(head+Vector2(-4,-3),head+Vector2(5,-3),2,rim)
		if k==4:
			for d in [-1,1]:
				line(head+Vector2(4*d,0),head+Vector2(8*d,-10),3,rim)
				disc(chest+Vector2(10*d,1),6,dye)
		var angle = -0.86-1.8*wind+1.12*hit
		if k==0 and g.index==1: angle = 0.4+0.8*wind-1.4*hit
		if k==3: angle = -1.32+0.68*g.index-1.5*wind+hit
		if k==4: angle = -1.1-0.65*wind+1.93*hit
		if k==2: angle = -1.05-0.1*u
		var blade = grip+Vector2.RIGHT.rotated(angle)
		var end = grip+(blade-grip)*(31 if k==3 else 23)
		line(grip,end,3 if k!=4 else 5,rim)
		if k==4:
			var edge = (blade-grip).orthogonal()*8
			line(end-edge,end+edge,10,dark)
			line(end-edge,end+edge,5,dye)
			disc(end,3,rim)
		if k==3: line(grip,grip-(blade-grip)*18,2,dark)
	var elbow = chest.lerp(grip,0.5)+Vector2(-4,6-hit*6)
	line(chest,elbow,bulk*0.68,dark)
	line(elbow,grip,bulk*0.6,dye)
	disc(chest-Vector2(3,0),bulk*0.54,dye)
	if k==3:
		plate([head+Vector2(-3,-2),head+Vector2(7,-3),head+Vector2(5,3)],rim)
	if k==2 and not g.broken:
		var s = Vector2(10+u*1.6,-20)
		plate([s+Vector2(-8,-14),s+Vector2(7,-16),s+Vector2(9,10),s+Vector2(2,18),s+Vector2(-7,12)],dark)
		line(s+Vector2(1,-13),s+Vector2(2,13),2,rim)
		disc(s,4,dye)

func wolf(u):
	var back = Vector2(-13,-17+wind*4+stride*2)
	var neck = Vector2(10+u,-21+wind*8+hit*3)
	if k==13:
		for j in 3: line(neck+Vector2(-j*5,0),neck+Vector2(-j*8-6,-19-j*2),3,rim)
	var tail = back+Vector2(-19,-9+sin(clock*0.18)*6)
	line(back,tail,6,dark)
	line(tail,tail-Vector2(5,5),3,rim)
	for d in [-1,1]:
		for j in [-1,1]:
			var base = back if d<0 else neck
			var foot = Vector2(d*(14+stride*j*10+hit*10)+j*5,-2-abs(stride)*maxf(0,j*d*6))
			var knee = base.lerp(foot,0.48)+Vector2(-d*4,0)
			line(base,knee,5,dark)
			line(knee,foot,3,dye if j>0 else dark)
			line(foot,foot+Vector2(4,0),2,rim)
	line(back,neck,13,dye)
	for i in (6 if k==13 else 3):
		var p = neck+Vector2(-i*3,2-i)
		plate([p+Vector2(-11,-10-i%2*5),p+Vector2(3,-3),p+Vector2(3,7)],rim if k==13 else dye)
	plate([neck+Vector2(-6,-16),neck+Vector2(5,-6),neck+Vector2(17,0),neck+Vector2(14,5),neck+Vector2(-4,5)],dye)
	line(neck+Vector2(4,-2),neck+Vector2(8,-3),2,EYE)
	line(neck+Vector2(6,4),neck+Vector2(14,4+hit*5),2,rim)

func eagle(u):
	var heart = Vector2(0,-18)
	for d in [-1,1]:
		for i in 6:
			var open = heart+Vector2(d*(12+i*5),-13-i*(sin(clock*0.2)*3+wind*5))
			# The dive folds both wings behind the body.
			var wing = open.lerp(heart+Vector2(-9-i*5,-3-i*2+d*3),hit)
			line(heart,wing,8,dye)
			line(wing,wing+Vector2(-d*4,12+i%2*5),5,rim if i%2 else dye)
		line(heart,Vector2(d*7+hit*10,-6+hit*2),3,EYE)
	disc(heart,9,dark)
	var head = heart+Vector2(8+u,-6+hit*9)
	disc(head,6,rim)
	plate([head+Vector2(4,-1),head+Vector2(13,2),head+Vector2(8,6)],Color("dd9d52"))
	line(head+Vector2(1,0),head+Vector2(3,1),1,INK)
	line(head+Vector2(-3,-4),head+Vector2(5,-1),1,dark)

func spider(u):
	for d in [-1,1]:
		for i in 4:
			var knee = Vector2(d*(13+i*7),-33+i*4+wind*10)
			var foot = Vector2(d*(18+i*8+hit*9)+sin(clock*0.23+i*2)*6,-2-abs(stride)*i)
			line(Vector2(0,-16),knee,4,dark)
			line(knee,foot,3,dye)
			disc(knee,2,rim)
	disc(Vector2(-6,-24+wind*10),14,dark)
	disc(Vector2(-6,-26+wind*10),8,Color("edaa62"))
	var jaw = Vector2(5+u,-14)
	disc(jaw,10,dye)
	for d in [-1,1]:
		line(jaw+Vector2(d*5,4),jaw+Vector2(d*3,12),2,rim)
		for i in 2: disc(jaw+Vector2(d*(2+i*4),-3+i),1.5,EYE)

func frog(u):
	var mid = Vector2(0,-16+wind*7+hit*6+sin(clock*0.16)*2)
	for d in [-1,1]:
		var leg = mid+Vector2((17+hit*6)*d,3)
		disc(leg,9,dark)
		line(leg,Vector2((25+hit*10)*d,-2),4,dye)
	disc(mid,14,dye)
	disc(mid+Vector2(5,4),8+wind*4,rim)
	line(mid+Vector2(-10,0),mid+Vector2(17+u,0),3,dark)
	for d in [-1,1]:
		var eye = mid+Vector2(11*d,-10)
		disc(eye,5,dye)
		disc(eye+Vector2(2,0),2,EYE)
		line(mid+Vector2(8*d,4),Vector2(d*(13+hit*15),-2),4,rim)

func turtle(g):
	var center = Vector2(0,0 if g.active or g.stun else -15)
	if not g.active and not g.stun:
		for d in [-1,1]: line(center+Vector2(d*12,0),Vector2(d*17+stride*5,-3),7,dark)
		var head = center+Vector2(26-17*wind,2)
		disc(head,6,dye)
		disc(head+Vector2(3,-1),1,EYE)
	plate([center+Vector2(-25,5),center+Vector2(-17,-12),center+Vector2(0,-19),center+Vector2(17,-12),center+Vector2(25,5),center+Vector2(0,11)],dark)
	for i in [-1,0,1]:
		var p = center+Vector2(i*13,abs(i)*4)
		plate([p+Vector2(-7,0),p+Vector2(0,-14),p+Vector2(7,-1)],dye)
	line(center-Vector2(24,-5),center+Vector2(24,5),3,rim)

func spirit(u):
	var p = Vector2(u,-25+sin(clock*0.13)*3)
	if k==5:
		line(p-Vector2(0,7),p+Vector2(stride*18,23),2,EYE)
		disc(p,13+wind*4,dye)
		for d in [-1,1]:
			line(p+Vector2(6*d,-9),p+Vector2(10*d,-21),3,rim)
			line(p+Vector2(-12,d*11),p+Vector2(12,d*11),4,dark)
			line(p+Vector2(4*d,-8),p+Vector2(4*d,8),1,rim)
			disc(p+Vector2(6*d,0),2,EYE)
			line(p+Vector2(d*10,4),p+Vector2(d*(16+wind*8)+hit*10,9-wind*20),2,dye)
	else:
		for i in 6:
			var a = clock*0.09+i*PI/3
			var shard = p+Vector2.RIGHT.rotated(a)*(22-wind*10+hit*13)
			plate([shard-Vector2(4,5),shard+Vector2(4,-8),shard+Vector2(0,8)],dye)
		for i in 4:
			line(p+Vector2(-13+i*2,i*5),p+Vector2(13-i*3,i*5-5),4,dark)
		plate([p+Vector2(0,-23),p+Vector2(9,-6),p+Vector2(0,6),p+Vector2(-9,-6)],rim)
		line(p-Vector2(4,5),p+Vector2(4,-5),2,dark)

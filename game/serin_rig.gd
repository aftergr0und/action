extends "res://rig.gd"
# A dancer in moon silk: long limbs, long hair, wide sleeves, a curved sabre in each hand.
# Pose: feet, hands and blade angles in pixels and degrees; front hand "a", back hand "b".

const SILK = [Color("3b4474"),Color("7f92c9"),Color("c4d5f5"),Color("f2f7ff")]
const VEST = [Color("241f45"),Color("3d3570"),Color("6a5cab")]
const HAIR = [Color("1c1a38"),Color("37316a"),Color("7468b4")]
const SKIN = [Color("b58f92"),Color("ecd3c8")]
const STOCK = [Color("2a2850"),Color("4a4788")]
const TRIM = Color("e9cf8a")
const EDGE = [Color("8ea6d8"),Color("e8f2ff")]
const THIGH = 15.5
const UPPER = 11.0
const DANCE = [
	[{"lean":-7.0,"a":Vector2(-16,-45),"aa":-160.0,"b":Vector2(-15,-34),"ba":165.0,"near":Vector2(9,0),"far":Vector2(-11,0)},{"lean":10.0,"a":Vector2(23,-32),"aa":22.0,"b":Vector2(-16,-46),"ba":-150.0,"near":Vector2(17,0),"far":Vector2(-13,0)}],
	[{"lean":7.0,"a":Vector2(-14,-24),"aa":150.0,"b":Vector2(14,-27),"ba":30.0,"near":Vector2(14,0),"far":Vector2(-9,0),"drop":5.0},{"lean":-2.0,"a":Vector2(-17,-30),"aa":165.0,"b":Vector2(20,-58),"ba":-62.0,"near":Vector2(8,0),"far":Vector2(-12,-7),"drop":-2.0}],
	[{"lean":-9.0,"a":Vector2(-17,-40),"aa":180.0,"b":Vector2(-18,-30),"ba":150.0,"near":Vector2(6,0),"far":Vector2(-14,0),"drop":6.0},{"lean":9.0,"a":Vector2(24,-42),"aa":-8.0,"b":Vector2(21,-29),"ba":14.0,"near":Vector2(18,0),"far":Vector2(-15,0),"drop":4.0}],
	[{"lean":0.0,"a":Vector2(16,-60),"aa":-70.0,"b":Vector2(-16,-60),"ba":-110.0,"near":Vector2(3,-14),"far":Vector2(-2,0),"drop":-2.0},{"lean":12.0,"a":Vector2(22,-28),"aa":40.0,"b":Vector2(23,-44),"ba":-35.0,"near":Vector2(17,0),"far":Vector2(-12,0),"drop":3.0}],
	[{"lean":5.0,"a":Vector2(20,-40),"aa":-160.0,"b":Vector2(17,-28),"ba":160.0,"near":Vector2(12,0),"far":Vector2(-8,0),"drop":3.0},{"lean":-4.0,"a":Vector2(-18,-44),"aa":-170.0,"b":Vector2(22,-36),"ba":4.0,"near":Vector2(14,0),"far":Vector2(-15,0),"drop":1.0}],
	[{"lean":-10.0,"a":Vector2(-8,-62),"aa":-118.0,"b":Vector2(-14,-58),"ba":-135.0,"near":Vector2(12,-9),"far":Vector2(-6,0),"drop":-3.0},{"lean":15.0,"a":Vector2(24,-26),"aa":38.0,"b":Vector2(21,-32),"ba":12.0,"near":Vector2(20,0),"far":Vector2(-16,0),"drop":8.0}]]

func _init():
	super(false)

static func pose(g,f,moving,death):
	var t = f.time
	var breath = sin(t*0.06)
	var p = {"lean":1.0,"drop":0.5+0.8*breath,"near":Vector2(7,0),"far":Vector2(-7,0),"a":Vector2(15,-32+breath),"aa":48.0,"b":Vector2(-13,-38-breath),"ba":-128.0,"sway":2.0*sin(t*0.045),"hide":0.0,"glow":0.5,"bow":0.0}
	if death:
		var k = death/8.0
		p.merge({"lean":7*k,"drop":17*k,"near":Vector2(9,0),"far":Vector2(-13,0),"a":Vector2(14,-12),"aa":12.0,"b":Vector2(-12,-12),"ba":170.0,"bow":k,"glow":1.5*k,"hide":maxf(0,k-0.6)*1.6},true)
		return p
	if g.stun:
		p.merge({"lean":9.0,"drop":15+sin(t*0.12),"near":Vector2(10,0),"far":Vector2(-13,0),"a":Vector2(16,-16),"aa":8.0,"b":Vector2(-13,-15),"ba":174.0,"bow":0.7,"glow":0.1},true)
		return p
	if g.roar:
		p.merge({"lean":-3.0,"drop":-2.0,"near":Vector2(4,-13),"far":Vector2(-1,0),"a":Vector2(17,-62),"aa":-62.0,"b":Vector2(-17,-62),"ba":-118.0,"sway":8*sin(t*0.3),"glow":1.6},true)
		return p
	if g.reel:
		p.merge({"lean":-9.0,"a":Vector2(-6,-56),"aa":-130.0,"b":Vector2(-18,-40),"ba":-160.0,"near":Vector2(10,-3),"far":Vector2(-10,0)},true)
		return p
	p.hide = clampf(g.vanish/14.0,0,1)
	if g.id=="":
		if moving:
			var s = sin(t*0.42)
			p.merge({"lean":8.0,"near":Vector2(12*s,-maxf(0,5*cos(t*0.42))),"far":Vector2(-12*s,-maxf(0,-5*cos(t*0.42))),"a":Vector2(5,-28),"aa":150.0,"b":Vector2(-17,-34),"ba":168.0,"sway":7.0},true)
		return p
	var on = g.warn==0
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	p.glow = 0.6+0.6*ready
	var k = int(on)
	match g.id:
		"moon1": p.merge(DANCE[0][k],true)
		"moon2": p.merge(DANCE[1][k],true)
		"half": p.merge(DANCE[2][k],true)
		"half2": p.merge(DANCE[4][k],true)
		"dance1","dance2","dance3","dance4","dance5","dance6": p.merge(DANCE[int(g.id.right(1))-1][k],true)
		"shade","shade2": p.merge(DANCE[5][k] if g.id=="shade" else DANCE[0][k],true)
		"oathmoon":
			p.merge(DANCE[5][k],true)
			if not on: p.merge({"a":Vector2(3,-66),"aa":-92.0,"b":Vector2(-3,-64),"ba":-92.0,"lean":-4.0,"near":Vector2(8,0)},true)
		"whirl":
			var turn = g.active*0.75
			p.merge({"drop":6.0,"a":Vector2(-11,-38),"aa":170.0,"b":Vector2(11,-40),"ba":10.0,"lean":0.0} if not on else {"drop":-3.0,"near":Vector2(5,-15),"far":Vector2(0,0),"a":Vector2(23*cos(turn),-42+3*sin(turn)),"aa":0.0 if cos(turn)>0 else 180.0,"b":Vector2(-23*cos(turn),-42-3*sin(turn)),"ba":180.0 if cos(turn)>0 else 0.0,"sway":13*cos(turn+0.6)},true)
		"cross","cross2":
			p.merge({"lean":9.0,"drop":9.0,"near":Vector2(13,0),"far":Vector2(-14,0),"a":Vector2(-14,-28),"aa":172.0,"b":Vector2(-16,-36),"ba":-165.0} if not on else {"lean":17.0,"drop":4.0,"near":Vector2(20,0),"far":Vector2(-19,-4),"a":Vector2(23,-34),"aa":6.0,"b":Vector2(-19,-40),"ba":178.0,"sway":12.0},true)
		"feint":
			# The blade jumps at first, as if to strike, then waits.
			var twitch = ready<0.3 and not on
			p.merge({"lean":8.0,"a":Vector2(21,-38),"aa":-4.0,"b":Vector2(-16,-44),"ba":-140.0,"near":Vector2(14,0)} if twitch else ({"lean":-9.0,"drop":7.0,"a":Vector2(-13,-36),"aa":0.0,"b":Vector2(17,-44),"ba":-50.0,"near":Vector2(11,0),"far":Vector2(-14,0)} if not on else {"lean":17.0,"drop":7.0,"a":Vector2(26,-33),"aa":0.0,"b":Vector2(-21,-42),"ba":-172.0,"near":Vector2(23,0),"far":Vector2(-20,0),"sway":11.0}),true)
		"wave1","wave2":
			p.merge(DANCE[0][0] if g.id=="wave1" else DANCE[1][0],true)
			if on: p.merge({"lean":8.0,"a":Vector2(22,-44),"aa":-18.0,"b":Vector2(19,-34),"ba":24.0,"near":Vector2(16,0),"far":Vector2(-12,0)},true)
		"petals","orbs","lampmoon":
			p.merge({"lean":-2.0+3*sin(t*0.08),"drop":-3.0,"near":Vector2(4,-14),"far":Vector2(-1,0),"a":Vector2(18+3*sin(t*0.1),-60),"aa":-52.0+14*sin(t*0.1),"b":Vector2(-18+3*sin(t*0.1),-58),"ba":-128.0+14*sin(t*0.1),"sway":6*sin(t*0.1),"glow":1.3},true)
		"pool","boltmoon":
			p.merge({"lean":-3.0,"drop":-2.0,"a":Vector2(9,-64),"aa":82.0,"b":Vector2(-6,-62),"ba":98.0} if not on else {"lean":9.0,"drop":12.0,"near":Vector2(12,0),"far":Vector2(-13,0),"a":Vector2(18,-29),"aa":34.0,"b":Vector2(-16,-42),"ba":-150.0,"glow":1.4},true)
		"snare": p.merge({"lean":-8.0,"drop":4.0,"a":Vector2(-13,-42),"aa":-170.0,"b":Vector2(-14,-30),"ba":150.0} if not on else {"lean":12.0,"drop":2.0,"a":Vector2(25,-38),"aa":-70.0,"b":Vector2(-16,-42),"ba":-150.0,"near":Vector2(17,0),"far":Vector2(-14,0)},true)
		"chase": p.merge({"lean":5.0,"drop":11.0,"a":Vector2(-10,-24),"aa":150.0,"b":Vector2(-14,-20),"ba":170.0,"near":Vector2(9,0),"far":Vector2(-12,0)} if not on and ready<0.5 else {"lean":8.0,"drop":-2.0,"a":Vector2(20,-62),"aa":-58.0,"b":Vector2(17,-28),"ba":48.0,"near":Vector2(8,-13),"far":Vector2(-13,-5),"sway":9.0},true)
	return p

# Two equal bones; "way" picks the side the joint bends to.
func hinge(a,b,length,way):
	b = a+(b-a).limit_length(length*1.97)
	var d = b-a
	var dir = d.normalized() if d.length()>1 else Vector2.DOWN
	var half = d.length()/2
	return [a+dir*half+Vector2(dir.y,-dir.x)*way*sqrt(maxf(0,length*length-half*half)),b]

func leg(a,b,near):
	var k = hinge(a,b,THIGH,1)
	joints.append({"a":a,"j":k[0],"b":k[1]})
	var c = STOCK[1] if near else STOCK[0]
	tube(a,k[0],[4.5,3.0],INK,1)
	tube(k[0],k[1],[3.0,3.0,1.5],INK,1)
	tube(k[1]+Vector2(-1,0),k[1]+Vector2(5,1),[1.5,1.0],INK,1)
	tube(a,k[0],[4.5,3.0],c)
	tube(k[0],k[1],[3.0,3.0,1.5],c)
	if near:
		tube(a,k[0],[1.5,1.0],VEST[2],0,Vector2(2,0))
		tube(k[0],k[1],[1.0,1.0],VEST[2],0,Vector2(1,0))
	tube(k[1]+Vector2(-1,0),k[1]+Vector2(5,1),[1.5,1.0],SILK[2] if near else SILK[1])
	stroke(k[1].lerp(k[0],0.28)-Vector2(2,0),k[1].lerp(k[0],0.28)+Vector2(2,0),0,TRIM)

func arm(a,b,near,sway_):
	var k = hinge(a,b,UPPER,-1)
	var c = [SILK[1],SILK[2],SILK[3]] if near else [SILK[0],SILK[1],SILK[2]]
	var d = (k[1]-k[0]).normalized()
	# The wide sleeve opens from the elbow and hangs, trailing behind the hand.
	var hang = k[1]-d*4+Vector2(-7-sway_*0.6,15)
	hang.y = minf(hang.y,ORIGIN.y-2)
	for part in [[INK,1.0],[c[0],0.0]]:
		tube(k[0],k[1]-d*3,[2.5,5.0],part[0],part[1])
		tube(k[1]-d*4,hang,[5.0,3.0,0.0],part[0],part[1])
	tube(k[1]-d*4+Vector2(1,0),hang+Vector2(2,-2),[2.5,1.5,0.5],c[1])
	stroke(hang+Vector2(0,1),k[1]-d*2+Vector2(2,3),0,TRIM)
	tube(a,k[0],[3.0,2.5],INK,1)
	tube(a,k[0],[3.0,2.5],c[0])
	tube(a,k[0],[1.5,1.0],c[1],0,Vector2(0,-1))
	tube(k[0],k[1]-d*3,[1.5,2.0],c[2] if near else c[1],0,Vector2(0,-1))
	disc(k[1],2.5,INK)
	disc(k[1],1.5,SKIN[1] if near else SKIN[0])
	return k[1]

# A sabre bent like a new moon.
func blade(at,angle,near):
	var axis = Vector2.RIGHT.rotated(deg_to_rad(angle))
	var side = axis.orthogonal()
	if side.y>0: side = -side
	var points = []
	for i in 13:
		var u = i/12.0
		points.append(at+axis*(31*u)-side*(1-sin(PI*(0.12+u*0.8)))*9)
	for pass_ in [[INK,1.0,0.0],[EDGE[0],0.0,0.0],[EDGE[1],-1.0,0.8]]:
		for i in 12:
			var r = 2.6*sin(PI*(0.18+i/12.0*0.8))
			tube(points[i]+side*pass_[2],points[i+1]+side*pass_[2],[maxf(0.5,r+pass_[1]),maxf(0.5,r*0.9+pass_[1])],pass_[0])
	stroke(at-axis*5,at+axis*2,1,INK)
	stroke(at-axis*5,at+axis*2,0,TRIM)
	disc(at-axis*6,1.0,TRIM)
	return points[-1]

func bake(p,_t,_angle,_drink,_short,_sheathed=false,_reach=0):
	if key==[p]:
		return
	key = [p.duplicate()]
	page.fill(Color.TRANSPARENT)
	joints.clear()
	var hip = ORIGIN+Vector2(p.lean*0.15,-30+p.drop)
	var chest = hip+Vector2(p.lean*0.5,-13+p.bow*2)
	var neck = chest+Vector2(p.lean*0.3+p.bow*3,-7+p.bow*2)
	var head = neck+Vector2(1+p.lean*0.12+p.bow*3,-6+p.bow*4)
	var sway_ = p.sway
	var low = ORIGIN.y-1
	# Hair: one long fall, a lighter lock on it.
	var h1 = head+Vector2(-8-sway_*0.5,9)
	var h2 = h1+Vector2(-4-sway_*0.9,13)
	var h3 = h2+Vector2(-2-sway_*1.1,11)
	h3.y = minf(h3.y,low)
	h2.y = minf(h2.y,low-2)
	for part in [[INK,1.0],[HAIR[0],0.0]]:
		tube(head+Vector2(-2,-1),h1,[4.5,4.0],part[0],part[1])
		tube(h1,h2,[4.0,3.0],part[0],part[1])
		tube(h2,h3,[3.0,0.5],part[0],part[1])
	tube(head+Vector2(-4,0),h1+Vector2(1,0),[1.5,1.5],HAIR[1])
	tube(h1+Vector2(1,0),h2+Vector2(1,0),[1.5,1.0],HAIR[1])
	for i in 3: spike(h1.lerp(h2,i*0.45),h1.lerp(h3,0.45+i*0.25)+Vector2(-9-sway_*0.4,2),2.0,HAIR[i%2])
	stroke(h1+Vector2(2,-3),h2+Vector2(2,-2),0,HAIR[2])
	# Far side.
	var far_hand = ORIGIN+p.b+Vector2(0,p.drop*0.5)
	off = hinge(chest+Vector2(-3,-3),far_hand,UPPER,-1)[1]
	blade(off,p.ba,false)
	off = arm(chest+Vector2(-3,-3),far_hand,false,sway_)
	leg(hip+Vector2(-2,0),ORIGIN+p.far,false)
	# The back of the skirt streams behind.
	var hem = hip+Vector2(-9-sway_*0.8,23)
	hem.y = minf(hem.y,low-2)
	var fold = hip+Vector2(-2-sway_*0.4,25)
	fold.y = minf(fold.y,low-2)
	for part in [[INK,1.0],[SILK[0],0.0]]:
		tube(hip,hem,[4.5,6.0,3.5],part[0],part[1])
		tube(hip,fold,[4.5,5.5,3.0],part[0],part[1])
	# Silk cut into blades.
	for i in 3:
		var root = hem.lerp(fold,i*0.5)-Vector2(0,5)
		var end = root+Vector2(-9-sway_*0.4+i*3,10)
		end.y = minf(end.y,low)
		spike(root,end,3.5,SILK[i%2])
	tube(hip+Vector2(-1,2),fold+Vector2(0,-2),[2.5,3.5,1.5],SILK[1])
	tube(hip+Vector2(-3,3),hem+Vector2(0,-3),[1.5,2.0,1.0],SILK[2])
	leg(hip+Vector2(2,0),ORIGIN+p.near,true)
	# The short front panel leaves the leading leg free.
	var apron = hip+Vector2(3-sway_*0.2+p.near.x*0.15,12)
	apron.y = minf(apron.y,low-5)
	for part in [[INK,1.5],[SILK[1],0.0]]: polygon([hip+Vector2(-3-part[1],-1),hip+Vector2(6+part[1],-1),apron+Vector2(4+part[1],-2),apron+Vector2(1,7+part[1]),apron+Vector2(-3-part[1],-1)],part[0])
	tube(hip+Vector2(2,1),apron+Vector2(1,-1),[2.0,1.5],SILK[3])
	stroke(apron+Vector2(-2,0),apron+Vector2(1,6),0,TRIM)
	stroke(apron+Vector2(4,-1),apron+Vector2(1,6),0,TRIM)
	# Waist, vest, collar.
	for part in [[INK,1.0],[VEST[0],0.0]]:
		tube(hip,chest,[4.0,3.5,5.0],part[0],part[1])
		tube(chest,neck,[5.0,2.0],part[0],part[1])
	tube(hip,chest,[2.0,2.0,3.0],VEST[1],0,Vector2(1,0))
	stroke(chest+Vector2(3,-3),hip+Vector2(3,-4),0,VEST[2])
	stroke(chest+Vector2(-2,-4),chest+Vector2(3,1),0,SILK[3])
	stroke(hip+Vector2(-4,-2),hip+Vector2(4,-2),1,SILK[2])
	stroke(hip+Vector2(-4,-1),hip+Vector2(4,-1),0,TRIM)
	var knot = hip+Vector2(-6-sway_*0.7,9)
	stroke(hip+Vector2(-4,-1),knot,1,INK)
	stroke(hip+Vector2(-4,-1),knot,0,Color("f4a9c8"))
	tube(neck,head,[1.5,1.5],SKIN[0])
	# Face, fringe, and the silver moon in her hair.
	disc(head,5.0,INK)
	disc(head,4.0,SKIN[1])
	disc(head+Vector2(-2,1),2.5,SKIN[0])
	tube(head+Vector2(-3,-3),head+Vector2(2,-4),[3.0,2.0],INK,1)
	tube(head+Vector2(-3,-3),head+Vector2(2,-4),[3.0,2.0],HAIR[0])
	tube(head+Vector2(-3,-1),head+Vector2(-4,4),[2.0,1.0],HAIR[0])
	stroke(head+Vector2(3,-3),head+Vector2(4,-1),0,HAIR[0])
	stroke(head+Vector2(-3,-5),head+Vector2(1,-6),0,HAIR[2])
	stroke(head+Vector2(2,0),head+Vector2(3,0),0,INK)
	page.set_pixelv(Vector2i(head)+Vector2i(3,0),Color("9fc2ff"))
	page.set_pixelv(Vector2i(head)+Vector2i(3,3),Color("c05a72"))
	for i in 7:
		var a = -2.6+i*0.42
		page.set_pixelv(Vector2i((head+Vector2(-5,-6)+Vector2(cos(a),sin(a))*3).round()),EDGE[1])
	# Near side.
	var hand = ORIGIN+p.a+Vector2(0,p.drop*0.5)
	grip = hinge(chest+Vector2(3,-3),hand,UPPER,-1)[1]
	tip = blade(grip,p.aa,true)
	grip = arm(chest+Vector2(3,-3),hand,true,sway_)
	if p.hide>0:
		# She comes apart into motes of shadow.
		for y in range(60,166):
			for x in range(70,190):
				if (x*7+y*13)%10<p.hide*10: page.set_pixel(x,y,Color.TRANSPARENT)
	if texture: texture.update(page)
	else: texture = ImageTexture.create_from_image(page)

func paint(canvas,pos,face,tint,outline := false):
	super.paint(canvas,pos,face,tint,outline)
	if tint.a>=1 and key and key[0].hide<0.5:
		for at in [tip,grip.lerp(tip,0.5)]: canvas.halo(world(pos,face,at),EDGE[0],5+6*key[0].glow)

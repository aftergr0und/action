extends "res://rig.gd"
# An astrologer who has not touched the ground for years: a long robe that ends in nothing, a veil of gold,
# the rings of a sphere turning behind the shoulders and a staff with a caught star.
# Pose: feet of the robe, hands from the chest, staff angle, how fast the rings turn.

const ROBE = [Color("231a45"),Color("43327c"),Color("7257b8"),Color("b79cf0")]
const LINING = [Color("7a2f6e"),Color("c25a9c")]
const GOLD_ = [Color("8a6838"),Color("e2b65f"),Color("fff0bd")]
const SKIN_ = [Color("8e7aa8"),Color("cbb8dc")]
const VOID = Color("120e26")
const LEN = 13.0

func _init():
	super(false)

static func pose(g,f,moving,death):
	var t = f.time
	var bob = sin(t*0.05)
	var p = {"lift":9.0+2.5*bob,"lean":2.0,"hem":Vector2(-5+2*sin(t*0.04),0),"a":Vector2(19,2+bob),"angle":-84.0+2*bob,"b":Vector2(-15,6-bob),"sway":2*sin(t*0.045),"ring":t*0.012,"wide":1.0,"star":0.6,"bow":0.0,"hide":0.0}
	if death:
		var k = death/8.0
		p.merge({"lift":9*(1-k),"lean":14*k,"bow":k,"a":Vector2(17,16),"angle":-84.0+80*k,"b":Vector2(-10,17),"wide":1+0.7*k,"star":0.6*(1-k),"hide":maxf(0,k-0.6)*1.6},true)
		return p
	if g.stun:
		p.merge({"lift":0.0,"lean":13.0,"bow":0.8,"a":Vector2(18,14),"angle":-24.0,"b":Vector2(9,17),"wide":0.72,"star":0.05,"ring":0.6+0.05*sin(t*0.2)},true)
		return p
	if g.roar:
		p.merge({"lift":19.0,"lean":-3.0,"a":Vector2(20,-22),"angle":-74.0,"b":Vector2(-20,-20),"wide":1.5,"star":1.8,"ring":t*0.09,"sway":8*sin(t*0.3)},true)
		return p
	if g.reel:
		p.merge({"lean":-12.0,"a":Vector2(9,-10),"angle":-128.0,"b":Vector2(-19,-4),"wide":0.85},true)
		return p
	p.hide = clampf(g.vanish/14.0,0,1)
	if g.id=="":
		if moving: p.merge({"lean":8.0,"hem":Vector2(-13,-1),"sway":6.0},true)
		return p
	var on = g.warn==0
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var k = smoothstep(0,0.5,ready)
	p.star = 0.6+0.9*ready
	p.ring = t*0.012+ready*ready*3
	match g.id:
		"staff","warp": p.merge({"lean":-7*k,"a":Vector2(2-12*k,-12*k),"angle":-120.0-45*k,"b":Vector2(-12,2)} if not on else {"lean":11.0,"a":Vector2(22,6),"angle":18.0,"b":Vector2(-19,2),"hem":Vector2(-13,-2),"sway":8.0},true)
		"staff2","warp2": p.merge({"lean":5*k,"a":Vector2(-6,14),"angle":155.0,"b":Vector2(10,8)} if not on else {"lean":-3.0,"a":Vector2(21,-13),"angle":-46.0,"b":Vector2(-18,6),"hem":Vector2(6,-2),"sway":-5.0},true)
		"twirl":
			var a = g.active*0.85
			p.merge({"lift":12.0,"a":Vector2(-10,-2),"angle":176.0,"b":Vector2(12,-2)} if not on else {"lift":14.0,"a":Vector2(20*cos(a),-2+4*sin(a)),"angle":0.0 if cos(a)>0 else 180.0,"b":Vector2(-18*cos(a),0),"wide":1.35,"sway":12*cos(a)},true)
		"ray": p.merge({"lean":-4*k,"a":Vector2(8,2),"angle":-14.0*k,"b":Vector2(14,-3),"wide":1-0.25*k} if not on else {"lean":-6.0,"a":Vector2(21,4),"angle":2.0,"b":Vector2(17,8),"wide":1.4,"star":2.0},true)
		"chart","chart2": p.merge({"lift":14.0,"a":Vector2(16+7*sin(t*0.13),-19+5*cos(t*0.13)),"angle":-66.0+16*sin(t*0.13),"b":Vector2(-17,-8),"wide":1.15} if not on else {"lift":15.0,"a":Vector2(19,2),"angle":-20.0,"b":Vector2(-20,-14),"wide":1.5,"star":2.0},true)
		"meteor","meteor2","starfall","beams": p.merge({"lift":12.0,"lean":-5.0,"a":Vector2(12,-23*k),"angle":-88.0,"b":Vector2(-15,-16*k),"star":1.0+ready} if not on else {"lift":6.0,"lean":7.0,"a":Vector2(20,8),"angle":-62.0,"b":Vector2(-18,8),"star":1.8},true)
		"well": p.merge({"a":Vector2(20,-8),"angle":-88.0,"b":Vector2(18,-2),"wide":1-0.4*ready,"ring":t*0.1} if not on else {"a":Vector2(21,-16),"angle":-70.0,"b":Vector2(-21,-15),"wide":1.7,"star":2.0},true)
		"nova": p.merge({"lift":20.0*k+4,"lean":0.0,"a":Vector2(9,-6),"angle":-90.0,"b":Vector2(5,-3),"wide":1-0.5*ready,"ring":t*0.14} if not on else {"lift":22.0,"a":Vector2(22,-14),"angle":-60.0,"b":Vector2(-22,-14),"wide":1.9,"star":2.4},true)
		_: p.merge({"lean":-4*k,"a":Vector2(12,-9*k),"angle":-100.0,"b":Vector2(-16,-4)} if not on else {"lean":4.0,"a":Vector2(21,-6),"angle":-52.0,"b":Vector2(-18,-10),"star":1.7},true)
	return p

func hinge(a,b,way):
	b = a+(b-a).limit_length(LEN*1.96)
	var d = b-a
	var dir = d.normalized() if d.length()>1 else Vector2.DOWN
	return [a+dir*d.length()/2+Vector2(dir.y,-dir.x)*way*sqrt(maxf(0,LEN*LEN-d.length_squared()/4)),b]

func arm(a,b,near,sway_):
	var k = hinge(a,b,-1)
	var c = [ROBE[1],ROBE[2],ROBE[3]] if near else [ROBE[0],ROBE[1],ROBE[2]]
	var hang = k[1]+Vector2(-9-sway_*0.5,17)
	hang.y = minf(hang.y,ORIGIN.y-6)
	polygon([k[0]+Vector2(-4,0),k[1]+Vector2(2,-4),k[1]+Vector2(2,4),hang+Vector2(2,3),k[0]+Vector2(-6,8)],INK)
	polygon([k[0]+Vector2(-3,0),k[1]+Vector2(0,-3),k[1]+Vector2(1,3),hang,k[0]+Vector2(-5,6)],LINING[0])
	polygon([k[0]+Vector2(-3,-1),k[1]+Vector2(0,-3),k[1]+Vector2(-1,1),hang+Vector2(-1,-4),k[0]+Vector2(-4,5)],c[0])
	stroke((k[1]+Vector2(1,3)).round(),hang.round(),0,GOLD_[1])
	tube(a,k[0],[4.0,3.5],INK,1)
	tube(a,k[0],[4.0,3.5],c[0])
	tube(k[0],k[1],[3.0,2.5],c[0])
	stroke((a+Vector2(0,-2)).round(),(k[0]+Vector2(0,-2)).round(),0,c[2])
	stroke((k[0]+Vector2(0,-1)).round(),(k[1]+Vector2(-1,-2)).round(),0,c[1])
	disc(k[1],2.5,INK)
	disc(k[1],1.5,SKIN_[1] if near else SKIN_[0])
	return k[1]

func star(at,r,c,turn=0.0):
	var points = []
	for i in 8: points.append(at+Vector2.RIGHT.rotated(turn+i*TAU/8)*(r if i%2==0 else r*0.36))
	polygon(points,c)

# One ring of the sphere, a thin ellipse with small planets on it.
func hoop(at,r,flat,turn,wide,front):
	var last
	for i in 41:
		var a = i*TAU/40
		var q = (at+Vector2(cos(a)*r,sin(a)*r*flat).rotated(turn)*wide).round()
		if i and (sin(a)>=0)==front:
			stroke(last,q,1,INK)
		last = q
	for i in 41:
		var a = i*TAU/40
		var q = (at+Vector2(cos(a)*r,sin(a)*r*flat).rotated(turn)*wide).round()
		if i and (sin(a)>=0)==front:
			stroke(last,q,0,GOLD_[1] if front else GOLD_[0])
		last = q

func bake(p,_t,_angle,_drink,_short,_sheathed=false,_reach=0):
	if key==[p]: return
	key = [p.duplicate()]
	page.fill(Color.TRANSPARENT)
	joints.clear()
	var low = ORIGIN.y-p.lift
	var hip = Vector2(ORIGIN.x+p.lean*0.2,low-26)
	var chest = hip+Vector2(p.lean*0.45,-14+p.bow*3)
	var neck_ = chest+Vector2(p.lean*0.25+p.bow*3,-8+p.bow*3)
	var head = neck_+Vector2(1+p.lean*0.1+p.bow*4,-7+p.bow*4)
	var heart = chest+Vector2(-5,-4)
	var hoops = [[27.0,0.32,p.ring],[33.0,0.42,-p.ring*0.8+1.1],[23.0,0.62,p.ring*1.3+2.2]]
	for h in hoops: hoop(heart,h[0],h[1],h[2],minf(1.15,p.wide),false)
	# Hair and veil behind.
	for part in [[INK,1.0],[Color("d8d2ee"),0.0]]:
		tube(head+Vector2(-3,0),head+Vector2(-9-p.sway*0.5,15),[4.5,3.5],part[0],part[1])
		tube(head+Vector2(-9-p.sway*0.5,15),head+Vector2(-13-p.sway,33),[3.5,0.8],part[0],part[1])
	stroke((head+Vector2(-7,3)).round(),(head+Vector2(-12-p.sway*0.9,27)).round(),0,Color("9c8fc8"))
	off = arm(chest+Vector2(-4,-4),chest+p.b,false,p.sway)
	# The robe: wide at the hem and torn into points that fade out.
	var hem = hip+Vector2(p.hem.x-p.sway*0.5,25+p.hem.y)
	for part in [[INK,1.5],[ROBE[0],0.0]]:
		polygon([hip+Vector2(-6-part[1],-2),hip+Vector2(6+part[1],-2),hem+Vector2(14+part[1],-6),hem+Vector2(12+part[1],part[1]),hem+Vector2(-14-part[1],part[1]),hem+Vector2(-15-part[1],-8)],part[0])
	for i in 6:
		var x = -13+i*5
		var end = hem+Vector2(x-3-p.sway*0.35,7+[1,4,2,5,1,3][i])
		end.y = minf(end.y,ORIGIN.y+2)
		spike(hem+Vector2(x,-3),end,3.5,ROBE[i%2])
	polygon([hip+Vector2(-1,-2),hip+Vector2(6,-2),hem+Vector2(12,-5),hem+Vector2(5,2)],ROBE[1])
	polygon([hip+Vector2(3,-1),hip+Vector2(6,-1),hem+Vector2(12,-5),hem+Vector2(9,0)],ROBE[2])
	stroke((hem+Vector2(-13,-4)).round(),(hem+Vector2(12,-3)).round(),0,GOLD_[1])
	for i in 4: page.set_pixelv(Vector2i(hip.lerp(hem,0.3+i*0.17)+Vector2(-4+i*3,0)),GOLD_[2])
	for part in [[INK,1.0],[ROBE[1],0.0]]:
		tube(hip,chest,[6.0,5.0,7.0],part[0],part[1])
		tube(chest,neck_,[7.0,2.5],part[0],part[1])
	polygon([chest+Vector2(1,-6),chest+Vector2(7,-3),hip+Vector2(4,-2),hip+Vector2(0,-2)],ROBE[2])
	stroke((hip+Vector2(-6,-2)).round(),(hip+Vector2(6,-2)).round(),1,GOLD_[1])
	star(chest+Vector2(3,-2),4.0,GOLD_[2],p.ring)
	# Mantle with raised points.
	spike(chest+Vector2(-3,-6),chest+Vector2(-15,-13),4.0,ROBE[1])
	spike(chest+Vector2(4,-6),chest+Vector2(14,-12),4.0,ROBE[2])
	stroke((chest+Vector2(-8,-6)).round(),(chest+Vector2(8,-6)).round(),0,GOLD_[1])
	# A face behind a gold veil under a wide halo hat.
	disc(head,5.5,INK)
	disc(head,4.5,SKIN_[0])
	polygon([head+Vector2(-2,0),head+Vector2(6,0),head+Vector2(5,7),head+Vector2(1,9),head+Vector2(-2,5)],GOLD_[0])
	stroke((head+Vector2(5,1)).round(),(head+Vector2(4,7)).round(),0,GOLD_[1])
	stroke((head+Vector2(1,-1)).round(),(head+Vector2(4,-1)).round(),0,GOLD_[2])
	tube(head+Vector2(-12,-4),head+Vector2(13,-5),[1.0,2.5,2.5,1.0],INK,1)
	tube(head+Vector2(-12,-4),head+Vector2(13,-5),[1.0,2.5,2.5,1.0],ROBE[1])
	spike(head+Vector2(-1,-5),head+Vector2(-7-p.sway*0.3,-22),5.0,ROBE[1])
	stroke((head+Vector2(-11,-4)).round(),(head+Vector2(12,-5)).round(),0,GOLD_[1])
	star(head+Vector2(-7-p.sway*0.3,-23),4.0,GOLD_[2])
	for h in hoops: hoop(heart,h[0],h[1],h[2],minf(1.15,p.wide),true)
	for i in hoops.size():
		var a = p.ring*(1.4+i*0.5)+i*2.1
		var q = heart+Vector2(cos(a)*hoops[i][0],sin(a)*hoops[i][0]*hoops[i][1]).rotated(hoops[i][2])*minf(1.15,p.wide)
		disc(q,3.0,INK)
		disc(q,2.0,[Color("f59ac1"),Color("8fc9ff"),GOLD_[2]][i])
	# Staff and near arm.
	var hand = hinge(chest+Vector2(4,-3),chest+p.a,-1)[1]
	var axis = Vector2.RIGHT.rotated(deg_to_rad(p.angle))
	tip = hand+axis*30
	var butt = hand-axis*20
	butt.y = minf(butt.y,ORIGIN.y+3)
	bone(butt,tip,0,GOLD_[1])
	stroke(butt.round(),tip.round(),0,GOLD_[1])
	var last
	for i in 15:
		var a = axis.angle()-2.4+i*4.8/14
		var q = (tip+axis*7+Vector2.RIGHT.rotated(a+PI)*8).round()
		if i:
			stroke(last,q,1,INK)
		last = q
	for i in 15:
		var a = axis.angle()-2.4+i*4.8/14
		var q = (tip+axis*7+Vector2.RIGHT.rotated(a+PI)*8).round()
		if i: stroke(last,q,0,GOLD_[2])
		last = q
	star(tip+axis*8,5.0+minf(2,p.star),Color("fff6d8"),p.ring*2)
	tip = tip+axis*8
	grip = arm(chest+Vector2(4,-3),chest+p.a,true,p.sway)
	if p.hide>0:
		for y in range(60,166):
			for x in range(70,200):
				if (x*7+y*13)%10<p.hide*10: page.set_pixel(x,y,Color.TRANSPARENT)
	if texture: texture.update(page)
	else: texture = ImageTexture.create_from_image(page)

func paint(canvas,pos,face,tint,outline := false):
	super.paint(canvas,pos,face,tint,outline)
	if tint.a>=1 and key and key[0].hide<0.5: canvas.halo(world(pos,face,tip),Color("ffe9a8"),6+7*key[0].star)

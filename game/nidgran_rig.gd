extends "res://rig.gd"
# A frost dragon: two strong legs, two great wings, a long neck and a longer tail, all of it in hard facets of ice.
# Pose: body offset, head and tail tip from the hip, wing angle (up is negative), how far it opens, jaw, claw reach, step.

const SCALE = [Color("1d3a5c"),Color("3a7ba3"),Color("7cc6de"),Color("d8f7fb")]
const FAR = [Color("16283f"),Color("234a68"),Color("3a7391")]
const BELLY = [Color("8fb4c6"),Color("dcf3f5")]
const SKIN = [Color("2b4f82"),Color("4a8bbd"),Color("9adcee")]
const HORN = [Color("8fa9b8"),Color("f3fbff")]
const GLOW = Color("bff6ff")

func _init():
	super(false)

static func pose(g,f,moving,death):
	var t = f.time
	var breath = sin(t*0.055)
	var p = {"body":Vector2(0,1.2*breath),"head":Vector2(50,-48+1.5*breath),"tail":Vector2(-62,18+3*sin(t*0.04)),"wing":-62.0+3*breath,"open":0.32,"jaw":0.0,"claw":Vector2(24,16),"step":0.0,"sway":0.0,"glow":0.3,"tuck":0.0}
	if death:
		var k = death/8.0
		p.merge({"body":Vector2(-4*k,17*k),"head":Vector2(56,-34+50*k),"tail":Vector2(-60,14),"wing":-40.0+62*k,"open":0.32+0.3*k,"claw":Vector2(20,14),"glow":0.3*(1-k)},true)
		return p
	if g.stun:
		p.merge({"body":Vector2(-3,15+sin(t*0.12)),"head":Vector2(54,2+2*sin(t*0.1)),"tail":Vector2(-62,14),"wing":10.0,"open":0.6,"jaw":0.35,"claw":Vector2(22,13),"glow":0.05},true)
		return p
	if g.roar:
		p.merge({"body":Vector2(0,-5),"head":Vector2(40+2*sin(t*0.9),-66),"wing":-76.0+5*sin(t*0.6),"open":1.0,"jaw":1.0,"claw":Vector2(30,4),"tail":Vector2(-64,6),"glow":1.4},true)
		return p
	if g.reel:
		p.merge({"body":Vector2(-7,2),"head":Vector2(26,-62),"wing":-40.0,"open":0.7,"jaw":0.5,"claw":Vector2(18,2)},true)
		return p
	var aloft = g.pos.y<f.cfg.floor-9
	if aloft: p.merge({"tuck":1.0,"wing":-34.0+42*sin(t*0.32),"open":1.0,"tail":Vector2(-64,22),"claw":Vector2(16,18)},true)
	if g.id=="":
		if moving: p.merge({"step":sin(t*0.3),"body":Vector2(0,1.5*absf(sin(t*0.3))),"head":Vector2(54,-44)},true)
		return p
	var on = g.warn==0
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var k = smoothstep(0,0.5,ready)
	p.glow = 0.4+0.8*ready
	match g.id:
		"bite": p.merge({"head":Vector2(50-24*k,-48-10*k),"jaw":0.7*k,"body":Vector2(-6*k,2*k)} if not on else {"head":Vector2(70,-20),"jaw":0.1,"body":Vector2(6,5),"tail":Vector2(-60,2)},true)
		"claw": p.merge({"claw":Vector2(24-10*k,16-46*k),"body":Vector2(-4*k,0),"head":Vector2(46,-52),"wing":-74.0,"open":0.45} if not on else {"claw":Vector2(44,20),"body":Vector2(7,6),"head":Vector2(58,-38),"wing":-50.0},true)
		"claw2": p.merge({"claw":Vector2(6,14+10*k),"body":Vector2(-2,5*k),"head":Vector2(52,-40)} if not on else {"claw":Vector2(42,-24),"body":Vector2(6,-3),"head":Vector2(50,-58),"wing":-80.0,"open":0.6},true)
		"tail": p.merge({"tail":Vector2(-48,-18*k),"body":Vector2(3*k,4*k),"head":Vector2(56,-34)} if not on else {"tail":Vector2(-66*cos(g.active*0.8),20),"body":Vector2(-3,7),"head":Vector2(44,-46),"open":0.6},true)
		"breath": p.merge({"head":Vector2(50-20*k,-48-18*k),"jaw":0.3*k,"body":Vector2(-5*k,-2*k),"wing":-70.0,"open":0.3+0.4*k} if not on else {"head":Vector2(62,-28+3*sin(t*0.8)),"jaw":1.0,"body":Vector2(4,4),"wing":-58.0,"open":0.7,"glow":1.6},true)
		"dive","dive2": p.merge({"wing":-80.0,"open":1.0,"head":Vector2(54,-36),"body":Vector2(0,8*k)} if not on and not aloft else ({"wing":-66.0,"open":0.55,"head":Vector2(62,-14),"claw":Vector2(34,26),"jaw":0.4,"tail":Vector2(-62,-22)} if not on else {"wing":-20.0,"open":1.0,"head":Vector2(64,-18),"claw":Vector2(38,22),"jaw":0.2,"body":Vector2(3,10),"tuck":0.0,"tail":Vector2(-62,-6)}),true)
		"icicles","spikes": p.merge({"head":Vector2(38,-66),"jaw":0.8*k,"wing":-72.0,"open":0.3+0.6*k} if not on else {"head":Vector2(56,-40),"jaw":0.7,"wing":-46.0,"open":0.9,"glow":1.4},true)
		"shards","shards2","orb": p.merge({"head":Vector2(34,-58),"jaw":0.4*k,"body":Vector2(-4*k,0)} if not on else {"head":Vector2(62,-42),"jaw":0.9,"body":Vector2(3,0),"glow":1.4},true)
		"gust": p.merge({"wing":-96.0,"open":1.0,"head":Vector2(46,-54),"body":Vector2(0,-4*k)} if not on else {"wing":20.0,"open":1.0,"head":Vector2(56,-40),"body":Vector2(0,5)},true)
		"pool": p.merge({"head":Vector2(56,-18),"jaw":0.8*k,"body":Vector2(0,5*k)},true)
		"stomp": p.merge({"body":Vector2(-6*k,-9*k),"head":Vector2(36,-68),"claw":Vector2(32,-16*k),"wing":-78.0,"open":0.7} if not on else {"body":Vector2(3,10),"head":Vector2(60,-26),"claw":Vector2(36,22),"wing":-34.0,"open":0.8},true)
		"blizzard":
			p.merge({"wing":-46.0+30*sin(t*0.22),"open":1.0,"tuck":1.0,"head":Vector2(46-8*k,-58-6*k),"jaw":0.4*k,"tail":Vector2(-62,24),"glow":1.8*ready} if not on else {"wing":-86.0,"open":1.0,"tuck":1.0,"head":Vector2(62,-30),"jaw":1.0,"tail":Vector2(-62,22),"glow":2.2},true)
	return p

static func curve(points,n):
	var out = []
	for i in n+1:
		var u = float(i)/n
		out.append(points[0].bezier_interpolate(points[1],points[2],points[3],u))
	return out

# A long limb of shrinking segments with a crest of ice along its back.
func neck(points,wide,thin,c,crest):
	var n = points.size()-1
	for pass_ in 2:
		for i in n:
			var a = lerpf(wide,thin,float(i)/n)
			var b = lerpf(wide,thin,float(i+1)/n)
			tube(points[i],points[i+1],[a,b],INK if pass_==0 else c[0],1.5 if pass_==0 else 0.0)
	for i in n:
		var a = lerpf(wide,thin,float(i)/n)
		var up = (points[i+1]-points[i]).normalized().orthogonal()
		if up.y>0: up = -up
		tube(points[i]+up*a*0.35,points[i+1]+up*a*0.3,[a*0.5,a*0.42],c[1])
		stroke((points[i]+up*a*0.75).round(),(points[i+1]+up*a*0.62).round(),0,c[2])
		if crest and i%2==0: spike(points[i].lerp(points[i+1],0.5)+up*a*0.8,points[i]+up*(a+5.5),2.0,HORN[1] if i%4 else SCALE[3])

func leg(hip,foot,near):
	var c = SCALE if near else FAR
	var knee = hip.lerp(foot,0.45)+Vector2(9,-3)
	var heel = foot+Vector2(-5,-7)
	for part in [[INK,1.5],[c[0],0.0]]:
		tube(hip,knee,[9.0,8.0,5.0],part[0],part[1])
		tube(knee,heel,[4.5,3.0],part[0],part[1])
		tube(heel,foot,[3.0,3.0],part[0],part[1])
	tube(hip+Vector2(1,-2),knee+Vector2(0,-1),[5.5,4.5,2.5],c[1])
	stroke((hip+Vector2(3,-6)).round(),(knee+Vector2(1,-4)).round(),0,c[2])
	stroke((knee+Vector2(1,0)).round(),(heel+Vector2(1,0)).round(),0,c[2])
	for i in 3: spike(foot+Vector2(i*4-3,-2),foot+Vector2(i*5+2,1),2.0,HORN[1] if near else HORN[0])

func wing(root,angle,open_,near):
	var c = SKIN if near else [FAR[0],FAR[1],FAR[2]]
	var elbow = root+Vector2.RIGHT.rotated(deg_to_rad(angle-88+34*(1-open_)))*27
	var wrist = elbow+Vector2.RIGHT.rotated(deg_to_rad(angle-28-52*(1-open_)))*(23+7*open_)
	var tips = []
	for i in 4:
		var a = deg_to_rad(angle-46-(18+30*open_)*i-44*(1-open_))
		tips.append(wrist+Vector2.RIGHT.rotated(a)*[46.0,66.0,72.0,64.0][i]*(0.7+0.3*open_))
	tips.append(root+Vector2(-27,12))
	# Keep the picture on its page.
	for i in tips.size(): tips[i] = Vector2(clampf(tips[i].x,8,247),clampf(tips[i].y,8,ORIGIN.y-3))
	for i in 4:
		var bay = tips[i].lerp(tips[i+1],0.5).lerp(wrist,0.24)
		polygon([wrist,tips[i],bay,tips[i+1],elbow.lerp(root,0.6 if i==3 else 0.0)],INK)
	for i in 4:
		var bay = tips[i].lerp(tips[i+1],0.5).lerp(wrist,0.3)
		var a = tips[i].lerp(wrist,0.05)
		var b = tips[i+1].lerp(wrist,0.05)
		polygon([wrist,a,bay,b,elbow.lerp(root,0.6 if i==3 else 0.0)],c[0])
		polygon([wrist,a,bay],c[1])
		if near: stroke(wrist.lerp(bay,0.35).round(),wrist.lerp(bay,0.9).round(),0,c[2])
	for i in 4: tube(wrist,tips[i],[2.0,0.8],HORN[0] if near else FAR[2])
	for part in [[INK,1.5],[SCALE[0] if near else FAR[0],0.0]]:
		tube(root,elbow,[6.0,4.0],part[0],part[1])
		tube(elbow,wrist,[4.0,2.5],part[0],part[1])
	stroke(root.round(),elbow.round(),1,SCALE[1] if near else FAR[1])
	stroke(elbow.round(),wrist.round(),1,SCALE[2] if near else FAR[2])
	spike(wrist,wrist+(wrist-elbow).normalized()*9+Vector2(0,-4),2.5,HORN[1])

func skull(at,jaw,near_glow,tilt):
	var q = func(x,y): return at+Vector2(x,y).rotated(tilt)
	# Horns sweep back, one behind the other.
	spike(q.call(-3,-5),q.call(-25,-15),3.0,HORN[0])
	spike(q.call(-2,-4),q.call(-20,-5),2.5,HORN[0])
	var low = 0.55*jaw
	var under = func(x,y): return q.call(-1,3)+Vector2(x,y).rotated(tilt+low)
	polygon([under.call(-3,-2),under.call(17,-1),under.call(19,2),under.call(8,6),under.call(-3,5)],INK)
	polygon([under.call(-2,-1),under.call(16,0),under.call(7,4),under.call(-2,4)],SCALE[1])
	if jaw>0.15:
		tube(q.call(3,3),q.call(13,4+jaw*4),[2.0,1.0],GLOW)
		for i in 3: spike(under.call(6+i*4,0),under.call(7+i*4,-4),1.0,HORN[1],false)
	polygon([q.call(-8,-6),q.call(4,-9),q.call(14,-5),q.call(24,-1),q.call(23,4),q.call(10,5),q.call(-7,6)],INK)
	polygon([q.call(-7,-5),q.call(4,-7.5),q.call(13,-4),q.call(22,0),q.call(21,3),q.call(10,3.5),q.call(-6,4.5)],SCALE[1])
	polygon([q.call(-7,-5),q.call(4,-7.5),q.call(13,-4),q.call(22,0),q.call(9,-1),q.call(-4,-1)],SCALE[2])
	stroke(q.call(3,-7).round(),q.call(13,-4).round(),0,SCALE[3])
	for i in 3: spike(q.call(9+i*4,3),q.call(10+i*4,7),1.0,HORN[1],false)
	spike(q.call(-1,-7),q.call(-23,-22),3.5,HORN[1])
	stroke(q.call(3,-3).round(),q.call(7,-2).round(),1,INK)
	stroke(q.call(4,-3).round(),q.call(6,-3).round(),0,GLOW)
	tip = q.call(22,3)
	return near_glow

func bake(p,_t,_angle,_drink,_short,_sheathed=false,_reach=0):
	if key==[p]: return
	key = [p.duplicate()]
	page.fill(Color.TRANSPARENT)
	joints.clear()
	var hip = ORIGIN+Vector2(-20,-36)+p.body
	var chest = ORIGIN+Vector2(8,-45)+p.body*Vector2(1.2,1)
	var low = ORIGIN.y-2
	var head = hip+p.head+Vector2(20,-9)
	head.y = minf(head.y,low-8)
	var end = hip+p.tail+Vector2(-p.sway,0)
	end.y = minf(end.y,low)
	var root = chest+Vector2(-8,-9)
	wing(root+Vector2(5,-1),p.wing+9,p.open*0.92,false)
	var tail = curve([hip+Vector2(-4,0),hip+Vector2(-26,6),hip+Vector2(p.tail.x*0.6,p.tail.y*0.4+16),end],9)
	for q in tail: q.y = minf(q.y,low-1)
	neck(tail,10.5,1.6,SCALE,true)
	for side in [-1,1]: spike(tail[8],end+Vector2(-9,side*6-2),2.5,HORN[1])
	# Legs: walking, or folded up in the air.
	var foot = func(x,phase):
		if p.tuck>0.5: return hip+Vector2(x-6,25)
		return Vector2(hip.x+x+10*p.step*phase,ORIGIN.y-maxf(0,5*p.step*phase))
	leg(hip+Vector2(8,4),foot.call(17,-1),false)
	# Far arm.
	var hand = chest+Vector2(p.claw.x*0.8+3,p.claw.y+3)
	tube(chest+Vector2(5,5),hand,[4.0,2.5],INK,1.5)
	tube(chest+Vector2(5,5),hand,[4.0,2.5],FAR[1])
	for part in [[INK,1.5],[SCALE[0],0.0]]:
		tube(hip,chest,[13.0,13.5,14.0],part[0],part[1])
	tube(hip+Vector2(2,6),chest+Vector2(5,6),[6.0,8.0,7.0],BELLY[0])
	for i in 5: stroke((hip.lerp(chest,i*0.24)+Vector2(5,14-i*0.4)).round(),(hip.lerp(chest,i*0.24)+Vector2(8,4)).round(),0,BELLY[1])
	tube(hip+Vector2(-2,-4),chest+Vector2(-2,-5),[8.0,8.0,7.0],SCALE[1])
	for i in 4:
		var at = hip.lerp(chest,i/3.0)
		plate([at+Vector2(-7,-11),at+Vector2(3,-13),at+Vector2(6,-5),at+Vector2(-4,-3)],[SCALE[1],SCALE[2],SCALE[3]])
	leg(hip+Vector2(-1,4),foot.call(4,1),true)
	var throat = curve([chest+Vector2(3,-3),chest+Vector2(20,-11),head+Vector2(-23,3),head+Vector2(-4,0)],7)
	neck(throat,10.0,5.0,SCALE,true)
	var tilt = clampf((head.y-throat[4].y)*0.022,-0.5,0.75)
	skull(head,p.jaw,p.glow,tilt)
	wing(root,p.wing,p.open,true)
	hand = chest+Vector2(p.claw.x,p.claw.y+3)
	hand.y = minf(hand.y,low-3)
	var elbow = chest.lerp(hand,0.5)+Vector2(-4,5)
	for part in [[INK,1.5],[SCALE[0],0.0]]:
		tube(chest+Vector2(2,3),elbow,[6.0,4.0],part[0],part[1])
		tube(elbow,hand,[4.0,3.0],part[0],part[1])
	stroke((chest+Vector2(2,1)).round(),elbow.round(),1,SCALE[2])
	stroke(elbow.round(),hand.round(),0,SCALE[2])
	for i in 3: spike(hand+Vector2(i-1,i*2-2),hand+Vector2(10,i*4-2),2.0,HORN[1])
	grip = hand
	if texture: texture.update(page)
	else: texture = ImageTexture.create_from_image(page)

func paint(canvas,pos,face,tint,outline := false):
	super.paint(canvas,pos,face,tint,outline)
	if tint.a>=1 and key: canvas.halo(world(pos,face,tip),GLOW,4+9*key[0].glow)

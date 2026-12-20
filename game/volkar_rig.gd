extends "res://rig.gd"
# A wolf the size of a cart. Feet are [x, lift] in pixels: near front, near hind, far front, far hind.

const FUR = [Color("1f2838"),Color("34435a"),Color("566983"),Color("8c9db3")]
const FAR = [Color("161d2b"),Color("26324a"),Color("34435a")]
const CRYSTAL = [Color("6fa9bd"),Color("bfe6ee"),Color("ffffff")]
var charge := 0.0

func _init():
	super(true)

static func stride(t,reach,lift):
	var feet = []
	for offset in [0.0,0.55,0.12,0.67]:
		var a = TAU*fposmod(t+offset,1.0)
		feet.append([cos(a)*reach,maxf(0,sin(a))*lift])
	return feet

static func pose(g,f,moving,death):
	var t = f.time
	var breath = sin(t*0.06)
	var p = {"feet":[[0,0],[0,0],[6,0],[8,0]],"y":breath,"pitch":0.0,"head":Vector2(0,breath),"jaw":0.0,"tail":6*sin(t*0.05),"charge":0.25}
	if death:
		var k = death/8.0
		p.merge({"y":19*k,"pitch":3*k,"head":Vector2(2,18*k),"feet":[[14*k,0],[-12*k,0],[18*k,0],[-4*k,0]],"charge":0.25*(1-k),"tail":-20*k},true)
		return p
	if g.stun:
		p.merge({"y":17.0,"head":Vector2(4,20+breath),"jaw":0.5,"feet":[[16,0],[-12,0],[20,0],[-6,0]],"charge":0.0,"tail":-16.0},true)
		return p
	if g.roar:
		p.merge({"pitch":-9.0,"head":Vector2(-4,-15),"jaw":1.0,"y":-2.0,"charge":1.0,"tail":16.0},true)
		return p
	if g.panting:
		p.merge({"y":7+2*sin(t*0.28),"head":Vector2(4,15+3*sin(t*0.28)),"jaw":0.55+0.25*sin(t*0.28),"charge":0.0,"tail":-12.0,"feet":[[7,0],[-5,0],[12,0],[1,0]]},true)
		return p
	if g.reel:
		p.merge({"pitch":-10.0,"head":Vector2(-10,-10),"jaw":0.5,"feet":[[-4,9],[-6,0],[3,5],[-10,0]]},true)
		return p
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var on = g.warn==0 and g.id!=""
	match g.id:
		"claw": p.merge({"pitch":-7.0 if not on else 7.0,"head":Vector2(-5,-4) if not on else Vector2(10,9),"feet":[[6,24*ready],[-4,0],[0,0],[5,0]] if not on else [[34,3],[-12,0],[12,0],[-2,0]],"jaw":0.4,"charge":0.5},true)
		"claw2": p.merge({"pitch":5.0 if not on else -9.0,"head":Vector2(4,5) if not on else Vector2(6,-8),"feet":[[12,0],[-6,0],[-6,16*ready],[4,0]] if not on else [[4,0],[-10,0],[36,22],[-2,0]],"jaw":0.6,"charge":0.5},true)
		"dash","dash2":
			if on:
				p.merge({"feet":stride(t*0.09,24,12),"pitch":3.0,"head":Vector2(14,8),"y":4.0,"jaw":0.5,"charge":1.0,"tail":22.0},true)
			else:
				p.merge({"y":13*ready,"pitch":6.0*ready,"head":Vector2(6,14*ready),"feet":[[16*ready,0],[-8*ready,0],[20,0],[2,0]],"charge":ready,"tail":14.0},true)
		"tail": p.merge({"pitch":6.0 if not on else -3.0,"y":8*ready,"head":Vector2(-6,6),"tail":-34.0 if on else 40*ready,"feet":[[12,0],[-10,0],[16,0],[-2,0]],"charge":0.4},true)
		"bite","bite2","bite3":
			if on:
				p.merge({"pitch":6.0,"head":Vector2(19,3),"jaw":0.05,"y":4.0,"feet":[[24,0],[-16,0],[28,0],[-8,0]],"charge":0.5,"tail":14.0},true)
			else:
				p.merge({"pitch":-3.0,"head":Vector2(-9,-2),"jaw":1.0,"y":6*ready,"feet":[[4,0],[-2,0],[8,0],[6,0]],"charge":0.4,"tail":-10.0},true)
		"pounce":
			if on:
				p.merge({"pitch":7.0,"y":12.0,"head":Vector2(8,12),"jaw":0.6,"feet":[[20,0],[-10,0],[24,0],[-4,0]],"charge":1.0,"tail":26.0},true)
			elif ready>0.4:
				p.merge({"pitch":lerpf(-22,14,(ready-0.4)/0.6),"head":Vector2(8,-2),"jaw":0.8,"feet":[[28,16],[-18,4],[33,10],[-22,8]],"charge":0.8,"tail":-16.0},true)
			else:
				p.merge({"y":17*minf(1,ready*3),"pitch":-3.0,"head":Vector2(2,8),"charge":0.6,"feet":[[12,0],[-4,0],[16,0],[2,0]],"tail":12.0},true)
		"dive":
			if on:
				p.merge({"pitch":24.0,"head":Vector2(12,8),"jaw":0.9,"feet":[[30,6],[-20,12],[34,2],[-24,16]],"charge":1.0,"tail":24.0},true)
			else:
				p.merge({"pitch":-20.0 if ready<0.5 else 16.0,"head":Vector2(6,-4) if ready<0.5 else Vector2(8,10),"jaw":0.3,"feet":[[22,18],[-14,4],[28,14],[-18,8]],"charge":ready,"tail":-12.0},true)
		"burrow":
			if on:
				p.merge({"pitch":-26.0,"head":Vector2(6,-12),"jaw":1.0,"feet":[[30,26],[-12,0],[34,18],[-18,0]],"charge":1.0,"tail":-18.0},true)
			else:
				p.merge({"pitch":14.0,"head":Vector2(8,16),"jaw":0.2,"feet":[[20,8*absf(sin(t*0.6))],[-8,0],[24,8*absf(cos(t*0.6))],[-2,0]],"charge":0.4,"tail":20.0},true)
		"orbs":
			var push = fposmod(g.active/g.beat.every,1.0) if on else 0.0
			p.merge({"head":Vector2(14-push*12,6-push*10) if on else Vector2(-8,-10),"pitch":5.0-push*7 if on else -7.0,"jaw":1.0-push*0.5 if on else 0.4,"y":3.0,"charge":1.0,"tail":8.0},true)
		"field":
			var stomp = absf(sin(g.active*PI/g.beat.every)) if on else ready
			p.merge({"pitch":-15.0*stomp,"head":Vector2(-2,-10*stomp),"jaw":0.5,"feet":[[12,22*stomp],[-8,0],[18,18*stomp],[-2,0]],"charge":1.0,"tail":10.0},true)
		"charge","tempest": p.merge({"head":Vector2(6,12) if not on else Vector2(-6,-19),"pitch":5.0 if not on else -9.0,"y":9*ready if not on else 0.0,"jaw":0.2 if not on else 1.0,"charge":1.0,"tail":14.0},true)
		"bolts": p.merge({"head":Vector2(-5,-20),"pitch":-7.0,"jaw":1.0,"charge":1.0,"tail":12.0},true)
		"storm": p.merge({"head":Vector2(-6,-18) if not on else Vector2(8,-6),"pitch":-8.0 if not on else 0.0,"y":8*ready if not on else 0.0,"jaw":0.3 if not on else 1.0,"charge":1.0,"feet":[[12,0],[-10,0],[18,0],[-2,0]]},true)
		"hunt":
			if on or ready>0.45:
				p.merge({"pitch":-24.0,"head":Vector2(8,-6),"jaw":1.0 if not on else 0.2,"feet":[[30,18],[-16,2],[36,10],[-22,6]],"charge":0.8,"tail":-14.0},true)
			else:
				p.merge({"y":16.0,"pitch":-4.0,"head":Vector2(0,4),"charge":0.8,"feet":[[12,0],[-4,0],[16,0],[2,0]]},true)
		_:
			if moving:
				p.merge({"feet":stride(t*0.055,19,9),"y":2*sin(t*0.69),"pitch":2*sin(t*0.345),"head":Vector2(6,4),"tail":12.0},true)
	return p

func at(x,y,pitch,lift):
	return ORIGIN+Vector2(x,y).rotated(deg_to_rad(pitch))+Vector2(0,lift-44)

func bake(p,_t,_angle,_drink,_short,_sheathed=false,_reach=0):
	if key==[p]:
		return
	key = [p.duplicate(true)]
	charge = p.charge
	page.fill(Color.TRANSPARENT)
	joints.clear()
	var hip = at(-32,2,p.pitch,p.y)
	var chest = at(24,0,p.pitch,p.y)
	var withers = at(22,-9,p.pitch,p.y)
	var head = at(54,-13,p.pitch,p.y)+p.head
	# Tail first, then far legs, body, near legs, head.
	var root = hip+Vector2(-9,-7)
	var mid = root+Vector2(-18,-4-p.tail*0.35)
	var end = mid+Vector2(-18,6-p.tail*0.7)
	end.y = minf(end.y,ORIGIN.y-5)
	for pass_ in 2:
		tube(root,mid,[4.0,7.0],INK if pass_==0 else FUR[0],1 if pass_==0 else 0)
		tube(mid,end,[7.0,5.0,1.0],INK if pass_==0 else FUR[0],1 if pass_==0 else 0)
	for i in 5:
		var a = root.lerp(mid,0.5+i*0.25) if i<2 else mid.lerp(end,(i-2)*0.3)
		spike(a,a+Vector2(-9,7-i),3.0,FUR[0] if i%2 else FUR[1])
		spike(a,a+Vector2(-9,-8+i),3.0,FUR[1])
	tube(root,mid,[2.0,4.0],FUR[1],0,Vector2(0,-2))
	tube(mid,end,[4.0,2.0,0.5],FUR[2],0,Vector2(0,-2))
	front_leg(chest+Vector2(5,5),p.feet[2],FAR)
	hind_leg(hip+Vector2(5,3),p.feet[3],FAR)
	var belly = at(-4,3,p.pitch,p.y)
	for pass_ in 2:
		var c = INK if pass_==0 else FUR[0]
		var grow = 1 if pass_==0 else 0
		tube(hip,belly,[14.0,12.5],c,grow)
		tube(belly,chest,[12.5,18.0],c,grow)
		tube(chest+Vector2(4,-5),head+Vector2(-7,3),[15.0,10.0],c,grow)
	tube(hip+Vector2(0,-4),belly+Vector2(0,-4),[9.0,8.0],FUR[1])
	tube(belly+Vector2(0,-4),chest+Vector2(0,-5),[8.0,12.0],FUR[1])
	tube(withers+Vector2(0,-2),head+Vector2(-9,0),[9.0,6.0],FUR[1])
	tube(hip+Vector2(-2,-10),withers+Vector2(0,-5),[2.5,2.0,3.0],FUR[2])
	# Fur hangs in blades from belly, chest and throat.
	for i in 8:
		var a = (hip+Vector2(6,9)).lerp(chest+Vector2(12,11),i/7.0)
		spike(a,a+Vector2(-6,8+i%3*2),3.0,FUR[0] if i%2 else FUR[1])
	for i in 6:
		var a = chest+Vector2(14,-6).lerp(head+Vector2(-8,9)-chest,i/6.0)
		spike(a,a+Vector2(-6,10+i%2*3),2.5,FUR[3] if i%2 else FUR[2],i%2==0)
	for i in 11:
		var a = (hip+Vector2(-8,-12)).lerp(withers+Vector2(8,-11),i/10.0)
		spike(a,a+Vector2(-9,-7-i%3*2),2.5,FUR[0] if i%2 else FUR[1])
	for i in 5:
		var a = (hip+Vector2(8,-13)).lerp(withers+Vector2(2,-12),i/4.0)
		var top = a+Vector2(-5+i*0.6,-11-[2,7,10,8,3][i])
		# Broken shards: one bright facet, one dark, a slanted top.
		var mid_ = a.lerp(top,0.62)
		polygon([a-Vector2(5,-2),mid_-Vector2(5,0),top+Vector2(-2,-4),mid_+Vector2(5,1),a+Vector2(5,3)],INK)
		polygon([a-Vector2(4,-1),mid_-Vector2(4,0),top+Vector2(-1,-1),a+Vector2(0,2)],CRYSTAL[0])
		polygon([a+Vector2(0,2),top+Vector2(-1,-1),mid_+Vector2(3,1),a+Vector2(4,2)],CRYSTAL[2] if charge>0.7 else CRYSTAL[1])
	tip = (withers+Vector2(-6,-22)).round()
	front_leg(chest+Vector2(-1,6),p.feet[0],FUR)
	hind_leg(hip+Vector2(-1,3),p.feet[1],FUR)
	skull(head,p.jaw)
	grip = head
	if texture:
		texture.update(page)
	else:
		texture = ImageTexture.create_from_image(page)

func paw(foot,c):
	tube(foot+Vector2(-3,-2),foot+Vector2(5,-2),[3.0,3.0],INK,1)
	tube(foot+Vector2(-3,-2),foot+Vector2(5,-2),[3.0,3.0],c[2])
	for i in 3:
		spike(foot+Vector2(1+i*3,-2),foot+Vector2(6+i*3,1),1.0,Color("d8e2e8"),false)

func bend(a,b,first,second,forward):
	var d = b-a
	var length = clampf(d.length(),absf(first-second)+1,first+second-0.5)
	var dir = d.normalized()
	var along = (first*first-second*second+length*length)/(2*length)
	var side = Vector2(dir.y,-dir.x) if forward else Vector2(-dir.y,dir.x)
	return a+dir*along+side*sqrt(maxf(0,first*first-along*along))

func front_leg(a,foot,c):
	var b = Vector2(a.x+2+foot[0],ORIGIN.y-foot[1])
	var wrist = a+(b+Vector2(-1,-9)-a).limit_length(33.4)
	b = wrist+Vector2(1,9)
	var elbow = bend(a,wrist,17,17,false)
	joints.append({"a":a,"j":elbow,"b":wrist,"hind":false})
	for pass_ in 2:
		var ink = pass_==0
		tube(a,elbow,[7.0,4.5],INK if ink else c[0],1 if ink else 0)
		tube(elbow,wrist,[5.0,3.5],INK if ink else c[0],1 if ink else 0)
		tube(wrist,b+Vector2(0,-3),[3.5,3.0],INK if ink else c[0],1 if ink else 0)
	tube(a,elbow,[5.0,2.0],c[1],0,Vector2(1,-1))
	spike(elbow+Vector2(1,0),elbow+Vector2(-9,-3),3.0,c[1])
	tube(elbow,wrist,[2.5,1.5],c[1],0,Vector2(1,0))
	tube(wrist,b+Vector2(0,-3),[1.5,1.0],c[2],0,Vector2(1,0))
	paw(b,c)

func hind_leg(a,foot,c):
	var b = Vector2(a.x-4+foot[0],ORIGIN.y-foot[1])
	var hock = a+(b+Vector2(-7,-13)-a).limit_length(33.4)
	b = hock+Vector2(7,13)
	var knee = bend(a,hock,17,17,true)
	joints.append({"a":a,"j":knee,"b":hock,"hind":true})
	for pass_ in 2:
		var ink = pass_==0
		tube(a,knee,[9.5,5.0],INK if ink else c[0],1 if ink else 0)
		tube(knee,hock,[6.0,3.5],INK if ink else c[0],1 if ink else 0)
		tube(hock,b+Vector2(0,-3),[3.5,3.0],INK if ink else c[0],1 if ink else 0)
	tube(a,knee,[7.0,3.0],c[1],0,Vector2(1,-1))
	tube(knee,hock,[3.0,1.5],c[1],0,Vector2(1,0))
	spike(hock+Vector2(1,1),hock+Vector2(-8,-5),2.5,c[1])
	tube(hock,b+Vector2(0,-3),[1.5,1.0],c[2],0,Vector2(1,0))
	paw(b,c)

func skull(head,jaw):
	var open = jaw*9
	var nose = head+Vector2(21,3)
	# Far ear, lower jaw, skull, snout, near ear.
	tube(head+Vector2(0,-7),head+Vector2(-1,-18),[3.0,0.5],INK,1)
	tube(head+Vector2(0,-7),head+Vector2(-1,-18),[3.0,0.5],FUR[0])
	var chin = head+Vector2(17,7+open)
	tube(head+Vector2(3,5),chin,[4.0,2.0],INK,1)
	if jaw>0.2:
		tube(head+Vector2(6,5),nose+Vector2(-4,3+open*0.4),[3.0,2.0],Color("7a2f3c"))
	tube(head+Vector2(3,5),chin,[4.0,2.0],FUR[1])
	tube(head,head+Vector2(2,0),[9.5,9.0],INK,1)
	tube(head+Vector2(6,1),nose,[6.5,3.5],INK,1)
	tube(head,head+Vector2(2,0),[9.5,9.0],FUR[1])
	tube(head+Vector2(6,1),nose,[6.5,3.5],FUR[1])
	tube(head+Vector2(2,-4),nose+Vector2(-2,-2),[4.0,1.0],FUR[2])
	for i in 3: spike(head+Vector2(-2-i*2,3+i),head+Vector2(-11-i*3,10+i*4),3.0,FUR[3] if i%2 else FUR[2])
	disc(nose+Vector2(1,-1),2.0,INK)
	for i in 4:
		var x = 9+i*3
		stroke(head+Vector2(x,6),head+Vector2(x,7+(2 if i==3 else 1)),0,Color("e8eef2"))
		if jaw>0.2:
			stroke(chin+Vector2(x-18,-3),chin+Vector2(x-18,-4),0,Color("e8eef2"))
	stroke(head+Vector2(7,-3),head+Vector2(10,-2),1,INK)
	stroke(head+Vector2(8,-3),head+Vector2(10,-2),0,CRYSTAL[2])
	stroke(head+Vector2(5,-6),head+Vector2(11,-4),0,FUR[0])
	tube(head+Vector2(-5,-6),head+Vector2(-11,-21),[4.5,0.0],INK,1)
	tube(head+Vector2(-5,-6),head+Vector2(-11,-21),[4.5,0.0],FUR[1])
	tube(head+Vector2(-5,-7),head+Vector2(-8,-15),[1.5,0.5],Color("6d5560"))

func paint(canvas,pos,face,tint,outline := false):
	super.paint(canvas,pos,face,tint,outline)
	var at_ = world(pos,face,tip)
	if charge>0.2:
		if tint.a>=1:
			canvas.halo(at_,CRYSTAL[1],10+charge*16)
	for i in int(charge*5):
		var seed_ = canvas.f.time/4+i*31
		var a = at_+Vector2((seed_*17)%70-35,(seed_*23)%26-10)
		var b = a+Vector2((seed_*7)%17-8,-6-(seed_*5)%9)
		canvas.draw_polyline(PackedVector2Array([a,a.lerp(b,0.5)+Vector2(4,0),b]),CRYSTAL[2],1)

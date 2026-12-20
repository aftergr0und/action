extends RefCounted

const PARTS = preload("res://assets/parts.png")
const INK = Color("181d30")
const STEEL = Color("c7dcd0")
const LIGHT = Color("fbb954")
const HERO_SCALE = 1.45
const ORIGIN = Vector2(128,156)
# Bone lengths in pose units: each half of a leg and of an arm.
const LEG = 10.3
const ARM = 9.2
# Radius profiles in pixels, from the upper joint to the lower one.
const HERO_SHAPE = {"thigh":[4.5,4.5,3.5],"shin":[3.0,3.5,2.0],"upper":[3.5,3.0,2.5],"fore":[2.5,2.5,1.5],"chest":[5.5,4.5,6.0,6.5]}
const KNIGHT_SHAPE = {"thigh":[6.5,6.0,5.0],"shin":[4.5,5.5,3.5],"upper":[5.0,4.5,4.0],"fore":[4.0,4.5,3.0],"chest":[8.5,7.5,10.5,11.0]}
# Armour sets recolour the coat; helmets, charms and boss weapons add a piece on top.
const CLOTH = {
	"garon":[[Color("5d4a48"),Color("8f7468"),Color("c2a58c")],[Color("3b3238"),Color("574748"),Color("75605a")]],
	"iella":[[Color("3a2d55"),Color("5f4b82"),Color("9480b5")],[Color("241c36"),Color("3a2d55"),Color("54437a")]],
	"volkar":[[Color("2c3a4c"),Color("52667a"),Color("a3b4c0")],[Color("1f2838"),Color("34435a"),Color("4b5d74")]],
	"orgon":[[Color("2c5a57"),Color("4f9a8c"),Color("a4e0c8")],[Color("3d2f2b"),Color("6d4f30"),Color("96703f")]],
	"serin":[[Color("5f6da6"),Color("a9b9e6"),Color("eef4ff")],[Color("2f2c58"),Color("4a4785"),Color("7a78bd")]]}
const AURA = {"garon":Color("e08a4f"),"iella":Color("e8d79a"),"volkar":Color("a5e3ee"),"orgon":Color("ffb45e"),"serin":Color("cfe0ff")}
var wear := {}
static var discs := {}
var atlas = PARTS.get_image()
var page = Image.create(256,240,false,Image.FORMAT_RGBA8)
var texture
var off: Vector2
var grip: Vector2
var tip: Vector2
var big: bool
var scale_factor: float
var shape: Dictionary
var spin := 0.0
var lag := 0.0
# A dark edge, drawn while the wearer stands before something huge.
var rim := 0.0
var last_tick := -999
var history := []
var key := []
var joints := []
# Extra swing of scarf or cape, in pixels.
var sway := Vector2.ZERO
var bare := false

func _init(knight := false):
	big = knight
	scale_factor = 1.95 if big else HERO_SCALE
	shape = KNIGHT_SHAPE if big else HERO_SHAPE

func point(x,y):
	return (ORIGIN + (Vector2(x,20-y).rotated(spin)-Vector2(0,20))*scale_factor).round()

# Rasterize each line onto the native grid before compositing the frame.
func stroke(a,b,r,c):
	var steps = maxi(1,ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	for i in steps+1:
		var pos = Vector2i(a.lerp(b,float(i)/steps).round())
		if r == 0:
			page.set_pixelv(pos,c)
		else:
			page.fill_rect(Rect2i(pos.x-r,pos.y-r+1,r*2+1,r*2-1),c)
			page.fill_rect(Rect2i(pos.x-r+1,pos.y-r,r*2-1,r*2+1),c)

func bone(a,b,r,c):
	stroke(a,b,r+1,INK)
	stroke(a,b,r,c)

func disc(pos,r,c):
	var id = [int(r*2),c.to_rgba32()]
	if not discs.has(id):
		var n = ceili(r)
		var img = Image.create(n*2+1,n*2+1,false,Image.FORMAT_RGBA8)
		for y in range(-n,n+1):
			for x in range(-n,n+1):
				if x*x+y*y <= r*r+r*0.4:
					img.set_pixel(x+n,y+n,c)
		discs[id] = img
	var img = discs[id]
	page.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i(pos.round())-img.get_size()/2)

func tube(a,b,radii,c,grow=0.0,shift=Vector2.ZERO):
	var steps = maxi(1,ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	for i in steps+1:
		var t = float(i)/steps*(radii.size()-1)
		var k = mini(int(t),radii.size()-2)
		var r = lerpf(radii[k],radii[k+1],t-k)+grow
		if r >= 0.5:
			disc(a.lerp(b,float(i)/steps)+shift,snappedf(r,0.5),c)

# Two bones of fixed length. Knees bend ahead of the hip-ankle line, elbows behind the shoulder-hand line.
func joint_of(a,b,leg):
	var length = (LEG if leg else ARM)*scale_factor
	var d = b-a
	var dir = d.normalized() if d.length()>1 else Vector2.DOWN.rotated(spin)
	var span = d.length()*0.5
	var side = Vector2(dir.y,-dir.x) if leg else Vector2(-dir.y,dir.x)
	return a+dir*span+side*sqrt(maxf(0,length*length-span*span))

func reachable(a,b,leg):
	return (a+(b-a).limit_length((LEG if leg else ARM)*scale_factor*1.98)).round()

func tones(front,leg):
	if big:
		return [Color("50596d"),Color("758297"),STEEL] if front else [Color("2b3348"),Color("434c62"),Color("5c677e")]
	if leg:
		return [Color("6d7c90"),Color("9babb2"),STEEL] if front else [Color("3a4359"),Color("50596d"),Color("68748a")]
	var kind = worn("armor")
	if kind:
		return CLOTH[kind][0 if front else 1]
	return [Color("303d5c"),Color("495775"),Color("7c90b4")] if front else [Color("1f2940"),Color("2b3852"),Color("3d4b69")]

func limb(a,b,front,leg,pitch=0.0):
	b = reachable(a,b,leg)
	var j = joint_of(a,b,leg)
	joints.append({"leg":leg,"front":front,"a":a,"j":j,"b":b})
	var c = tones(front,leg)
	var top = shape.thigh if leg else shape.upper
	var low = shape.shin if leg else shape.fore
	# One outline around the whole limb keeps the joint continuous.
	tube(a,j,top,INK,1)
	tube(j,b,low,INK,1)
	if leg:
		boot(b,front,pitch,true)
	tube(a,j,top,c[0])
	tube(a,j,top,c[1],-1,Vector2(1,-1) if leg else Vector2(0,-1))
	if leg:
		boot(b,front,pitch,false)
		tube(j,b,low,c[0])
		tube(j,b.lerp(j,0.1),low,c[1],-1,Vector2(1,0))
		if not big:
			var cuff = b.lerp(j,0.62)
			var leather = Color("966c6c") if front else Color("694f62")
			tube(cuff,b,[3.0,3.0,2.0],leather)
			tube(cuff,b,[1.5,1.5,1.0],Color("b98a7e") if front else Color("80606a"),0,Vector2(1,0))
			stroke(cuff-Vector2(2,0),cuff+Vector2(2,0),0,INK)
		else:
			disc(j,3.5,INK)
			disc(j,2.5,c[2])
			stroke(b.lerp(j,0.25)+Vector2(1,0),b.lerp(j,0.6)+Vector2(1,0),0,c[2])
			if front:
				stroke(b.lerp(j,0.35)-Vector2(2,0),b.lerp(j,0.42)-Vector2(1,0),0,Color("cd683d"))
	else:
		var skin = [Color("8a7364"),Color("c9ad8c")] if front else [Color("625565"),Color("7d6c70")]
		if big:
			skin = [c[0],c[1]]
		tube(j,b,low,skin[0] if not big else c[0])
		tube(j,b,low,skin[1],-1,Vector2(0,-1))
		if not big:
			tube(j,j.lerp(b,0.45),low,c[0],0.5)
			tube(j,j.lerp(b,0.4),low,c[1],-0.5,Vector2(0,-1))
		else:
			disc(j,2.5,c[2])
		disc(b,2.5 if big else 2.0,c[1] if big else skin[1])
		shoulder_cap(a,j,front)

func shoulder_cap(a,j,front):
	var c = tones(front,false)
	if not big:
		disc(a,3.5,c[0])
		disc(a+Vector2(0,-1),2.5,c[1])
		if front:
			stroke(a+Vector2(-1,-3),a+Vector2(1,-3),0,c[2])
		return
	# Overlapping curved plates, largest at the top.
	var down = (j-a).normalized()
	for i in [2,1,0]:
		var at = a+down*i*3.5+Vector2(0,-1)
		var r = 7.5-i
		disc(at,r+1,INK)
		disc(at,r,c[0])
		disc(at+Vector2(0.6,-1),r-1.5,c[1])
	stroke(a+Vector2(-3,-6),a+Vector2(3,-6),0,c[2])
	stroke(a+Vector2(4,-5),a+Vector2(5,-3),0,c[2])
	if front:
		stroke(a+Vector2(-4,-1),a+Vector2(-2,1),1,Color("9e4539"))
		stroke(a+Vector2(-3,1),a+Vector2(-2,2),0,Color("cd683d"))

func boot(b,front,pitch,outline):
	var k = 1.45 if big else 1.0
	var turn = spin+pitch
	var heel = b+Vector2(-1.5,1)*k if turn==0 else b+(Vector2(-1.5,1)*k).rotated(turn)
	var ball = b+(Vector2(3.5,1)*k).rotated(turn)
	var toe = b+(Vector2(5.5,1.5)*k).rotated(turn)
	if outline:
		tube(heel,ball,[2.0*k,1.5*k],INK,1)
		tube(ball,toe,[1.5*k,1.0*k],INK,1)
		return
	var c = tones(front,true) if big else ([Color("694f62"),Color("966c6c"),Color("b98a7e")] if front else [Color("4a3a4b"),Color("694f62"),Color("80606a")])
	tube(heel,ball,[2.0*k,1.5*k],c[1])
	tube(ball,toe,[1.5*k,1.0*k],c[1])
	stroke(heel+(Vector2(-1,1.5)*k).rotated(turn),toe+(Vector2(0.5,0.7)*k).rotated(turn),0,c[0])

func torso(hip,neck,front_shoulder,back_shoulder):
	var axis = (hip-neck).normalized()
	var side = axis.orthogonal()
	if side.x<0 and not spin:
		side = -side
	var top = neck.lerp(hip,0.2)
	var c = [Color("3d465b"),Color("667389"),STEEL] if big else [Color("1f2940"),Color("2f3c59"),Color("5a6d92")]
	var kind = worn("armor")
	if kind:
		c = [CLOTH[kind][1][0],CLOTH[kind][0][0],CLOTH[kind][0][2]]
	var wide = [back_shoulder,front_shoulder]
	tube(hip,top,shape.chest,INK,1)
	for s in wide:
		tube(top,s,[shape.chest[3]*0.7,shape.upper[0]],INK,1)
	tube(neck,top,[shape.upper[1],shape.upper[0]+1],INK,1)
	tube(hip,top,shape.chest,c[0])
	for s in wide:
		tube(top,s,[shape.chest[3]*0.7,shape.upper[0]],c[0])
	tube(neck,top,[shape.upper[1],shape.upper[0]+1],c[0])
	tube(hip,top,shape.chest,c[1],-2,Vector2(1.5,-0.5).rotated(spin))
	if big:
		# Breastplate with a raised centre line, then the fauld under it.
		var sternum = top.lerp(hip,0.08)+side*4
		disc(top.lerp(hip,0.16)+side*3,7,Color("758297"))
		disc(top.lerp(hip,0.12)+side*4,4.5,Color("9babb2"))
		stroke(sternum+side,top.lerp(hip,0.62)+side*5,0,c[2])
		for i in 2:
			var at = top.lerp(hip,0.62+i*0.2)
			stroke(at-side*7,at+side*7,0,INK)
			stroke(at-side*6-axis,at+side*7-axis,0,Color("9babb2"))
		stroke(top.lerp(hip,0.35)-side*2,top.lerp(hip,0.45)-side,1,Color("9e4539"))
		stroke(top.lerp(hip,0.47)-side,top.lerp(hip,0.5)-side,0,Color("cd683d"))
	else:
		stroke(top+side*2,hip+side*2,0,INK)
		stroke(top+side*5-axis,top.lerp(hip,0.7)+side*4,0,c[2])
		stroke(top+side*3+axis,top.lerp(hip,0.45)+side*3,0,Color("8c4a4a"))

func skirt(hip,h):
	var down = Vector2.DOWN.rotated(spin)
	var side = Vector2.RIGHT.rotated(spin)
	if big:
		for part in [[-6.0,Color("434c62")],[0.5,Color("667389")],[6.5,Color("758297")]]:
			var a = hip+side*part[0]+down*2
			tube(a,a+down*7+side*signf(part[0])*1.5,[4.0,3.0],INK,1)
			tube(a,a+down*7+side*signf(part[0])*1.5,[4.0,3.0],part[1])
			stroke(a+down*5-side*2,a+down*5+side*2,0,INK)
		return
	var back = point(-6-lag*0.5,h-7)
	for pass_ in 2:
		var c = INK if pass_==0 else (CLOTH[worn("armor")][0][0] if worn("armor") else Color("2f3c59"))
		var grow = 1 if pass_==0 else 0
		tube(hip-side*3,back,[4.0,2.5],c,grow)
		tube(hip+side*2,hip+side*3.5+down*5,[4.0,2.5],c,grow)
	stroke(hip-side*3+down*2,back+down,0,Color("495775"))

func bake(p,t,angle,drink,short_blade,sheathed=false,reach=0):
	spin = angle
	if t != last_tick:
		history.push_front(p[1])
		if history.size()>3:
			history.pop_back()
		lag = history.back()+roundf(2*sin((t-2)*0.27))
		last_tick = t
	var next = [p,spin,drink,short_blade,sheathed,lag,reach,sway,bare]
	if key == next:
		return
	key = next
	joints.clear()
	page.fill(Color.TRANSPARENT)
	var h = p[0]
	var lean = p[1]
	var lying = lean<=-13 and h<10
	var neck = point(lean,h+15-absf(lean)*(0.88 if lying else 0.38))
	var hip = point(0,h)
	var across = Vector2(3.5 if big else 2.0,0).rotated(spin)*scale_factor
	var chest = neck.lerp(hip,0.2)
	var back_shoulder = (chest+across*0.8).round()
	var front_shoulder = (chest-across).round()
	grip = reachable(front_shoulder,point(p[2],p[3]),false)
	off = reachable(back_shoulder,point(p[5],p[6]),false)
	var edge = Vector2.RIGHT.rotated(deg_to_rad(p[4])+spin)
	if not spin and edge.y>0:
		var limit = clampf((ORIGIN.y-grip.y-2)/(53 if big else 42),0,1)
		if edge.y>limit:
			edge = Vector2(sqrt(1-limit*limit)*signf(edge.x),limit)
	var blade = 51 if big else (18 if short_blade else 40)
	# Foreshorten the blade as the arm reaches out, keeping its tip on the combat arc.
	if reach>0 and edge.x>0.1:
		blade = clampi(roundi((reach+ORIGIN.x-grip.x)/edge.x)-2,14,blade)
	tip = (grip+edge*blade).round()
	var tail = point((-21 if big else -14)-lag*0.6,h-9 if big else h+12+lag*0.35)
	tail += sway
	tail.y = minf(tail.y,ORIGIN.y-9 if big else ORIGIN.y-3)
	if big:
		for radius in [3,2]:
			for i in 25:
				var end = tail+Vector2(i,abs(i%7-3)*2)
				var cloth = Color("ae2334" if i%6 else "6e2727")
				stroke(neck,end,radius,INK if radius==3 else cloth)
		stroke(neck,tail,0,Color("ea4f36"))
	else:
		bone(neck,tail,1,Color("ae2334"))
		bone(tail,tail+Vector2(-6,-lag*0.4),1,Color("b33831"))
		stroke(neck-Vector2(0,1),tail-Vector2(0,1),0,Color("ea4f36"))
	var far_hand = support(edge,drink,sheathed)
	limb(back_shoulder,far_hand,false,false)
	limb(hip+across*0.35,point(p[9],2+p[10]),false,true,foot_pitch(p[9],p[10],lying))
	limb(hip-across*0.35,point(p[7],2+p[8]),true,true,foot_pitch(p[7],p[8],lying))
	if not big:
		scabbard(h,sheathed)
	skirt(hip,h)
	torso(hip,neck,front_shoulder,back_shoulder)
	var belt = 8 if big else 5
	var level = Vector2(belt,0).rotated(spin)
	stroke(hip-level,hip+level,1,INK)
	stroke(hip+level*0.4,hip+level*0.6,1,LIGHT)
	var head = neck+Vector2(1,-7 if big else -5).rotated(spin)
	if not big:
		stroke(head,head+Vector2(-7,lag*0.25),1,INK)
		tube(neck-Vector2(3,0),neck+Vector2(3,0),[2.5,3.0,2.0],INK,1)
		tube(neck-Vector2(3,0),neck+Vector2(3,0),[2.5,3.0,2.0],Color("ae2334"))
		stroke(neck-Vector2(3,1),neck+Vector2(3,-1),0,Color("ea4f36"))
	else:
		tube(neck-Vector2(4,-1),neck+Vector2(5,-1),[3.0,3.5,3.0],INK,1)
		tube(neck-Vector2(4,-1),neck+Vector2(5,-1),[3.0,3.5,3.0],Color("667389"))
	var region = Rect2i(20,0,16,15) if big else Rect2i(0,0,11,10)
	if spin or lying:
		var roll = spin if spin else -PI/2
		for y in range(-8,9):
			for x in range(-8,9):
				var src = Vector2i(Vector2(x,y).rotated(-roll).round())+region.size/2
				if region.has_point(src+region.position) and atlas.get_pixelv(src+region.position).a:
					page.set_pixelv(Vector2i(head)+Vector2i(x,y),atlas.get_pixelv(src+region.position))
	else:
		page.blend_rect(atlas,region,Vector2i(head)-region.size/2)
	if not big:
		helmet(head,spin-(PI/2 if lying else 0.0))
		charm(hip)
	if big:
		page.blend_rect(atlas,Rect2i(40,0,19,25),Vector2i(off)-Vector2i(9,12))
	elif drink:
		bone(off,off+Vector2(0,2),2,Color("cd683d"))
		stroke(off,off,1,LIGHT)
	limb(front_shoulder,grip,true,false)
	if sheathed:
		bone(grip,grip+Vector2(7,-3),1,Color("694f62"))
		stroke(grip-Vector2(1,3),grip+Vector2(1,3),0,LIGHT)
	elif not bare:
		sword(edge)
		var family = worn("weapon")
		if family:
			var glow = AURA[family]
			for i in 3:
				disc(grip.lerp(tip,0.35+i*0.25),1.0,glow)
			disc(tip,1.5,glow)
	if texture:
		texture.update(page)
	else:
		texture = ImageTexture.create_from_image(page)

func worn(slot):
	var id = wear.get(slot,"")
	if slot=="weapon":
		return id.get_slice("_",1) if id.contains("_") else ""
	return id.get_slice("_",0)

func helmet(head,angle):
	var at = func(x,y): return head+Vector2(x,y).rotated(angle)
	match worn("helm"):
		"garon":
			tube(at.call(-3,-2),at.call(2,-3),[4.5,4.5],INK,1)
			tube(at.call(-3,-2),at.call(2,-3),[4.5,4.5],Color("7b8798"))
			tube(at.call(-2,-4),at.call(2,-5),[2.0,2.0],STEEL)
			stroke(at.call(0,0),at.call(5,0),1,Color("50596d"))
			stroke(at.call(1,1),at.call(5,1),0,INK)
			tube(at.call(0,-7),at.call(-7,-5),[2.0,1.0],Color("ae2334"))
		"iella":
			tube(at.call(-9,-3),at.call(10,-2),[1.0,2.0,2.0,1.0],INK,1)
			tube(at.call(-1,-4),at.call(-4,-13),[4.5,2.0],INK,1)
			tube(at.call(-4,-13),at.call(-9,-14),[2.0,0.5],INK,1)
			tube(at.call(-1,-4),at.call(-4,-13),[4.5,2.0],Color("5f4b82"))
			tube(at.call(-4,-13),at.call(-9,-14),[2.0,0.5],Color("5f4b82"))
			tube(at.call(-9,-3),at.call(10,-2),[1.0,2.0,2.0,1.0],Color("3a2d55"))
			stroke(at.call(-5,-5),at.call(4,-5),0,Color("d8c27a"))
		"volkar":
			for x in [-4,1]:
				tube(at.call(x,-5),at.call(x-2,-12),[2.0,0.5],INK,1)
				tube(at.call(x,-5),at.call(x-2,-12),[2.0,0.5],Color("52667a"))
			tube(at.call(-3,-2),at.call(2,-4),[4.5,3.5],INK,1)
			tube(at.call(-3,-2),at.call(2,-4),[4.5,3.5],Color("34435a"))
			tube(at.call(-2,-4),at.call(5,-4),[2.0,1.5],Color("7d92a5"))
			stroke(at.call(6,-3),at.call(7,-3),0,STEEL)
		"orgon":
			# A boiler dome, a pressure gauge over the eye and a small chimney.
			tube(at.call(-4,-5),at.call(-6,-12),[1.5,2.0],INK,1)
			tube(at.call(-4,-5),at.call(-6,-12),[1.5,2.0],Color("3f8579"))
			tube(at.call(-3,-2),at.call(2,-3),[4.5,4.5],INK,1)
			tube(at.call(-3,-2),at.call(2,-3),[4.5,4.5],Color("3f8579"))
			tube(at.call(-2,-4),at.call(2,-5),[2.5,2.0],Color("a4e0c8"))
			stroke(at.call(-6,0),at.call(5,0),0,Color("4a352c"))
			disc(at.call(4,-1),2.5,INK)
			disc(at.call(4,-1),1.5,Color("ffe2a8"))
		"serin":
			# A long pin with a silver moon, and a veil falling behind.
			tube(at.call(-4,-3),at.call(-10-lag*0.4,9),[2.5,1.5],INK,1)
			tube(at.call(-4,-3),at.call(-10-lag*0.4,9),[2.5,1.5],Color("a9b9e6"))
			stroke(at.call(-5,-4),at.call(-9-lag*0.4,6),0,Color("eef4ff"))
			stroke(at.call(-7,-8),at.call(3,-5),1,INK)
			stroke(at.call(-7,-8),at.call(3,-5),0,Color("e9cf8a"))
			for i in 9:
				var bend = -2.9+i*0.46
				disc(at.call(-7+cos(bend)*4,-10+sin(bend)*4),1.0,Color("eef4ff"))

func charm(hip):
	var at = hip+Vector2(-5,5).rotated(spin)
	match worn("charm"):
		"garon":
			tube(hip+Vector2(-4,1).rotated(spin),hip+Vector2(-9-lag*0.4,13).rotated(spin),[2.0,3.0],INK,1)
			tube(hip+Vector2(-4,1).rotated(spin),hip+Vector2(-9-lag*0.4,13).rotated(spin),[2.0,3.0],Color("ae2334"))
		"iella":
			tube(at,at+Vector2(0,4),[2.5,2.5],INK,1)
			tube(at,at+Vector2(0,4),[2.5,2.5],Color("9c8246"))
			disc(at+Vector2(0,2),1.5,Color("f2e2a0"))
		"volkar":
			tube(at-Vector2(0,1),at+Vector2(-1,6),[2.0,0.5],INK,1)
			tube(at-Vector2(0,1),at+Vector2(-1,6),[2.0,0.5],Color("bfe6ee"))
		"orgon":
			disc(at+Vector2(0,2),4.5,INK)
			for i in 6: disc(at+Vector2(0,2)+Vector2.RIGHT.rotated(i*TAU/6+spin)*3.5,1.0,Color("c39350"))
			disc(at+Vector2(0,2),3.0,Color("c39350"))
			disc(at+Vector2(0,2),1.0,INK)
		"serin":
			stroke(at,at+Vector2(-1-lag*0.3,10),1,INK)
			stroke(at,at+Vector2(-1-lag*0.3,10),0,Color("f4a9c8"))
			disc(at+Vector2(0,3),3.0,INK)
			disc(at+Vector2(0,3),2.0,Color("eef4ff"))

# Toes drop while a trailing foot is in the air and rise just before a heel strike.
func foot_pitch(x,lift,lying):
	if lying:
		return -1.35
	if lift<=0:
		return 0.0
	return clampf(lift*0.11,0,1.1) if x<4 else -clampf(lift*0.05,0,0.35)

# Where the far hand rests; weapons held in two hands move it onto the handle.
func support(_edge,_drink,_sheathed):
	return off

func scabbard(h,sheathed):
	var sheath = grip if sheathed else point(0,h-1)
	var end = point(-25,maxf(3,h-8))
	bone(sheath,end,1,Color("26324b"))
	stroke(sheath,sheath+Vector2(-2,1),1,LIGHT)
	stroke(end+Vector2(1,0),end+Vector2(3,0),1,Color("ab947a"))

func sword(edge):
	var crossbar = edge.orthogonal()*(6 if big else 4)
	var guard = grip+edge*4
	bone(grip-edge*(5 if big else 8),guard,1,Color("694f62"))
	bone(guard,tip,2 if big else 1,Color("9babb2"))
	stroke(guard+edge.orthogonal(),tip+edge.orthogonal(),0,STEEL)
	stroke(tip,tip+edge*2,0,STEEL)
	if big:
		stroke(guard,tip-edge*4,1,Color("50596d"))
		stroke(guard+edge*8,guard+edge*13,1,Color("9e4539"))
	bone(guard-crossbar,guard+crossbar,0,LIGHT)
	disc(grip,2.5 if big else 2.0,Color("9babb2") if big else Color("c9ad8c"))

func world(pos,face,v):
	return pos.round()+(v-ORIGIN)*Vector2(face,1)

func paint(canvas,pos,face,tint,outline := false):
	canvas.draw_set_transform(pos.round(),0,Vector2(face,1))
	if outline or rim>0 and tint.a>=1:
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			canvas.draw_texture(texture,d-ORIGIN,Color(9,9,9) if outline else Color(0,0,0,rim))
	var deep = pos.y-canvas.f.cfg.floor
	if deep>1:
		# Underground parts stay hidden.
		var rows = clampf(ORIGIN.y-deep+3,0,240)
		canvas.draw_texture_rect_region(texture,Rect2(-ORIGIN,Vector2(256,rows)),Rect2(0,0,256,rows),tint)
	else:
		canvas.draw_texture(texture,-ORIGIN,tint)
	canvas.draw_set_transform(Vector2.ZERO)

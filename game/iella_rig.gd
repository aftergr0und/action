extends "res://rig.gd"
# Wide hat, long robe, huge lantern staff. Pose: dictionary of hand and staff positions in pixels.

const ROBE = [Color("2c2340"),Color("453663"),Color("6a558c")]
const HAT = [Color("241c36"),Color("3a2d55"),Color("5b4a7d")]
const TRIM = Color("d8c27a")
const SKIN = Color("d9c3b4")
const HAIR = [Color("8f86a8"),Color("bdb4cf")]
const GLOW = Color("f2e2a0")
var light := 1.0

func _init():
	super(false)

static func pose(g,f,death):
	var t = f.time
	var bob = roundf(2*sin(t*0.07))
	var p = {"lean":0.0,"bob":bob,"staff":Vector2(17,-30),"angle":-82.0,"free":Vector2(-11,-26),"sway":roundf(4*sin(t*0.05)),"fall":0.0,"light":0.8+0.2*sin(t*0.15),"hide":0.0}
	if death:
		p.fall = death/8.0
		p.bob = 0.0
		p.light = 1-death/8.0
		return p
	if g.stun:
		p.merge({"lean":9.0,"bob":0.0,"staff":Vector2(20,-12),"angle":-12.0,"free":Vector2(12,-4),"fall":0.35,"light":0.25},true)
		return p
	if g.roar:
		p.merge({"lean":-5.0,"staff":Vector2(12,-52),"angle":-90.0,"free":Vector2(-18,-48),"light":1.4},true)
		return p
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	match g.id:
		"spiral","spiral_back","festival","ring": p.merge({"staff":Vector2(8,-50).lerp(Vector2(13,-54),ready),"angle":-90.0+18*sin(t*0.25),"free":Vector2(-19,-40),"lean":-3.0,"light":0.8+ready*0.7},true)
		"homing": p.merge({"staff":Vector2(20,-38),"angle":-50.0 if g.warn else -18.0,"free":Vector2(16,-44) if g.warn else Vector2(24,-34),"lean":4.0,"light":1.3},true)
		"curse","rain","pillar","collapse": p.merge({"staff":Vector2(14,-46) if g.warn else Vector2(19,-26),"angle":-100.0 if g.warn else -60.0,"free":Vector2(-16,-50),"light":1.2},true)
		"drain": p.merge({"staff":Vector2(16,-34),"angle":-90.0,"free":Vector2(20,-28),"lean":5.0,"light":1.5},true)
		"fan":
			# A wide flick of the staff with every volley.
			var beat_ = fposmod(g.active/g.beat.every,1.0) if not g.warn else 0.0
			p.merge({"staff":Vector2(-12,-44) if g.warn else Vector2(22-beat_*10,-36-beat_*10),"angle":-140.0 if g.warn else lerpf(-8,-70,beat_),"free":Vector2(16,-30) if g.warn else Vector2(-16,-34),"lean":-5.0 if g.warn else 7.0-beat_*6,"light":1.2},true)
		"clones","blink": p.merge({"staff":Vector2(15,-48),"angle":-96.0+8*sin(t*0.3),"free":Vector2(-17,-30),"lean":-2.0,"light":1.4},true)
		"bounce": p.merge({"staff":Vector2(-6,-52) if g.warn else Vector2(20,-30),"angle":-120.0 if g.warn else -30.0,"free":Vector2(18,-46) if g.warn else Vector2(22,-40),"lean":-5.0 if g.warn else 6.0,"light":1.3},true)
		"beam":
			# The lantern is held where the ray starts.
			p.merge({"staff":Vector2(-19,-33),"angle":-5.0+3*sin(t*0.3),"free":Vector2(15,-31),"lean":-3.0,"light":1.7},true)
		"chain": p.merge({"staff":Vector2(10,-48),"angle":-100.0,"free":Vector2(24,-34) if g.warn else Vector2(6,-30),"lean":3.0 if g.warn else -6.0,"light":1.2},true)
		"glide":
			p.merge({"staff":Vector2(-14,-30) if g.warn else Vector2(23,-30),"angle":-160.0 if g.warn else -6.0,"free":Vector2(-6,-36) if g.warn else Vector2(-18,-30),"lean":-7.0 if g.warn else 13.0,"light":1.5,"blade":true,"sway":10.0 if not g.warn else 0.0},true)
		"boomerang":
			p.merge({"staff":Vector2(-13,-44) if g.warn else Vector2(22,-32),"angle":-155.0 if g.warn else 0.0,"free":Vector2(14,-30) if g.warn else Vector2(-14,-34),"lean":-7.0 if g.warn else 9.0,"light":1.4,"blade":g.warn>0},true)
		"grab":
			p.merge({"staff":Vector2(-10,-34),"angle":-100.0,"free":Vector2(-8,-46) if g.warn else Vector2(25,-30),"lean":-6.0 if g.warn else 12.0,"light":0.6},true)
		"scythe":
			if g.warn:
				p.merge({"staff":Vector2(-13,-42),"angle":-150.0,"free":Vector2(-4,-36),"lean":-6.0,"light":1.3,"blade":true},true)
			else:
				p.merge({"staff":Vector2(22,-33),"angle":4.0,"free":Vector2(14,-24),"lean":10.0,"light":1.5,"blade":true},true)
	if g.reel:
		p.merge({"lean":-9.0,"staff":Vector2(6,-46),"angle":-120.0,"free":Vector2(-16,-34)},true)
	p.hide = clampf(g.vanish/14.0,0,1)
	return p

func bake(p,_t,_angle,_drink,_short,_sheathed=false,_reach=0):
	if key==[p]:
		return
	key = [p.duplicate()]
	page.fill(Color.TRANSPARENT)
	light = p.light
	var base = ORIGIN+Vector2(0,p.bob)
	var down = p.fall
	var waist = base+Vector2(p.lean*0.35,-24+down*14)
	var chest = base+Vector2(p.lean,-36+down*22)
	var neck = chest+Vector2(p.lean*0.2,-7+down*3)
	var hem = base+Vector2(-p.lean*0.4-p.sway*0.5,-10)
	grip = reach_from(chest+Vector2(3,-2),ORIGIN+p.staff+Vector2(0,p.bob+down*16))
	var axis = Vector2.RIGHT.rotated(deg_to_rad(p.angle+down*70))
	tip = (grip+axis*27).round()
	off = reach_from(chest+Vector2(-4,-2),ORIGIN+p.free+Vector2(0,p.bob+down*16))
	tip.y = minf(tip.y,ORIGIN.y-7)
	# Far sleeve, then the staff behind the robe.
	sleeve(chest+Vector2(-4,-1),off,false)
	for c in [[HAIR[0],3.0],[HAIR[1],1.5]]:
		tube(neck+Vector2(-2,-4),neck+Vector2(-9-p.sway*0.6,12),[4.0,c[1],1.0],INK if c[0]==HAIR[0] else c[0],1 if c[0]==HAIR[0] else 0)
	tube(neck+Vector2(-2,-4),neck+Vector2(-9-p.sway*0.6,12),[4.0,3.0,1.0],HAIR[0])
	for i in 3: spike(neck+Vector2(-5-i,4+i*3),neck+Vector2(-13-p.sway*0.7+i*2,14+i*3),2.0,HAIR[0])
	tube(neck+Vector2(-3,-3),neck+Vector2(-8-p.sway*0.6,9),[2.0,1.0],HAIR[1])
	var width = [4.5,6.0,9.0,12.5]
	polygon([waist-Vector2(6,0),waist+Vector2(6,0),hem+Vector2(13,4),hem+Vector2(-13,4)],INK)
	tube(chest,waist,[5.0,4.0],INK,1)
	polygon([waist-Vector2(5,0),waist+Vector2(5,0),hem+Vector2(12,3),hem+Vector2(-12,3)],ROBE[0])
	tube(chest,waist,[5.0,4.0],ROBE[1])
	polygon([waist+Vector2(0,0),waist+Vector2(5,0),hem+Vector2(11,2),hem+Vector2(-3,2)],ROBE[1])
	# Folds and a ragged, lit hem.
	for i in 5:
		var x = (i-2)*4.5
		stroke(waist+Vector2(x*0.35,3),hem+Vector2(x*1.15-p.sway*0.2,5),0,ROBE[2] if i>=3 else ROBE[0])
	# The hem is torn into long points.
	for i in [0,2,4,1,3]:
		var x = (i-2)*5.0
		var root = hem+Vector2(x,3)
		var end = hem+Vector2(x*1.5-p.sway*0.5,15-absi(i-2)*2)
		end.y = minf(end.y,ORIGIN.y-3)
		spike(root,end,4.0,ROBE[1] if i in [2,3] else ROBE[0])
		stroke(root.lerp(end,0.45)-Vector2(2,0),end,0,TRIM)
	stroke(waist-Vector2(4,0),waist+Vector2(4,0),1,TRIM)
	stroke(waist+Vector2(2,1),waist+Vector2(3,9),0,TRIM)
	# A stiff pointed collar.
	spike(neck+Vector2(-2,3),neck+Vector2(-8,-6),3.0,ROBE[2])
	# Head under the wide hat.
	var head = neck+Vector2(1,-6)
	disc(head,5.5,INK)
	disc(head,4.5,SKIN)
	disc(head+Vector2(-2,0),3.0,Color("b89a96"))
	stroke(head+Vector2(2,0),head+Vector2(2,1),0,INK)
	stroke(head+Vector2(4,0),head+Vector2(4,1),0,INK)
	stroke(head+Vector2(2,3),head+Vector2(4,3),0,Color("8c4a5a"))
	stroke(head+Vector2(-4,-2),head+Vector2(-4,5),1,HAIR[0])
	var brim = head+Vector2(-1,-6)
	var tilt = Vector2(1,0.10+p.lean*0.008)
	tube(brim-tilt*20,brim+tilt*20,[0.0,2.0,3.5,2.0,0.0],INK,1)
	var peak = brim+Vector2(-3,-14)
	var bend = peak+Vector2(-12-p.sway*0.4,0)
	tube(brim+Vector2(0,-2),peak,[7.0,3.5],INK,1)
	tube(peak,bend,[3.5,0.0],INK,1)
	tube(brim+Vector2(0,-2),peak,[7.0,3.5],HAT[1])
	tube(peak,bend,[3.5,0.0],HAT[1])
	tube(brim+Vector2(2,-2),peak+Vector2(1,0),[3.0,1.0],HAT[2])
	tube(brim-tilt*20,brim+tilt*20,[0.0,2.0,3.5,2.0,0.0],HAT[0])
	stroke(brim-tilt*16-Vector2(0,1),brim+tilt*16-Vector2(0,1),0,HAT[2])
	stroke(brim+Vector2(-6,-4),brim+Vector2(6,-3),1,TRIM)
	# Staff and lantern.
	stroke(grip-axis*24,grip+axis*20,1,INK)
	stroke(grip-axis*24,grip+axis*20,0,Color("b98a5e"))
	stroke(grip+axis*18,tip-Vector2(0,9),1,INK)
	stroke(grip+axis*18,tip-Vector2(0,9),0,TRIM)
	tube(tip-Vector2(0,5),tip+Vector2(0,5),[5.0,7.0,5.0],INK,1)
	tube(tip-Vector2(0,5),tip+Vector2(0,5),[5.0,7.0,5.0],Color("6e5a35"))
	var glow = GLOW.lerp(Color("4a4252"),clampf(1-light,0,1))
	tube(tip-Vector2(0,3),tip+Vector2(0,3),[3.0,5.0,3.0],glow)
	disc(tip+Vector2(0,1),2.5,Color.WHITE if light>0.5 else glow)
	stroke(tip+Vector2(-6,-6),tip+Vector2(6,-6),1,TRIM)
	stroke(tip+Vector2(-5,7),tip+Vector2(5,7),0,TRIM)
	for x in [-5,5]:
		stroke(tip+Vector2(x,-5),tip+Vector2(x,6),0,Color("9c8246"))
	sleeve(chest+Vector2(3,-1),grip,true)
	if p.get("blade",false):
		# Lantern light hardens into a scythe blade.
		var n = axis.orthogonal()*-1
		for c in [[INK,1],[GLOW,0]]:
			tube(tip-axis*2,tip+n*13+axis*7,[2.0,3.5],c[0],c[1])
			tube(tip+n*13+axis*7,tip+n*27-axis*2,[3.5,0.5],c[0],c[1])
		stroke(tip+n*5+axis*4,tip+n*20+axis*4,0,Color.WHITE)
	if p.hide:
		# She dissolves into a checkered mist while teleporting.
		for y in range(40,170):
			for x in range(70,190):
				if (x*7+y*13)%10 < p.hide*10:
					page.set_pixel(x,y,Color.TRANSPARENT)
	if texture:
		texture.update(page)
	else:
		texture = ImageTexture.create_from_image(page)

func reach_from(a,b):
	return (a+(b-a).limit_length(25)).round()

func sleeve(a,b,front):
	var d = (b-a).normalized() if a.distance_to(b)>1 else Vector2.DOWN
	var half = a.distance_to(b)/2
	var j = a+d*half+Vector2(-d.y,d.x)*sqrt(maxf(0,169-half*half))*0.8
	var c = [ROBE[1],ROBE[2]] if front else [ROBE[0],ROBE[1]]
	tube(a,j,[3.0,3.5],INK,1)
	tube(j,b,[3.5,5.0],INK,1)
	tube(a,j,[3.0,3.5],c[0])
	tube(j,b,[3.5,5.0],c[0])
	tube(a,j,[1.5,1.5],c[1],0,Vector2(0,-1))
	tube(j,b,[1.5,2.0],c[1],0,Vector2(0,-1))
	# Cuffs fall in a long point.
	var fall = b-d*5+Vector2(-3,11)
	polygon([b+Vector2(3,-2),fall+Vector2(-1,3),j+Vector2(-2,4)],INK)
	polygon([b+Vector2(1,0),fall,j+Vector2(0,3)],c[0])
	stroke(b+Vector2(1,1),fall,0,TRIM)
	disc(b,2.0,SKIN)

func paint(canvas,pos,face,tint,outline := false):
	super.paint(canvas,pos,face,tint,outline)
	if light>0.3:
		var at = world(pos,face,tip)
		if tint.a>=1:
			canvas.halo(at,GLOW,15*light)
		for i in 3:
			var orbit = Vector2.RIGHT.rotated(canvas.f.time*0.04+i*TAU/3)*Vector2(30,9)
			var wisp = (pos-Vector2(0,34)+orbit).round()
			canvas.tile(wisp.x,wisp.y,2,2,GLOW)
			canvas.halo(wisp,GLOW,4)

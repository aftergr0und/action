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
	"karsha":[[Color("6d4632"),Color("b98250"),Color("efc98a")],[Color("4d2c33"),Color("7c4040"),Color("a8625a")]],
	"marionetta":[[Color("4a2b52"),Color("8c2f4a"),Color("d06a78")],[Color("241a33"),Color("4a2b52"),Color("7a3d68")]],
	"serin":[[Color("5f6da6"),Color("a9b9e6"),Color("eef4ff")],[Color("2f2c58"),Color("4a4785"),Color("7a78bd")]],
	"nidgran":[[Color("2b4f82"),Color("5a9cc8"),Color("c4f0f7")],[Color("1c3350"),Color("2f5a80"),Color("5f93b4")]],
	"astra":[[Color("43327c"),Color("7257b8"),Color("c9a8f5")],[Color("231a45"),Color("5d3a68"),Color("c08a4a")]],
	"shade":[[Color("23222f"),Color("4a4a5c"),Color("b4b4c8")],[Color("15141f"),Color("2b2a3a"),Color("55546a")]]}
const AURA = {"garon":Color("e08a4f"),"iella":Color("e8d79a"),"volkar":Color("a5e3ee"),"orgon":Color("ffb45e"),"karsha":Color("ffc07a"),"marionetta":Color("ffb0c0"),"serin":Color("cfe0ff"),"nidgran":Color("a8ecff"),"astra":Color("e0b8ff"),"shade":Color("ff7a92")}
const PUMPS = ["dual","knuckle","charge","sickle","bow"]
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
var walking := false
var project_cut := false
var released := false
var orbit := 0.0
var key := []
var joints := []
# Extra swing of scarf or cape, in pixels.
var sway := Vector2.ZERO
var bare := false
var far_shoulder := Vector2.ZERO
var crown := Vector2.ZERO

func _init(knight := false):
	big = knight
	scale_factor = 1.95 if big else HERO_SCALE
	shape = KNIGHT_SHAPE if big else HERO_SHAPE

func point(x,y):
	return (ORIGIN + (Vector2(x,20-y).rotated(spin)-Vector2(0,20))*scale_factor).round()

# Rasterize each line onto the native grid before compositing the frame.
func stroke(a: Vector2,b: Vector2,r: int,c: Color):
	var sheet_: Image = page
	var steps := maxi(1,ceili(maxf(absf(b.x-a.x),absf(b.y-a.y))))
	for i in steps+1:
		var pos := Vector2i(a.lerp(b,float(i)/steps).round())
		if r == 0:
			sheet_.set_pixelv(pos,c)
		else:
			sheet_.fill_rect(Rect2i(pos.x-r,pos.y-r+1,r*2+1,r*2-1),c)
			sheet_.fill_rect(Rect2i(pos.x-r+1,pos.y-r,r*2-1,r*2+1),c)

func bone(a,b,r,c):
	stroke(a,b,r+1,INK)
	stroke(a,b,r,c)

func disc(pos: Vector2,r: float,c: Color):
	var id := int(r*2)<<32|c.to_rgba32()
	var img: Image = discs.get(id)
	if not img:
		var n = ceili(r)
		img = Image.create(n*2+1,n*2+1,false,Image.FORMAT_RGBA8)
		for y in range(-n,n+1):
			for x in range(-n,n+1):
				if x*x+y*y <= r*r+r*0.4:
					img.set_pixel(x+n,y+n,c)
		discs[id] = img
	page.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i(pos.round())-img.get_size()/2)

# Where the outline crosses each row of the page. Kept between calls: a body is some three hundred
# polygons a tick, and building lists for every row of them was most of the frame.
static var from_ := PackedFloat64Array()
static var to_ := PackedFloat64Array()
static var met_ := PackedInt32Array()

func polygon(points,color: Color):
	var sheet_: Image = page
	var rows := sheet_.get_height()
	if met_.size()<rows:
		from_.resize(rows)
		to_.resize(rows)
		met_.resize(rows)
	var top := rows
	var low := -1
	var plain := true
	var line := PackedVector2Array(points)
	var a := line[-1]
	# Each edge visits only the rows it crosses.
	for i in line.size():
		a = line[i]
		var b := line[i+1] if i+1<line.size() else line[0]
		var first := maxi(0,ceili(minf(a.y,b.y)))
		var last := mini(rows,ceili(maxf(a.y,b.y)))
		if first>=last: continue
		if first<top: top = first
		if last-1>low: low = last-1
		var high := b.y-a.y
		var wide := b.x-a.x
		for y in range(first,last):
			var x := a.x+(y-a.y)*wide/high
			var n := met_[y]
			if n==0: from_[y] = x
			elif n==1:
				if x<from_[y]:
					to_[y] = from_[y]
					from_[y] = x
				else: to_[y] = x
			else: plain = false
			met_[y] = n+1
	for y in range(top,low+1):
		met_[y] = 0
		if plain:
			var x := roundi(from_[y])
			sheet_.fill_rect(Rect2i(x,y,maxi(1,roundi(to_[y])-x),1),color)
	if not plain: hollow(line,color,top,low)

# Outlines that fold back on themselves cross a row more than twice.
func hollow(points,color,top,low):
	for y in range(top,low+1):
		var cuts = []
		for i in points.size():
			var a = points[i]
			var b = points[(i+1)%points.size()]
			if (a.y<=y and b.y>y) or (b.y<=y and a.y>y):
				cuts.append(a.x+(y-a.y)*(b.x-a.x)/(b.y-a.y))
		cuts.sort()
		for i in range(0,cuts.size()-1,2):
			page.fill_rect(Rect2i(roundi(cuts[i]),y,maxi(1,roundi(cuts[i+1])-roundi(cuts[i])),1),color)

# A tapered prism: straight sides and a point at either end, so limbs keep hard corners.
func tube(a: Vector2,b: Vector2,radii: Array,c: Color,grow := 0.0,shift := Vector2.ZERO):
	a += shift
	b += shift
	var dir := (b-a).normalized() if a.distance_to(b)>0.5 else Vector2.DOWN
	var n := dir.orthogonal()
	var count := radii.size()
	var first: float = radii[0]+grow
	var last: float = radii[-1]+grow
	if maxf(first,last)<1.0:
		if maxf(first,last)>=0.5: stroke(a.round(),b.round(),0,c)
		return
	var line := PackedVector2Array()
	line.resize(count*2+2)
	line[0] = a-dir*clampf(first,0,5)
	for i in count:
		var at := a.lerp(b,float(i)/(count-1))
		var r := maxf(0.4,radii[i]+grow)
		line[1+i] = at+n*r
		line[count*2+1-i] = at-n*r
	line[count+1] = b+dir*clampf(last,0,5)
	polygon(line,c)

# The lit plane of a limb: only the half that faces the light, cut straight along the middle.
func plane(a: Vector2,b: Vector2,radii: Array,c: Color,light: Vector2):
	var n := (b-a).normalized().orthogonal()
	if n.dot(light)<0: n = -n
	var count := radii.size()
	var line := PackedVector2Array()
	line.resize(count+2)
	line[0] = a
	for i in count: line[1+i] = a.lerp(b,float(i)/(count-1))+n*maxf(0.5,radii[i]-0.5)
	line[count+1] = b
	polygon(line,c)

# Lets the drawn body fall apart into motes: a share of every ten pixels goes, in a fixed pattern.
static var sieves := {}
func dissolve(share: float,area: Rect2i):
	var gone := clampi(ceili(share*10),0,10)
	if gone==0: return
	if not sieves.has(gone):
		var tile_ = Image.create(10,10,false,Image.FORMAT_RGBA8)
		for y in 10:
			for x in 10:
				if (x*7+y*13)%10<gone: tile_.set_pixel(x,y,Color.WHITE)
		var sieve = Image.create(page.get_width(),page.get_height(),false,Image.FORMAT_RGBA8)
		for y in range(0,page.get_height(),10):
			for x in range(0,page.get_width(),10): sieve.blit_rect(tile_,Rect2i(0,0,10,10),Vector2i(x,y))
		var blank = Image.create(page.get_width(),page.get_height(),false,Image.FORMAT_RGBA8)
		blank.fill(Color.TRANSPARENT)
		sieve.set_meta("blank",blank)
		sieves[gone] = sieve
	var mask: Image = sieves[gone]
	page.blit_rect_mask(mask.get_meta("blank"),mask,area,area.position)

# A tuft of fur, cloth or crystal: wide at the root, ending in a point.
func spike(root,end,width,c,outline=true):
	var n = (end-root).normalized().orthogonal()*width
	if outline: polygon([root+n*1.5,end+(end-root).normalized()*2.5,root-n*1.5],INK)
	polygon([root+n,end,root-n],c)

# A hard plate: dark edge, base, one lit facet and a bright rim on its upper side.
func plate(points,colors):
	var mid = Vector2.ZERO
	for p in points: mid += p/points.size()
	polygon(points.map(func(p): return p+(p-mid).normalized()*1.5),INK)
	polygon(points,colors[0])
	polygon([points[0],points[1],mid.lerp(points[2],0.35)],colors[1])
	stroke(points[0].round(),points[1].round(),0,colors[2])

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
	var sun = Vector2(1,-0.5) if leg else Vector2(0.3,-1)
	tube(a,j,top,c[0])
	plane(a,j,top,c[1],sun)
	if leg:
		boot(b,front,pitch,false)
		tube(j,b,low,c[0])
		plane(j,b.lerp(j,0.1),low,c[1],sun)
		if not big:
			var cuff = b.lerp(j,0.62)
			var leather = Color("966c6c") if front else Color("694f62")
			tube(cuff,b,[3.0,3.0,2.0],leather)
			plane(cuff,b,[3.0,3.0,2.0],Color("b98a7e") if front else Color("80606a"),sun)
			# The boot top rises to a point over the shin.
			polygon([cuff+Vector2(-3,0),cuff+Vector2(4,-3),cuff+Vector2(3,2)],INK)
			polygon([cuff+Vector2(-2,0),cuff+Vector2(3,-2),cuff+Vector2(2,1)],leather)
		else:
			# A keeled knee plate.
			var fwd = (b-a).normalized().orthogonal()
			if fwd.x<0: fwd = -fwd
			var along = fwd.orthogonal()
			plate([j-along*5+fwd,j+fwd*6,j+along*5+fwd,j-fwd*2],[c[1],c[2],Color.WHITE if front else c[2]])
			stroke(b.lerp(j,0.25)+Vector2(1,0),b.lerp(j,0.6)+Vector2(1,0),0,c[2])
			if front:
				stroke(b.lerp(j,0.35)-Vector2(2,0),b.lerp(j,0.42)-Vector2(1,0),0,Color("cd683d"))
	else:
		var skin = [Color("8a7364"),Color("c9ad8c")] if front else [Color("625565"),Color("7d6c70")]
		if big:
			skin = [c[0],c[1]]
		tube(j,b,low,skin[0] if not big else c[0])
		plane(j,b,low,skin[1],sun)
		if not big:
			tube(j,j.lerp(b,0.45),low,c[0],0.5)
			plane(j,j.lerp(b,0.45),low,c[1],sun)
		else:
			# The elbow guard ends in a spike.
			var out = (j-a.lerp(b,0.5)).normalized()
			plate([j-(b-a).normalized()*4,j+out*6,j+(b-a).normalized()*4,j-out*2],[c[0],c[1],c[2]])
		disc(b,2.5 if big else 2.0,c[1] if big else skin[1])
		shoulder_cap(a,j,front)

func shoulder_cap(a,j,front):
	var c = tones(front,false)
	var down = (j-a).normalized()
	var out = down.orthogonal()
	if out.x>0: out = -out
	if not big:
		# A folded cloth shoulder: a ridge on top, a corner behind.
		plate([a+Vector2(-4,-1),a+Vector2(2,-4),a+Vector2(4,0),a+down*5],[c[0],c[1],c[2] if front else c[1]])
		return
	# Lames like roof tiles, each one shorter, the top one flaring to a point.
	for i in [2,1,0]:
		var at = a+down*i*4
		var w = 7.5-i
		plate([at+out*w-down*2,at-out*(w-1)-down*5,at-out*w+down*2,at+down*5,at+out*(w-1)+down*3],[c[0],c[1],c[2]])
	plate([a+out*13-down*9,a-out*4-down*8,a-out*7-down*2,a+out*7+down*2],[c[0],c[1],c[2]])
	if front:
		stroke(a+Vector2(-4,-1),a+Vector2(-1,1),1,Color("9e4539"))
		stroke(a+Vector2(-3,1),a+Vector2(-1,2),0,Color("cd683d"))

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
	plane(top,hip,shape.chest.duplicate(),c[1],Vector2(1,-0.3).rotated(spin))
	if big:
		# Breastplate with a raised centre line, then the fauld under it.
		var sternum = top.lerp(hip,0.08)+side*4
		# Two flat planes meet in a keel.
		var low_ = top.lerp(hip,0.66)
		polygon([top-side*4-axis*4,top+side*5-axis*4,top+side*10+axis*3,low_+side*5,low_-side*3],Color("758297"))
		polygon([top+side*5-axis*4,top+side*10+axis*3,low_+side*5],Color("9babb2"))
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
	# The coat ends in two sharp tails.
	var back = point(-9-lag*0.6,h-11)
	var cloth = CLOTH[worn("armor")][0] if worn("armor") else [Color("2f3c59"),Color("495775"),Color("7c90b4")]
	for pass_ in 2:
		var g = 1.5 if pass_==0 else 0.0
		var c = INK if pass_==0 else cloth[0]
		var low = func(points): return points.map(func(v): return Vector2(v.x,minf(v.y,ORIGIN.y-1)))
		polygon(low.call([hip-side*(6+g)-down*g,hip+side*(2+g)-down*g,back+side*(4+g)-down*3,back-side*g+down*(g+2)]),c)
		polygon(low.call([hip-side*(1+g)-down*g,hip+side*(6+g)-down*g,hip+side*(7+g)+down*6,hip+side*2+down*(11+g)]),c)
	polygon([hip-side*3,hip+side,back+side*2-down*3],cloth[1])
	stroke(hip+side*6+down,hip+side*7+down*5,0,cloth[2])

# The shoulder of the weapon arm goes with the hand: the trunk opens on the backswing and closes as the blow lands.
func shoulders(p,neck,hip,across):
	var chest = neck.lerp(hip,0.2)
	if big: return [(chest-across).round(),(chest+across*0.8).round()]
	var open_ = clampf((p[2]-(p[5] if PUMPS.has(get("id")) else p[2]*-0.6))/22.0,-1,1)
	return [(chest+across*(1.5*open_-0.5)).round(),(chest-across*(1.4*open_-0.4)).round()]

func length():
	return {"hammer":40,"dual":27,"great":72,"sickle":34,"knuckle":8,"charge":9,"bow":12,"staff":34}.get(get("id"),42)

func attack_motion(w,go):
	project_cut = false
	released = false
	orbit = 0.0
	if not w.move or w.move in ["fly","swing"]: return
	var k = w.age-w.stats.wind
	var kind = w.config.get("id","katana")
	project_cut = kind in ["katana","great"] and k>0 and k<=w.stats.active+w.stats.end*0.6
	if kind=="bow":
		var cycle = w.stats.active/float(w.stats.get("hits",1))
		released = k>0 and k<=w.stats.active+w.stats.end*0.6
		if k<=w.stats.active and w.stats.get("hits",1)>1:
			released = released and fposmod(k-1,cycle)<minf(cycle-1,cycle*0.7)
	if kind=="sickle":
		orbit = sin(PI*clampf((k+3.0)/(w.stats.active+7),0,1))
	sway += Vector2(-minf(8,go[0]*0.5),-3*sin(PI*clampf((k+2.0)/9,0,1)))

# A blade that would go into the ground lies along it instead.
func edge_of(p,hand):
	var edge = Vector2.RIGHT.rotated(deg_to_rad(p[4])+spin)
	if not spin and edge.y>0:
		var span = 53.0 if big else maxf(length(),30.0)
		var clearance = 2.0
		if get("id")=="great":
			# Keep the original carry angle at the bevel, just before the tapered tip.
			span -= 6
			clearance += 5
		var limit = clampf((ORIGIN.y-hand.y-clearance)/span,0,1)
		if edge.y>limit:
			if project_cut and p[4]>0: return Vector2(edge.x,limit)
			edge = Vector2(sqrt(1-limit*limit)*signf(edge.x),limit)
	return edge

# Where hand and point of the weapon are in a pose, without drawing it.
func ghost(p):
	var lean = p[1]
	var neck = point(lean,p[0]+15-absf(lean)*0.38)
	var both = shoulders(p,neck,point(0,p[0]),Vector2(2.0,0).rotated(spin)*scale_factor)
	var hand = reachable(both[0],point(p[2],p[3]),false)
	var far = reachable(both[1],point(p[5],p[6]),false)
	var out = [both[0],hand,hand+edge_of(p,hand)*length()]
	if get("id")=="dual": out += [far,far+far_edge(both[1],far)*length()]
	elif get("id")=="staff": out += [hand,hand-edge_of(p,hand)*30]
	return out

# The second dagger sticks out past the fist, bent back a little.
func far_edge(shoulder,hand):
	return (hand-shoulder).normalized().rotated(-0.5+spin*0) if hand.distance_to(shoulder)>3 else Vector2.RIGHT

func bake(p,t,angle,drink,short_blade,sheathed=false,reach=0):
	spin = angle
	if t != last_tick:
		history.push_front(p[1])
		if history.size()>3:
			history.pop_back()
		lag = history.back()+roundf(2*sin((t-2)*0.27))
		last_tick = t
	var next = [t if get("id")=="sickle" else 0,p,spin,drink,short_blade,sheathed,lag,reach,sway,bare,walking,project_cut,released,orbit,get("pole")]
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
	var both = shoulders(p,neck,hip,across)
	var back_shoulder = both[1]
	var front_shoulder = both[0]
	grip = reachable(front_shoulder,point(p[2],p[3]),false)
	off = reachable(back_shoulder,point(p[5],p[6]),false)
	var edge = edge_of(p,grip)
	var blade = 51 if big else (18 if short_blade else 40)
	# Foreshorten the blade as the arm reaches out, keeping its tip on the combat arc.
	if reach>0 and edge.x>0.1:
		blade = clampi(roundi((reach+ORIGIN.x-grip.x)/edge.x)-2,14,blade)
	tip = (grip+edge*blade).round()
	var tail = point((-21 if big else -14)-lag*0.6,h-9 if big else h+12+lag*0.35)
	tail += sway
	tail.y = minf(tail.y,ORIGIN.y-9 if big else ORIGIN.y-3)
	if big:
		# A torn cape: straight folds, every strip ending in a point.
		var far = tail+Vector2(27,2)
		var rag = [neck+Vector2(3,0),neck-Vector2(4,1)]
		for i in 6:
			var at = tail.lerp(far,i/5.0)
			rag.append(at+Vector2(-2,5 if i%2 else 1))
			if i<5: rag.append(tail.lerp(far,(i+0.55)/5.0)-Vector2(0,7))
		polygon(rag.map(func(p): return p+(p-neck).normalized()*2+Vector2(0,-1)),INK)
		polygon(rag,Color("ae2334"))
		for i in 4:
			var foot = tail.lerp(far,(i+0.5)/5.0)
			polygon([neck,foot-Vector2(1,6),foot+Vector2(2,-5)],Color("6e2727") if i%2 else Color("c93038"))
		stroke(neck-Vector2(3,0),tail,0,Color("ea4f36"))
	else:
		# The scarf forks into two blades of cloth.
		var flow = (tail-neck).normalized()
		var lift = flow.orthogonal()
		if lift.y>0: lift = -lift
		for pass_ in 2:
			var g = 1.5 if pass_==0 else 0.0
			var c = INK if pass_==0 else Color("ae2334")
			polygon([neck+lift*(1+g),neck-lift*(2+g),tail-lift*(3+g),tail+flow*(11+g)-lift*(2-lag*0.4),tail+flow*3-lift,tail+flow*(7+g)+lift*(4+lag*0.3),tail+lift*(2+g)],c)
		stroke(neck+lift,tail+flow*6+lift*(3+lag*0.3),0,Color("ea4f36"))
	var far_hand = support(edge,drink,sheathed)
	# Behind the back the weapon is hidden by its owner.
	var hidden = not big and not sheathed and not bare and get("id") not in ["knuckle","charge","bow"] and p[2]<=0 and edge.x<0.2
	far_shoulder = back_shoulder
	if hidden: arm_weapon(edge)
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
		crown = head
		helmet(head,spin-(PI/2 if lying else 0.0))
		charm(hip)
	if not big and not worn("helm") and not lying:
		# Loose hair in hard locks.
		for i in 3: spike(head+Vector2(-3,-2+i*2).rotated(spin),head+Vector2(-9-i%2*2-lag*0.2,-4+i*4+lag*0.2).rotated(spin),1.5,Color("26324b"))
	if big:
		# A swept crest over the helmet.
		var up = Vector2(-13,-12).rotated(spin-(PI/2 if lying else 0.0))
		spike(head+up*0.35,head+up*1.15,3.0,Color("758297"))
		page.blend_rect(atlas,Rect2i(40,0,19,25),Vector2i(off)-Vector2i(9,12))
	elif drink:
		bone(off,off+Vector2(0,2),2,Color("cd683d"))
		stroke(off,off,1,LIGHT)
	limb(front_shoulder,grip,true,false)
	if sheathed:
		bone(grip,grip+Vector2(7,-3),1,Color("373b42"))
		stroke(grip-Vector2(1,3),grip+Vector2(1,3),0,Color("dce0e5"))
	elif not bare and not hidden:
		arm_weapon(edge)
	if texture:
		texture.update(page)
	else:
		texture = ImageTexture.create_from_image(page)

func arm_weapon(edge):
	sword(edge)
	var family = worn("weapon")
	if family and get("id")!="great":
		var glow = AURA[family]
		for i in 3:
			disc(grip.lerp(tip,0.35+i*0.25),1.0,glow)
		disc(tip,1.5,glow)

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
		"karsha":
			# A shell hood with a ring of teeth along the brow.
			tube(at.call(-4,-1),at.call(3,-3),[5.0,4.0],INK,1)
			tube(at.call(-4,-1),at.call(3,-3),[5.0,4.0],Color("94643f"))
			tube(at.call(-4,-4),at.call(2,-5),[2.5,2.0],Color("cf9a5c"))
			for x in [-7,-3,1]: spike(at.call(x,-5),at.call(x-4,-12),2.0,Color("f7dc9e"))
			for x in [0,3,6]: spike(at.call(x,-2),at.call(x+1,3),1.5,Color("e6d8b8"))
		"marionetta":
			# Half a pale mask, and hat pins.
			for i in 4: spike(at.call(-3+i*2,-5),at.call(-9+i*5,-14+absi(i-2)*2),1.5,Color("b9688a") if i%2 else Color("7a3d68"))
			polygon([at.call(0,-5),at.call(6,-4),at.call(6,2),at.call(2,5),at.call(0,0)],Color("f2e6da"))
			stroke(at.call(3,-1),at.call(5,-1),0,INK)
			stroke(at.call(4,1),at.call(4,3),0,Color("a8394f"))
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
		"nidgran":
			# Swept horns and a brow of scales.
			for i in 2: spike(at.call(-2-i*2,-4+i*3),at.call(-15-i*1,-12+i*6),2.5,Color("eef8ff") if i==0 else Color("a9d8e8"))
			polygon([at.call(-6,1),at.call(-5,-6),at.call(2,-8),at.call(8,-3),at.call(5,-1),at.call(-1,-3)],INK)
			polygon([at.call(-5,0),at.call(-4,-5),at.call(2,-7),at.call(6,-3),at.call(-1,-4)],Color("4a8bbd"))
			stroke(at.call(-3,-5),at.call(2,-6),0,Color("c4f0f7"))
		"astra":
			# A gold ring standing behind the head, with a star on the brow.
			var past = at.call(9,-3)
			for i in 19:
				var bend = i*TAU/18
				var q = at.call(-1+cos(bend)*10,-3+sin(bend)*10)
				if i and sin(bend)<0.5: stroke(past,q,0,Color("e2b65f"))
				past = q
			polygon([at.call(-6,1),at.call(-5,-6),at.call(1,-8),at.call(6,-4),at.call(-2,-3)],Color("43327c"))
			for i in 4: spike(at.call(3,-5),at.call(3+[4,0,-4,0][i],-5+[0,5,0,-6][i]),1.0,Color("fff0bd"))
		"shade":
			# A featureless mask with one cold line of light.
			polygon([at.call(-6,2),at.call(-6,-5),at.call(0,-8),at.call(6,-5),at.call(7,1),at.call(3,6),at.call(-1,4)],INK)
			polygon([at.call(-5,1),at.call(-5,-4),at.call(0,-7),at.call(5,-4),at.call(5,1),at.call(2,4)],Color("3a3a4a"))
			stroke(at.call(1,-1),at.call(6,-1),0,Color("ff7a92"))
			for i in 3: spike(at.call(-5,-3+i*3),at.call(-12-i%2*3-lag*0.3,-4+i*4),1.5,Color("23222f"))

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
		"karsha":
			spike(at,at+Vector2(-2-lag*0.3,11),3.0,Color("e6d8b8"))
			disc(at,2.0,Color("cf9a5c"))
		"marionetta":
			disc(at+Vector2(0,2),3.0,INK)
			disc(at+Vector2(0,2),2.0,Color("ffe3a0"))
			stroke(at+Vector2(0,4),at+Vector2(-2-lag*0.3,12),0,Color("ffe3a0"))
		"serin":
			stroke(at,at+Vector2(-1-lag*0.3,10),1,INK)
			stroke(at,at+Vector2(-1-lag*0.3,10),0,Color("f4a9c8"))
			disc(at+Vector2(0,3),3.0,INK)
			disc(at+Vector2(0,3),2.0,Color("eef4ff"))
		"nidgran":
			for i in 2: spike(at+Vector2(i*3-1,0),at+Vector2(i*3-3-lag*0.3,9-i*2),1.5,Color("d8f7fb"))
		"astra":
			disc(at+Vector2(0,3),3.5,INK)
			disc(at+Vector2(0,3),2.5,Color("e2b65f"))
			disc(at+Vector2(0,3),1.0,Color("43327c"))
			disc(at+Vector2(4-lag*0.2,5),1.0,Color("f59ac1"))
		"shade":
			polygon([at,at+Vector2(3,3),at+Vector2(-1-lag*0.3,11),at+Vector2(-3,4)],INK)
			stroke((at+Vector2(0,2)).round(),(at+Vector2(-1,7)).round(),0,Color("d9d3ff"))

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
	bone(sheath,end,1,Color("373b42"))
	stroke(sheath,sheath+Vector2(-2,1),1,Color("dce0e5"))
	stroke(end+Vector2(1,0),end+Vector2(3,0),1,Color("969da5"))

func sword(edge):
	var crossbar = edge.orthogonal()*(6 if big else 4)
	var guard = grip+edge*4
	bone(grip-edge*(5 if big else 8),guard,1,Color("373b42"))
	if not big:
		katana(guard,edge)
		return
	# A straight edge that runs out in a point.
	var n = edge.orthogonal()
	var neck_ = tip-edge*9
	polygon([guard+n*4.5,neck_+n*4.5,tip+edge*3,neck_-n*4.5,guard-n*4.5],INK)
	polygon([guard+n*3.5,neck_+n*3.5,tip+edge,neck_-n*3.5,guard-n*3.5],Color("9babb2"))
	polygon([guard+n*3.5,neck_+n*3.5,tip+edge,guard],STEEL)
	stroke(guard,tip-edge*10,0,Color("50596d"))
	stroke(guard+edge*8,guard+edge*13,1,Color("9e4539"))
	bone(guard-crossbar,guard+crossbar,0,LIGHT)
	disc(grip,2.5,Color("9babb2"))

# One slim, curved edge: dark spine, bright cutting side, slanted point, small round guard, wrapped handle.
func katana(guard,edge):
	# The cutting side faces down or forward, the spine bows the other way.
	var n = edge.orthogonal()
	if n.dot(Vector2(0.5,1).rotated(spin))<0: n = -n
	var span = guard.distance_to(tip)
	var bend = guard+edge*(span-6)
	var mid = guard+edge*span*0.55+n*0.8
	var end = tip+edge*3-n*4
	polygon([guard-n*3,guard+n*2,mid+n*2,bend+n*1.5,end,bend-n*3,mid-n*3],INK)
	polygon([guard-n*2,guard+n,mid+n,bend+n,end-edge*3,bend-n*2,mid-n*2],Color("87939f"))
	stroke(guard+n*2,mid+n*2,0,INK)
	stroke(mid+n*2,bend+n*2,0,INK)
	stroke(bend+n*2,end,0,INK)
	stroke(guard+n,mid+n,0,Color("e0e6ed"))
	stroke(mid+n,bend+n,0,Color.WHITE)
	stroke(bend+n,end-edge*2,0,Color.WHITE)
	stroke(mid-edge*3,mid+edge,0,Color("c7d2df"))
	bone(guard,guard+edge*3,1,Color("5b6572"))
	for i in 3: stroke((grip-edge*(7-i*4)).round(),(grip-edge*(7-i*4)).round(),0,Color("969da5"))
	var ring = n*3.5
	stroke((guard-ring).round(),(guard+ring).round(),1,INK)
	stroke((guard-ring).round(),(guard+ring).round(),0,Color("eff2f5"))
	disc(grip,2.0,Color("969da5"))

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

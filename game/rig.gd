extends RefCounted

const PARTS = preload("res://assets/parts.png")
const INK = Color("181d30")
const STEEL = Color("c7dcd0")
const LIGHT = Color("fbb954")
const HERO_SCALE = 1.45
const ORIGIN = Vector2(128,156)
var atlas = PARTS.get_image()
var page = Image.create(256,240,false,Image.FORMAT_RGBA8)
var texture
var off: Vector2
var grip: Vector2
var tip: Vector2
var big: bool
var scale_factor: float
var spin := 0.0
var lag := 0.0
var last_tick := -999
var history := []
var key := []

func _init(knight := false):
	big = knight
	scale_factor = 1.95 if big else HERO_SCALE

func point(x,y):
	return (ORIGIN + (Vector2(x,20-y).rotated(spin)-Vector2(0,20))*scale_factor).round()

# Rasterize each bone onto the native grid before compositing the frame.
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

func limb(a,b,front,leg):
	var d = b-a
	var bend = Vector2(-d.y,d.x).normalized()
	if not leg and d.x<0:
		bend = -bend
	if leg and not front:
		bend *= 0.5
	var joint = (a.lerp(b,0.5)+bend*sqrt(maxf(1,(121 if leg else 76)*scale_factor*scale_factor-d.length_squared()/4))).round()
	var top = Color("9babb2" if front else "50596d") if leg else Color("495775" if front else "26324b")
	var low = Color("966c6c" if front else "694f62") if leg else Color("ab947a" if front else "625565")
	if big:
		top = Color("758297" if front else "343c51")
		low = Color("9babb2" if front else "50596d")
	var r = (5 if leg else 4) if big else (3 if leg else 2)
	bone(a,joint,r,top)
	bone(joint,b,r-1 if leg else r,low)
	bone(joint,joint,r-1,top)
	var rim = STEEL if front else Color("758297")
	var normal = (joint-a).normalized().orthogonal()
	if normal.y>0:
		normal *= -1
	stroke(a+normal*r,joint+normal*r,0,rim)
	stroke(joint+Vector2(r-1,0),b+Vector2(r-1,0),0,rim)
	if front:
		stroke(joint-Vector2(0,r-1),joint+Vector2(r-1,0),0,STEEL)
	if leg:
		if big:
			var shin = b.lerp(joint,0.56)
			stroke(shin-Vector2(2,1),shin+Vector2(2,1),1,Color("50596d"))
			stroke(shin+Vector2(1,-1),shin+Vector2(3,0),0,Color("cd683d"))
		stroke(b.lerp(joint,0.65)-Vector2(1,0),b.lerp(joint,0.65)+Vector2(1,0),0,INK)
		bone(b,b+Vector2(6 if big else 4,0).rotated(spin),3 if big else 2,low)
	elif big:
		bone(a,a+Vector2(0,2),7,top)
		stroke(a+Vector2(-6,4),a+Vector2(6,4),1,Color("343c51"))
		stroke(a+Vector2(-5,-7),a+Vector2(5,-7),0,rim)
		stroke(a+Vector2(6,-5),a+Vector2(6,2),1,low)
		stroke(a-Vector2(4,0),a-Vector2(2,2),1,Color("9e4539"))
		stroke(a-Vector2(3,2),a-Vector2(1,3),0,Color("cd683d"))
	elif front:
		bone(a,a+Vector2(0,2),3,Color("495775"))
		stroke(a-Vector2(2,3),a+Vector2(2,-3),0,STEEL)
		stroke(a-Vector2(2,-2),a+Vector2(2,2),0,INK)
		stroke(a+Vector2(4,4),a+Vector2(4,4),0,STEEL)

func bake(p,t,angle,drink,short_blade,sheathed=false,reach=0):
	spin = angle
	if t != last_tick:
		history.push_front(p[1])
		if history.size()>3:
			history.pop_back()
		lag = history.back()+roundf(2*sin((t-2)*0.27))
		last_tick = t
	var next = [p,spin,drink,short_blade,sheathed,lag,reach]
	if key == next:
		return
	key = next
	page.fill(Color.TRANSPARENT)
	var h = p[0]
	var lean = p[1]
	var neck = point(lean,h+15-absf(lean)*(0.88 if h<6 else 0.38))
	var hip = point(0,h)
	var shoulder = neck.lerp(hip,0.2).round()
	grip = point(p[2],p[3])
	off = point(p[5],p[6])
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
	limb(hip,point(p[9],2+p[10]),false,true)
	limb(shoulder,off,false,false)
	limb(hip,point(p[7],2+p[8]),true,true)
	if not big:
		scabbard(h,sheathed)
		bone(hip,point(-6-lag*0.5,h-6),2,Color("26324b"))
		stroke(point(-6-lag*0.5,h-6),point(-2,h-5),0,Color("495775"))
	var chest = Color("50596d" if big else "26324b")
	bone(hip,shoulder,9 if big else 5,chest)
	bone(shoulder,shoulder,12 if big else 7,chest)
	if not big:
		stroke(shoulder+Vector2(5,-2),hip+Vector2(5,-1),0,Color("9babb2"))
	var seam = -3 if p[5]>p[2] else 3
	stroke(shoulder+Vector2(seam,-2),hip+Vector2(3,0),1,Color("9babb2" if big else "495775"))
	if big:
		for i in 3:
			var rib = hip.lerp(shoulder,0.2+i*0.22)
			stroke(rib-Vector2(8,2),rib+Vector2(7,0),2,Color("343c51"))
			stroke(rib-Vector2(8,3),rib+Vector2(7,-1),1,Color("758297"))
			stroke(rib+Vector2(4,-2),rib+Vector2(7,-2),0,STEEL)
		stroke(shoulder+Vector2(7,-8),shoulder+Vector2(10,-4),1,STEEL)
		stroke(hip+Vector2(6,-7),hip+Vector2(8,-4),1,Color("9e4539"))
	var belt = 10 if big else 6
	stroke(hip-Vector2(belt,0),hip+Vector2(belt,0),1,INK)
	stroke(hip+Vector2(2,0),hip+Vector2(3,0),1,LIGHT)
	var head = neck+Vector2(1,-7 if big else -5).rotated(spin)
	if not big:
		stroke(head,head+Vector2(-7,lag*0.25),1,INK)
		bone(neck-Vector2(5,1),neck+Vector2(4,0),2,Color("b33831"))
		stroke(neck-Vector2(3,2),neck+Vector2(3,-1),0,Color("ea4f36"))
	var region = Rect2i(20,0,16,15) if big else Rect2i(0,0,11,10)
	if spin:
		for y in range(-8,9):
			for x in range(-8,9):
				var src = Vector2i(Vector2(x,y).rotated(-spin).round())+region.size/2
				if region.has_point(src) and atlas.get_pixelv(src).a:
					page.set_pixelv(Vector2i(head)+Vector2i(x,y),atlas.get_pixelv(src))
	else:
		page.blend_rect(atlas,region,Vector2i(head)-region.size/2)
	if big:
		page.blend_rect(atlas,Rect2i(40,0,19,25),Vector2i(off)-Vector2i(9,12))
	elif drink:
		bone(off,off+Vector2(0,2),2,Color("cd683d"))
		stroke(off,off,1,LIGHT)
	var arm = shoulder+Vector2((-11 if big else -6) if p[2]>0 else 3,2)
	limb(arm,grip,true,false)
	if sheathed:
		bone(grip,grip+Vector2(7,-3),1,Color("694f62"))
		stroke(grip-Vector2(1,3),grip+Vector2(1,3),0,LIGHT)
	else:
		sword(edge)
	if texture:
		texture.update(page)
	else:
		texture = ImageTexture.create_from_image(page)

func scabbard(h,sheathed):
	var sheath = grip if sheathed else point(0,h-1)
	bone(sheath,point(-25,h-8),1,Color("26324b"))
	stroke(sheath,sheath+Vector2(-2,1),1,LIGHT)
	stroke(point(-24,h-8),point(-23,h-8),1,Color("ab947a"))

func sword(edge):
	var crossbar = edge.orthogonal()*(6 if big else 4)
	var guard = grip+edge*4
	bone(grip-edge*5,guard,1,Color("694f62"))
	bone(guard,tip,2 if big else 1,Color("9babb2"))
	stroke(guard+edge.orthogonal(),tip+edge.orthogonal(),0,STEEL)
	stroke(tip,tip+edge*2,0,STEEL)
	if big:
		stroke(guard,tip-edge*4,1,Color("50596d"))
		stroke(guard+edge*8,guard+edge*13,1,Color("9e4539"))
	bone(guard-crossbar,guard+crossbar,0,LIGHT)
	stroke(grip,grip,2 if big else 1,Color("ab947a"))

func world(pos,face,v):
	return pos.round()+(v-ORIGIN)*Vector2(face,1)

func paint(canvas,pos,face,tint,outline := false):
	canvas.draw_set_transform(pos.round(),0,Vector2(face,1))
	if outline:
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			canvas.draw_texture(texture,d-ORIGIN,Color(9,9,9))
	canvas.draw_texture(texture,-ORIGIN,tint)
	canvas.draw_set_transform(Vector2.ZERO)
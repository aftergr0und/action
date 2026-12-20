extends RefCounted

const PARTS = preload("res://assets/parts.png")
const INK = Color("2e222f")
const STEEL = Color("c7dcd0")
const LIGHT = Color("fbb954")
const ORIGIN = Vector2(96,128)
var atlas = PARTS.get_image()
var page = Image.create(192,192,false,Image.FORMAT_RGBA8)
var texture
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
	scale_factor = 1.45 if big else 1.0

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
	var bend = Vector2(-d.y,d.x).normalized() * (1 if leg else -1)
	if leg and not front:
		bend *= 0.5
	var joint = (a.lerp(b,0.5)+bend*sqrt(maxf(1,121*scale_factor*scale_factor-d.length_squared()/4))).round()
	var top = Color("9babb2" if front else "625565") if leg else Color("495775" if front else "26324b")
	var low = Color("966c6c" if front else "694f62") if leg else Color("ab947a" if front else "625565")
	if big:
		top = Color("cd683d" if front else "9e4539")
		low = Color("ab947a" if front else "694f62")
	var r = (3 if leg else 2) if big else (2 if leg else 1)
	bone(a,joint,r,top)
	bone(joint,b,r if big else 1,low)
	stroke(joint,joint,r,top)
	if front:
		stroke(joint-Vector2(0,r),joint+Vector2(r,0),0,LIGHT if big else STEEL)
	if leg:
		stroke(b.lerp(joint,0.65)-Vector2(1,0),b.lerp(joint,0.65)+Vector2(1,0),0,LIGHT if big else INK)
		bone(b,b+Vector2(4 if big else 3,0).rotated(spin),2 if big else 1,low)
	elif big:
		bone(a,a+Vector2(0,2),5,top)
		stroke(a+Vector2(-4,3),a+Vector2(4,3),1,Color("9e4539"))
		stroke(a+Vector2(-2,0),a+Vector2(1,0),0,LIGHT)
		stroke(a-Vector2(4,5),a+Vector2(4,-5),1,LIGHT if front else low)

func bake(p,t,angle,drink,short_blade,sheathed=false):
	spin = angle
	if t != last_tick:
		history.push_front(p[1])
		if history.size()>3:
			history.pop_back()
		lag = history.back()+roundf(2*sin((t-2)*0.27))
		last_tick = t
	var next = [p,spin,drink,short_blade,sheathed,lag]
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
	var off = point(p[5],p[6])
	var edge = Vector2.RIGHT.rotated(deg_to_rad(p[4])+spin)
	if not spin and edge.y>0:
		var limit = clampf((ORIGIN.y-grip.y-2)/(45 if big else 33),0,1)
		if edge.y>limit:
			edge = Vector2(sqrt(1-limit*limit)*signf(edge.x),limit)
	tip = (grip+edge*(43 if big else (14 if short_blade else 31))).round()
	var tail = point((-21 if big else -14)-lag*0.6,h-9 if big else h+12+lag*0.35)
	if big:
		for i in 18:
			var end = tail+Vector2(i,abs(i%5-2)*2)
			stroke(neck,end,2,Color("7a3045" if i%4 else "6e2727"))
	else:
		bone(neck,tail,1,Color("ae2334"))
		stroke(tail,tail+Vector2(-6,-lag*0.4),1,Color("b33831"))
	limb(hip,point(p[9],2+p[10]),false,true)
	limb(shoulder,off,false,false)
	limb(hip,point(p[7],2+p[8]),true,true)
	if not big:
		scabbard(h,sheathed)
		bone(hip,point(-6-lag*0.5,h-6),2,Color("26324b"))
		stroke(point(-6-lag*0.5,h-6),point(-2,h-5),0,Color("495775"))
	var chest = Color("9e4539" if big else "26324b")
	bone(hip,shoulder,7 if big else 4,chest)
	bone(shoulder,shoulder,10 if big else 5,chest)
	var seam = -3 if p[5]>p[2] else 3
	stroke(shoulder+Vector2(seam,-2),hip+Vector2(3,0),1,Color("e6904e" if big else "495775"))
	if big:
		for i in 3:
			var rib = hip.lerp(shoulder,0.2+i*0.22)
			stroke(rib-Vector2(6,2),rib+Vector2(5,0),1,Color("cd683d"))
	var belt = 8 if big else 4
	stroke(hip-Vector2(belt,0),hip+Vector2(belt,0),1,INK)
	stroke(hip+Vector2(2,0),hip+Vector2(3,0),1,LIGHT)
	var head = neck+Vector2(1,-5 if big else -4).rotated(spin)
	if not big:
		stroke(head,head+Vector2(-7,lag*0.25),1,INK)
		bone(neck-Vector2(3,1),neck+Vector2(3,0),1,Color("b33831"))
		stroke(neck-Vector2(3,2),neck+Vector2(3,-1),0,Color("ea4f36"))
	var region = Rect2i(16,0,13,12) if big else Rect2i(0,0,9,8)
	if spin:
		for y in range(-6,7):
			for x in range(-6,7):
				var src = Vector2i(Vector2(x,y).rotated(-spin).round())+region.size/2
				if region.has_point(src) and atlas.get_pixelv(src).a:
					page.set_pixelv(Vector2i(head)+Vector2i(x,y),atlas.get_pixelv(src))
	else:
		page.blend_rect(atlas,region,Vector2i(head)-region.size/2)
	if big:
		page.blend_rect(atlas,Rect2i(32,0,15,20),Vector2i(off)-Vector2i(7,9))
	elif drink:
		bone(off,off+Vector2(0,2),2,Color("cd683d"))
		stroke(off,off,1,LIGHT)
	var arm = shoulder+Vector2((-8 if big else -4) if p[2]>0 else 3,2)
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
		stroke(guard,tip-edge*4,1,Color("966c6c"))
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
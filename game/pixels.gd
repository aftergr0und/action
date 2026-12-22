extends Node2D

var brush = preload("res://fx_brush.gd").new()

const INK = Color("2e222f")
const SILVER = Color("c7dcd0")
const GOLD = Color("fbb954")
const RUST = Color("cd683d")
const SHADE = Color("3e3546")
const STONE = Color("625565")
const SKY = Color("9babb2")
const MIST = Color("7f708a")

func tile(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func courtyard(f):
	var pan = f.p.x-240
	tile(-10,-10,500,290,SKY)
	draw_set_transform(Vector2(roundf(-pan*0.025),0),0,Vector2(1.5,1.5))
	for i in 12:
		tile(-10,35+i*7,340,7,Color(SILVER,i*0.037))
	draw_circle(Vector2(159,68),22,Color(SILVER,0.6))
	for i in range(20):
		tile((i*71)%350-40,35+(i*13)%50,36+i%7*6,2+i%4,Color(SILVER,0.4))
	draw_set_transform(Vector2(roundf(-pan*0.065),0),0,Vector2(1.5,1.5))
	for i in range(14):
		var x = i*28-22
		var y = 88+(i*23)%34
		tile(x,y,29,74,MIST)
		tile(x+3,y-5,6,8,MIST)
		tile(x+18,y-5,6,8,MIST)
		for j in 3:
			tile(x+3+j*8,y+9,3,12,Color(STONE,0.36))
		if i%3==1:
			tile(x+4,y-21,15,24,MIST)
			for j in 8:
				tile(x+4+j,y-21-j*3,15-j*2,4,MIST)
			tile(x+11,y-52,1,20,MIST)
	tile(-20,84,360,68,Color(SKY,0.34))
	draw_set_transform(Vector2(roundf(-pan*0.13),0),0,Vector2(1.5,1.5))
	for x in [9,72,218,281]:
		var top = 35 if x in [72,218] else 60
		tile(x,top,30,155-top,STONE)
		tile(x-4,130,38,15,STONE)
		tile(x-4,130,38,2,MIST)
		tile(x+4,top-5,18,6,STONE)
		tile(x+6,top+16,18,54,MIST)
		for j in range(4):
			tile(x+6+j*5,top+16,3,55,STONE)
		for j in range(6):
			tile(x-2,top+j*19,34,2,SHADE)
		tile(x+1,top+4,3,126-top,MIST)
		tile(x+18,top+14,10,43,Color("694f62"))
		for j in 5:
			tile(x+18+j*2,top+56,2,2+(j*3)%7,Color("694f62"))
		tile(x+23,top+17,2,25,Color("966c6c"))
	for side in [-1,1]:
		for j in 20:
			var x = 160+side*(58-j*3)
			var y = 85-roundi(sqrt(j/20.0)*48)
			tile(x-5,y,10,13,STONE)
			tile(x-4,y+2,8,2,MIST)
			if j%2==0:
				tile(x-4,y,1,10,SHADE)
		for j in 44:
			var y = 48+roundi(19*sin(j*PI/43))
			tile(160+side*(14+j),y,2,2,STONE)
		for j in 5:
			tile(160+side*35,67+j*3,1,2,STONE)
		tile(157+side*35,82,7,4,STONE)
		tile(158+side*35,86,5,7,Color("966c6c"))
		tile(158+side*35,93,5,2,STONE)
	tile(155,34,10,16,STONE)
	tile(158,36,4,11,MIST)
	draw_set_transform(Vector2.ZERO,0,Vector2(1.5,1.5))
	for i in range(3):
		tile(0,139+i*5,320,5,STONE if i%2 else MIST)
	for i in range(35):
		tile(i*11%320,151-i%6,3+i%7,5,STONE)
	if f.boss.phase == 2:
		tile(0,24,320,130,Color(Color("6e2727"),0.32))
	tile(0,154,320,26,INK)
	for row in range(3):
		for i in range(22):
			var x = i*16-row%2*8
			var y = 154+row*9
			tile(x,y,15,8,STONE if row == 0 else SHADE)
			tile(x,y,15,1,Color("ab947a") if row == 0 else STONE)
			tile(x+3,y+3,i%6+1,2,SHADE if not row else INK)
	draw_set_transform(Vector2.ZERO)
	for ledge in f.cfg.ledges:
		var x = ledge[0]
		var w = ledge[1]-x
		tile(x,ledge[2],w,36,SHADE)
		tile(x,ledge[2],w,2,Color("ab947a"))
		tile(x+2,ledge[2]+3,w-4,4,STONE)
		for j in range(4):
			tile(x+4+j*14,ledge[2]+12,9,24,STONE)


	tile(-4,36,488,195,Color("c3dcef",0.67 if f.boss.phase==1 else 0.5))
	for foot in [f.p,f.b]:
		if foot.y>=f.cfg.floor:
			tile(foot.x-24,foot.y,48,2,Color(INK,0.7))
			tile(foot.x-12,foot.y+2,24,1,Color(INK,0.55))
	for i in 48:
		var x = posmod(i*137+floori(f.time*(0.45+i%3*0.24)),500)-10
		var y = 39+(i*71)%189+roundf(sin(i+f.time*0.04)*6)
		tile(x,y,1+i%3,1,Color(SILVER,0.54))

const Pose = preload("res://poses.gd")
const JADE = Color("65efd9")
var hero
var knight
@onready var glow = Node2D.new()
@onready var overlay = Node2D.new()
@onready var filter = ColorRect.new()

var lights = []
var soft = GradientTexture2D.new()

func light_pass():
	for args in lights:
		if args.size()==2:
			glow.draw_primitive(args[0],args[1],PackedVector2Array())
			continue
		if args[0] is String:
			glow.draw_texture_rect(soft,Rect2(args[1]-Vector2.ONE*args[2],Vector2.ONE*args[2]*2),false,args[3])
			continue
		if args[0] is PackedVector2Array:
			glow.draw_polyline(args[0],args[1],args[2])
		elif args.size()==3:
			glow.draw_circle(args[0],args[1],args[2])
		else:
			glow.draw_line(args[0],args[1],args[2],args[3])

func _ready():
	# One smooth round glow, reused for every flash.
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5,0.5)
	soft.fill_to = Vector2(1,0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.4),Color(1,1,1,0)])
	soft.gradient.offsets = PackedFloat32Array([0,0.4,1])
	glow.draw.connect(light_pass)
	overlay.draw.connect(foreground)
	glow.material = CanvasItemMaterial.new()
	glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(glow)
	filter.size = Vector2(480,270)
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter.material = ShaderMaterial.new()
	filter.material.shader = preload("res://mono.gdshader")
	add_child(filter)
	var sfx = preload("res://sfx.gd").new()
	add_child(sfx)
	if has_signal("sound_requested"):
		connect("sound_requested",sfx.cue)
	add_child(overlay)

func foreground():
	pass

func halo(at,c,r):
	for i in range(1,6):
		lights.append([at,roundf(i*r/5.0),Color(c,0.07)])

func streak(a,b,c,w):
	draw_line(a,b,c,w)
	lights.append([a,b,Color(c,0.16),w+5])
	lights.append([a,b,Color(c,0.09),w+11])

func particles(at,age,n,c,kind):
	for i in n:
		var ray = Vector2.RIGHT.rotated(i*TAU/n + 0.18)
		var speed = 1.8+i%3*0.76
		var p = at+ray*((12 if kind=="spark" else 6)+age*speed)
		match kind:
			"dust","slam":
				p = at+Vector2(ray.x*(age+3)*speed,-absf(ray.y)*age*0.85)
				brush.cloud(self,p,Vector2(1.5,1)*(10+age*0.48),c,0.62*maxf(0,1-age/19.0))
			"rust","hurt":
				p.y += age*age*0.1
				draw_line(p.round(),(p+ray*3).round(),c,1+i%3)
			"lightning":
				draw_polyline(PackedVector2Array([p,p+ray*4+ray.orthogonal()*3,p+ray*10]),c,1)
				halo(p,c,6)
			"ember":
				halo(p,c,4)
				tile(p.x,p.y,2,2,c)
			_:
				streak(p,p+ray*maxf(1,16-age*0.74),c,2 if i%3 else 1)

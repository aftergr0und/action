extends RefCounted

const WHITE = Color("f6fbff")
const GOLD = Color("ffd27a")
const FIRE = Color("ff8a3c")
const EMBER = Color("d8432b")

# A single feathered brush follows the skill path, with a narrow hot centre.
static var haze: Texture2D
static var silk: Texture2D

func _init():
	if haze: return
	var noise = FastNoiseLite.new()
	noise.frequency = 0.072
	noise.fractal_octaves = 4
	var mist = Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	var stroke = Image.create_empty(128,64,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var edge = 1-smoothstep(0.22,1,Vector2(x-48,y-48).length()/47.0)
			var n = clampf(0.52+noise.get_noise_2d(x,y)*0.88,0,1)
			mist.set_pixel(x,y,Color(WHITE,edge*n))
	for y in 64:
		for x in 128:
			var v = maxf(0,sin(PI*x/127.0))
			var d = absf(y-31.5)/(1+14*v)
			stroke.set_pixel(x,y,Color(WHITE,pow(v,0.45)*(0.66*exp(-d*d*6)+0.34*exp(-d*d*0.8))))
	haze = ImageTexture.create_from_image(mist)
	silk = ImageTexture.create_from_image(stroke)

func cloud(c,at,size,tone,alpha):
	c.draw_texture_rect(haze,Rect2(at-size*0.5,size),false,Color(tone,alpha))

func streak(c,a,b,width,tone,alpha=1.0):
	if width<0.4 or alpha<0.02 or a.distance_squared_to(b)<1: return
	var length_ = a.distance_to(b)
	c.draw_set_transform(a,(b-a).angle())
	c.draw_texture_rect(silk,Rect2(0,-width*2,length_,width*4),false,Color(tone,alpha))
	c.draw_texture_rect(silk,Rect2(0,-width*0.55,length_,width*1.1),false,Color(WHITE,alpha))
	c.draw_set_transform(Vector2.ZERO)
	if width>7: c.draw_line(a.lerp(b,0.23),a.lerp(b,0.81),Color(WHITE,0.86*alpha),1)

func ribbon(c,path,width,tone,hot,alpha):
	var last
	var count = path.size()-1
	for i in count+1:
		var t = float(i)/count
		var side = (path[mini(i+1,count)]-path[maxi(i-1,0)]).normalized().orthogonal()
		var span = side*width*pow(maxf(0,sin(t*PI)),0.72)*(1.1-0.45*t)
		var point = path[i]
		var row = [point-span,point-span*0.16,point,point+span*0.23,point+span]
		if i:
			var fade = alpha*minf(1,(1-t)*9)*minf(1,t*8)
			var colors = [Color(tone,0),Color(tone,fade*0.8),Color(hot,fade),Color(tone,fade*0.72),Color(tone,0)]
			for j in 4:
				c.draw_primitive(PackedVector2Array([last[j],row[j],row[j+1],last[j+1]]),PackedColorArray([colors[j],colors[j],colors[j+1],colors[j+1]]),PackedVector2Array())
		last = row

func arc(c,o,r,start,turn,head,tail,width,tone,alpha=1.0,tilt=0.0):
	if head-tail<0.03 or alpha<0.02: return
	var path = PackedVector2Array()
	var steps = maxi(12,ceili(absf(turn)*(head-tail)*9))
	# A cut swung by someone above the ground scrapes along it and never shows below.
	var low = c.f.cfg.floor+1 if "f" in c and o.y<c.f.cfg.floor else INF
	for i in steps+1:
		var a = start+turn*lerpf(tail,head,float(i)/steps)
		var p = o+(Vector2(cos(a),sin(a))*r).rotated(tilt)
		if p.y<=low: path.append(p)
	if path.size()<4: return
	ribbon(c,path,minf(width,absf(r.y)*0.8),tone,WHITE,alpha)
	c.draw_polyline(path.slice(path.size()/3),Color(WHITE,alpha*0.76),1)

func flame(c,foot,high,wide,t,alpha):
	if high<1: return
	var path = PackedVector2Array()
	for i in 13:
		var v = i/12.0
		var curl = sin(t-v*4.3)+0.37*sin(t*1.7-v*7)
		path.append(foot+Vector2(curl*wide*v*1.42,high*(0.03-v*1.03)))
	cloud(c,foot-Vector2(0,high*0.38),Vector2(wide*4,high*1.12),FIRE,alpha*0.75)
	ribbon(c,path,wide*1.9,EMBER,FIRE,alpha)
	ribbon(c,path.slice(0,8),wide*1.15,FIRE,Color("fff5ba"),alpha)

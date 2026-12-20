extends RefCounted

const COLORS = {"red":Color("e83b3b"), "purple":Color("a23be8"), "yellow":Color("fbe14d"),
	"blue":Color("4da6fb"), "green":Color("4de86b"), "white":Color.WHITE}

static func flash(left):
	return left == 9 or left == 8

static func star(canvas, point, color, size):
	canvas.draw_line(point - Vector2(size,0), point + Vector2(size,0), color)
	canvas.draw_line(point - Vector2(0,size), point + Vector2(0,size), color)
	canvas.draw_rect(Rect2(point - Vector2.ONE, Vector2(3,3)), color)

static func paint(canvas, kind, rect: Rect2, left, tip, tick):
	var c = COLORS[kind]
	var center = rect.get_center().round()
	if kind=="white_shot":
		canvas.draw_circle(center,6,COLORS.yellow)
		canvas.draw_circle(center,4,Color.WHITE)
		return
	if kind in ["yellow","blue"]:
		var radius = rect.size.x / 2
		center = center.clamp(Vector2(radius+1,37+radius),Vector2(479-radius,269-radius))
		canvas.draw_circle(center, radius + 1, Color.WHITE if kind == "yellow" else Color("2e222f"))
		canvas.draw_circle(center, radius, c)
		if kind == "yellow":
			star(canvas, center + Vector2(radius+2,-radius-2), Color.WHITE, 4 + int(tick / 5.0) % 3)
		return
	rect = rect.intersection(Rect2(0,36,480,234))
	if kind == "white" or (kind in ["red","purple"] and flash(left)):
		canvas.draw_rect(rect, Color.WHITE)
		star(canvas, tip.clamp(Vector2(7,43),Vector2(472,262)), Color.WHITE, 7)
		return
	canvas.draw_rect(rect, Color(c, 0.4))
	if kind == "red":
		canvas.draw_rect(rect, c, false, 1)
	elif kind == "purple":
		for x in range(-int(rect.size.y), int(rect.size.x), 6):
			var a = maxf(0,-x)
			var z = minf(rect.size.y,rect.size.x-x)
			canvas.draw_line(rect.position + Vector2(x+a,a), rect.position + Vector2(x+z,z), c)
	elif kind == "green":
		for x in range(int(rect.size.x)):
			canvas.draw_rect(Rect2(rect.position.x+x, center.y+roundf(sin((x+tick)*0.45)*2),1,2), c)

# Ground and sky hazards: a marker while they warn, the real thing while they hurt.
static func zone(canvas,item,tick):
	var c = COLORS[item.data.color]
	var r = item.rect
	if item.data.color=="green":
		if item.warn:
			canvas.draw_rect(Rect2(r.position.x,r.end.y-3,r.size.x,3),Color(c,0.35+0.3*absf(sin(tick*0.2))))
			canvas.draw_rect(Rect2(r.position.x,r.position.y,r.size.x,r.size.y),Color(c,0.7),false,1)
		else:
			paint(canvas,"green",r,0,Vector2.ZERO,tick)
			for i in int(r.size.x/14):
				var y = posmod(tick*0.6+i*17,26)
				canvas.draw_rect(Rect2(roundf(r.position.x+i*14+5*sin(tick*0.05+i)),roundf(r.end.y-y),2,2),Color(c,1-y/26.0))
		return
	if item.has("drop"):
		var x = r.get_center().x
		canvas.draw_line(Vector2(x,40),Vector2(x,r.end.y),Color(c,0.18+0.2*(1-float(item.warn)/item.total)),3)
		canvas.draw_arc(Vector2(x,r.end.y-2),9-5.0*item.warn/item.total,PI,TAU,10,c,2)
		canvas.draw_rect(Rect2(x-9,r.end.y-1,18,2),c)
		return
	if item.warn:
		var near = flash(item.warn)
		canvas.draw_rect(r,Color(Color.WHITE if near else c,0.75 if near else 0.14+0.16*(1-float(item.warn)/item.total)))
		canvas.draw_line(r.position,Vector2(r.position.x,r.end.y),c)
		canvas.draw_line(Vector2(r.end.x,r.position.y),r.end,c)
		for i in 3:
			var y = r.end.y-4-i*6
			canvas.draw_line(Vector2(r.position.x+3,y-4),Vector2(r.get_center().x,y),c)
			canvas.draw_line(Vector2(r.end.x-3,y-4),Vector2(r.get_center().x,y),c)
		return
	var points = PackedVector2Array()
	var steps = maxi(2,int(r.size.y/18))
	for i in steps+1:
		points.append(Vector2(r.get_center().x+sin(i*9.1+tick*1.7)*r.size.x*0.3*(1 if i<steps else 0),r.position.y+r.size.y*i/steps).round())
	canvas.draw_rect(r,Color(c,0.25))
	canvas.draw_polyline(points,c,7)
	canvas.draw_polyline(points,Color.WHITE,3)
	canvas.draw_rect(Rect2(r.position.x,r.end.y-3,r.size.x,3),Color.WHITE)

# A round blast: the disc fills as the moment comes closer.
static func circle(canvas,at,r,warn,total,tick):
	var c = Color.WHITE if warn and flash(warn) else COLORS.purple
	if not warn:
		return
	var ready = 1-float(warn)/total
	canvas.draw_circle(at,r,Color(c,0.2))
	canvas.draw_circle(at,r*ready,Color(c,0.28))
	for x in range(-int(r),int(r),7):
		var half = sqrt(r*r-x*x)
		canvas.draw_line(at+Vector2(x,-half),at+Vector2(x,-half).lerp(Vector2(x,half),0.18),Color(c,0.7))
		canvas.draw_line(at+Vector2(x,half),at+Vector2(x,half).lerp(Vector2(x,-half),0.18),Color(c,0.7))
	canvas.draw_arc(at,r,0,TAU,56,c,2)
	canvas.draw_arc(at,r*ready,0,TAU,48,Color(c,0.8),1)
	canvas.draw_arc(at,r+3,tick*0.05,tick*0.05+1.2,12,c,2)

# The floor splits where something is about to come up or run along.
static func crack(canvas,from,to,y,ready,kind,warn):
	var c = Color.WHITE if flash(warn) else COLORS[kind]
	var end = lerpf(from,to,ready)
	var points = PackedVector2Array([Vector2(from,y)])
	var n = maxi(2,int(absf(end-from)/9))
	for i in range(1,n+1):
		points.append(Vector2(lerpf(from,end,float(i)/n),y+[0,3,-2,4,1][i%5]).round())
	canvas.draw_polyline(points,Color("181d30"),6)
	canvas.draw_polyline(points,c,3)
	for i in range(1,n,2):
		canvas.draw_line(points[i],points[i]+Vector2(0,-4-(i*7)%8),Color(c,0.6),1)

static func lane(canvas,a,b,width,warn,ready):
	var c = Color.WHITE if flash(warn) else COLORS.purple
	var side = (b-a).normalized().orthogonal()*width/2
	canvas.draw_colored_polygon(PackedVector2Array([a+side,b+side,b-side,a-side]),Color(c,0.16+0.2*ready))
	canvas.draw_line(a+side,b+side,c)
	canvas.draw_line(a-side,b-side,c)
	var length = a.distance_to(b)
	for i in range(0,int(length),14):
		var p = a.lerp(b,i/length)
		canvas.draw_line(p-side,p+side+(b-a).normalized()*8,Color(c,0.6))

static func dotted(canvas,points,kind,tick):
	var c = COLORS[kind]
	for i in range(0,points.size()-3,6):
		if (i/6+tick/3)%4:
			canvas.draw_line(points[i],points[i+3],Color(c,0.9*(1-float(i)/points.size())+0.1),1)

static func beam(canvas,from,to,angle,warn,ready,tick,thick):
	var c = COLORS.blue
	if warn:
		# A thin line first, with an arrow for the way it will turn.
		canvas.draw_line(from,to,Color.WHITE if flash(warn) else Color(c,0.35+0.5*ready),1 if not flash(warn) else 3)
		var way = 1 if angle<PI/2 else -1
		canvas.draw_arc(from,46,angle,angle+way*1.1*ready,16,c,2)
		star(canvas,from+Vector2.RIGHT.rotated(angle+way*1.1*ready)*46,c,3)
		return
	var pulse = 1+0.18*sin(tick*0.9)
	canvas.draw_line(from,to,Color("2e222f"),thick+4)
	canvas.draw_line(from,to,c,thick*pulse+1)
	canvas.draw_line(from,to,Color.WHITE,maxf(2,thick*0.4))

static func links(canvas,a,b,kind,tick):
	var n = maxi(2,int(a.distance_to(b)/8))
	for i in n:
		var p = a.lerp(b,(i+0.5)/n)+Vector2(0,sin(i*0.8+tick*0.2)*2+sin(PI*i/n)*10)
		canvas.draw_rect(Rect2((p-Vector2(3,2)).round(),Vector2(6,4) if i%2 else Vector2(3,5)),Color("181d30"))
		canvas.draw_rect(Rect2((p-Vector2(2,1)).round(),Vector2(4,2) if i%2 else Vector2(1,3)),COLORS[kind])

static func crumble(canvas,ledge,ready,tick):
	var shake_ = roundf(sin(tick*1.9)*2*ready)
	canvas.draw_rect(Rect2(ledge[0]+shake_,ledge[2]-1,ledge[1]-ledge[0],3),Color(COLORS.green,0.5+0.5*ready))
	for i in 7:
		var x = lerpf(ledge[0]+6,ledge[1]-6,i/6.0)
		canvas.draw_line(Vector2(x,ledge[2]),Vector2(x+3*(i%3-1),ledge[2]+8*ready),Color("181d30"),2)
		canvas.draw_rect(Rect2(x+shake_,ledge[2]+8+posmod(tick*2+i*9,30),2,2),Color("ab947a"))

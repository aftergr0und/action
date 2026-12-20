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

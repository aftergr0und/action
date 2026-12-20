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

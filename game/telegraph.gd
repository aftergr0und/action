extends RefCounted

static var brush = preload("res://fx_brush.gd").new()

const COLORS = {"red":Color("e83b3b"), "purple":Color("a23be8"), "yellow":Color("fbe14d"),
	"blue":Color("4da6fb"), "green":Color("4de86b"), "white":Color.WHITE}

static func flash(left):
	return left == 9 or left == 8

static func star(canvas, point, color, size):
	canvas.draw_line(point - Vector2(size,0), point + Vector2(size,0), color)
	canvas.draw_line(point - Vector2(0,size), point + Vector2(0,size), color)
	canvas.draw_rect(Rect2(point - Vector2.ONE, Vector2(3,3)), color)

static func paint(canvas, kind, rect: Rect2, left, tip, tick, ready=1.0, from=null):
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
		canvas.draw_rect(rect, Color(1,1,1,0.72))
		canvas.draw_rect(rect, Color.WHITE, false, 2)
		star(canvas, tip.clamp(Vector2(7,43),Vector2(472,262)), Color.WHITE, 7)
		return
	# The warned area fills from the attacker's side; full means now.
	# Unfilled part stays faint so the growing fill reads at a glance.
	canvas.draw_rect(rect, Color(c, 0.62 if ready>=1 else 0.12))
	if ready<1:
		var grown = rect
		grown.size.x = roundf(rect.size.x*ready)
		var lead = 1.0 # +1: front edge on the right, -1: on the left
		if from!=null and from>=rect.end.x-4:
			grown.position.x = rect.end.x-grown.size.x
			lead = -1.0
		elif from!=null and from>rect.position.x+4:
			grown.position.x = lerpf(clampf(from,rect.position.x,rect.end.x),rect.position.x,ready)
		# Fill brightens as the hit nears, with a bright moving front edge.
		canvas.draw_rect(grown, Color(c, 0.38 + 0.22*ready))
		if grown.size.x >= 1:
			var ex = grown.end.x-2 if lead > 0 else grown.position.x
			canvas.draw_rect(Rect2(ex, rect.position.y, 2, rect.size.y), Color(c.lightened(0.55), 0.95))
			if grown.position.x > rect.position.x + 1 and grown.end.x < rect.end.x - 1:
				var bx = grown.position.x if lead > 0 else grown.end.x-2
				canvas.draw_rect(Rect2(bx, rect.position.y, 2, rect.size.y), Color(c.lightened(0.55), 0.95))
		# Dashed outline marks the full reach while it fills.
		for x in range(int(rect.position.x), int(rect.end.x), 6):
			canvas.draw_rect(Rect2(x, rect.position.y, 3, 1), Color(c, 0.9))
			canvas.draw_rect(Rect2(x, rect.end.y-1, 3, 1), Color(c, 0.9))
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
			if item.data.get("look","")=="shadow":
				# Hands of shadow reach out of the pool.
				for i in int(r.size.x/9):
					var root = Vector2(r.position.x+5+i*9,r.end.y)
					var high = 9+7*sin(tick*0.09+i*1.9)
					canvas.draw_line(root,root+Vector2(3*sin(tick*0.12+i),-high),Color("241f45",0.9),4)
					canvas.draw_line(root,root+Vector2(3*sin(tick*0.12+i),-high),Color(c,0.8),1)
			if item.data.get("look","")=="steam":
				# Thick jets from the grating, tinted with the warning green.
				for i in 16:
					var age_ = posmod(tick*3+i*23,60)/60.0
					brush.cloud(canvas,Vector2(r.position.x+r.size.x*(0.12+0.76*fposmod(i*0.37,1))+4*sin(tick*0.1+i),r.end.y-r.size.y*age_),Vector2(1,1.4)*(13+27*age_),c.lerp(Color.WHITE,0.55),0.7*(1-age_))
		return
	if item.has("drop"):
		var x = r.get_center().x
		canvas.draw_line(Vector2(x,40),Vector2(x,r.end.y),Color(c,0.18+0.2*(1-float(item.warn)/item.total)),3)
		canvas.draw_arc(Vector2(x,r.end.y-2),9-5.0*item.warn/item.total,PI,TAU,10,c,2)
		canvas.draw_rect(Rect2(x-9,r.end.y-1,18,2),c)
		return
	if item.warn and item.data.get("look","")=="current":
		paint(canvas,"purple",r,item.warn,Vector2(240,r.position.y),tick,1-float(item.warn)/item.total,r.position.x)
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
	var age = item.get("life",0)
	match item.data.get("look","bolt"):
		"net":
			preload("res://marionetta_fx.gd").mesh(canvas,r,c,tick,age)
			return
		"ice":
			preload("res://nidgran_fx.gd").spikes(canvas,r,c,age)
			return
		"beam":
			preload("res://astra_fx.gd").beam(canvas,r,c,8-age)
			return
		"echo": return
		"bolt" when item.data.color=="red":
			# The same cut once more, thinner than the first.
			for i in 3:
				var y = r.position.y+r.size.y*(0.3+0.2*i)
				brush.streak(canvas,Vector2(r.position.x,y+8),Vector2(r.end.x,y-8),12-i*3,c.lerp(Color.WHITE,i*0.4),0.9)
			return
		"blade":
			var up = 1-0.5*float(maxi(0,4-age))/4
			for i in 3:
				var x = r.position.x+4+i*8
				var high = r.size.y*[0.75,1.0,0.65][i]*up
				var lean = (i-1)*4
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-5,r.end.y),Vector2(x+lean,r.end.y-high-3),Vector2(x+5,r.end.y)]),Color("2e222f"))
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-3,r.end.y),Vector2(x+lean,r.end.y-high),Vector2(x+3,r.end.y)]),c)
				brush.streak(canvas,Vector2(x,r.end.y),Vector2(x+lean,r.end.y-high),7,c)
				canvas.draw_line(Vector2(x,r.end.y),Vector2(x+lean,r.end.y-high),Color.WHITE)
			return
		"flame":
			# Three tongues of fire, each a wavering spire.
			var rise = minf(1,age/5.0+0.3)
			for k in [[0.62,1.0,Color("2e222f",0.7)],[0.52,0.96,c],[0.34,0.74,c.lerp(Color.WHITE,0.55)],[0.17,0.5,Color.WHITE]]:
				var left_ = PackedVector2Array()
				var right_ = PackedVector2Array()
				for i in 13:
					var u = i/12.0
					var bend = sin(tick*0.45-u*7.0)*5.0*u+sin(tick*0.8-u*13.0)*2.0*u
					var half = maxf(0.6,r.size.x*k[0]*pow(1-u,0.6)*(1+0.22*sin(tick*0.6-u*11.0)))
					var mid = Vector2(r.get_center().x+bend,r.end.y-r.size.y*k[1]*rise*u)
					left_.append(mid-Vector2(half,0))
					right_.append(mid+Vector2(half,0))
				for i in 12:
					canvas.draw_primitive(PackedVector2Array([left_[i],right_[i],right_[i+1],left_[i+1]]),PackedColorArray([Color(k[2],0.28),Color(k[2],0.28),k[2],k[2]]),PackedVector2Array())
			return
		"current":
			canvas.draw_rect(r,Color(c,0.5))
			for k in 2:
				var line = PackedVector2Array()
				for i in 41:
					line.append(Vector2(r.position.x+i*12,r.get_center().y+sin(i*7.3+tick*2.1+k*2)*r.size.y*0.5).round())
				canvas.draw_polyline(line,Color.WHITE if k else c.lerp(Color.WHITE,0.4),2)
			return
	var points = PackedVector2Array()
	var steps = maxi(2,int(r.size.y/18))
	for i in steps+1:
		points.append(Vector2(r.get_center().x+sin(i*9.1+tick*1.7)*r.size.x*0.3*(1 if i<steps else 0),r.position.y+r.size.y*i/steps).round())
	canvas.draw_rect(r,Color(c,0.25))
	brush.ribbon(canvas,points,10,c,Color.WHITE,0.68)
	canvas.draw_polyline(points,c,5)
	canvas.draw_polyline(points,Color.WHITE,3)
	for i in range(1,points.size()-1,2):
		var way = 1 if (i+tick/2)%2 else -1
		canvas.draw_polyline(PackedVector2Array([points[i],points[i]+Vector2(way*9,7),points[i]+Vector2(way*13,16)]),c.lerp(Color.WHITE,0.5),1)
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
	# Two strands of light twist around the ray.
	var along = (to-from).normalized()
	for k in 2:
		var strand = PackedVector2Array()
		for i in 44:
			strand.append(from+along*i*12+along.orthogonal()*sin(i*0.9-tick*0.7+k*PI)*(thick*0.5+3))
		canvas.draw_polyline(strand,Color(c.lerp(Color.WHITE,0.5),0.8),1)
	canvas.draw_circle(from,thick*0.75*pulse+2,c)
	canvas.draw_circle(from,thick*0.5*pulse,Color.WHITE)
	for i in 4:
		var ray = Vector2.RIGHT.rotated(tick*0.12+i*PI/2)
		canvas.draw_line(from+ray*thick,from+ray*(thick+5*pulse),Color.WHITE)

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

# Shots keep their warning colour and shape; the tail shows where they came from.
static func shot(canvas,item,tick):
	var mine = item.get("mine",false)
	var at = item.rect.get_center()
	var v = item.velocity
	var kind = "white" if mine else item.data.color
	var c = COLORS.yellow if mine else COLORS[kind]
	var r = minf(item.rect.size.x,item.rect.size.y)/2
	var look = item.data.get("look","lantern")
	var dark = Color("2e222f")
	var dir = v.normalized()
	if look=="lantern" or look=="orb":
		for i in range(5,0,-1):
			var p = at-v*i*1.5+dir.orthogonal()*sin(tick*0.5+i*1.1)*i*0.45
			brush.cloud(canvas,p,Vector2.ONE*r*(3-i*0.4),c,0.58-i*0.09)
	match look:
		"dart":
			canvas.draw_line(at-dir*9,at+dir*5,dark,4)
			canvas.draw_line(at-dir*8,at+dir*4,Color(item.data.tint),2)
			canvas.draw_line(at,at+dir*4,Color.WHITE,1)
		"wave":
			var f = signf(v.x)
			for k in [[3.0,dark],[0.0,c],[-4.0,Color.WHITE]]:
				var front = []
				var rear = []
				for i in 9:
					var u = i/8.0*2-1
					var y = u*(item.rect.size.y/2+k[0])
					front.append(at+Vector2(f*(9-16*u*u+k[0]*0.6),y))
					rear.append(at+Vector2(f*(0-8*u*u-k[0]*0.8),y))
				for i in 8:
					canvas.draw_primitive(PackedVector2Array([front[i],front[i+1],rear[i+1],rear[i]]),PackedColorArray([k[1],k[1],k[1],k[1]]),PackedVector2Array())
			for i in 5:
				var y = at.y+(i-2)*9
				canvas.draw_line(Vector2(at.x-f*8,y),Vector2(at.x-f*(20+(i*13+tick*3)%18),y),Color(c,0.6))
		"rift":
			var f = signf(v.x)
			for i in 5:
				var x = at.x-f*(i*11-8)
				var high = (26-i*5)*(0.7+0.3*absf(sin(tick*0.9+i*2)))
				var y = item.rect.end.y+1
				brush.cloud(canvas,Vector2(x,y-high*0.25),Vector2(24,high*1.5),c,0.6)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-7,y),Vector2(x+f*5,y-high-3),Vector2(x+7,y)]),dark)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-5,y),Vector2(x+f*4,y-high),Vector2(x+4,y)]),c if i else c.lerp(Color.WHITE,0.4))
		"sword","scythe":
			var spin = Vector2.RIGHT.rotated(tick*0.75*signf(v.x+0.01))
			for i in 4:
				var old = spin.rotated(-i*0.4*signf(v.x+0.01))
				canvas.draw_line(at-old*(20 if i else 21),at+old*21,Color(c,0.4-i*0.09),5)
			canvas.draw_line(at-spin*19,at+spin*21,dark,6)
			canvas.draw_line(at-spin*19,at+spin*21,c,4)
			canvas.draw_line(at-spin*10,at+spin*20,Color("eef4f2"),2)
			if look=="scythe":
				var hook = PackedVector2Array()
				for i in 8:
					hook.append(at+spin*20+(Vector2.RIGHT.rotated(i*0.32)*18-Vector2(18,0)).rotated(spin.angle()+PI/2))
				canvas.draw_polyline(hook,dark,6)
				canvas.draw_polyline(hook,Color("f2e2a0"),3)
			canvas.draw_arc(at,23,tick*0.75,tick*0.75+2.0,12,c,1)
		"gear":
			var FX = preload("res://orgon_fx.gd")
			var turn = at.x/r
			for i in 3: canvas.draw_line(at-Vector2(v.x*(5+i*4),-r+3+i*7),at-Vector2(v.x*(8+i*4),-r+3+i*7),Color(c,0.7),2)
			FX.cog(canvas,at,r+2,9,turn,dark)
			FX.cog(canvas,at,r,9,turn,c)
			FX.cog(canvas,at,r*0.62,9,-turn,c.lerp(Color.WHITE,0.5),0.4)
		"dune","acid","stone":
			preload("res://karsha_fx.gd").flying(canvas,item,tick,c)
			if kind=="yellow": star(canvas,at+Vector2(r+2,-r-2),Color.WHITE,4+int(tick/5.0)%3)
		"ball","bomb","lamp","needle":
			preload("res://marionetta_fx.gd").flying(canvas,item,tick,c)
			if kind=="yellow": star(canvas,at+Vector2(r+2,-r-2),Color.WHITE,4+int(tick/5.0)%3)
		"moon": preload("res://serin_fx.gd").flying(canvas,at,v,item.rect.size.y,tick,c)
		"icicle","shard","frost","snow","comet","planet","star","arrow":
			(preload("res://shade_fx.gd") if look=="arrow" else preload("res://astra_fx.gd") if look in ["comet","planet","star"] else preload("res://nidgran_fx.gd")).flying(canvas,item,tick,c)
			if kind=="yellow": star(canvas,at+Vector2(r+2,-r-2),Color.WHITE,4+int(tick/5.0)%3)
		"petal":
			var spin_ = tick*0.13+at.x
			for k in [[8.5,dark],[7.0,c],[4.0,Color("ffd9e8")]]:
				for n in 5: canvas.draw_circle(at+Vector2.RIGHT.rotated(spin_+n*TAU/5)*k[0]*0.55,k[0]*0.46,k[1])
			canvas.draw_circle(at,1.5,Color.WHITE)
			for i in 3: canvas.draw_rect(Rect2((at+Vector2(4*sin(tick*0.2+i*2),-10-i*7)).round(),Vector2(2,2)),Color(c,0.7-i*0.2))
		"weight":
			canvas.draw_circle(at,r+3,dark)
			canvas.draw_circle(at,r+1,c)
			canvas.draw_circle(at,r*0.5,Color.WHITE)
			brush.streak(canvas,at-v*7,at-v,r,c,0.6)
		"missile":
			var side = dir.orthogonal()
			for i in range(5,0,-1): brush.cloud(canvas,at-dir*(r+i*5)+side*sin(tick*0.6+i)*2,Vector2.ONE*(7+i*2),Color("e0e8e5"),0.64-i*0.1)
			for k in [[r+2.5,dark],[r,c]]:
				canvas.draw_colored_polygon(PackedVector2Array([at+dir*(k[0]+5),at+dir*2+side*k[0]*0.75,at-dir*k[0]+side*k[0]*0.75,at-dir*(k[0]+3)+side*k[0]*1.2,at-dir*(k[0]+3)-side*k[0]*1.2,at-dir*k[0]-side*k[0]*0.75,at+dir*2-side*k[0]*0.75]),k[1])
			canvas.draw_line(at-dir*r*0.6,at+dir*r,Color.WHITE,2)
			if kind=="yellow": star(canvas,at+Vector2(r+2,-r-2),Color.WHITE,4+int(tick/5.0)%3)
		_:
			if mine:
				canvas.draw_circle(at,6,c)
				canvas.draw_circle(at,4,Color.WHITE)
				return
			paint(canvas,kind,item.rect,0,Vector2.ZERO,tick)
			if at.x<r or at.x>480-r:
				return
			# A bright heart with a flickering flame keeps it alive.
			canvas.draw_circle(at,maxf(1,r*0.5),c.lerp(Color.WHITE,0.65))
			canvas.draw_rect(Rect2((at-dir*r*0.4).round()+Vector2(-1,-r-1-(tick/3+int(at.x))%3),Vector2(2,3)),c.lerp(Color.WHITE,0.4))
			if look=="orb":
				for i in 3:
					var ray = Vector2.RIGHT.rotated(tick*0.4+i*2.1)
					canvas.draw_polyline(PackedVector2Array([at+ray*r*0.5,at+ray.rotated(0.5)*r,at+ray*(r+5)]),Color.WHITE,1)
			if item.has("delay"):
				canvas.draw_arc(at,r+2+item.delay*0.3,0,TAU,20,Color(c,0.8),1)

extends Node2D

const HERO = preload("res://assets/hero.png")
const KNIGHT = preload("res://assets/knight.png")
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
	tile(0,0,320,180,SKY)
	for i in range(20):
		tile((i*71)%350-40,35+(i*13)%50,36+i%7*6,2+i%4,Color(SILVER,0.4))
	for i in range(13):
		var x = i*28-10
		var y = 88+(i*23)%34
		tile(x,y,29,74,MIST)
		tile(x+3,y-5,6,8,MIST)
	for x in [9,72,218,281]:
		var top = 35 if x in [72,218] else 60
		tile(x,top,30,120,STONE)
		tile(x+4,top-5,18,6,STONE)
		tile(x+6,top+16,18,54,MIST)
		for j in range(4):
			tile(x+6+j*5,top+16,3,55,STONE)
		for j in range(6):
			tile(x-2,top+j*19,34,2,SHADE)
		tile(x+1,top+4,3,110,MIST)
		tile(x+20,top+14,8,41,Color("694f62"))
		tile(x+23,top+17,2,25,Color("966c6c"))
	for j in range(11):
		tile(99+j*5,66-j*3,6,9,STONE)
		tile(215-j*5,66-j*3,6,9,STONE)
	for i in range(3):
		tile(0,139+i*5,320,5,STONE if i%2 else MIST)
	for i in range(35):
		tile(i*11%320,151-i%6,3+i%7,5,STONE)
	if f.boss.phase == 2:
		tile(0,28,320,130,Color(Color("6e2727"),0.32))
	tile(0,f.cfg.floor,320,26,INK)
	for row in range(3):
		for i in range(22):
			var x = i*16-row%2*8
			var y = f.cfg.floor+row*9
			tile(x,y,15,8,STONE if row == 0 else SHADE)
			tile(x,y,15,1,Color("ab947a") if row == 0 else STONE)
			tile(x+3,y+3,i%6+1,2,SHADE if not row else INK)
	for ledge in f.cfg.ledges:
		var x = ledge[0]
		var w = ledge[1]-x
		tile(x,ledge[2],w,24,SHADE)
		tile(x,ledge[2],w,2,Color("ab947a"))
		tile(x+2,ledge[2]+3,w-4,4,STONE)
		for j in range(4):
			tile(x+4+j*9,ledge[2]+9,6,15,STONE)

func blade(hand, tip, width):
	draw_line(hand,tip,INK,width+2)
	draw_line(hand,tip,SKY,width)
	draw_line(hand,tip,SILVER,1)
	draw_rect(Rect2(hand-Vector2(2,2),Vector2(5,5)),GOLD)

func actor(texture, pos, face, clock, walking, hurt, death, kneel, tint):
	var big = texture == KNIGHT
	var h = texture.get_height()
	var x = -15 if big else -8
	var bob = [0,-1,-2,-1][int(clock/10.0)%4]
	var stride = 0
	if walking:
		var frame = int(clock/4.0)%6
		stride = [-2,-1,1,2,1,-1][frame]
		bob = [0,-1,0,0,-1,0][frame]
	if hurt:
		bob = 2 if hurt > 4 else 1
		x -= bob
	if kneel:
		bob = 11 if big else 4
	if death:
		bob = int(h * [0.12,0.35,0.63,0.86][death-1])
	draw_set_transform(pos.round(),0,Vector2(face,1))
	var legs = 10 if big else 5
	var split = h - legs
	if bob >= legs:
		draw_texture_rect_region(texture,Rect2(x,bob-h,32,h-bob),Rect2(0,0,32,h-bob),tint)
		return
	draw_texture_rect_region(texture,Rect2(x,bob-h,32,split),Rect2(0,0,32,split),tint)
	var mid = -x
	draw_texture_rect_region(texture,Rect2(x-stride,-legs+bob,mid,legs-bob),Rect2(0,split,mid,legs),tint)
	draw_texture_rect_region(texture,Rect2(stride,-legs+bob,mid,legs-bob),Rect2(mid,split,mid,legs),tint)

func garon(f, walking, death, blink):
	var g = f.boss
	var tip = Vector2(28,-35)
	if g.intro or g.warn or g.roar:
		tip = Vector2(10,-65)
		if g.warn and g.warn > g.duration * 0.75:
			tip = Vector2(25,-53)
	elif g.active or g.hitbox.has_area():
		tip = Vector2(45,-14)
	elif g.gap or g.stun or g.reel:
		tip = Vector2(28,-2)
	actor(KNIGHT,f.b,g.face,f.time+g.intro,walking,g.reel,death,g.stun,Color(5,5,5) if blink else Color.WHITE)
	if not death:
		var y = -29 if not g.stun else -18
		blade(Vector2(6,y+5),tip,4)
		tile(7,y,15,22,INK)
		tile(8,y+1,13,18,RUST)
		tile(9,y+2,11,16,SHADE)
		tile(13,y+1,3,19,Color("ab947a"))
		tile(10,y+7,9,3,Color("ab947a"))
		tile(13,y+7,3,3,RUST)
	draw_set_transform(Vector2.ZERO)
	return f.b+Vector2(tip.x*g.face,tip.y)

func swordsman(f, walking, death, hurt):
	var w = f.weapon
	var facing = w.facing if w.move != "" else f.face
	var tint = Color.WHITE
	if hurt or (f.time < f.immune_until and f.time%6 < 3):
		tint = Color(2,0.45,0.35)
	actor(HERO,f.p,facing,f.time,walking,hurt,death,f.miss_until > f.time or f.time-f.roll_at < f.cfg.roll,tint)
	if not death:
		var tip = Vector2(19,-19)
		if f.guard >= 0 or w.stance_until > f.time:
			tip = Vector2(8,-30)
		elif w.box.has_area():
			tip = Vector2(w.stats.reach,-30 if w.move == "upper" else -8)
		elif w.charging or (w.move != "" and w.age <= w.stats.wind):
			tip = Vector2(-18,-6)
		elif w.move != "":
			tip = Vector2(19,-2)
		blade(Vector2(4,-10),tip,1)
	draw_set_transform(Vector2.ZERO)
	if w.box.has_area() and w.move in ["draw","charged","flash","counter"]:
		var length = w.stats.travel * w.age / (w.stats.wind+w.stats.active)
		draw_line(f.p-Vector2(length*facing,8),f.p+Vector2(w.stats.reach*facing,-14),SILVER,2)

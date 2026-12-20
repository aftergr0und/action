extends "res://training.gd"
# The night camp between fights. Walking only, except around the training dummy.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const PLACES = [[164,"룬 제단","altar"],[218,"대장간","forge"],[312,"강화 모루","anvil"],[362,"장비 거치대","rack"],[436,"보스의 문","door"]]
const ZONE = 128
const NIGHT = [Color("1d2136"),Color("2a3049"),Color("3a4159"),Color("525a6e")]
var menu = null
var music
# The key that closed a menu must not also act on the camp.
var quiet := 0
var portraits := []
static var spot := 264.0

class Straw extends "res://training.gd".Dummy:
	func scenery(canvas,fight):
		canvas.camp(fight)

func _init():
	super()
	fresh_fight()
	f.p.x = spot

func fresh_fight():
	L.sync()
	f = Fight.new(L.equipped())
	f.boss = Straw.new()
	f.cfg.ledges = []
	f.b = Vector2(52,f.cfg.floor)
	f.boss.face = 1
	L.suit_up(f)
	# Two practice casts are local to the dummy and never enter a stage.
	var practice = preload("res://run.gd").new()
	practice.slot = L.slot
	practice.ranks[0] = 1
	practice.active = 0
	practice.elements = {0:{"grade":1,"nodes":[1]},2:{"grade":1,"nodes":[1]}}
	practice.equipped = [[0,1],[2,1]]
	practice.apply(f)

func _ready():
	super()
	music = preload("res://music.gd").new()
	add_child(music)
	music.tune(theme())

func theme():
	return "camp"

func volumes():
	music.level()
	for child in get_children():
		if child.has_method("cue"):
			child.level()

# New equipment shows at once on the hero and the dummy numbers.
func refit():
	var at = f.p
	var face = f.face
	fresh_fight()
	f.p = at
	f.face = face
	hero = null
	reset()

func look():
	return P.data.equipped

func reset():
	total = 0
	recent = 0
	elapsed = 0
	log_hits.clear()

func leave(scene):
	spot = f.p.x
	get_tree().change_scene_to_file("res://"+scene+".tscn")

func near():
	for place in PLACES:
		if absf(f.p.x-place[0])<24:
			return place
	return []

func _unhandled_key_input(event):
	if not menu or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	go(menu.key(event.physical_keycode if event.physical_keycode else event.keycode))

func go(answer):
	match answer:
		"close":
			menu = null
			quiet = 2
		"battle":
			L.go = true
			leave("arena")
		"hub","title": leave(answer)
		"quit": get_tree().quit()
	queue_redraw()

func _physics_process(_delta):
	if menu:
		f.time += 1
		queue_redraw()
		return
	if quiet:
		quiet -= 1
		return
	if Input.is_action_just_pressed("pause"):
		menu = Menus.new(self,"pause")
		return
	var held := {}
	for action in ["left","right","down"]:
		if Input.is_action_pressed(action):
			held[action] = true
	for action in ["jump","parry","dodge","light","heavy","skill"]:
		if Input.is_action_just_pressed(action):
			pending[action] = true
	if Input.is_action_pressed("light"):
		held.repeat_light = true
	if Input.is_action_pressed("heavy"):
		held.held = true
	if f.p.x<ZONE:
		for action in ["element1","element2"]:
			if Input.is_action_just_pressed(action): pending[action] = true
		if Input.is_action_just_pressed("potion"):
			reset()
	elif near() and Input.is_action_just_pressed("interact"):
		menu = Menus.new(self,near()[2])
		sound_requested.emit("menu_ok")
		return
	f.aim = get_viewport().get_mouse_position()
	walk(held)

# Outside the dummy's corner only walking gets through.
func walk(held):
	if f.p.x>=ZONE:
		pending.clear()
		for action in held.keys():
			if not action in ["left","right"]:
				held.erase(action)
	advance_frame(held)

func camp(_f):
	var t = f.time
	var pan = f.p.x-240
	for i in 14:
		tile(-10,i*20,500,20,NIGHT[0].lerp(NIGHT[2],i/13.0))
	for i in 60:
		tile(roundf((i*113)%480-pan*0.01),8+(i*67)%110,1,1,Color("dfe5ea",0.35+0.35*sin(t*0.03+i*1.7)))
	draw_circle(Vector2(96-pan*0.015,52),17,Color("d6d9cf"))
	draw_circle(Vector2(103-pan*0.015,48),15,NIGHT[0].lerp(NIGHT[2],0.2))
	for i in 16:
		var x = roundf(i*36-40-pan*0.04)
		var h = 26+(i*29)%40
		tile(x,186-h,22,h+20,NIGHT[2])
		tile(x+3,180-h,5,7,NIGHT[2])
		tile(x+14,180-h,5,7,NIGHT[2])
	for i in 19:
		var x = roundf(i*29-30-pan*0.09)
		var h = 44+(i*17)%30
		for j in 5:
			var w = 6+j*5
			draw_colored_polygon(PackedVector2Array([Vector2(x,204-h+j*9),Vector2(x+w,218-h+j*11),Vector2(x-w,218-h+j*11)]),NIGHT[1])
		tile(x-1,200,3,32,NIGHT[1])
	tile(-10,206,500,30,NIGHT[1])
	tile(-10,231,500,50,Color("26222f"))
	for i in 40:
		tile(i*13-5,231+(i%2),12,3,Color("5a5260"))
		tile((i*31)%480,240+(i*7)%28,4+i%5,2,Color("38323f"))
	for i in 5:
		tile(4+i*26,229,19,3,Color("75604e"))
	fire(Vector2(264,231),t)
	altar(Vector2(164,231),t)
	smithy(Vector2(218,231),t)
	anvil(Vector2(312,231))
	rack(Vector2(362,231))
	gate(Vector2(436,231),t)
	tile(f.p.x-13,231,26,2,Color(NIGHT[0],0.7))

func fire(at,t):
	for r in [90,62,38]:
		draw_circle(at-Vector2(0,10),r+2*sin(t*0.13),Color("f48b39",0.045))
	for i in 3:
		draw_line(at+Vector2(-11+i*3,-1),at+Vector2(8-i*5,-6),Color("6b4a3a"),4)
	for i in 5:
		var x = at.x-8+i*4
		var h = 10+5*sin(t*0.21+i*2.1)+(6 if i==2 else 0)
		draw_colored_polygon(PackedVector2Array([Vector2(x-3,at.y-4),Vector2(x+sin(t*0.17+i)*2,at.y-5-h),Vector2(x+4,at.y-4)]),Color("f48b39"))
		draw_colored_polygon(PackedVector2Array([Vector2(x-1,at.y-4),Vector2(x+1,at.y-4-h*0.6),Vector2(x+2,at.y-4)]),Color("fbdf9a"))
	halo(at-Vector2(0,12),Color("f48b39"),34)
	for i in 8:
		var age = posmod(t+i*23,120)
		tile(roundf(at.x+sin(age*0.06+i)*9),roundf(at.y-12-age*0.7),1,1,Color("fbb954",1-age/120.0))

func altar(at,t):
	tile(at.x-17,at.y-6,34,6,Color("4b4f63"))
	tile(at.x-12,at.y-18,24,12,Color("5d6277"))
	tile(at.x-15,at.y-21,30,4,Color("757b8f"))
	for i in 3:
		var y = at.y-35+roundf(3*sin(t*0.05+i*2))
		var x = at.x-12+i*12
		tile(x-3,y-4,6,8,NIGHT[0])
		tile(x-2,y-3,4,6,Color("8fb8b0"))
		tile(x-1,y-1,2,2,Color.WHITE)
		halo(Vector2(x,y),Color("8fb8b0"),7)

func smithy(at,t):
	draw_colored_polygon(PackedVector2Array([at+Vector2(-24,-42),at+Vector2(0,-60),at+Vector2(24,-42)]),Color("7a4b41"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-24,-42),at+Vector2(0,-60),at+Vector2(-6,-42)]),Color("94604e"))
	for x in [-21,18]:
		tile(at.x+x,at.y-42,3,42,Color("5b443c"))
	tile(at.x-13,at.y-22,22,22,Color("4b4352"))
	tile(at.x-15,at.y-25,26,4,Color("625565"))
	tile(at.x-8,at.y-14,12,10,Color("241f2b"))
	tile(at.x-7,at.y-8-int(2*sin(t*0.2)),10,4,Color("f48b39"))
	halo(at+Vector2(-2,-9),Color("f48b39"),12)
	for i in 4:
		var age = posmod(t+i*30,120)
		draw_circle(at+Vector2(5+sin(age*0.05+i)*4,-58-age*0.35),2+age*0.03,Color("7f8798",0.3*(1-age/120.0)))

func anvil(at):
	tile(at.x-8,at.y-9,16,9,Color("6b4a3a"))
	tile(at.x-8,at.y-9,16,2,Color("8c6450"))
	tile(at.x-5,at.y-14,10,5,Color("4d5666"))
	tile(at.x-14,at.y-20,26,6,Color("758297"))
	tile(at.x-14,at.y-20,26,2,Color("a7b4bd"))
	draw_line(at+Vector2(2,-23),at+Vector2(13,-29),Color("8c6450"),2)
	tile(at.x-3,at.y-26,7,5,Color("a7b4bd"))

func rack(at):
	for x in [-17,15]:
		tile(at.x+x,at.y-36,3,36,Color("6b4a3a"))
	for y in [-34,-14]:
		tile(at.x-19,at.y+y,39,3,Color("8c6450"))
	draw_line(at+Vector2(-11,-4),at+Vector2(-11,-41),SILVER,2)
	tile(at.x-13,at.y-13,5,2,GOLD)
	draw_line(at+Vector2(-2,-3),at+Vector2(-2,-36),Color("966c6c"),2)
	tile(at.x-8,at.y-43,13,8,Color("758297"))
	draw_arc(at+Vector2(5,-22),15,-1.1,1.1,14,GOLD,2)

func gate(at,t):
	draw_colored_polygon(PackedVector2Array([at+Vector2(-20,0),at+Vector2(-20,-72),at+Vector2(-10,-86),at+Vector2(10,-86),at+Vector2(20,-72),at+Vector2(20,0)]),Color("12141f"))
	for side in [-1,1]:
		tile(at.x+side*25-6,at.y-72,12,72,Color("4b4f63"))
		tile(at.x+side*25-6,at.y-72,2,72,Color("757b8f"))
		tile(at.x+side*25-8,at.y-76,16,5,Color("5d6277"))
		for j in 5:
			tile(at.x+side*25-6,at.y-60+j*13,12,1,Color("363a4c"))
	for i in 13:
		var a = PI+i*PI/12
		var q = (at+Vector2(cos(a)*25,-74+sin(a)*17)).round()
		tile(q.x-5,q.y-4,10,9,Color("5d6277") if i%2 else Color("4b4f63"))
	for i in 3:
		var lit = P.open(P.G.bosses[i])
		var q = at+Vector2(-12+i*12,-104)
		draw_circle(q,4,NIGHT[0])
		draw_circle(q,2.5,Color("d8c27a") if lit else Color("4b4f63"))
		if lit:
			halo(q,Color("d8c27a"),6)
	for i in 4:
		draw_arc(at-Vector2(0,38),3+fposmod(i*4+t*0.06,16),0,TAU,20,Color("8a93a8",0.25),1)

# Boss pictures come from the same rigs the fights use.
func portrait(i,at,shut):
	if portraits.is_empty():
		for type in L.BOSSES:
			var g = type.new("normal")
			g.intro = 0
			var rig = g.create_rig()
			rig.bake(g.pose(f,false,0),0,0,false,false)
			portraits.append(ImageTexture.create_from_image(rig.page))
	var source = [Rect2(94,66,68,92),Rect2(98,66,68,92),Rect2(148,76,68,84)][i]
	overlay.draw_texture_rect_region(portraits[i],Rect2((at-Vector2(34,source.size.y)).round(),source.size),source,Color(0.08,0.08,0.12) if shut else Color.WHITE)

func hud():
	if menu:
		menu.draw()
		return
	overlay.draw_rect(Rect2(0,0,480,37),Color(NIGHT[0],0.8))
	resource(f.weapon)
	var x = 10
	for id in P.G.materials:
		if P.amount(id):
			Menus.icon(overlay,id,Vector2(x,10),4)
			label(x+7,14,str(P.amount(id)),10,SILVER)
			x += 34
	var weapon = P.info(P.data.equipped.weapon).name+"  +%d" % P.data.items[P.data.equipped.weapon].level
	label(472-TEXT.get_string_size(weapon,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,31,weapon,12,SILVER)
	label(404,15,"전투력 %d" % P.power(),12,GOLD)
	if f.p.x<ZONE:
		plate(8,52,"훈련 구역",GOLD)
		plate(8,68,"DPS %.1f    10초 %.1f" % [total*60/maxi(1,elapsed),recent*60/clampi(elapsed,1,600)],SILVER)
		plate(8,83,S.text("{potion} 초기화"),SKY)
		plate(8,99,S.text("{element1} 화염  {element2} 낙뢰"),GOLD)
		var lines = L.controls(L.slot)
		for i in lines.size():
			plate(150,52+i*15,lines[i],SILVER)
	elif near():
		var place = near()
		var bob = roundf(1.5*sin(f.time*0.1))
		sign_over(Vector2(place[0],112+bob if place[2]=="door" else 154+bob),place[1]+"   ["+S.name_of("interact")+"]")
	label(8,266,S.text("{left} {right} 걷기      {interact} 사용      Esc 메뉴"),12,SKY)

func sign_over(at,word):
	var width = TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	var x = clampf(roundf(at.x-width/2),6,470-width)
	overlay.draw_rect(Rect2(x-5,at.y-12,width+10,17),Color(NIGHT[0],0.85))
	label(x,at.y,word,12,GOLD)

func combo_hud():
	pass

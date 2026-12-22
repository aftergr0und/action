extends "res://training.gd"
# The night camp between fights. Walking only, except around the training dummy.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const PLACES = [[122,"훈련장","ground"],[150,"수련장","dojo"],[190,"룬 제단","altar"],[234,"대장간","forge"],[300,"떠돌이 마법사","mage"],[338,"강화 모루","anvil"],[380,"장비 거치대","rack"],[440,"보스의 문","door"],[508,"의뢰 게시판","board"],[588,"심연의 탑","tower"]]
const ZONE = 106
# Number keys, in the order the places open up over the game: name on the bar, place.
const DOCK = [["문","door"],["거치대","rack"],["대장간","forge"],["수련장","dojo"],["훈련장","ground"],["모루","anvil"],["의뢰","board"],["룬","altar"],["마법사","mage"],["탑","tower"]]
const NIGHT = [Color("1d2136"),Color("2a3049"),Color("3a4159"),Color("525a6e")]
var menu = null
var music
# The key that closed a menu must not also act on the camp.
var quiet := 0
var portraits := []
# Room to fight everywhere, so the combo counter shows.
var roomy := false
static var spot := 264.0
const WIDE = 640.0
const Board = preload("res://board.gd")
# What to do next, looked up again whenever something was bought or a menu closed.
var tip_ := []
# The places that are open, as [place, name, key, where on the bar], and those with something to spend.
var dock := []
var waits := {}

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
	f.cfg.arena = width_()
	f.b = Vector2(52,f.cfg.floor)
	f.boss.face = 1
	L.suit_up(f)

# The camp is a little wider than the screen; the training ground has its own width.
func width_(): return WIDE

func _ready():
	super()
	L.enter(0)
	if P.unlocked("board"): Board.deal()
	refresh()
	# The key that led here must not also use what stands nearby.
	quiet = 2
	if L.visit: ahead()
	L.visit = false
	music = preload("res://music.gd").new()
	add_child(music)
	music.tune(theme())

func theme():
	return "camp"

# Looked up when something may have changed, not on every frame.
func refresh():
	tip_ = P.advice()
	waits.clear()
	dock.clear()
	for place in PLACES: waits[place[2]] = pending_at(place[2])
	var x = 6.0
	for i in DOCK.size():
		if not P.unlocked(DOCK[i][1]): continue
		var key = str((i+1)%10)
		var wide = TEXT.get_string_size(key+" "+DOCK[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+6
		dock.append([DOCK[i][1],DOCK[i][0],key,Rect2(x,252,wide,16)])
		x += wide+2

# Opens a place from anywhere in the camp.
func hop(kind):
	for place in PLACES:
		if place[2]==kind and P.unlocked(kind):
			if menu: menu.leave()
			menu = null
			f.p.x = place[0]
			use(place)

# The next thing to do, at the very page and row where it is done.
func ahead():
	refresh()
	hop(tip_[1])
	if menu: menu.aim(tip_[2],tip_[3])

# Tab and the number keys. A key the player bound to a fighting move keeps its meaning in the dummy's corner.
func swift(code):
	if roomy or (menu and not (menu.kind in waits and menu.open_floor())) or (not menu and loose() and code in S.keys.values()): return false
	if code==KEY_TAB:
		ahead()
		return true
	for place in dock:
		if code==OS.find_keycode_from_string(place[2]):
			hop(place[0])
			return true
	return false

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

# Where the whole fight is allowed.
func loose():
	return f.p.x<ZONE

func near():
	if loose(): return []
	var best = []
	for place in PLACES:
		if not P.unlocked(place[2]): continue
		var away = absf(f.p.x-place[0])
		if away<24 and (not best or away<absf(f.p.x-best[0])):
			best = place
	return best

func _unhandled_key_input(event):
	if not event.pressed: return
	var code = event.physical_keycode if event.physical_keycode else event.keycode
	# Holding a direction runs through a long list; nothing else repeats.
	if event.echo and (not menu or menu.capture or not code in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]): return
	if swift(code):
		get_viewport().set_input_as_handled()
		return
	if not menu: return
	get_viewport().set_input_as_handled()
	go(menu.key(code))

func _unhandled_input(event):
	if menu and event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		go(menu.mouse(event))
	elif not menu and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT: visit(event.position+Vector2(cam,0))

# A click on a place in the camp goes straight there.
func visit(at):
	if roomy: return
	for place in dock:
		if place[3].has_point(at-Vector2(cam,0)):
			hop(place[0])
			return
	if tip_ and tip_box().has_point(at-Vector2(cam,0)):
		ahead()
		return
	for place in PLACES:
		if P.unlocked(place[2]) and absf(at.x-place[0])<17 and at.y>150 and at.y<236:
			f.p.x = place[0]
			use(place)
			return

func go(answer):
	match answer:
		"close":
			menu = null
			quiet = 2
			refresh()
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
		menu = Menus.new(self,"ground" if roomy else "pause")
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
	if near() and Input.is_action_just_pressed("interact"):
		use(near())
		return
	if loose():
		for action in ["element1","element2"]:
			if Input.is_action_just_pressed(action): pending[action] = true
		if Input.is_action_just_pressed("potion"):
			reset()
	f.aim = get_viewport().get_mouse_position()+Vector2(cam,0)
	walk(held)

func use(place):
	if place[2]=="ground":
		leave("ground")
		return
	menu = Menus.new(self,place[2])
	sound_requested.emit("menu_ok")

# Outside the dummy's corner only walking gets through.
func walk(held):
	if not loose():
		pending.clear()
		for action in held.keys():
			if not action in ["left","right"]:
				held.erase(action)
	advance_frame(held)
	if not roomy: cam = roundf(clampf(f.p.x-240,0,WIDE-480))

func camp(_f):
	var t = f.time
	var pan = f.p.x-240
	for i in 14:
		tile(cam-10,i*20,500,20,NIGHT[0].lerp(NIGHT[2],i/13.0))
	for i in 60:
		tile(cam+roundf((i*113)%480-pan*0.01),8+(i*67)%110,1,1,Color("dfe5ea",0.35+0.35*sin(t*0.03+i*1.7)))
	draw_circle(Vector2(cam+96-pan*0.015,52),17,Color("d6d9cf"))
	draw_circle(Vector2(cam+103-pan*0.015,48),15,NIGHT[0].lerp(NIGHT[2],0.2))
	for i in 21:
		var x = roundf(i*36-40-pan*0.04+cam*0.3)
		var h = 26+(i*29)%40
		tile(x,186-h,22,h+20,NIGHT[2])
		tile(x+3,180-h,5,7,NIGHT[2])
		tile(x+14,180-h,5,7,NIGHT[2])
	for i in 25:
		var x = roundf(i*29-30-pan*0.09+cam*0.1)
		var h = 44+(i*17)%30
		for j in 5:
			var w = 6+j*5
			draw_colored_polygon(PackedVector2Array([Vector2(x,204-h+j*9),Vector2(x+w,218-h+j*11),Vector2(x-w,218-h+j*11)]),NIGHT[1])
		tile(x-1,200,3,32,NIGHT[1])
	tile(-10,206,660,30,NIGHT[1])
	tile(-10,231,660,50,Color("26222f"))
	for i in 52:
		tile(i*13-5,231+(i%2),12,3,Color("5a5260"))
		tile((i*31)%640,240+(i*7)%28,4+i%5,2,Color("38323f"))
	for i in 4:
		tile(4+i*25,229,19,3,Color("75604e"))
	if P.unlocked("tower"): spire(Vector2(588,231),t)
	arch(Vector2(122,231),"")
	dojo(Vector2(150,231),t)
	fire(Vector2(268,231),t)
	if P.unlocked("altar"): altar(Vector2(190,231),t)
	smithy(Vector2(234,231),t)
	if P.unlocked("anvil"): anvil(Vector2(338,231))
	if P.unlocked("rack"): rack(Vector2(380,231))
	gate(Vector2(440,231),t)
	if P.unlocked("mage"): mage(Vector2(300,231),t)
	if P.unlocked("board"): notices(Vector2(508,231),t)
	tile(f.p.x-13,231,26,2,Color(NIGHT[0],0.7))

# Slips of paper on a roofed board; a red seal on whatever is ready to be paid.
func notices(at,t):
	for x in [-20,17]:
		tile(at.x+x,at.y-46,4,46,INK)
		tile(at.x+x+1,at.y-46,2,46,Color("8c6450"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-29,-44),at+Vector2(0,-60),at+Vector2(29,-44)]),INK)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-26,-45),at+Vector2(0,-58),at+Vector2(26,-45)]),Color("7a4b41"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-26,-45),at+Vector2(0,-58),at+Vector2(-4,-45)]),Color("94604e"))
	tile(at.x-19,at.y-43,38,27,INK)
	tile(at.x-18,at.y-42,36,25,Color("5b443c"))
	for i in 5:
		var slip = at+Vector2(-15+i%3*11,-39+i/3*12)
		var stir = roundf(0.8*sin(t*0.05+i*1.7))
		tile(slip.x+stir,slip.y,9,10,Color("d9cba4") if i%2 else Color("c9b48a"))
		for k in 3: tile(slip.x+stir+1,slip.y+2+k*2,6-k,1,Color("7a6a55"))
		tile(slip.x+3+stir,slip.y-1,2,2,Color("d8504a") if waiting("board") else Color("8f9bb0"))

# A leaning tower whose top is lost above; every ten floors climbed light another window row.
func spire(at,t):
	var tall = 214
	for r in [70,48]: draw_circle(at-Vector2(0,150),r+3*sin(t*0.02),Color("8a5ad0",0.05))
	for part in [[INK,2],[Color("2c2f49"),0]]:
		draw_colored_polygon(PackedVector2Array([at+Vector2(-25-part[1],0),at+Vector2(-15-part[1],-tall),at+Vector2(15+part[1],-tall),at+Vector2(25+part[1],0)]),part[0])
	draw_colored_polygon(PackedVector2Array([at+Vector2(-25,0),at+Vector2(-15,-tall),at+Vector2(-8,-tall),at+Vector2(-13,0)]),Color("454a6c"))
	for i in 9:
		var y = -20-i*23
		var half = 25+y*10.0/tall
		tile(at.x-half,at.y+y,half*2,2,Color("20233a"))
		if i and i%2:
			for s in [-9,5]:
				var lit = int(P.data.tower.best)>=(i/2+1)*5
				tile(at.x+s,at.y+y+7,4,8,Color("c79bff") if lit else Color("171a2c"))
				if lit: halo(Vector2(at.x+s+2,at.y+y+11),Color("a070f0"),9)
	for side in [-1,1]:
		draw_colored_polygon(PackedVector2Array([at+Vector2(side*25,0),at+Vector2(side*25,-34),at+Vector2(side*33,-20),at+Vector2(side*35,0)]),Color("363b59"))
	draw_colored_polygon(PackedVector2Array([at+Vector2(-11,0),at+Vector2(-11,-22),at+Vector2(0,-33),at+Vector2(11,-22),at+Vector2(11,0)]),INK)
	draw_colored_polygon(PackedVector2Array([at+Vector2(-8,0),at+Vector2(-8,-21),at+Vector2(0,-29),at+Vector2(8,-21),at+Vector2(8,0)]),Color("3b2560"))
	for i in 5:
		var age = fposmod(t*0.012+i*0.2,1.0)
		tile(at.x+sin(i*3.0+t*0.02)*6,at.y-2-age*24,2,2,Color("c79bff",1-age))

func fire(at,t):
	for r in [90,62,38]:
		draw_circle(at-Vector2(0,10),r+2*sin(t*0.13),Color("f48b39",0.045))
	for i in 3:
		draw_line(at+Vector2(-11+i*3,-1),at+Vector2(8-i*5,-6),Color("6b4a3a"),4)
	for i in 5:
		var x = at.x-8+i*4
		var h = 10+5*sin(t*0.21+i*2.1)+(6 if i==2 else 0)
		art.flame(self,Vector2(x,at.y-4),h,4,t*0.16+i*1.7,1)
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
		art.cloud(self,at+Vector2(5+sin(age*0.05+i)*4,-58-age*0.35),Vector2.ONE*(10+age*0.12),Color("7f8798"),0.5*(1-age/120.0))

# Practice posts under a hanging scroll.
func dojo(at,t):
	for x in [-16,14]:
		tile(at.x+x,at.y-50,3,50,Color("5b443c"))
		tile(at.x+x,at.y-50,1,50,Color("8c6450"))
	tile(at.x-21,at.y-53,42,4,Color("94604e"))
	tile(at.x-19,at.y-49,38,1,Color("4a342f"))
	var sway = roundf(sin(t*0.03))
	tile(at.x-8+sway,at.y-49,16,27,NIGHT[0])
	tile(at.x-7+sway,at.y-48,14,25,Color("c9b48a"))
	tile(at.x-9+sway,at.y-23,18,2,Color("7a4b41"))
	draw_line(at+Vector2(-4+sway,-28),at+Vector2(4+sway,-43),Color("3b3346"),2)
	draw_line(at+Vector2(4+sway,-28),at+Vector2(-4+sway,-43),Color("a04a3f"),2)
	tile(at.x-3,at.y-17,6,17,Color("6b4a3a"))
	tile(at.x-3,at.y-17,2,17,Color("8c6450"))
	for y in [-14,-9]:
		tile(at.x-8,at.y+y,16,2,Color("8c6450"))

# Hooded elder; the orb on the staff runs through the seven elements.
func mage(at,t):
	var kinds = P.E.kinds.values()
	var tone = Color(kinds[int(t/50)%kinds.size()].color)
	var breath = roundf(0.6*sin(t*0.045))
	var robe = Color("35506b")
	var shade = Color("243850")
	var rim = Color("6f93a8")
	draw_colored_polygon(PackedVector2Array([at+Vector2(-12,0),at+Vector2(-9,-14),at+Vector2(-7,-31+breath),at+Vector2(7,-31+breath),at+Vector2(9,-14),at+Vector2(11,0)]),NIGHT[0])
	draw_colored_polygon(PackedVector2Array([at+Vector2(-11,-1),at+Vector2(-8,-14),at+Vector2(-6,-30+breath),at+Vector2(6,-30+breath),at+Vector2(8,-14),at+Vector2(10,-1)]),robe)
	draw_colored_polygon(PackedVector2Array([at+Vector2(1,-30+breath),at+Vector2(6,-30+breath),at+Vector2(8,-14),at+Vector2(10,-1),at+Vector2(3,-1)]),shade)
	draw_line(at+Vector2(-7,-28+breath),at+Vector2(-9,-13),rim,1)
	draw_line(at+Vector2(-9,-13),at+Vector2(-11,-2),rim,1)
	tile(at.x-9,at.y-17,17,2,Color("b98b4a"))
	tile(at.x-3,at.y-17,3,9,Color("b98b4a"))
	for i in 5:
		tile(at.x-9+i*4,at.y-3,2,1,Color("b98b4a"))
	# Sleeve and hand on the staff.
	draw_colored_polygon(PackedVector2Array([at+Vector2(-5,-28+breath),at+Vector2(-13,-21+breath),at+Vector2(-12,-16+breath),at+Vector2(-3,-21+breath)]),robe.lightened(0.08))
	tile(at.x-15,at.y-22+breath,3,4,Color("d9b598"))
	draw_line(at+Vector2(-14,0),at+Vector2(-14,-44+breath),Color("4a342f"),3)
	draw_line(at+Vector2(-14,0),at+Vector2(-14,-44+breath),Color("8c6450"),1)
	draw_arc(at+Vector2(-14,-49+breath),5,PI*0.2,PI*1.6,10,Color("8c6450"),2)
	var orb = at+Vector2(-14,-49+breath)
	halo(orb,tone,15)
	draw_circle(orb,3.4,NIGHT[0])
	draw_circle(orb,2.6,tone)
	tile(orb.x-1,orb.y-1,1,1,Color.WHITE)
	# Hood, shadowed face, beard.
	draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-30+breath),at+Vector2(-7,-40+breath),at+Vector2(1,-47+breath),at+Vector2(8,-39+breath),at+Vector2(8,-29+breath)]),NIGHT[0])
	draw_colored_polygon(PackedVector2Array([at+Vector2(-7,-30+breath),at+Vector2(-6,-39+breath),at+Vector2(1,-45+breath),at+Vector2(7,-38+breath),at+Vector2(7,-30+breath)]),robe.lightened(0.05))
	draw_colored_polygon(PackedVector2Array([at+Vector2(2,-44+breath),at+Vector2(7,-38+breath),at+Vector2(7,-30+breath),at+Vector2(3,-31+breath)]),shade)
	tile(at.x-6,at.y-37+breath,6,6,Color("1b1c2e"))
	tile(at.x-5,at.y-35+breath,2,1,tone.lightened(0.3))
	tile(at.x-2,at.y-35+breath,1,1,tone.lightened(0.3))
	tile(at.x-6,at.y-32+breath,6,4,Color("d3d6da"))
	tile(at.x-5,at.y-28+breath,4,4,Color("d3d6da"))
	tile(at.x-4,at.y-24+breath,2,3,Color("b3bac4"))
	for i in kinds.size():
		var a = t*0.018+i*TAU/kinds.size()
		var q = (at+Vector2(cos(a)*21,-24+sin(a)*7)).round()
		if sin(a)>-0.2: tile(q.x-1,q.y-1,2,2,Color(kinds[i].color))

# Something waits to be spent here.
func waiting(kind): return waits.get(kind,false)

func pending_at(kind):
	match kind:
		"dojo": return P.hunter_points()>0 or P.points(P.G.weapons.keys()[L.slot])>0 and P.data.mastery[P.G.weapons.keys()[L.slot]].ranks.any(func(x): return x<1)
		"anvil": return P.unlocked("anvil") and not P.untempered().is_empty()
		"mage": return P.unlocked("mage") and P.grantable()
		"board": return P.unlocked("board") and not Board.ready().is_empty()
	return false

func anvil(at):
	tile(at.x-8,at.y-9,16,9,Color("6b4a3a"))
	tile(at.x-8,at.y-9,16,2,Color("8c6450"))
	tile(at.x-5,at.y-14,10,5,Color("4d5666"))
	tile(at.x-14,at.y-20,26,6,Color("758297"))
	tile(at.x-14,at.y-20,26,2,Color("a7b4bd"))
	draw_line(at+Vector2(2,-23),at+Vector2(13,-29),Color("8c6450"),2)
	tile(at.x-3,at.y-26,7,5,Color("a7b4bd"))

# A timber gateway; the word hangs from its beam.
func arch(at,word):
	for x in [-14,11]:
		tile(at.x+x,at.y-46,4,46,INK)
		tile(at.x+x+1,at.y-46,2,46,Color("8c6450"))
	tile(at.x-19,at.y-50,39,6,INK)
	tile(at.x-18,at.y-49,37,4,Color("94604e"))
	if word:
		tile(at.x-14,at.y-40,28,15,Color(NIGHT[0],0.9))
		draw_string(TEXT,at+Vector2(-12,-28),word,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("c9b48a"))
		return
	# Crossed practice swords for the training ground.
	for s in [-1,1]:
		draw_line(at+Vector2(-7*s,-14),at+Vector2(7*s,-38),INK,4)
		draw_line(at+Vector2(-7*s,-14),at+Vector2(7*s,-38),Color("a58a6c"),2)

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
	for i in P.G.bosses.size():
		var lit = P.open(P.G.bosses[i])
		var q = at+Vector2((i-(P.G.bosses.size()-1)/2.0)*mini(12,84/P.G.bosses.size()),-104-3*sin(PI*i/(P.G.bosses.size()-1.0)))
		draw_circle(q,4,NIGHT[0])
		draw_circle(q,2.5,Color("d8c27a") if lit else Color("4b4f63"))
		if lit:
			halo(q,Color("d8c27a"),6)
	for i in 4:
		draw_arc(at-Vector2(0,38),3+fposmod(i*4+t*0.06,16),0,TAU,20,Color("8a93a8",0.25),1)

# Boss pictures come from the same rigs the fights use.
func portrait(i,at,shut,width=68,tall=200):
	if portraits.is_empty():
		for type in L.BOSSES:
			var g = type.new("normal")
			g.intro = 0
			var rig = g.create_rig()
			rig.bake(g.pose(f,false,0),0,0,false,false)
			portraits.append(ImageTexture.create_from_image(rig.page))
	var source = [Rect2(94,66,68,92),Rect2(98,66,68,92),Rect2(148,76,68,84),Rect2(94,66,68,92),Rect2(94,50,68,108),Rect2(94,50,68,110),Rect2(98,80,68,84),Rect2(138,48,68,104),Rect2(94,56,68,102),Rect2(94,84,68,76)][i].grow_individual((width-68)/2.0,0,(width-68)/2.0,0)
	source.size.y = minf(source.size.y,tall)
	overlay.draw_texture_rect_region(portraits[i],Rect2((at-Vector2(width/2.0,source.size.y)).round(),source.size),source,Color(0.08,0.08,0.12) if shut else Color(0.42,0.38,0.62) if P.G.bosses[i]=="shade" else Color.WHITE)

func hud():
	if menu:
		menu.draw()
		return
	overlay.draw_rect(Rect2(0,0,480,37),Color(NIGHT[0],0.8))
	resource(f.weapon)
	skill_line(0)
	var x = 10
	var tip = ""
	var pointer = get_viewport().get_mouse_position()
	# Boss materials are in the bag; the ones every boss drops are always in view.
	for id in ["steel","night","abyss","seal"]:
		if P.amount(id):
			Menus.icon(overlay,id,Vector2(x,10),4)
			label(x+7,14,str(P.amount(id)),10,SILVER)
			if Rect2(x-7,2,40,16).has_point(pointer):
				tip = P.G.materials[id].name+"  %d개" % P.amount(id)
			x += 44
	var weapon = P.info(P.data.equipped.weapon).name+"  +%d   숙련 %d" % [P.data.items[P.data.equipped.weapon].level,P.data.mastery[P.info(P.data.equipped.weapon).type].level]
	label(472-TEXT.get_string_size(weapon,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,31,weapon,12,SILVER)
	label(404,15,"전투력 %d" % P.power(),12,GOLD)
	if tip:
		plate(8,50,tip,GOLD)
	elif f.p.x<ZONE:
		overlay.draw_rect(Rect2(3,38,190,96),Color(INK,0.72))
		plate(8,52,"훈련 구역",GOLD)
		plate(8,68,"DPS %.1f    10초 %.1f" % [total*60/maxi(1,elapsed),recent*60/clampi(elapsed,1,600)],SILVER)
		plate(8,83,S.text("{potion} 초기화"),SKY)
		for i in 2:
			var id = P.data.worn[i]
			if id: plate(8,99+i*15,S.name_of("element"+str(i+1))+" "+P.E.kinds[id].active,Color(P.E.kinds[id].color))
		plate(8,129,"기술표는 Esc 메뉴에서",SKY)
	elif near():
		var place = near()
		var bob = roundf(1.5*sin(f.time*0.1))
		sign_over(Vector2(place[0]-cam,112+bob if place[2] in ["door","tower"] else 154+bob),place[1]+"   ["+S.name_of("interact")+"]")
	if f.p.x>=ZONE:
		for place in PLACES:
			if waiting(place[2]) and near()!=place and (not tip_ or tip_[1]!=place[2]):
				label(place[0]-cam-2,(166 if place[2]=="dojo" else 168)+roundf(1.5*sin(f.time*0.1)),"!",12,GOLD)
	if roomy: label(8,266,S.text("{left} {right} 걷기      {interact} 또는 클릭: 사용      Esc 메뉴"),12,SKY)
	else: shortcuts(pointer)
	if tip_ and f.p.x>=ZONE:
		# The next step, and an arrow over where it is taken.
		var box = tip_box()
		overlay.draw_rect(box,Color("3a4159") if box.has_point(pointer) else Color(NIGHT[0],0.8))
		overlay.draw_rect(Rect2(box.position+Vector2(4,2),Vector2(25,13)),GOLD)
		label(box.position.x+7,55,"Tab",12,INK)
		label(box.position.x+35,55,tip_[0],12,GOLD)
		for place in PLACES:
			if place[2]==tip_[1] and near()!=place:
				var at = Vector2(clampf(place[0]-cam,10,470),{"door":118,"tower":180,"dojo":160,"mage":160,"forge":156,"board":160}.get(tip_[1],176)+roundf(2*sin(f.time*0.12)))
				overlay.draw_colored_polygon(PackedVector2Array([at+Vector2(-6,-5),at+Vector2(6,-5),at+Vector2(0,3)]),INK)
				overlay.draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-4),at+Vector2(4,-4),at+Vector2(0,1)]),GOLD)

func tip_box():
	var wide = TEXT.get_string_size(tip_[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	return Rect2(476-wide-41,42,wide+41,17)

# Every open place on one bar, with its number; a dot where something can be spent.
func shortcuts(pointer):
	overlay.draw_rect(Rect2(0,250,480,20),Color(NIGHT[0],0.85))
	var here = near()
	for place in dock:
		var rect = place[3]
		var lit = rect.has_point(pointer) or (here and here[2]==place[0])
		if lit: overlay.draw_rect(rect,Color("3a4159"))
		label(rect.position.x+3,264,place[2],12,GOLD)
		label(rect.end.x-3-TEXT.get_string_size(place[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,264,place[1],12,Color.WHITE if lit else SILVER)
		if waiting(place[0]): overlay.draw_rect(Rect2(rect.end.x-3,252,3,3),GOLD)
	label(8,246,S.text("{left} {right} 걷기    {interact} 사용    Esc 메뉴"),12,SKY)

func sign_over(at,word):
	var width = TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	var x = clampf(roundf(at.x-width/2),6,470-width)
	overlay.draw_rect(Rect2(x-5,at.y-12,width+10,17),Color(NIGHT[0],0.85))
	label(x,at.y,word,12,GOLD)

func combo_hud():
	if roomy: super()

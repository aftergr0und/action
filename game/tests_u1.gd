extends SceneTree
# Getting around: the pause menu, camp shortcuts, what to do next, and fewer presses in the panels.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func settle():
	for i in 3: await process_frame

func go(scene):
	change_scene_to_file("res://"+scene+".tscn")
	await scene_changed
	await settle()
	current_scene.set_physics_process(false)

func press(code,echo=false):
	var e = InputEventKey.new()
	e.pressed = true
	e.echo = echo
	e.physical_keycode = code
	current_scene._unhandled_key_input(e)

func click(at,twice=false):
	var e = InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.double_click = twice
	current_scene._unhandled_input(e)

func spot(list,act):
	for one in list:
		if one[1]==act: return one[0].get_center()
	return Vector2(-9,-9)

# Late in the game, with everything open.
func rich():
	P.data = P.fresh()
	for id in P.G.materials: P.give({id:200})
	for boss in P.G.bosses:
		for level in P.G.levels: P.win(boss,level,80.0,2,9,30)
	P.craft("garon_helm")
	P.equip("garon_helm")
	while P.data.items.garon_helm.level<4: P.upgrade("garon_helm")

func _init():
	await process_frame
	P.path = ""
	S.path = ""
	climbing()
	await camp()
	await panels()
	await fight()
	await results()
	print("U1 checks = %d failures = %d" % [checks,failures])
	quit(int(failures>0))

func climbing():
	P.data = P.fresh()
	for id in P.G.materials: P.give({id:999})
	var goal = P.climb("katana")
	check(goal[0]==3,"stops at the first rune slot: %d" % goal[0])
	var before = P.amount("steel")
	while P.data.items.katana.level<goal[0]: check(P.upgrade("katana"),"each step is affordable")
	check(before-P.amount("steel")==goal[1].get("steel",0),"the cost shown is the cost paid")
	P.data.materials.clear()
	check(P.climb("katana")[0]==3,"nothing to pay with, nothing to climb")

func camp():
	P.data = P.fresh()
	await go("hub")
	var c = current_scene
	check(c.dock.map(func(x): return x[0])==["door","rack","forge","dojo","ground"],"only open places on the bar")
	press(KEY_3)
	check(c.menu!=null and c.menu.kind=="forge","3 opens the forge")
	press(KEY_2)
	check(c.menu.kind=="rack","and 2 swaps it for the rack")
	press(KEY_0)
	check(c.menu.kind=="rack","a closed place has no key")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	check(c.menu==null,"Esc is the pause action, not a key of the bar")
	press(KEY_TAB)
	check(c.menu.kind=="dojo" and c.menu.moves() and c.menu.current()==P.advice()[3],"Tab opens the very skill")
	rich()
	c.menu = null
	c.refresh()
	check(c.dock.size()==10 and c.dock.back()[3].end.x<=480,"all ten fit: %.0f" % c.dock.back()[3].end.x)
	for place in c.dock:
		if place[0]=="ground": continue
		c.menu = null
		c.hop(place[0])
		check(c.menu!=null and c.menu.kind==place[0],"bar opens "+place[0])
	# Doing whatever Tab points at must lead somewhere new, never into a dead end.
	var said = {}
	for i in 12:
		press(KEY_TAB)
		var tip = c.tip_
		check(c.menu.kind==tip[1] and c.menu.tab==tip[2],"lands on the page: "+str(tip))
		if tip[3] is String and tip[3]!="school" or tip[3] is int: check(c.menu.current()==tip[3],"and on the row: "+str(tip))
		said[tip[0]] = true
		if tip[1] in ["door","tower"]: break
		press(KEY_G if tip[1]=="rack" or tip[1]=="dojo" and tip[2]==0 else KEY_E)
		if c.menu.gift: c.menu.gift = {}
	check(said.size()>=3,"moves on: "+str(said.keys()))
	c.menu = null
	c.f.p.x = 300
	click(c.dock[1][3].get_center())
	check(c.menu!=null and c.menu.kind=="rack","the bar takes clicks")
	c.menu = c.Menus.new(c,"pause")
	press(KEY_1)
	check(c.menu.kind=="pause","no shortcuts from the pause menu")
	c.menu = c.Menus.new(c,"settings")
	c.menu.capture = "light"
	press(KEY_TAB)
	check(S.keys.light==KEY_TAB and c.menu.kind=="settings","a key being bound is not a shortcut")
	S.keys = S.defaults.duplicate()
	S.apply_keys()

func panels():
	rich()
	await go("hub")
	var c = current_scene
	c.menu = c.Menus.new(c,"forge")
	var m = c.menu
	for i in 5: press(KEY_S,true)
	check(m.row==5,"holding a direction runs through the list")
	var steel = P.amount("steel")
	press(KEY_E,true)
	check(P.amount("steel")==steel,"holding E spends nothing")
	m.aim(1,"iella_helm")
	press(KEY_E)
	check(P.owned("iella_helm") and P.data.equipped.helm=="garon_helm","made, not yet worn")
	press(KEY_E)
	check(P.data.equipped.helm=="iella_helm","a second press wears it")
	press(KEY_E)
	check(P.data.equipped.helm=="iella_helm" and not m.good,"a third does not take it off")
	c.menu = c.Menus.new(c,"anvil")
	m = c.menu
	m.aim(0,"iella_helm")
	var was = P.data.items.iella_helm.level
	press(KEY_F)
	check(P.data.items.iella_helm.level==was and m.ask=="climb","the first F only shows the cost")
	press(KEY_S)
	press(KEY_W)
	check(m.ask=="","moving away forgets it")
	press(KEY_F)
	press(KEY_F)
	check(P.data.items.iella_helm.level>was+1,"the second F upgrades several steps")
	# Whatever is said stays clear of the buttons.
	for kind in ["anvil","rack","dojo"]:
		c.menu = c.Menus.new(c,kind)
		c.menu.say("+20 강화 성공, 룬 칸 열림, 단련 탭에서 하나를 고르세요")
		c.queue_redraw()
		c.overlay.queue_redraw()
		await settle()
	# The list kept while drawing never outlives the frame, and a kept strength follows upgrades.
	c.menu = c.Menus.new(c,"rack")
	m = c.menu
	m.tab = 1
	c.queue_redraw()
	c.overlay.queue_redraw()
	await settle()
	check(m.kept==null,"nothing kept between frames")
	m.rows()
	P.data.items.iella_helm.level = 0
	P.data.items.garon_helm.level = 20
	check(m.rows()[0]=="garon_helm","sorted by strength now")
	P.data.items.iella_helm.level = 20
	P.data.items.garon_helm.level = 0
	check(m.rows()[0]=="iella_helm","and again after a change")
	m.kind = "forge"
	m.tab = 0
	for by in 3:
		m.order.forge = by
		var kinds = m.rows()
		var powers = kinds.map(func(x): return P.item_power(x))
		if by==2: check(range(1,powers.size()).all(func(i): return powers[i]<=powers[i-1]),"forge sorts by strength")
		check(kinds.size()==P.catalogue().filter(func(x): return "_" in x and P.info(x).slot=="weapon").size(),"nothing lost by sorting")
	m.order.forge = 0
	c.menu = c.Menus.new(c,"door")
	c.queue_redraw()
	c.overlay.queue_redraw()
	await settle()

func fight():
	P.data = P.fresh()
	L.boss = 0
	L.level = 0
	L.climb = 0
	L.go = true
	await go("arena")
	var a = current_scene
	check(a.novice,"the first fight shows the keys")
	check(a.has_method("results") and a.get_script().get_script_method_list().filter(func(x): return x.name=="foreground").size()>=2,"the skill keys are drawn over the plain HUD")
	a._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not a.paused,"nothing to pause while the loop is off")
	a.paused = true
	a._physics_process(0)
	check(a.menu!=null and a.menu.kind=="fight","pausing opens the menu")
	var time = a.f.time
	for i in 5: a._physics_process(0)
	check(a.f.time==time,"the fight stands still")
	press(KEY_S)
	press(KEY_E)
	check(a.menu.kind=="moves","move table")
	press(KEY_ESCAPE)
	check(a.menu.kind=="fight","and back")
	a.menu.row = 2
	press(KEY_E)
	check(a.menu.kind=="settings","settings in a fight")
	press(KEY_D)
	a.queue_redraw()
	await settle()
	press(KEY_ESCAPE)
	a.menu.row = 3
	press(KEY_E)
	press(KEY_S)
	press(KEY_E)
	check(current_scene==a and a.menu.ask!="","asking for one is not asking for the other")
	a.menu.row = 0
	press(KEY_E)
	check(a.menu==null and not a.paused,"on with the fight")
	a.paused = true
	a._physics_process(0)
	a.menu.row = 3
	press(KEY_E)
	press(KEY_E)
	await settle()
	check(current_scene!=a and current_scene.scene_file_path=="res://arena.tscn" and P.data.records.is_empty(),"from the top")

func finish(won):
	var a = current_scene
	a.set_physics_process(false)
	a.f.boss.intro = 0
	if won: a.f.boss.hp = 0
	else: a.f.hp = 0
	a.advance_frame()
	for i in 200: a._physics_process(0)
	a.queue_redraw()
	a.overlay.queue_redraw()
	await settle()

func results():
	L.boss = 0
	L.level = 0
	L.go = true
	await go("arena")
	await finish(true)
	var a = current_scene
	check(a.next_ and a.page.spots.size()==3,"three ways on")
	for one in a.page.spots: check(one[0].end.x<=430,"buttons stay on the card")
	var tip = a.next_
	check(tip[1]=="board","the first win pays a bounty: "+str(tip))
	press(KEY_TAB)
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn" and current_scene.menu!=null and current_scene.menu.kind==tip[1] and current_scene.menu.tab==tip[2],"Tab: camp, at the right place")
	check(not L.visit,"only once")
	await go("arena")
	await finish(false)
	a = current_scene
	click(spot(a.page.spots,"retry"))
	await settle()
	check(current_scene!=a and current_scene.scene_file_path=="res://arena.tscn" and current_scene.result=="","a click tries again")
	current_scene.set_physics_process(false)
	await finish(false)
	# A fight as the next thing starts at once.
	current_scene.next_ = ["","door",1,"normal"]
	press(KEY_TAB)
	await settle()
	check(current_scene.scene_file_path=="res://arena.tscn" and L.boss==1 and L.level==1,"straight into the next fight")
	current_scene.set_physics_process(false)
	await finish(false)
	click(spot(current_scene.page.spots,"camp"))
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn" and current_scene.menu==null,"a click to camp")

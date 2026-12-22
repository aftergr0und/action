extends "res://arena.gd"
# A boss fight started from the camp, with its rewards.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const Board = preload("res://board.gd")
const Tower = preload("res://tower.gd")
const E = preload("res://data/elements.json").data
const K = preload("res://data/skills.json").data
const RANKS = {"S":Color("fbb954"),"A":Color("8fd68a"),"B":Color("9fc3d8"),"C":Color("a9a4b5")}
var prize := {}
var lesson := {}
var shown := 0
var drops := []
var music
var hush := 0.0
# The pause menu, and ticks in which the key that closed it is not heard again.
var menu = null
var quiet := 0
# Buttons under the results, and what is worth doing next.
var page
var next_ := []
# Nobody beaten yet: the keys and what each warning colour asks for stay on screen.
var novice := false
const WARNINGS = [["red","패링 / 회피"],["purple","회피만"],["yellow","패링해 반사"],["blue","회피"],["green","벗어나기"]]

func _ready():
	super()
	if L.go:
		L.sync()
		f = Fight.new(L.equipped(),L.enemy())
		L.suit_up(f)
		if L.climb and L.stage: resume()
	music = preload("res://music.gd").new()
	add_child(music)
	music.tune(L.boss_id())
	page = Menus.new(self,"result")
	novice = L.go and P.data.records.is_empty()

# The second boss of a floor meets the hunter as the first one left them, a little rested.
func resume():
	var was = L.carry
	f.hp = minf(f.max_hp,was.hp+f.max_hp*Tower.D.rest)
	f.potions = was.potions
	f.weapon.energy = was.energy
	f.reborn = was.reborn
	elapsed = was.elapsed
	for key in ["hits","parries","dodges","best_combo"]: f[key] = was[key]

# One more opponent waits on this floor.
func more():
	return L.climb and result=="승리" and L.stage+1<Tower.floor_of(L.climb).bosses.size()

# The tune runs with the fight: hurried in a frenzy, hushed while the boss gets its breath back.
func _process(_delta):
	if S.web: watch_size()
	var g = f.boss
	music.pitch_scale = move_toward(music.pitch_scale,[1.0,1.08,0.94,1.16][g.stage()] if not result else 1.0,0.004)
	hush = move_toward(hush,7.0 if (g.winded or g.stun) and not result else 0.0,0.35)
	music.level()
	music.volume_db -= hush

func look():
	return P.data.equipped if L.go else {}

func _notification(what):
	# Looking away from the window must not cost a fight.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or (S.web and what==NOTIFICATION_WM_WINDOW_FOCUS_OUT): hold()

func hold():
	if is_inside_tree() and is_physics_processing() and result=="": paused = true

# The browser swallows the Esc that leaves full screen; the picture shrinking is the only sign of it.
var room := Vector2i.ZERO
func watch_size():
	var now = DisplayServer.window_get_size()
	if now.x<room.x and now.y<room.y: hold()
	room = now

func _unhandled_key_input(event):
	if not event.pressed: return
	var code = event.physical_keycode if event.physical_keycode else event.keycode
	if menu:
		if event.echo and (menu.capture or not code in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]): return
		get_viewport().set_input_as_handled()
		go(menu.key(code))
	elif code==KEY_TAB and not event.echo and next_: ahead()

func _unhandled_input(event):
	if not event is InputEventMouseButton: return
	if menu:
		get_viewport().set_input_as_handled()
		go(menu.mouse(event))
	elif dead==60 and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for spot in page.spots:
			if spot[0].has_point(event.position):
				match spot[1]:
					"retry": again()
					"camp": get_tree().change_scene_to_file("res://hub.tscn")
					"next": ahead()
				return

func go(answer):
	match answer:
		"close":
			menu = null
			paused = false
			quiet = 2
			pending.clear()
		"retry":
			if L.climb: L.enter(L.climb)
			get_tree().reload_current_scene()
		"camp": get_tree().change_scene_to_file("res://hub.tscn")
	queue_redraw()

func volumes():
	music.level()
	for child in get_children():
		if child.has_method("cue"): child.level()

# The same floor or fight once more, or the next floor after a win.
func again():
	if L.climb: L.enter(L.climb+(1 if prize else 0))
	get_tree().reload_current_scene()

# Into the next fight directly, or to the camp with the right place already open.
func ahead():
	if next_[1] in ["door","tower"] and next_[3]!=null:
		if next_[1]=="tower": L.enter(next_[3])
		else:
			L.climb = 0
			L.boss = next_[2]
			L.level = P.G.levels.find(next_[3])
		L.go = true
		get_tree().reload_current_scene()
		return
	L.visit = true
	get_tree().change_scene_to_file("res://hub.tscn")

func _physics_process(delta):
	if paused and not menu and not result: menu = Menus.new(self,"fight")
	if menu:
		queue_redraw()
		return
	if quiet:
		quiet -= 1
		return
	if not paused and not result:
		for action in ["element1","element2"]:
			if Input.is_action_just_pressed(action): pending[action] = true
	if dead==60 and prize and L.climb and Input.is_action_just_pressed("potion"): L.enter(L.climb+1)
	elif f.hp<=0 and L.climb and L.stage and Input.is_action_just_pressed("potion"): L.enter(L.climb)
	super(delta)
	if dead==60 and more():
		L.enter(L.climb,L.stage+1)
		get_tree().reload_current_scene()
		return
	if dead==60:
		shown += 1
		if shown==1 and L.go: next_ = P.advice()
		if prize and shown in range(24,24+12*prize.loot.size(),12):
			sound_requested.emit("loot")
		if shown==8 and prize:
			sound_requested.emit("stamp")

# Rewards are paid the moment the boss falls, so closing the game afterwards loses nothing.
func concluded():
	var won = result=="승리"
	var type = P.G.weapons.keys()[L.slot]
	if more():
		L.carry = {"hp":f.hp,"potions":f.potions,"energy":f.weapon.energy,"reborn":f.reborn,"elapsed":elapsed}
		for key in ["hits","parries","dodges","best_combo"]: L.carry[key] = f[key]
		return
	if not won:
		lesson = P.train(type,L.level_id(),false,"C",1-f.boss.hp/f.boss.cfg.hp)
		return
	var studied = P.lore(L.boss_id())[0]
	if L.climb: prize = Tower.win(L.climb,elapsed/60.0,f.hits,f.parries+f.dodges,f.best_combo)
	else: prize = P.win(L.boss_id(),L.level_id(),elapsed/60.0,f.hits,f.parries+f.dodges,f.best_combo,f.boss.awards.size())
	var more_ = Board.settle({"boss":L.boss_id(),"level":L.level_id(),"arm":type,"hits":f.hits,"seconds":elapsed/60.0,"potions":int(f.cfg.potions)+int(f.gear.flask)-f.potions,"awards":f.boss.awards.size(),"parries":f.parries,"dodges":f.dodges})
	prize.news = more_.news+prize.news
	for id in more_.loot: prize.loot[id] = prize.loot.get(id,0)+more_.loot[id]
	if Board.ready(): prize.news.append("의뢰 보상 %d개 도착" % Board.ready().size())
	lesson = P.train(type,L.level_id(),true,prize.grade,1.0)
	if lesson.hunter: prize.news.push_front("사냥꾼 레벨 %d, 새 점수" % P.data.hunter.level)
	if P.lore(L.boss_id())[0]>studied: prize.news.push_front("보스 연구 %d단계" % P.lore(L.boss_id())[0])
	for id in prize.loot:
		for i in mini(6,prize.loot[id]):
			drops.append({"id":id,"vx":randf_range(-2.1,2.1),"vy":randf_range(-5.2,-2.6),"wait":drops.size()%9*2})

func feedback():
	super()
	var start = f.b-Vector2(0,30)
	var ground = f.cfg.floor-5
	for drop in drops:
		var age = dead-6-drop.wait
		if age<0:
			continue
		# Thrown up, falls, bounces once, rests.
		var fall = (-drop.vy+sqrt(drop.vy*drop.vy+0.64*(ground-start.y)))/0.32
		var y = start.y+drop.vy*age+0.16*age*age
		if age>=fall:
			var past = age-fall
			y = minf(ground,ground-past*(1.6-0.16*past))
		var at = Vector2(clampf(start.x+drop.vx*minf(age,fall+10),8,472),y).round()
		Menus.icon(self,drop.id,at)
		halo(at,Color("d8c27a"),7)

func pause_panel():
	if menu: menu.draw()

func hud():
	super()
	if novice and not result and not paused and not f.boss.roar:
		overlay.draw_rect(Rect2(0,238,480,32),Color(INK,0.8))
		var keys = S.text("{left} {right} 이동   {jump} 점프   {dodge} 회피   {parry} 패링   {light} 약공격   {heavy} 강공격   {potion} 물약")
		label(roundf(240-TEXT.get_string_size(keys,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x/2),251,keys,12,SILVER)
		legend(265)

# What each warning colour asks for, on one line.
func legend(y):
	var wide = -14.0
	for one in WARNINGS: wide += TEXT.get_string_size(one[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+26
	var x = roundf(240-wide/2)
	for one in WARNINGS:
		overlay.draw_rect(Rect2(x,y-9,9,9),T.COLORS[one[0]])
		label(x+12,y,one[1],12,SILVER)
		x += TEXT.get_string_size(one[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+26

func results():
	var won = result=="승리"
	if more(): return
	overlay.draw_rect(Rect2(50,42,380,202),Color("5f5c7d"))
	overlay.draw_rect(Rect2(51,43,378,200),Color("2e2c42"))
	overlay.draw_rect(Rect2(51,43,378,38),Color("22213a"))
	overlay.draw_rect(Rect2(51,81,378,1),Color(GOLD if won else SILVER,0.5))
	overlay.draw_rect(Rect2(51,223,378,20),Color("22213a"))
	label(66,72,"승리" if won else "패배",24,GOLD if won else SILVER)
	label(126,70,"%s   %s" % [L.BOSS_NAMES[L.boss],"탑 %d층" % L.climb if L.climb else L.LEVEL_NAMES[L.level]],12,SILVER)
	label(308,70,"기믹 달성 %d/2" % f.boss.awards.size(),12,GOLD)
	var lines = [["시간","%d:%02d" % [elapsed/3600,elapsed/60%60]],["피격",str(f.hits)],["완벽 패링",str(f.parries)],["완벽 회피",str(f.dodges)],["최대 콤보",str(f.best_combo)]]
	if not won:
		lines.append(["남은 보스 체력","%d%%" % ceili(100*f.boss.hp/f.boss.cfg.hp)])
	for i in lines.size():
		label(66,96+i*17,lines[i][0],12,SKY)
		label(158,96+i*17,lines[i][1],12,SILVER)
	if prize:
		if shown>=4:
			var big = 72 if shown<8 else 48
			var width = TEXT.get_string_size(prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
			var at = Vector2(398-width/2,128+(big-48)/3)
			overlay.draw_string_outline(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,8,INK)
			overlay.draw_string(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,RANKS[prize.grade])
		label(222,96,"전리품"+("   첫 처치 2배" if prize.first else ""),12,GOLD)
		var row = 0
		var step_ = minf(18,80.0/prize.loot.size())
		for id in prize.loot:
			var age = shown-24-row*12
			if age>=0:
				var y = 114+roundf(row*step_)
				Menus.icon(overlay,id,Vector2(230,y-4),5 if step_>12 else 4)
				label(242,y,P.G.materials[id].name,12)
				label(352,y,"x%d" % prize.loot[id],12,GOLD)
			row += 1
		for i in mini(4,prize.news.size()): label(66,181+i*13,prize.news[i],12,JADE)
	if lesson and shown>=12:
		var m = P.data.mastery[lesson.type]
		label(222,193,"%s 숙련도 %d" % [L.NAMES[L.slot],m.level],12,SKY)
		label(352,193,"+%d" % lesson.gain,12,GOLD)
		bar(222,198,190,5,float(m.xp)/P.need(m.level) if m.level<P.K.mastery.max else 1.0,JADE)
		if lesson.to>lesson.from:
			label(222,216,"레벨 업! 수련장에서 쓸 점수 %d" % P.points(lesson.type),12,GOLD if shown%20<14 else SILVER)
	# Losing to a boss above one's strength: say so, it is the one thing to act on.
	if not won and L.go:
		var want = Tower.want(L.climb) if L.climb else P.goal(L.boss_id(),L.level_id())
		if P.power()<want: label(66,203,"권장 전투력 %d, 지금 %d" % [want,P.power()],12,Color("f0a050"))
	page.spots.clear()
	page.pointer = get_viewport().get_mouse_position()
	page.button(overlay,Rect2(56,225,86,15),S.name_of("potion"),"다음 층으로" if won and L.climb else "다시 도전",true,"retry")
	page.button(overlay,Rect2(146,225,62,15),S.name_of("interact"),"캠프로",true,"camp")
	if next_: page.button(overlay,Rect2(212,225,212,15),"Tab",next_[0].get_slice(" (",0),true,"next")

func foreground():
	super()
	if not f.build or menu:
		return
	skill_line(f.potions)

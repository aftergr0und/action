extends "res://arena.gd"
# A boss fight started from the camp, with its rewards.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const RANKS = {"S":Color("fbb954"),"A":Color("8fd68a"),"B":Color("9fc3d8"),"C":Color("a9a4b5")}
const Run = preload("res://run.gd")
const Mob = preload("res://mob.gd")
var run = Run.new()
var panel = ""
const E = Run.E
var page = 0
var origin_panel = ""
var cursor = 0
var transition = 0
var spent = 0
var prize := {}
var shown := 0
var drops := []

func _ready():
	super()
	if L.go:
		L.sync()
		start_room()
		transition = 0
	var music = preload("res://music.gd").new()
	add_child(music)
	music.tune(L.boss_id())

func look():
	return P.data.equipped if L.go else {}

func start_room():
	run.slot = L.slot
	run.prepare()
	next_wave()

func next_wave():
	var type = run.waves.front()
	var old = f
	f = Fight.new(L.equipped(),L.enemy() if type==-1 else Mob.new(L.boss,type,L.level_id()))
	L.suit_up(f)
	run.apply(f)
	if old.boss is Mob:
		f.hp = old.hp
		f.potions = old.potions
	f.cfg.heal += run.upgrades*Run.C.upgrade
	if run.boost:
		f.gear.attack *= 1+Run.C.boost
	spent += elapsed
	elapsed = 0
	hero = null
	posed.clear()
	effects.clear()
	ghosts.clear()
	fx = preload("res://fx.gd").new()
	freeze = 0
	slow = 0
	drain_boss = f.boss.hp
	panel = ""
	transition = 12
	queue_redraw()

func travel(i):
	if not run.enter(i,f): return
	cursor = 0
	if i not in run.cleared:
		start_room()
	else:
		panel = "shop" if run.rooms[i]=="shop" else "room"
		transition = 8

func options():
	match panel:
		"chest":
			if not run.offer: return ["상자 열기"]
			var choices = ["획득"]
			if run.elements.size()==2 and not run.elements.has(run.offer[0]):
				choices = run.elements.keys().map(func(id): return E.names[id]+" 교체")
			if run.rerolls: choices.append("재굴림")
			return choices+["포기"]
		"tree":
			if page: return E.skills[run.elements.keys()[page-1]]+["패시브 강화 I","액티브 강화 I","패시브 강화 II","액티브 강화 II"]
			return Run.K.names[run.slot]+["공격력","범위","속도",Run.K.style[run.slot]]
		"map": return run.visible_rooms()
		"shop": return Run.SHOP
	return []

func chest():
	origin_panel = panel
	panel = "chest"
	cursor = 0
	run.chests -= 1

func choose_offer(choice):
	if choice=="상자 열기" or choice=="재굴림":
		if choice=="재굴림": run.rerolls -= 1
		run.roll(L.level==2)
	else:
		if choice=="포기": run.offer.clear()
		else: run.accept(cursor)
		panel = origin_panel
	cursor = 0

func navigate():
	var list = options()
	if panel=="tree" and (Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_right")):
		page = posmod(page+(1 if Input.is_action_just_pressed("ui_right") else -1),1+run.elements.size())
		cursor = 0
	elif panel!="chest" and Input.is_action_just_pressed("tree"):
		page = 0
		panel = "map" if panel=="tree" else "tree"
		cursor = 0
	elif panel!="chest" and (Input.is_action_just_pressed("map") or Input.is_action_just_pressed("pause")):
		panel = "room" if panel=="map" else "map"
		cursor = 0
	elif list:
		var dir = int(Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_down"))-int(Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_up"))
		cursor = posmod(cursor+dir,list.size())
		if panel=="tree" and page and (Input.is_action_just_pressed("element1") or Input.is_action_just_pressed("element2") or Input.is_action_just_pressed("ui_accept")):
			run.invest(run.elements.keys()[page-1],cursor,int(Input.is_action_just_pressed("element2")))
		elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact"):
			if panel=="map":
				travel(list[cursor])
			elif panel=="chest": choose_offer(list[cursor])
			elif panel=="tree" and not page: run.learn(cursor)
			elif panel=="shop":
				sound_requested.emit("menu_ok" if run.buy(cursor,f) else "parry_miss")
				if run.chests: chest()
	queue_redraw()

func _physics_process(delta):
	if transition:
		transition -= 1
		if not transition and panel=="wave":
			if run.waves: next_wave()
			else:
				panel = "map"
				cursor = 0
				if run.chests: chest()
		queue_redraw()
		return
	if panel and not paused:
		if panel=="room" and Input.is_action_just_pressed("pause"):
			paused = true
			queue_redraw()
		else:
			navigate()
		return
	if paused and not result and Input.is_action_just_pressed("interact"):
		paused = false
		panel = ""
		result = "포기"
		concluded()
		return
	if paused and panel and Input.is_action_just_pressed("pause"):
		paused = false
		queue_redraw()
		return
	if not panel and not paused and not result:
		for action in ["element1","element2"]:
			if Input.is_action_just_pressed(action): pending[action] = true
	super(delta)
	if dead==60:
		shown += 1
		if prize and shown in range(24,24+12*prize.loot.size(),12):
			sound_requested.emit("loot")
		if shown==8 and prize:
			sound_requested.emit("stamp")

# Rewards are paid the moment the boss falls, so closing the game afterwards loses nothing.
func concluded():
	var win = result=="승리"
	if win and f.boss is Mob:
		run.gain(f)
		run.kill(L.boss_id())
		panel = "wave"
		transition = 22
		result = ""
		return
	var earned = run.earned(win)
	P.give(earned)
	if win:
		prize = P.win(L.boss_id(),L.level_id(),elapsed/60.0,f.hits,f.parries+f.dodges,f.best_combo)
	else:
		P.store()
		prize = {"loot":{},"news":[],"first":false}
	for id in earned:
		prize.loot[id] = prize.loot.get(id,0)+earned[id]
	for id in prize.loot:
		for i in mini(6,prize.loot[id]):
			drops.append({"id":id,"vx":randf_range(-2.1,2.1),"vy":randf_range(-5.2,-2.6),"wait":drops.size()%9*2})

func feedback():
	super()
	if f.time<f.cast.until:
		var c = Color(E.colors[f.cast.flash])
		var target = f.b-Vector2(0,24)
		if f.cast.flash==2:
			draw_polyline(PackedVector2Array([target+Vector2(8,-140),target+Vector2(-10,-72),target+Vector2(8,-78),target]),c,3)
		else:
			draw_arc(target,12+(f.cast.until-f.time)*2,0,TAU,20,c,3)
	if f.time<f.cast.shield: draw_arc(f.p-Vector2(0,18),32,0,TAU,24,GOLD,2)
	if f.cast.id>=0:
		var at = f.b if f.cast.id==10 else f.cast.at
		draw_arc(at,16+f.time%7,f.time*0.4,f.time*0.4+4,16,GOLD,3)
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

func results():
	var won = result=="승리"
	var panel = Rect2(50,44,380,196)
	overlay.draw_rect(panel,Color("1b1c2e"))
	overlay.draw_rect(panel.grow(-2),Color("2e2c42"))
	label(66,72,"승리" if won else result,24,GOLD if won else SILVER)
	label(126,70,"%s   %s" % [L.BOSS_NAMES[L.boss],L.LEVEL_NAMES[L.level]],12,SILVER)
	var lines = [["시간","%d:%02d" % [(spent+elapsed)/3600,(spent+elapsed)/60%60]],["피격",str(f.hits)],["완벽 패링",str(f.parries)],["완벽 회피",str(f.dodges)],["최대 콤보",str(f.best_combo)]]
	if not won:
		lines.append(["남은 보스 체력","%d%%" % ceili(100*f.boss.hp/f.boss.cfg.hp)])
	for i in lines.size():
		label(66,96+i*17,lines[i][0],12,SKY)
		label(158,96+i*17,lines[i][1],12,SILVER)
	if prize:
		if won and shown>=4:
			var big = 72 if shown<8 else 48
			var width = TEXT.get_string_size(prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
			var at = Vector2(398-width/2,99+(big-48)/3)
			overlay.draw_string_outline(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,8,INK)
			overlay.draw_string(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,RANKS[prize.grade])
		label(222,96,("보상 100%" if won else "보상 60%")+("   첫 처치 2배" if prize.first else ""),12,GOLD)
		var row = 0
		for id in prize.loot:
			var age = shown-24-row*12
			if age>=0:
				var y = 113+row*16
				Menus.icon(overlay,id,Vector2(230,y-4))
				label(242,y,P.G.materials[id].name,12)
				label(352,y,"x%d" % prize.loot[id],12,GOLD)
			row += 1
		for i in prize.news.size():
			label(66,194+i*15,prize.news[i],12,JADE)
	label(66,230,S.text("{interact} 허브로          {potion} 다시 도전"),12,GOLD)

func pin(i):
	return Vector2(99+i%4*93,81+i/4*57)

func foreground():
	super()
	if not result and not paused:
		label(178,12,"Lv.%d  %d SP" % [run.level,run.points],10,GOLD)
		for i in 2:
			var pair = run.equipped[i]
			if pair:
				label(9+i*118,52,S.name_of("element"+str(i+1))+" "+E.skills[pair[0]][pair[1]],12,Color(E.colors[pair[0]]) if f.time>=f.cast.ready[i] else SKY)
		var left = 83 if run.slot else 39
		overlay.draw_rect(Rect2(left,17,121 if run.slot else 98,18),Color("3e3546"))
		var title = "잠김" if run.active<0 else Run.K.names[run.slot][run.active]
		label(left,31,S.name_of("skill")+" "+title,12,GOLD if f.time>=f.weapon.ready_at else SKY)
		if not run.slot: label(142,31,S.name_of("potion")+" ×%d" % f.potions,12)
	if panel and not paused and panel!="wave":
		overlay.draw_rect(Rect2(0,0,480,270),Color("121322f5"))
		label(28,30,L.BOSS_NAMES[L.boss]+"   /   "+Run.NAMES[run.rooms[run.here]],12,GOLD)
		label(287,30,"HP %d   약 %d   %d G" % [f.hp,f.potions,run.gold],12)
		overlay.draw_line(Vector2(28,42),Vector2(452,42),SHADE)
		draw_panel()
		var hint = "방향키 선택    Enter 확인    {tree} 트리    {map} 지도    Esc 뒤로"
		if panel=="tree": hint = "← → 트리 전환   ↑ ↓ 선택   Enter 투자   {element1} / {element2} 장착   {map} 지도"
		if panel=="chest": hint = "← → 선택   Enter 확인   교체 시 포인트 환급"
		label(30,252,S.text(hint),12,SKY)
	if transition:
		overlay.draw_rect(Rect2(0,0,480,270),Color(0,0,0,transition/14.0 if panel!="wave" else 0.0))

func draw_panel():
	var list = options()
	if panel=="chest":
		var rim = Color(E.rims[run.offer[1]-1]) if run.offer else GOLD
		for r in range(5,0,-1):
			overlay.draw_circle(Vector2(240,107),r*13,Color(rim,0.04))
		for y in [92,112]:
			overlay.draw_rect(Rect2(206,y,68,18),Color("694035"))
			overlay.draw_rect(Rect2(206,y,68,18),rim,false,3)
		overlay.draw_rect(Rect2(235,103,10,14),rim)
		label(191,161,E.grade[run.offer[1]-1]+"   /   "+E.names[run.offer[0]] if run.offer else "속성 상자",12,rim)
		for i in list.size():
			label(240-list.size()*52+104*i,207,("◆ " if cursor==i else "")+list[i],12,GOLD if cursor==i else SKY)
	elif panel=="tree" and page:
		var id = run.elements.keys()[page-1]
		var grade = run.elements[id].grade
		label(38,65,"%s   %s    ×%.2f      %d SP" % [E.names[id],E.grade[grade-1],E.scale[grade-1],run.points],12,Color(E.rims[grade-1]))
		for i in list.size():
			var x = 38+208*(i/4)
			var y = 93+30*(i%4)
			overlay.draw_rect(Rect2(x,y-16,194,23),SHADE if cursor!=i else Color("61452f"))
			label(x+7,y,list[i],12,GOLD if run.has(id,i) else SILVER)
			var key = run.equipped.find([id,i])
			var status = E.grade[int(E.tier[i])-1] if grade<E.tier[i] else ("%d SP" % E.cost[i])
			if run.has(id,i): status = "완료" if key<0 else S.name_of("element"+str(key+1))
			label(x+143,y,status,12,SKY)
		label(40,222,"속성  %d / %d" % [page,run.elements.size()],12,JADE)
	elif panel=="tree":
		label(42,65,"%s    Lv.%d    XP %d / %d    %d SP" % [L.NAMES[run.slot],run.level,run.xp,Run.K.threshold+run.level*Run.K.slope,run.points],12,GOLD)
		for i in list.size():
			var x = 38+208*(i/4)
			var y = 93+30*(i%4)
			var rank = run.ranks[i]
			overlay.draw_rect(Rect2(x,y-16,194,23),SHADE if cursor!=i else Color("61452f"))
			label(x+7,y,("◆ " if i==run.active else "")+list[i],12,GOLD if rank else SILVER)
			label(x+146,y,"%d / 3" % rank,12,SKY)
		var n = run.ranks[cursor]
		var cost = "최대" if n==Run.K.rank else "%d SP" % Run.K.cost[n]
		label(40,222,"장착" if cursor<4 and n and cursor!=run.active else "해금 / 강화   "+cost,12,JADE)
	elif panel=="map":
		for i in list:
			for j in run.cleared:
				if run.adjacent(i,j):
					overlay.draw_line(pin(i),pin(j),SKY,2)
		for i in list:
			var at = pin(i)
			var rect = Rect2(at-Vector2(33,16),Vector2(66,32))
			var locked = run.rooms[i]=="boss" and run.rooms.find_key("key") not in run.cleared
			overlay.draw_rect(rect,Color("254342") if i in run.cleared else SHADE)
			overlay.draw_rect(rect,GOLD if i==list[cursor] else SKY,false,2)
			label(at.x-22,at.y+4,("◆ " if i==run.here else "◇ ")+Run.NAMES[run.rooms[i]],12,JADE if i in run.cleared else SILVER)
			if locked:
				overlay.draw_rect(Rect2(at.x+19,at.y-4,10,9),GOLD)
				overlay.draw_rect(Rect2(at.x+21,at.y-9,6,7),GOLD,false)
		label(30,229,"열쇠 획득" if run.rooms.find_key("key") in run.cleared else "열쇠가 필요합니다",12,GOLD)
	elif panel=="shop":
		for i in list.size():
			var y = 68+i*24
			if cursor==i: overlay.draw_rect(Rect2(74,y-15,326,21),SHADE)
			label(85,y,list[i],12,GOLD if i==cursor else SILVER)
			label(345,y,"%d G" % Run.C.prices[i],12,SKY)
	else:
		label(128,134,S.text("정비 완료   ·   {map} 다음 방 선택"),12,GOLD)

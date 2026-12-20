extends "res://arena.gd"
# A stage keeps progression between encounters. Only materials and boss records persist.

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
var spark = 0
var unlocked = -1

func map_step(list,dir):
	var best = INF
	if dir==Vector2.ZERO: return
	var origin = pin(list[cursor])
	for i in list.size():
		var delta = pin(list[i])-origin
		var ahead = delta.dot(dir)
		if ahead<=0: continue
		var score = ahead+absf(delta.cross(dir))*5
		if score<best:
			best = score
			cursor = i

func _unhandled_input(event):
	if panel!="map" or paused or transition: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var list = options()
		for i in list.size():
			if Rect2(pin(list[i])-Vector2(33,16),Vector2(66,32)).has_point(event.position):
				cursor = i
				travel(list[i])
				get_viewport().set_input_as_handled()
				return

func unlock():
	var node = cursor/3 if cursor<12 else cursor-8
	var rank = run.ranks[node]
	var before = run.points
	if cursor<12 and cursor%3!=rank:
		if cursor%3<rank:
			run.active = node
			sound_requested.emit("menu_ok")
		else: sound_requested.emit("parry_miss")
		return
	if node<4 and rank and run.points>=Run.K.cost[rank]: run.active = node
	run.learn(node)
	if run.points<before:
		spark = 18
		unlocked = cursor
		sound_requested.emit("loot")
	else: sound_requested.emit("parry_miss")
var transition = 0
var spent = 0
var notice = 0
var totals = [0,0,0,0]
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
	run.prepare(L.level==2)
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
	transition = int(Run.C.transition)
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
		cursor = run.visible_rooms().find(run.here) if panel=="map" else 0
	elif panel!="chest" and Input.is_action_just_pressed("tree"):
		page = 0
		panel = "map" if panel=="tree" else "tree"
		cursor = run.visible_rooms().find(run.here) if panel=="map" else 0
	elif panel!="chest" and (Input.is_action_just_pressed("map") or Input.is_action_just_pressed("pause")):
		panel = "room" if panel=="map" else "map"
		cursor = run.visible_rooms().find(run.here) if panel=="map" else 0
	elif list:
		var dir = int(Input.is_action_just_pressed("ui_right") or Input.is_action_just_pressed("ui_down"))-int(Input.is_action_just_pressed("ui_left") or Input.is_action_just_pressed("ui_up"))
		if panel=="map":
			map_step(list,Vector2(int(Input.is_action_just_pressed("ui_right"))-int(Input.is_action_just_pressed("ui_left")),int(Input.is_action_just_pressed("ui_down"))-int(Input.is_action_just_pressed("ui_up"))))
		else:
			cursor = posmod(cursor+dir,16 if panel=="tree" and not page else list.size())
		if panel=="tree" and page and (Input.is_action_just_pressed("element1") or Input.is_action_just_pressed("element2") or Input.is_action_just_pressed("ui_accept")):
			run.invest(run.elements.keys()[page-1],cursor,int(Input.is_action_just_pressed("element2")))
		elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact"):
			if panel=="map":
				travel(list[cursor])
			elif panel=="chest": choose_offer(list[cursor])
			elif panel=="tree" and not page: unlock()
			elif panel=="shop":
				sound_requested.emit("menu_ok" if run.buy(cursor,f) else "parry_miss")
				if run.chests: chest()
	queue_redraw()

func _physics_process(delta):
	if spark: spark -= 1
	if notice and not paused: notice -= 1
	if transition:
		spent += 1
		transition -= 1
		if not transition and panel=="wave":
			if run.waves: next_wave()
			else:
				panel = "map"
				cursor = run.visible_rooms().find(run.here)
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
	if f.run and paused and not result and Input.is_action_just_pressed("interact"):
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
		var previous = run.level
		run.gain(f)
		if previous!=run.level: notice = 100
		totals[0] += f.hits
		totals[1] += f.parries
		totals[2] += f.dodges
		totals[3] = maxi(totals[3],f.best_combo)
		run.kill(L.boss_id())
		panel = "wave"
		transition = int(Run.C.death)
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

func arts():
	var cast = f.cast
	var id = cast.visual
	var age = f.time-cast.started
	var t = age*0.32
	var p = f.p-Vector2(0,21)
	var q = cast.impact
	var floor_y = f.cfg.floor
	var end = Vector2(q.x,floor_y)
	var d = Vector2(f.face,0)
	if cast.field_end>f.time:
		for i in 7:
			var offset = Vector2((i-3)*14,-3-abs(sin(f.time*0.07+i))*9)
			T.star(self,cast.field_pos+offset,Color(E.colors[cast.field]),3)
	if cast.shield>f.time:
		for i in 6:
			draw_arc(p,34,i*PI/3+0.04,(i+1)*PI/3,2,GOLD,2)
	if cast.id==10:
		q = cast.marked.pos-Vector2(0,30)
		for j in [-1,1]: fx.cut(self,q+Vector2(-18,18*j),q+Vector2(18,-18*j),5,Color("bc91dc"))
		draw_arc(q,22+sin(t)*3,t,t+TAU,4,Color("bc91dc"),2)
	if cast.id==15:
		for arrow in cast.arrows:
			fx.cut(self,arrow.at-d*34,arrow.at,5,JADE)
			T.star(self,arrow.at,SILVER,4)
	if id<0 or (age>21 and cast.id!=id and f.time-cast.landed>9): return
	var c = Color(E.colors[(id-16)/2]) if id>=16 else [GOLD,Color("e89c66"),JADE,Color("b4d576")][id/4]
	var at = cast.at
	var fade = clampf((22-age)/6.0,0,1)
	match id:
		1:
			fx.sweep(self,at,Vector2(18,37),-1.55,3.1,1,0,10,c,1,PI if d.x<0 else 0)
			for i in 3: fx.cut(self,at-Vector2(d.x*45,i*12-12),at+Vector2(10,i*12-12),2,c)
		2:
			for i in [-1,1]: fx.cut(self,p+Vector2(16*i,-86),p+Vector2(13*i,24),6,c,fade)
		3:
			for i in 3:
				var mid = cast.source+Vector2(d.x*i*18,-6)
				var ray = Vector2(51,32-i*32)
				fx.cut(self,mid-ray,mid+ray,7,c,fade)
		5:
			for i in 2:
				fx.sweep(self,p,Vector2(51,15),t+i*PI,2.9,1,0,8,c,1,-0.22)
			var side = Vector2(cos(t),sin(t)*0.32)
			draw_line(p,p+side*48,SILVER,3)
			draw_rect(Rect2(p+side*48-Vector2(6,9),Vector2(12,18)),c)
		6:
			if f.grounded:
				for i in range(-4,5):
					if not i: continue
					var base = f.p+Vector2(i*22,0)
					fx.cut(self,base,base+Vector2(i*7,-75+abs(i)*12),17,c)
			else: fx.sweep(self,p,Vector2(32,40),t,4,1,0,8,c)
		7:
			fx.sweep(self,at,Vector2(18,18),t,4.7,1,0,5,c)
			var side = Vector2.RIGHT.rotated(t*2)
			draw_line(at-side*13,at+side*8,SILVER,3)
			draw_line(at+side*8-side.orthogonal()*10,at+side*8+side.orthogonal()*10,GOLD,9)
		9,16:
			var mid = p if id==9 else q
			for i in 5:
				var radius = 45-i*3 if id==9 else 15+i*7
				fx.sweep(self,mid+Vector2(0,19-i*12),Vector2(radius,13),t+i*1.8,5,1,0,6,c,1,0.2 if id==9 else -0.12)
				if id==16: fx.cut(self,mid+Vector2(i*9-18,10),mid+Vector2(i*13-26,-45-i%2*20),9,c,fade)
		11:
			for i in [-1,1]:
				fx.cut(self,cast.source-Vector2(25,18*i),p+Vector2(40,12*i),7,c,fade)
				fx.cut(self,p+Vector2(-16,24*i),p+Vector2(23,-18*i),5,c,fade)
		13,14:
			fx.cut(self,at-d*40,at,6,c)
			if id==13:
				for i in 10:
					var ray = Vector2.RIGHT.rotated(i*TAU/10)
					fx.cut(self,at+ray*5,at+ray*(34+i%3*7),7,Color("ff944e"))
			else:
				for i in 3: fx.sweep(self,at+Vector2(0,-16*i),Vector2(26,10),t+i,TAU,1,0,4,SKY,1,0.3)
		17:
			for i in 8:
				var base = cast.source.lerp(p,i/8.0)+Vector2(0,18)
				fx.cut(self,base,base+Vector2(-18*d.x,-22-i%3*12),14,c,fade)
		18:
			fx.cut(self,cast.source-d*10,q+d*40,16,c,fade)
			for i in [-1,1]: fx.cut(self,q+Vector2(-14*d.x,i*19),q+d*40,7,c,fade)
		19:
			for i in range(-4,5):
				var base = end+Vector2(i*14,0)
				fx.cut(self,base,base+Vector2(i*4,-27-i*i%3*19),14,c,fade)
		20,21:
			for j in [-1,1]:
				var last = q-Vector2(0,135) if id==20 else cast.source
				for i in 8:
					var next = (q-Vector2(0,135)).lerp(q,(i+1)/8.0) if id==20 else cast.source.lerp(p,(i+1)/8.0)
					var offset = j*(5+sin(i*4+t)*10)
					next += Vector2(offset,0) if id==20 else Vector2(0,offset)
					draw_line(last,next,Color("79c5e4"),4)
					draw_line(last,next,c,2)
					last = next
		22:
			for i in 14:
				var spot = q+Vector2(sin(i*4)*42,cos(i*2)*19+12-age)
				draw_circle(spot,10+i%6,Color(c.darkened(0.35),0.68*fade))
				draw_arc(spot,9,PI,TAU,10,c)
				T.star(self,spot,c.lightened(0.5),3)
		23:
			for i in [-1,0,1]:
				var point = cast.source.lerp(q,0.68+i*0.28)+Vector2(0,14*i)
				fx.cut(self,point-d*33,point+d*10,6,c,fade)
		24:
			for i in [-1,1]:
				for j in 4: fx.cut(self,p+Vector2(i*12,12-j*6),p+Vector2(i*(34+5*j),-j*14),6,c,fade)
		25:
			for i in [-1,0,1]:
				var base = end+Vector2(i*19,0)
				fx.cut(self,base-Vector2(0,190),base,23 if i==0 else 6,c,fade)
			fx.cut(self,q-Vector2(54,26),q+Vector2(54,-26),8,c,fade)
			T.star(self,q-Vector2(0,26),c,18)

func feedback():
	super()
	arts()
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
	var lines = [["시간","%d:%02d" % [(spent+elapsed)/3600,(spent+elapsed)/60%60]],["피격",str(totals[0]+f.hits)],["완벽 패링",str(totals[1]+f.parries)],["완벽 회피",str(totals[2]+f.dodges)],["최대 콤보",str(maxi(totals[3],f.best_combo))]]
	if not won and not f.boss is Mob:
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
		if notice: label(16,72,"LEVEL UP   +SP",12,GOLD)
		if f.boss is Mob: plate(300,51,"%d G   ·   남은 웨이브 %d" % [run.gold,run.waves.size()],GOLD)
		label(178,12,"Lv.%d  %d SP" % [run.level,run.points],10,GOLD)
		for i in 2:
			var pair = run.equipped[i]
			if pair:
				plate(9+i*118,52,S.name_of("element"+str(i+1))+" "+E.skills[pair[0]][pair[1]],Color(E.colors[pair[0]]) if f.time>=f.cast.ready[i] else SKY)
		var left = 83 if run.slot else 39
		overlay.draw_rect(Rect2(left,17,122 if run.slot else 157,18),Color("3e3546"))
		var title = "잠김" if run.active<0 else Run.K.names[run.slot][run.active]
		label(left,31,S.name_of("skill")+" "+title,12,GOLD if f.time>=f.weapon.ready_at else SKY)
		if f.time<f.weapon.ready_at: label(174 if run.slot else 137,30,"%.1f" % ((f.weapon.ready_at-f.time)/60.0))
		if not run.slot: label(171,31,S.name_of("potion")+" ×%d" % f.potions,12)
	if panel and not paused and panel!="wave":
		overlay.draw_rect(Rect2(0,0,480,270),Color("141526"))
		label(28,30,L.BOSS_NAMES[L.boss]+"   /   "+Run.NAMES[run.rooms[run.here]],12,GOLD)
		label(287,30,"HP %d   약 %d   %d G" % [f.hp,f.potions,run.gold],12)
		overlay.draw_line(Vector2(28,42),Vector2(452,42),SHADE)
		draw_panel()
		var hint = "방향키 선택    Enter 확인    {tree} 트리    {map} 지도    Esc 뒤로"
		if panel=="tree": hint = "← → 트리 전환   ↑ ↓ 선택   Enter 투자   {element1} / {element2} 장착   {map} 지도"
		if panel=="tree" and not page: hint = "← → 트리 전환    ↑ ↓ 선택    Enter 해금 · 강화 · 장착    {map} 지도"
		if panel=="chest": hint = "← → 선택   Enter 확인   교체 시 포인트 환급"
		label(30,252,S.text(hint),12,SKY)
	if transition:
		overlay.draw_rect(Rect2(0,0,480,270),Color(0,0,0,transition/14.0 if panel!="wave" else 0.0))

const MARKS = {
	"start":[64,124,126,124,64,64,64],
	"fight":[65,99,54,28,62,42,65],
	"key":[56,68,68,56,16,28,24],
	"chest":[62,65,127,119,127,65,127],
	"shop":[62,127,85,0,65,93,127],
	"rest":[8,12,46,62,119,119,62],
	"boss":[65,73,107,127,62,42,62],
	"gold":[28,62,107,107,107,62,28]
}

func mark(at,kind,color):
	for y in 7:
		for x in 7:
			if MARKS[kind][y] & (64>>x):
				overlay.draw_rect(Rect2(at+Vector2(x,y)*2,Vector2(2,2)),color)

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
		var effects = [
			["공격 시 지속 피해","화염 장판","화염 돌진","화상 처치 후 다음 적에게 폭발"],
			["감속 · 그로기 강화","둔화와 그로기","냉기 장판","그로기 중 피해 증가"],
			["3타마다 추가 전격","즉시 낙뢰","무적 돌진","완벽 회피 시 낙뢰"],
			["중첩마다 받는 피해 증가","독 장판","독침 3회 발사","최대 중첩 시 폭발"],
			["완벽 패링 시 회복","적 탄을 지우는 방벽","빛으로 심판","치명 피해를 한 번 견딤"]]
		label(40,222,"속성  %d / %d" % [page,run.elements.size()],12,JADE)
		label(164,222,effects[id][cursor] if cursor<4 else "해당 효과 강화",12,SILVER)
	elif panel=="tree":
		label(42,65,"%s    Lv.%d    XP %d / %d    %d SP" % [L.NAMES[run.slot],run.level,run.xp,Run.K.threshold+run.level*Run.K.slope,run.points],12,GOLD)
		overlay.draw_line(Vector2(30,71),Vector2(410,71),SHADE,2)
		for x in [30,306,410]: overlay.draw_line(Vector2(x,71),Vector2(x,92 if x!=30 else 186),SHADE,2)
		for y in [102,130,158,186]: overlay.draw_line(Vector2(30,y),Vector2(39,y),SHADE,2)
		for info in [[39,"고유 스킬"],[267,"공격"],[369,"방식"]]:
			label(info[0],85,info[1],12,SKY)
		for i in 16:
			var node = i/3 if i<12 else i-8
			var tier = i%3 if i<12 else 0
			var rank = run.ranks[node]
			var x = [39,161,198][tier] if i<12 else (365 if i==15 else 262)
			var y = 92+28*(i/3 if i<12 else (i-12)%3)
			var width = (111 if not tier else 27) if i<12 else 88
			var rect = Rect2(x,y,width,21)
			var owned = rank>tier
			var available = run.available(node) and rank>=tier
			var rim = JADE if owned else SKY if available else Color("585870")
			if tier or i in [13,14]:
				var start = rect.position+Vector2(0,10) if tier else rect.position+Vector2(44,0)
				overlay.draw_line(start,start-(Vector2(12,0) if tier else Vector2(0,8)),rim,2)
			overlay.draw_rect(rect,Color("61452f") if cursor==i else Color("204247") if owned else SHADE)
			overlay.draw_rect(rect,GOLD if cursor==i else rim,false,2 if cursor==i else 1)
			var text = ["","I","II"][tier] if tier else list[node]
			label(x+6,y+15,text,12,GOLD if cursor==i else SILVER if available else rim)
			if node==run.active and not tier: label(x+95,y+15,S.name_of("skill"),10,GOLD)
			if i>=12:
				for j in 3: overlay.draw_rect(Rect2(x+65+j*6,y+8,4,6),JADE if j<rank else INK)
			if spark and i==unlocked:
				overlay.draw_rect(rect.grow((18-spark)*0.45),Color(GOLD,spark/18.0),false,2)
				for j in 6: T.star(overlay,rect.get_center()+Vector2.RIGHT.rotated(j*PI/3)*(28-spark),GOLD,3)
		var selected = cursor/3 if cursor<12 else cursor-8
		var n = run.ranks[selected]
		var cost = "최대" if n==Run.K.rank else "%d SP" % Run.K.cost[n]
		if not run.available(selected) or (cursor<12 and cursor%3>n): cost = "앞 칸 필요"
		elif cursor<12 and cursor%3<n: cost = "장착 중" if run.active==selected else "장착"
		var desc = [
			["기 소모 돌진 베기","날아가며 적 탄을 지움","공중에서 사용 · 착지 충격","후퇴 3연격 · 다음 패링 강화"],
			["지면 충격파","이동 다단 공격 · 경직 방지","도약 강타 · 높은 그로기","왕복 투척 · 적 경직"],
			["무적 연격","회오리로 적 탄을 지움","3초간 타격을 쌓아 폭발","무적 관통 돌진"],
			["마우스 위치에 사격","폭발 · 높은 그로기","2초간 둔화","화살 3발 직선 관통"]]
		var details = desc[run.slot]+["공격 피해 증가","공격 거리 증가","공격 준비와 회수 단축","차기 속사 연장 · 둔화 적 피해 증가" if run.slot==3 else "무기 특성 강화"]
		label(183,222,"스킬 피해 +%d%%" % roundi(Run.K.power*100) if cursor<12 and cursor%3 else details[selected],12,SILVER)
		label(40,222,cost,12,JADE)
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
			mark(at-Vector2(25,7),run.rooms[i],JADE if i in run.cleared else GOLD)
			label(at.x-6,at.y+4,Run.NAMES[run.rooms[i]],12,JADE if i in run.cleared else SILVER)
			if i==run.here:
				overlay.draw_colored_polygon(PackedVector2Array([at+Vector2(-5,-23),at+Vector2(5,-23),at+Vector2(0,-18)]),JADE)
			if locked:
				overlay.draw_rect(Rect2(at.x+19,at.y-4,10,9),GOLD)
				overlay.draw_rect(Rect2(at.x+21,at.y-9,6,7),GOLD,false)
		label(328,229,"Lv.%d   %d SP" % [run.level,run.points],12,JADE)
		if notice: label(177,229,"LEVEL UP",12,GOLD)
		label(30,229,"열쇠 획득" if run.rooms.find_key("key") in run.cleared else "열쇠가 필요합니다",12,GOLD)
	elif panel=="shop":
		label(76,231,"약 강화 %d/3     재굴림 %d     %d SP" % [run.upgrades,run.rerolls,run.points],12,JADE)
		for i in list.size():
			var y = 68+i*24
			if cursor==i: overlay.draw_rect(Rect2(74,y-15,326,21),SHADE)
			label(85,y,list[i],12,GOLD if i==cursor else SILVER)
			label(345,y,"%d G" % Run.C.prices[i],12,SKY)
	else:
		label(128,134,S.text("정비 완료   ·   {map} 다음 방 선택"),12,GOLD)

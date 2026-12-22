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
	var g = f.boss
	music.pitch_scale = move_toward(music.pitch_scale,[1.0,1.08,0.94,1.16][g.stage()] if not result else 1.0,0.004)
	hush = move_toward(hush,7.0 if (g.winded or g.stun) and not result else 0.0,0.35)
	music.level()
	music.volume_db -= hush

func look():
	return P.data.equipped if L.go else {}

func _physics_process(delta):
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
	label(66,237,S.text("{interact} 허브로          {potion} "+(("다음 층으로" if L.climb else "다시 도전") if won else "다시 도전")),12,GOLD)

func foreground():
	super()
	if not f.build:
		return
	skill_line(f.potions)

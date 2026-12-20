extends "res://arena.gd"
# A boss fight started from the camp, with its rewards.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const E = preload("res://data/elements.json").data
const K = preload("res://data/skills.json").data
const RANKS = {"S":Color("fbb954"),"A":Color("8fd68a"),"B":Color("9fc3d8"),"C":Color("a9a4b5")}
var prize := {}
var lesson := {}
var shown := 0
var drops := []

func _ready():
	super()
	if L.go:
		L.sync()
		f = Fight.new(L.equipped(),L.enemy())
		L.suit_up(f)
	var music = preload("res://music.gd").new()
	add_child(music)
	music.tune(L.boss_id())

func look():
	return P.data.equipped if L.go else {}

func _physics_process(delta):
	if not paused and not result:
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
	var won = result=="승리"
	var type = P.G.weapons.keys()[L.slot]
	if not won:
		lesson = P.train(type,L.level_id(),false,"C",1-f.boss.hp/f.boss.cfg.hp)
		return
	prize = P.win(L.boss_id(),L.level_id(),elapsed/60.0,f.hits,f.parries+f.dodges,f.best_combo)
	lesson = P.train(type,L.level_id(),true,prize.grade,1.0)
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
	var panel = Rect2(50,44,380,196)
	overlay.draw_rect(panel,Color("1b1c2e"))
	overlay.draw_rect(panel.grow(-2),Color("2e2c42"))
	label(66,72,"승리" if won else "패배",24,GOLD if won else SILVER)
	label(126,70,"%s   %s" % [L.BOSS_NAMES[L.boss],L.LEVEL_NAMES[L.level]],12,SILVER)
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
			var at = Vector2(398-width/2,99+(big-48)/3)
			overlay.draw_string_outline(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,8,INK)
			overlay.draw_string(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,RANKS[prize.grade])
		label(222,96,"전리품"+("   첫 처치 2배" if prize.first else ""),12,GOLD)
		var row = 0
		for id in prize.loot:
			var age = shown-24-row*12
			if age>=0:
				var y = 116+row*18
				Menus.icon(overlay,id,Vector2(230,y-4))
				label(242,y,P.G.materials[id].name,12)
				label(352,y,"x%d" % prize.loot[id],12,GOLD)
			row += 1
		for i in prize.news.size():
			label(66,194+i*15,prize.news[i],12,JADE)
	if lesson and shown>=12:
		var m = P.data.mastery[lesson.type]
		label(222,190,"%s 숙련도 %d" % [L.NAMES[L.slot],m.level],12,SKY)
		label(352,190,"+%d" % lesson.gain,12,GOLD)
		bar(222,196,190,5,float(m.xp)/P.need(m.level) if m.level<P.K.mastery.max else 1.0,JADE)
		if lesson.to>lesson.from:
			label(222,212,"레벨 업! 수련장에서 쓸 점수 %d" % P.points(lesson.type),12,GOLD if shown%20<14 else SILVER)
	label(66,230,S.text("{interact} 허브로          {potion} 다시 도전"),12,GOLD)

func foreground():
	super()
	if result or paused or not f.build:
		return
	var build = f.build
	for i in 2:
		var id = build.elements[i]
		if id:
			var left_time = (f.cast.ready[i]-f.time)/60.0
			plate(9+i*118,52,S.name_of("element"+str(i+1))+" "+E.kinds[id].active+("  %.0f" % ceilf(left_time) if left_time>0 else ""),Color(E.kinds[id].color) if left_time<=0 else SKY)
	var left = 83 if build.slot else 39
	overlay.draw_rect(Rect2(left,17,122 if build.slot else 157,18),Color("3e3546"))
	var ready = f.time>=f.weapon.ready_at and build.active>=0 and (build.slot or build.active or f.weapon.energy)
	label(left,31,S.name_of("skill")+" "+("수련장에서 해금" if build.active<0 else K.names[build.slot][build.active]),12,GOLD if ready else SKY)
	if f.time<f.weapon.ready_at: label(174 if build.slot else 137,30,"%.1f" % ((f.weapon.ready_at-f.time)/60.0))
	if not build.slot: label(171,31,S.name_of("potion")+" ×%d" % f.potions,12)

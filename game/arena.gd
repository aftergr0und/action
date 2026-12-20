extends "res://pixels.gd"

signal sound_requested(cue: String)

const Fight = preload("res://fight.gd")
const T = preload("res://telegraph.gd")
var debug := false
var freeze := 0
var slow := 0
var fraction := 0.0
var shake := 0
var blink := false
var hurt := 0
var pulse := 0
var dead := 0
var effects := []
var ghosts := []
var log_hits := []
var recent := 0.0
var walking := false
var marching := false
var f = Fight.new()
const TEXT = preload("res://assets/fonts/Galmuri11.ttf")
const SMALL = preload("res://assets/fonts/Galmuri9.ttf")
var paused := false
var result := ""
var elapsed := 0
var pending := {}

func _physics_process(_delta):
	if Input.is_action_just_pressed("debug_view"):
		debug = not debug
		queue_redraw()
	if result != "":
		dead = mini(dead+1,24)
		blink = false
		shake = 0
		if dead == 24:
			effects.clear()
		queue_redraw()
		if Input.is_action_just_pressed("potion"):
			get_tree().reload_current_scene()
		elif Input.is_action_just_pressed("pause"):
			get_tree().quit()
		return
	if Input.is_action_just_pressed("pause"):
		paused = not paused
		pending.clear()
		queue_redraw()
	if paused:
		return
	for action in ["jump","parry","dodge","light","heavy","skill","potion"]:
		if Input.is_action_just_pressed(action):
			pending[action] = true
	var held := {}
	for action in ["left","right","down"]:
		if Input.is_action_pressed(action):
			held[action] = true
	if Input.is_action_pressed("heavy"):
		held.held = true
	advance_frame(held)

func advance_frame(held := {}):
	if not f.boss.intro:
		elapsed += 1
	while log_hits and elapsed - log_hits.front().x >= 600:
		recent -= log_hits.pop_front().y
	blink = false
	shake = maxi(0,shake-1)
	for fx in effects.duplicate():
		fx.life -= 1
		if fx.life <= 0:
			effects.erase(fx)
	queue_redraw()
	if freeze:
		freeze -= 1
		return
	if slow:
		slow -= 1
		fraction += f.cfg.slow_rate
		if fraction < 1:
			return
		fraction -= 1
	else:
		ghosts.clear()
	pending.merge(held)
	var old_p = f.p
	var old_b = f.b
	var health = f.boss.hp
	var energy = f.weapon.energy
	hurt = maxi(0,hurt-1)
	pulse = maxi(0,pulse-1)
	f.step(pending)
	walking = old_p.x != f.p.x
	marching = old_b.x != f.b.x
	if f.weapon.energy > energy:
		pulse = 10
	if f.boss.hp < health:
		var damage = health - f.boss.hp
		recent += damage
		log_hits.append(Vector2(elapsed,damage))
		effects.append({"at":f.b-Vector2(6,49),"life":25,"kind":"damage","amount":damage,"counter":f.weapon.move=="counter"})
	if slow and (ghosts.is_empty() or ghosts.back().distance_to(old_p) >= 6):
		ghosts.append(old_p)
		if ghosts.size() > 3:
			ghosts.pop_front()
	pending.clear()
	for event in f.events:
		sound_requested.emit(event)
		match event:
			"strike":
				blink = true
				freeze = maxi(freeze,2 if f.weapon.move.begins_with("j") else 5)
			"perfect":
				shake = 8
				freeze = 8
			"evade":
				slow = int(f.cfg.slow_frames)
				fraction = 0
				ghosts.append(old_p)
			"hurt":
				shake = 4
				hurt = 8
		if event in ["perfect","block","miss","slam","roar"]:
			var at = f.p - Vector2(-f.face*6,13)
			if event == "miss":
				at = f.p
			elif event == "slam":
				at = f.b
			elif event == "roar":
				at = f.b - Vector2(0,30)
			effects.append({"at":at,"life":16,"kind":event})
	if f.hp <= 0 or f.boss.hp <= 0:
		result = "승리" if f.hp > 0 else "패배"
	queue_redraw()

func label(x, y, text, size := 10, color := SILVER):
	draw_string(SMALL if size == 10 else TEXT, Vector2(x,y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func bar(x,y,w,h,value,c):
	draw_rect(Rect2(x-1,y-1,w+2,h+2), INK)
	draw_rect(Rect2(x,y,roundf(w * value),h), c)

func hud():
	var boss = f.boss
	var w = f.weapon
	draw_rect(Rect2(0,0,320,28), Color("3e3546"))
	bar(6,5,72,6,f.hp/f.cfg.hp,Color("b33831"))
	label(82,12,"%d/%d" % [ceili(f.hp),f.cfg.hp])
	for i in range(int(w.config.capacity)):
		var a = Vector2(10+i*10,18 if pulse and i == w.energy-1 else 21)
		draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(0,-4),a+Vector2(4,0),a+Vector2(0,4)]), SILVER if i < w.energy else INK)
	label(39,26,"L 일섬",12,GOLD if w.energy else SKY)
	label(82,26,"R 약",12)
	label(109,25,"×%d" % f.potions)
	label(183,12,boss.cfg.name,12)
	label(286,11,str(ceili(boss.hp)))
	bar(184,15,130,4,boss.hp/boss.cfg.hp,RUST)
	draw_rect(Rect2(184+roundf(130*boss.cfg.phase),15,1,4),INK)
	bar(184,22,130,3,boss.meter/boss.limit,SILVER if boss.stun and f.time%10 < 5 else GOLD)
	if w.ready_at > f.time:
		label(134,25,"KQ %.1f" % ((w.ready_at-f.time)/60.0))

func _draw():
	var boss = f.boss
	courtyard(f)
	var stage = mini(4,1+int(dead/6.0))
	var tip = garon(f,marching,stage if result == "승리" else 0,blink)
	for i in range(ghosts.size()):
		draw_set_transform(ghosts[i].round(),0,Vector2(f.roll_face,1))
		draw_texture(HERO,Vector2(-8,-24),Color(SILVER,0.28+i*0.14))
	draw_set_transform(Vector2.ZERO)
	swordsman(f,walking,stage if result == "패배" else 0,hurt)
	if result == "":
		if boss.warn:
			T.paint(self,boss.beat.color,boss.area,boss.warn,tip,f.time)
			if boss.id == "slam":
				T.paint(self,boss.beat.color,boss.wave,boss.warn,tip,f.time)
		for shot in boss.shots:
			T.paint(self,shot.data.color,shot.rect,0,Vector2.ZERO,f.time)
	feedback()
	hud()
	if debug:
		diagnostics()
	if paused or result != "":
		if result == "패배":
			tile(0,0,320,180,Color(STONE,0.65))
		draw_rect(Rect2(38,51,244,78), INK)
		label(50,79,"일시정지" if paused else result,24,GOLD)
		label(50,99,"%.1fs" % (elapsed/60.0))
		label(109,100,"피격",12)
		label(137,99,str(f.hits))
		label(165,100,"패링",12)
		label(193,99,str(f.parries))
		label(221,100,"회피",12)
		label(249,99,str(f.dodges))
		label(50,121,"Esc 계속" if paused else "R 다시 도전     Esc 종료",12)

func feedback():
	position = Vector2((shake%3)-1,shake%2) if shake else Vector2.ZERO
	if slow:
		draw_rect(Rect2(0,0,320,180),Color(INK,0.4),false,12)
	if pulse:
		T.star(self,f.p-Vector2(5,20),SILVER,3)
	if f.boss.stun:
		T.star(self,f.b-Vector2(0,46),GOLD,3+f.time%3)
	for fx in effects:
		var age = 16-fx.life
		if fx.kind == "damage":
			var point = fx.at-Vector2(0,25-fx.life)
			var number = str(roundi(fx.amount))
			point.x = clampf(point.x,2,318-SMALL.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)
			point.y = maxf(point.y,40)
			draw_string_outline(SMALL,point,number,HORIZONTAL_ALIGNMENT_LEFT,-1,10,2,Color.BLACK)
			label(point.x,point.y,number,10,GOLD if fx.counter else Color.WHITE)
		elif fx.kind == "roar":
			draw_arc(fx.at,5+age*3,0,TAU,32,SILVER,2)
		elif fx.kind in ["miss","slam"]:
			for i in range(-4,5):
				var dx = i * age * (0.8 if fx.kind == "slam" else 0.3)
				tile(fx.at.x+dx,fx.at.y-3-absf(sin(age*0.2+i))*5,4,3,MIST)
		else:
			if fx.kind == "perfect":
				T.star(self,fx.at,GOLD,fx.life)
				draw_arc(fx.at,5+age*2,0,TAU,24,SILVER)
			for i in range(12 if fx.kind == "perfect" else 5):
				var ray = Vector2.RIGHT.rotated(i*2.4) * (1+i%3)
				draw_line(fx.at+ray*age*0.5,fx.at+ray*(age*0.5+4),GOLD if i%2 else SILVER)

func diagnostics():
	var g = f.boss
	for rect in [f.body(f.p,f.cfg),f.body(f.b,g.cfg),f.weapon.box,g.hitbox,g.wave]:
		if rect.has_area():
			draw_rect(rect,SILVER,false,1)
	for shot in g.shots:
		draw_rect(shot.rect,GOLD,false,1)
	tile(0,28,320,23,Color(INK,0.9))
	var dps = recent * 60 / maxi(1,mini(elapsed,600))
	label(3,38,"%s %df %.1fs DPS10 %.1f AVG %.1f" % [g.pattern.get("name","-"),g.warn,elapsed/60.0,dps,(g.cfg.hp-g.hp)*60/maxi(1,elapsed)])
	label(3,49,"INV%d %.2f-%.2f HIT%d Q%d %.2f/%.2f %s" % [f.dodge_grade(),f.cfg.inv_start,f.inv_end,maxi(0,f.immune_until-f.time),f.parry_grade(),f.cfg.perfect+f.weapon.config.bonus,f.cfg.parry,f.weapon.move])

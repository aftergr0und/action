extends "res://pixels.gd"

signal sound_requested(cue: String)

const Fight = preload("res://fight.gd")
const T = preload("res://telegraph.gd")
var guarding := 0
var invert := 0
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
var training := false
var total := 0.0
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
	if Input.is_action_just_pressed("interact"):
		get_tree().change_scene_to_file("res://arena.tscn")
		return
	if training and Input.is_action_just_pressed("potion"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("debug_view"):
		debug = not debug
		queue_redraw()
	if result != "":
		dead = mini(dead+1,60)
		blink = false
		shake = 0
		if dead<60 and (f.boss.hp>0 or dead%4==0):
			age_effects()
			if f.boss.hp<=0:
				f.time += 1
				f.weapon.tick(f)
		if dead == 60:
			effects.clear()
		queue_redraw()
		if Input.is_action_just_pressed("potion"):
			get_tree().set_meta("retry",true)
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
	f.aim = get_viewport().get_mouse_position()
	if Input.is_action_pressed("light"):
		held.repeat_light = true
	if Input.is_action_pressed("heavy"):
		held.held = true
	advance_frame(held)

func advance_frame(held := {}):
	if not f.boss.intro and (not training or elapsed or pending or held.has("repeat_light")):
		elapsed += 1
	while log_hits and elapsed - log_hits.front().x >= 600:
		recent -= log_hits.pop_front().y
	age_effects()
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

	pending.merge(held)
	var old_p = f.p
	var old_b = f.b
	var health = f.boss.hp
	var energy = f.weapon.energy
	guarding = maxi(0,guarding-1)
	pulse = maxi(0,pulse-1)
	f.step(pending)
	walking = old_p.x != f.p.x
	marching = old_b.x != f.b.x
	if f.weapon.energy > energy:
		pulse = 10
	if f.boss.hp < health:
		var damage = health - f.boss.hp
		total += damage
		if training:
			f.boss.hp = health
		recent += damage
		log_hits.append(Vector2(elapsed,damage))
		if f.weapon.config.has("id") and effects and log_hits.size()>1 and elapsed-log_hits[-2].x<=12:
			for fx in effects.duplicate():
				if fx.kind=="damage":
					damage += fx.amount
					effects.erase(fx)
		effects.append({"at":f.b-Vector2(35*f.boss.face if f.weapon.move=="counter" else 6,96),"life":25,"kind":"damage","amount":damage,"counter":f.weapon.move=="counter"})
	if f.time - f.roll_at < f.cfg.roll:
		ghosts.push_front(old_p)
		if ghosts.size()>8:
			ghosts.pop_back()
	else:
		ghosts.clear()
	if f.weapon.move and f.weapon.config.get("id")=="hammer" and f.weapon.age==f.weapon.stats.wind+1 and f.weapon.move not in ["h1","h2"]:
		shake = 4+f.weapon.level*3
		burst("slam",f.p+Vector2(f.face*32,0))
	if f.time == f.roll_at or f.time == f.landing:
		burst("dust",old_p)
	if f.weapon.move in ["draw","charged","flash","counter","upper"] and f.weapon.age==f.weapon.stats.wind+1:
		var direction = Vector2(f.face,-0.07)
		if f.weapon.move=="upper":
			direction = Vector2(f.face*0.33,-1)
		elif f.weapon.move=="counter":
			direction = Vector2(f.face,-0.39)
		var span = 510 if f.weapon.move=="flash" else f.weapon.stats.reach+18
		effects.append({"kind":"line","life":10,"at":f.p-Vector2(0,29),"delta":direction*span})
	if f.weapon.move=="flash" and f.weapon.age==f.weapon.stats.wind+1:
		freeze = int(f.weapon.config.flash_stop[f.weapon.level-1])
		if f.weapon.level==3:
			invert = 3
	pending.clear()
	for event in f.events:
		sound_requested.emit(event)
		match event:
			"strike":
				blink = true
				if f.weapon.config.has("id"):
					var id = f.weapon.hit_kind
					freeze = maxi(freeze,int(f.weapon.config.stop))
					burst(id,f.b-Vector2(0,35))
					if f.weapon.config.id=="hammer":
						shake = 4+f.weapon.level*3
					continue
				var strong = not f.weapon.move.begins_with("j")
				if f.weapon.move!="flash":
					freeze = maxi(freeze,5 if strong else 2)
				if strong:
					shake = 7
				var contact = f.weapon.box.intersection(f.body(f.b,f.boss.cfg))
				burst("heavy" if strong else "hit",contact.get_center() if contact.has_area() else f.b-Vector2(0,30))
			"perfect":
				shake = 8
				freeze = 8
			"evade":
				slow = int(f.cfg.slow_frames)
				fraction = 0
				burst("evade",f.p)
			"hurt":
				shake = 4
				hurt = 12
				burst("hurt",old_p-Vector2(0,24))
		if event in ["perfect","block"]:
			guarding = 4
			var contact = Vector2(Pose.GUARD[2],-Pose.GUARD[3])*preload("res://rig.gd").HERO_SCALE + Vector2.RIGHT.rotated(deg_to_rad(Pose.GUARD[4]))*12
			if f.weapon.config.get("id")=="bow":
				contact = Vector2(30,-28)
			contact.x *= f.face
			burst(event,f.p+contact.round(),24)
		elif event in ["miss","slam","roar","stun"]:
			burst(event,f.p if event=="miss" else f.b,24)
	if f.hp <= 0 or f.boss.hp <= 0:
		result = "승리" if f.hp > 0 else "패배"
	queue_redraw()


func burst(kind,at,life=16):
	effects.append({"kind":kind,"at":at,"life":life,"duration":life})

func age_effects():
	blink = false
	invert = maxi(0,invert-1)
	shake = maxi(0,shake-1)
	hurt = maxi(0,hurt-1)
	for fx in effects.duplicate():
		fx.life -= 1
		if fx.life<=0:
			effects.erase(fx)

func _draw():
	lights.clear()
	glow.queue_redraw()
	overlay.queue_redraw()
	filter.visible = invert>0 or result=="패배"
	filter.material.set_shader_parameter("invert",invert>0)
	var g = f.boss
	var w = f.weapon
	if not hero:
		hero = w.create_rig()
		knight = g.create_rig()
	var zoom = 1+0.13*sin(PI*g.roar/g.cfg.roar)
	scale = Vector2.ONE*zoom
	position = (-f.b*(zoom-1)).round()+ (Vector2(shake%3-1,shake%2) if shake else Vector2.ZERO)
	for layer in [overlay,filter]:
		layer.scale = Vector2.ONE/zoom
		layer.position = -position/zoom
	courtyard(f)
	var stage = mini(8,1+floori(dead/7.5))
	var spin = 0.0
	if not f.grounded and f.time-f.flip_at<18 and not w.move and not w.charging and not ghosts and not hurt and not result:
		spin = TAU*floor((f.time-f.flip_at)/3.0)/6
	if not dead and w.move:
		spin = w.spin_angle(f)
	var face = f.face
	var reach = 0.0
	if w.move.begins_with("j") and w.age>w.stats.wind:
		var recovery = maxf(0,w.age-w.stats.wind-w.stats.active)
		reach = w.stats.reach+recovery*3
	if w.config.has("id"):
		hero.white_hot = w.move=="collapse"
	hero.bake(Pose.hero(f,walking,stage if result=="패배" else 0,hurt,guarding),f.time,spin,f.drink_until>0,w.stance_until>f.time,w.sheathed(),reach)
	knight.bake(Pose.knight(f,marching,stage if result=="승리" else 0),f.time-g.intro,0,false,false)
	if not dead and (g.active or f.time==g.finish):
		g.trail(self,f.b)
	if training:
		draw_dummy()
	else:
		knight.paint(self,f.b,g.face,Color(10,10,10) if blink else Color.WHITE)
	if ghosts and not dead:
		var n = 4 if slow else 2
		for i in range(n,0,-1):
			var pos = ghosts[mini(ghosts.size()-1,2*i-1)]
			hero.paint(self,pos,face,Color(0.25,2.5,2.4,0.68-i*0.12))
	w.paint_extra(self,f)
	if w.move and w.age>w.stats.wind and w.age<=w.stats.wind+w.stats.active and dead<9:
		w.trail(self,f.p,face)
	if w.move!="shadow" or w.age>w.stats.wind:
		var lift = Vector2.ZERO
		if w.move=="d5":
			lift.y = -roundf(14*sin(PI*minf(1,w.age/(w.stats.wind+w.stats.active))))
		hero.paint(self,f.p+lift,face,Color(3,0.32,0.32) if hurt and (hurt-1)%6>=3 else Color.WHITE,f.dodge_grade()>0)
	if (w.charging or w.stance_until>f.time) and not result and not w.config.has("id"):
		var at = hero.world(f.p,face,hero.grip if w.charging else hero.tip)
		var size = 3+f.time%5
		if w.charging:
			size += mini(6,int(6*(f.time-w.charge_at)/w.config.charge))
		halo(at,SILVER,size*2)
		T.star(self,at,SILVER,size)
	feedback()

func draw_dummy():
	pass

func caption(at,word,c):
	var font = SMALL if word.is_valid_int() else TEXT
	var size = 10 if font==SMALL else 14
	var width = font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pt = Vector2(clampf(at.x-width/2,2,478-width),maxf(48,at.y)).round()
	draw_string_outline(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("181d30"))
	draw_string(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func feedback():
	if slow or hurt:
		for i in 16:
			draw_rect(Rect2(i,i,480-2*i,270-2*i),Color(Color("ae2334") if hurt else INK,(16-i)*0.049),false,1)
	if pulse and not dead:
		T.star(self,f.p-Vector2(5,26),SILVER,3)
	if f.boss.stun and not dead:
		for i in 3:
			var orbit = Vector2.RIGHT.rotated(f.time*0.12+i*TAU/3)
			T.star(self,(f.b-Vector2(0,72)+orbit*Vector2(14,5)).round(),GOLD,3)
	if result=="승리" and dead<12:
		tile(0,0,480,270,Color(SILVER,(12-dead)*0.065))
	for fx in effects:
		var at = fx.at
		var age = fx.get("duration",25)-fx.life
		match fx.kind:
			"line":
				var power = fx.life/10.0
				var a = at-fx.delta
				if fx.delta.y < -40:
					a = at-fx.delta*minf(1,(f.cfg.floor-at.y)/-fx.delta.y)
				var b = at+fx.delta
				if fx.life>=7:
					draw_line(a,b,Color("f3fcff",power),2)
				lights.append([a,b,Color(SILVER,0.32*power),6])
				lights.append([a,b,Color(SILVER,0.19*power),13])
				lights.append([a,b,Color(SILVER,0.08*power),21])
			"damage": caption(at-Vector2(0,age),str(roundi(fx.amount)),GOLD if fx.counter else Color.WHITE)
			"evade": caption(f.p-Vector2(0,68),"DODGE",JADE)
			"stun": caption(at-Vector2(-14,110),"BREAK!",GOLD)
			"roar": draw_arc(at-Vector2(0,40),5+age*4,0,TAU,48,SILVER,2)
			"miss":
				var center = f.p-Vector2(0,62)
				var start = age*0.5
				draw_arc(center,7,start,start+5,18,INK,4)
				draw_arc(center,7,start,start+5,18,SKY,2)
				draw_arc(center,3,start+PI,start+PI+4,12,SHADE,2)
				particles(at,age,6,MIST,"dust")
			"dust","slam": particles(at,age,14,SKY,fx.kind)
			"hurt": particles(at,age,11,Color("b33831"),"hurt")
			"hit","heavy":
				particles(at,age,9,RUST,"rust")
				if age<8:
					T.star(self,at,Color("f3fcff"),21-age*2)
					halo(at,SILVER,26-age*2)
					particles(at,age,13,Color("f3fcff"),"spark")
					particles(at,age,6,GOLD,"spark")
				if fx.kind=="heavy":
					draw_arc(at,6+age*2,0,TAU,40,SILVER,2)
			"perfect","block":
				var perfect = fx.kind=="perfect"
				var c = GOLD if perfect else SILVER
				if perfect and age<6:
					tile(0,0,480,270,Color(SILVER,0.22))
				if age<16:
					particles(at,age,16 if perfect else 5,c,"spark")
					var r = (16+age*3) if perfect else (5+age)
					if not perfect:
						draw_arc(at,r,0,TAU,56,INK,4)
					draw_arc(at,r,0,TAU,56,Color(c,1-age/18.0),3 if perfect else 2)
					if perfect:
						draw_arc(at,r+4,0,TAU,56,Color(GOLD,0.63),1)
					halo(at,c,13)
					T.star(self,at,c,maxi(2,11-age))
				caption(at-Vector2(0,43),"PARRY" if perfect else "GUARD",c)

			_:
				preload("res://weapon_motion.gd").impact(self,fx.kind,at,age)

func foreground():
	var g = f.boss
	if result=="":
		var tip = knight.world(f.b,g.face,knight.tip)
		if g.warn:
			T.paint(overlay,g.beat.color,g.area,g.warn,tip,f.time)
			if g.id=="slam":
				T.paint(overlay,g.beat.color,g.wave,g.warn,tip,f.time)
		for shot in g.shots:
			T.paint(overlay,shot.data.color,shot.rect,0,Vector2.ZERO,f.time)
	if debug:
		diagnostics()
	hud()


func label(x, y, text, size := 10, color := SILVER):
	overlay.draw_string(SMALL if size == 10 else TEXT, Vector2(x,y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func bar(x,y,w,h,value,c):
	overlay.draw_rect(Rect2(x-1,y-1,w+2,h+2), INK)
	overlay.draw_rect(Rect2(x,y,roundf(w * value),h), c)

func hud():
	var boss = f.boss
	var w = f.weapon
	overlay.draw_rect(Rect2(0,0,480,36), Color("3e3546"))
	label(201,13,"E SELECT",10,SKY)
	bar(6,5,108,8,f.hp/f.cfg.hp,Color("b33831"))
	label(122,13,"%d/%d" % [ceili(f.hp),f.cfg.hp])
	if w.config.has("id"):
		preload("res://weapon_motion.gd").hud(self,w)
	else:
		for i in range(int(w.config.capacity)):
			var a = Vector2(10+i*10,23 if pulse and i == w.energy-1 else 27)
			overlay.draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(0,-4),a+Vector2(4,0),a+Vector2(0,4)]), SILVER if i < w.energy else INK)
		label(39,31,"L 일섬",12,GOLD if w.energy else SKY)
		if not training:
			label(82,31,"R 약",12)
			label(109,31,"×%d" % f.potions)
	if training:
		label(260,14,"DPS %.1f   10s %.1f" % [total*60/maxi(1,elapsed),recent*60/clampi(elapsed,1,600)],10,GOLD)
		label(260,29,"%.1fs   %d   R RESET   E EXIT" % [elapsed/60.0,total])
		bar(260,32,210,2,boss.meter/boss.limit,GOLD)
		if paused:
			overlay.draw_rect(Rect2(170,108,140,36),INK)
			label(188,130,"Esc   RESUME",12,GOLD)
		return
	label(279,12,boss.cfg.name,12)
	label(444,11,str(ceili(boss.hp)))
	bar(280,15,194,6,boss.hp/boss.cfg.hp,RUST)
	overlay.draw_rect(Rect2(280+roundf(194*boss.cfg.phase),15,1,6),INK)
	bar(280,25,194,5,boss.meter/boss.limit,Color.WHITE if boss.stun and f.time%10 < 5 else GOLD)
	if not w.config.has("id") and w.ready_at > f.time:
		label(134,31,"KQ %.1f" % ((w.ready_at-f.time)/60.0))

	if paused or dead >= 60:
		overlay.draw_set_transform(Vector2(80,45))
		overlay.draw_rect(Rect2(38,51,244,78), INK)
		label(50,79,"일시정지" if paused else result,24,GOLD)
		label(50,99,"%.1fs" % (elapsed/60.0))
		label(109,100,"피격",12)
		label(137,99,str(f.hits))
		label(165,100,"패링",12)
		label(193,99,str(f.parries))
		label(221,100,"회피",12)
		label(249,99,str(f.dodges))
		label(50,121,"Esc 계속" if paused else "R 다시 도전     Esc 종료",12)

func diagnostics():
	var g = f.boss
	for rect in [f.body(f.p,f.cfg),f.body(f.b,g.cfg),f.weapon.box,g.hitbox,g.wave]:
		if rect.has_area():
			overlay.draw_rect(rect,SILVER,false,1)
	for shot in g.shots:
		overlay.draw_rect(shot.rect,GOLD,false,1)
	overlay.draw_rect(Rect2(0,36,480,23),Color(INK,0.9))
	var dps = recent * 60 / maxi(1,mini(elapsed,600))
	label(3,46,"%s %df %.1fs DPS10 %.1f AVG %.1f" % [g.pattern.get("name","-"),g.warn,elapsed/60.0,dps,(g.cfg.hp-g.hp)*60/maxi(1,elapsed)])
	label(3,57,"INV%d %.2f-%.2f HIT%d Q%d %.2f/%.2f %s" % [f.dodge_grade(),f.cfg.inv_start,f.inv_end,maxi(0,f.immune_until-f.time),f.parry_grade(),f.cfg.perfect+f.weapon.config.bonus,f.cfg.parry,f.weapon.move])

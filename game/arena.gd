extends "res://pixels.gd"

signal sound_requested(cue: String)

const Fight = preload("res://fight.gd")
const Hints = preload("res://settings.gd")
const T = preload("res://telegraph.gd")
var guarding := 0
var invert := 0
var debug := false
var feel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/feel.json"))
var freeze := 0
var slow := 0
var fraction := 0.0
var shake := 0
var shake_power := 0.0
var shake_time := 1
var shake_dir := Vector2.ZERO
var punch := 0
var split := 0
var nudge := 0.0
var hit_age := 99
var struck := ""
var drain_hp := 0.0
var drain_boss := 0.0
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
	if Input.is_action_just_pressed("interact") and (paused or dead==60):
		get_tree().change_scene_to_file("res://hub.tscn")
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
		if Input.is_action_just_pressed("potion") and (dead==60 or f.hp<=0):
			get_tree().reload_current_scene()
		elif Input.is_action_just_pressed("pause") and dead==60:
			get_tree().change_scene_to_file("res://hub.tscn")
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
	var before = f.weapon.move
	f.step(pending)
	if f.weapon.move and f.weapon.age<=1 and f.weapon.move!=before:
		struck = ""
		sound_requested.emit("swing")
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
		var side = log_hits.size()%3*9-9
		effects.append({"at":f.b-Vector2(35*f.boss.face if f.weapon.move=="counter" else 6-side,f.boss.cfg.height+18),"life":34,"duration":34,"kind":"damage","amount":damage,"counter":f.weapon.move=="counter" or f.boss.stun>0})
	if f.time - f.roll_at < f.cfg.roll:
		ghosts.push_front(old_p)
		if ghosts.size()>8:
			ghosts.pop_back()
	else:
		ghosts.clear()
	if f.weapon.move and f.weapon.config.get("id")=="hammer" and f.weapon.age==f.weapon.stats.wind+1 and f.weapon.move not in ["h1","h2"]:
		jolt("medium" if f.weapon.level<3 else "strong",Vector2.DOWN)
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
		punch = int(feel.zoom_ticks)
		jolt("medium",Vector2(f.face,0))
		if f.weapon.level==3:
			invert = 3
	pending.clear()
	for event in f.events:
		match event:
			"strike": connect_hit()
			"milestone":
				sound_requested.emit("combo_milestone")
				burst("milestone",f.p,30)
			"perfect":
				sound_requested.emit("parry_perfect")
				jolt("medium")
				freeze = int(feel.parry)
			"block":
				sound_requested.emit("parry_guard")
				jolt("weak",Vector2(-f.face,0))
				freeze = maxi(freeze,int(feel.guard))
			"stun":
				sound_requested.emit("boss_stagger")
				freeze = maxi(freeze,int(feel.stagger))
				slow = int(feel.stagger_slow)
				fraction = 0
				punch = int(feel.zoom_ticks)
				jolt("medium")
			"evade":
				sound_requested.emit("dodge_perfect")
				slow = int(f.cfg.slow_frames)
				fraction = 0
				burst("evade",f.p)
			"hurt":
				var big = f.last_hurt>=feel.big_hurt
				sound_requested.emit("player_hurt_big" if big else "player_hurt")
				freeze = maxi(freeze,int(feel.hurt))
				jolt("strong" if big else "weak",Vector2(1 if f.p.x>=f.b.x else -1,0))
				if big:
					split = int(feel.split)
				hurt = 12
				burst("hurt",old_p-Vector2(0,24))
			"miss": sound_requested.emit("parry_miss")
			"roar": sound_requested.emit("boss_roar")
			"critical": burst("critical",f.b-Vector2(0,f.boss.cfg.height*0.6),20)
			"thunder":
				sound_requested.emit("bolt")
				burst("thunder",f.b,12)
			"reflected": sound_requested.emit("hit_heavy")
			"bolt","spark","blade","current": sound_requested.emit("bolt")
			"clang","crack": sound_requested.emit("parry_guard")
			"lantern","curse_on","flame": sound_requested.emit("lantern")
			_: sound_requested.emit("boss_attack")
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
		sound_requested.emit("victory" if f.hp > 0 else "defeat")
		concluded()
	queue_redraw()


# What the hero visibly wears.
func look():
	return {}

func concluded():
	pass

# Every weapon reports its hits here; timing and shake strength come from feel.json.
func connect_hit():
	var w = f.weapon
	var id = w.hit_kind
	var light = id in feel.light
	var finisher = id in feel.finisher
	var skill = id in feel.skill
	var stop = int(feel.stops[id])
	if id=="flurry" and w.hits>=w.stats.get("hits",99):
		stop = int(feel.flurry_end)
		light = false
	freeze = maxi(freeze,stop)
	blink = true
	struck = id
	hit_age = 0
	var dir = Vector2(1 if f.b.x>=f.p.x else -1,0)
	nudge = dir.x*(1 if light else 2)
	if finisher:
		jolt("weak",dir)
	elif not light:
		jolt("strong" if id in ["smash3","collapse"] else "medium",dir)
	if skill:
		punch = int(feel.zoom_ticks)
	var contact = w.box.intersection(f.body(f.b,f.boss.cfg))
	var at = contact.get_center().round() if contact.has_area() else f.b-Vector2(0,35)
	if w.config.has("id") and id in w.config.moves:
		burst(id,at)
	else:
		burst("hit" if light else "heavy",at)
	effects.append({"kind":"impact","at":at,"life":18,"duration":18,"dir":dir,"strong":not light,"color":w.tint,"seed":f.time})
	var cue = "hit_light"
	if skill:
		cue = "hit_skill"
	elif finisher:
		cue = "hit_finish"
	elif w.config.get("id")=="bow" and light:
		cue = "hit_arrow"
	elif not light:
		cue = "hit_heavy"
	sound_requested.emit(cue)

# Without a direction the screen shakes in a circle.
func jolt(kind,dir:=Vector2.ZERO):
	var data = feel.shake[kind]
	if shake and data[1]<shake_power:
		return
	shake = int(data[0])
	shake_time = shake
	shake_power = data[1]*feel.shake_scale
	shake_dir = dir

func shake_offset():
	if not shake:
		return Vector2.ZERO
	var power = shake_power*shake/shake_time
	var dir = shake_dir if shake_dir else Vector2.RIGHT.rotated(shake*2.4)
	return (dir*power*(1 if shake%4<2 else -1)).round()

func burst(kind,at,life=16):
	effects.append({"kind":kind,"at":at,"life":life,"duration":life})

func age_effects():
	blink = false
	invert = maxi(0,invert-1)
	shake = maxi(0,shake-1)
	punch = maxi(0,punch-1)
	split = maxi(0,split-1)
	hit_age += 1
	if hit_age>4:
		nudge = 0
	drain_hp = maxf(f.hp,move_toward(drain_hp,f.hp,0 if hurt else 0.7))
	drain_boss = maxf(f.boss.hp,move_toward(drain_boss,f.boss.hp,0 if hit_age<24 else f.boss.cfg.hp*0.004))
	hurt = maxi(0,hurt-1)
	for fx in effects.duplicate():
		fx.life -= 1
		if fx.life<=0:
			effects.erase(fx)

func _draw():
	lights.clear()
	glow.queue_redraw()
	overlay.queue_redraw()
	filter.visible = invert>0 or split>0 or result=="패배"
	filter.material.set_shader_parameter("invert",invert>0)
	filter.material.set_shader_parameter("split",ceilf(split/4.0) if result=="" else 0.0)
	var g = f.boss
	var w = f.weapon
	if not hero:
		hero = w.create_rig()
		hero.wear = look()
		knight = g.create_rig()
	var zoom = (1+0.13*sin(PI*g.roar/g.cfg.roar))*(1+feel.zoom*sin(PI*punch/feel.zoom_ticks))
	scale = Vector2.ONE*zoom
	position = (-f.b*(zoom-1)).round()+ shake_offset()
	for layer in [overlay,filter]:
		layer.scale = Vector2.ONE/zoom
		layer.position = -position/zoom
	g.scenery(self,f)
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
	knight.bake(g.pose(f,marching,stage if result=="승리" else 0),f.time-g.intro,0,false,false)
	if not dead and (g.active or f.time==g.finish):
		g.trail(self,f.b)
	var jitter = Vector2(nudge+(shake%2 if not freeze else freeze%2)*signf(nudge),0)
	if training:
		draw_dummy()
	else:
		knight.paint(self,f.b+jitter,g.face,Color(10,10,10) if blink else Color.WHITE)
	if ghosts and not dead:
		var n = 4 if slow else 2
		for i in range(n,0,-1):
			var pos = ghosts[mini(ghosts.size()-1,2*i-1)]
			hero.paint(self,pos,face,Color(0.25,2.5,2.4,0.68-i*0.12))
	w.paint_extra(self,f)
	if w.move and w.age>w.stats.wind and w.age<=w.stats.wind+w.stats.active+(3 if struck==w.move else 0) and dead<9:
		w.trail(self,f.p,face)
		if struck==w.move:
			# A trail that connected burns brighter.
			for beam in lights.slice(-4):
				lights.append(beam)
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

func number(at,amount,age,special):
	var size = 10
	for limit in feel.numbers:
		size += int(amount>=limit)*(2 if size==10 else 12)
	if age<3:
		size *= 2
	var font = SMALL if size%10==0 else TEXT
	var word = str(roundi(amount))+("!" if special else "")
	var rise = 13*(1-pow(1-minf(1,age/9.0),2))
	var width = font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pt = Vector2(clampf(at.x-width/2,2,478-width),maxf(52,at.y-rise)).round()
	var fade = minf(1,(34-age)/8.0)
	draw_string_outline(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(Color("181d30"),fade))
	draw_string(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(GOLD if special else Color.WHITE,fade))

func impact(fx,age):
	var at = fx.at
	if age<4:
		var size = (26 if fx.strong else 14)-age*3
		for i in 4:
			var ray = Vector2.RIGHT.rotated(i*PI/4+fx.seed*0.7)*size*(1.0 if i%2==0 else 0.5)
			var side = ray.orthogonal().normalized()*(4 if fx.strong else 3)
			for end in [ray,-ray]:
				draw_colored_polygon(PackedVector2Array([at+side,at+end,at-side]),fx.color)
				draw_colored_polygon(PackedVector2Array([at+side*0.5,at+end*0.65,at-side*0.5]),Color.WHITE)
		halo(at,fx.color,size*1.3)
	for i in (12 if fx.strong else 7):
		var angle = sin(i*12.9+fx.seed)*0.95
		var speed = 2.2+absf(sin(i*7.3+fx.seed))*(4.2 if fx.strong else 2.6)
		var v = fx.dir.rotated(angle-fx.dir.x*0.35)*speed
		var p = at+v*age*(1-age*0.018)+Vector2(0,age*age*0.14)
		if p.y>f.cfg.floor:
			continue
		if i%3==2:
			tile(roundf(p.x),roundf(p.y),2,2,RUST)
		else:
			draw_line(p.round(),(p-v*1.6).round(),Color.WHITE if age<5 else GOLD,1)
	if fx.strong:
		draw_arc(at,8+age*3.2,0,TAU,44,Color(INK,1-age/18.0),4)
		draw_arc(at,8+age*3.2,0,TAU,44,Color(fx.color,1-age/18.0),2)
		particles(Vector2(at.x,f.cfg.floor),age,8,SKY,"dust")

func caption(at,word,c,size=12):
	var font = TEXT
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
			"damage": number(at,fx.amount,age,fx.counter)
			"impact": impact(fx,age)
			"milestone":
				draw_arc(f.p-Vector2(0,28),8+age*2,0,TAU,40,Color(GOLD,1-age/30.0),2)
				particles(f.p-Vector2(0,28),age,10,GOLD,"ember")
			"critical": caption(at,"치명타",Color("ff9a6b"))
			"thunder":
				var path = PackedVector2Array()
				for i in 9:
					path.append(Vector2(at.x+sin(i*2.6+at.x)*9*(1-i/8.0),36+(at.y-36)*i/8.0))
				draw_polyline(path,Color("26324b"),6)
				draw_polyline(path,Color.WHITE if age<5 else SILVER,3)
				lights.append([path,Color(SILVER,0.3*(1-age/12.0)),12])
			"evade": caption(f.p-Vector2(0,68),"완벽 회피",JADE)
			"stun": caption(at-Vector2(0,126),"그로기!",GOLD,24)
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
				particles(at,age,5,RUST,"rust")
				if age<8:
					particles(at,age,5,Color("f3fcff"),"spark")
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
				caption(at-Vector2(0,43),"패링!" if perfect else "방어",c)

			_:
				preload("res://weapon_motion.gd").impact(self,fx.kind,at,age)

func foreground():
	var g = f.boss
	if result=="":
		var tip = knight.world(f.b,g.face,knight.tip)
		if g.warn and g.area.has_area():
			T.paint(overlay,g.beat.color,g.area,g.warn,tip,f.time)
			if g.id=="slam":
				T.paint(overlay,g.beat.color,g.wave,g.warn,tip,f.time)
		g.omen(overlay,f)
		for item in g.zones:
			T.zone(overlay,item,f.time)
		for shot in g.shots:
			T.paint(overlay,"white_shot" if shot.get("mine",false) else shot.data.color,shot.rect,0,Vector2.ZERO,f.time)
	if debug:
		diagnostics()
	hud()
	combo_hud()

func combo_hud():
	if result or paused:
		return
	if f.time-f.call_at<36:
		plate(392,151,f.call_name,GOLD)
	if f.combo<2:
		return
	var tier = f.combo_tier()
	var c = [SILVER,JADE,GOLD,Color("ff7a4d")][tier]
	var size = [24,24,36,36][tier]
	var at = Vector2(392,116-(3-hit_age if hit_age<3 else 0))
	var word = str(f.combo)
	var width = TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	for part in [[word,at,size],["HIT",at+Vector2(width+4,0),12]]:
		overlay.draw_string_outline(TEXT,part[1],part[0],HORIZONTAL_ALIGNMENT_LEFT,-1,part[2],5,INK)
		overlay.draw_string(TEXT,part[1],part[0],HORIZONTAL_ALIGNMENT_LEFT,-1,part[2],c)
	bar(393,121,64,2,float(f.combo_until-f.time)/f.cfg.combo_time,c)
	if tier:
		plate(392,136,"피해 +%d%%" % roundi(f.cfg.combo_bonus[tier-1]*100),c)

func plate(x,y,word,c):
	overlay.draw_string_outline(TEXT,Vector2(x,y),word,HORIZONTAL_ALIGNMENT_LEFT,-1,12,5,INK)
	label(x,y,word,12,c)

func label(x, y, text, size := 10, color := SILVER):
	overlay.draw_string(SMALL if size == 10 else TEXT, Vector2(x,y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func bar(x,y,w,h,value,c,drain=0.0):
	overlay.draw_rect(Rect2(x-1,y-1,w+2,h+2), INK)
	if drain>value:
		overlay.draw_rect(Rect2(x,y,roundf(w * drain),h), Color("f3e7d0"))
	overlay.draw_rect(Rect2(x,y,roundf(w * value),h), c)

func hud():
	var boss = f.boss
	var w = f.weapon
	overlay.draw_rect(Rect2(0,0,480,36), Color("3e3546"))
	bar(6,5,108,8,f.hp/f.max_hp,Color("b33831"),drain_hp/f.max_hp)
	label(122,13,"%d/%d" % [ceili(f.hp),f.max_hp])
	resource(w)
	if training:
		label(260,14,"DPS %.1f   10s %.1f" % [total*60/maxi(1,elapsed),recent*60/clampi(elapsed,1,600)],10,GOLD)
		label(260,29,"%.1fs   %d   R 초기화   Esc 메뉴" % [elapsed/60.0,total])
		bar(260,32,210,2,boss.meter/boss.limit,GOLD)
		if paused:
			pause_panel()
		return
	label(279,12,boss.cfg.name,12)
	label(444,11,str(ceili(boss.hp)))
	bar(280,15,194,6,boss.hp/boss.cfg.hp,RUST,drain_boss/boss.cfg.hp)
	for mark in boss.phases:
		overlay.draw_rect(Rect2(280+roundf(194*mark),15,1,6),INK)
	bar(280,25,194,5,boss.meter/boss.limit,Color.WHITE if boss.stun and f.time%10 < 5 else GOLD)
	if not w.config.has("id") and w.ready_at > f.time:
		label(134,31,"KQ %.1f" % ((w.ready_at-f.time)/60.0))

	if paused:
		pause_panel()
	elif dead >= 60:
		results()

# The weapon's own gauge: ki, heat or arrows.
func resource(w):
	if w.config.has("id"):
		preload("res://weapon_motion.gd").hud(self,w)
	else:
		for i in range(int(w.config.capacity)):
			var a = Vector2(10+i*10,23 if pulse and i == w.energy-1 else 27)
			overlay.draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(0,-4),a+Vector2(4,0),a+Vector2(0,4)]), SILVER if i < w.energy else INK)
		label(39,31,Hints.text("{skill} 일섬"),12,GOLD if w.energy else SKY)
		if not training:
			label(82,31,Hints.text("{potion} 약"),12)
			label(109,31,"×%d" % f.potions)

func results():
	label(50,79,result,24,GOLD)

func pause_panel():
	const L = preload("res://loadout.gd")
	overlay.draw_rect(Rect2(34,50,412,190),INK)
	overlay.draw_rect(Rect2(36,52,408,186),SHADE)
	label(48,78,"일시정지",24,GOLD)
	label(200,76,L.NAMES[L.slot],12,GOLD)
	label(48,102,Hints.text(L.COMMON),12)
	var lines = L.controls(L.slot)
	for i in lines.size():
		label(48,124+i*18,lines[i],12)
	label(48,228,Hints.text("Esc 계속        {interact} 포기하고 허브로"),12,GOLD)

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

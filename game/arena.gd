extends "res://pixels.gd"

signal sound_requested(cue: String)

const Glyph = preload("res://glyphs.gd")
const Fight = preload("res://fight.gd")
const Hints = preload("res://settings.gd")
const T = preload("res://telegraph.gd")
var guarding := 0
var invert := 0
var debug := false
var feel: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/feel.json"))
var freeze := 0
var slow := 0:
	set(value):
		if value>slow: slow_time = value
		slow = value
var slow_time := 1
var fraction := 0.0
var shake := 0
var shake_power := 0.0
var shake_time := 1
var shake_dir := Vector2.ZERO
# Ticks of the finishing blow still held, and how close the camera is (0 to 1).
var finale := 0
var close := 0.0
# Backdrop darkened behind a heavy blow, and when the picture last went negative.
var dim := 0.0
var inverted_at := -100000
# How white the boss still glows from the last hit.
var glint := 0.0
# Recent hit-stop, so that a flurry of small stops does not turn into mud.
var stall := 0.0
# Screen edge and colour while time is slowed or the hero is hurt.
var edge := 0.0
var edge_tint := Color.BLACK
var cool := 0.0
# Ticks the boss's guard stays broken.
var bared := 0
# Where both stood a tick ago, for smooth slow motion.
var came := [Vector2.ZERO,Vector2.ZERO]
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
# Where the boss has just been, for the trail of its frenzy.
var wake := []
var log_hits := []
var training := false
# Left edge of the view; only the training ground is wider than the screen.
var cam := 0.0
var fx = preload("res://fx.gd").new()
var art = preload("res://skill_fx.gd").new()
var boss_at := Vector2.ZERO
var wave_at := Vector2.ZERO
var wave := 0
var posed := {}
var sway_time := -1
var last_at := [Vector2.ZERO,Vector2.ZERO]
var spring := [Vector2.ZERO,Vector2.ZERO]
var swing_of := [Vector2.ZERO,Vector2.ZERO]
var boss_sway := Vector2.ZERO
var total := 0.0
var recent := 0.0
var walking := false
var marching := false
var f = Fight.new()
# Share of health under which the bar and the potion ask for attention.
const LOW = 0.3
const HURT := 12
const TEXT = preload("res://assets/fonts/Galmuri11.ttf")
const SMALL = preload("res://assets/fonts/Galmuri9.ttf")
var paused := false
var result := ""
var elapsed := 0
var pending := {}
# Pressed keys and what came of them, drawn where there is something to fight.
var trace = preload("res://trace.gd").new()

func _physics_process(_delta):
	if Input.is_action_just_pressed("interact") and dead==60:
		get_tree().change_scene_to_file("res://hub.tscn")
		return
	if training and Input.is_action_just_pressed("potion"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("debug_view"):
		debug = not debug
		queue_redraw()
	if result != "":
		if finale:
			hold_finale()
			return
		dead = mini(dead+1,60)
		blink = false
		shake = 0
		close = lerpf(close,0.0,feel.finale.back)
		dim = move_toward(dim,0.0,feel.dim.fade)
		glint = 0.0
		if f.boss.hp<=0: dissolve()
		# The fall starts in slow motion and picks up speed.
		if dead<60 and (f.boss.hp>0 or dead%(4 if dead<16 else 2)==0):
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
			if by_mouse(action): trace.clicked[action] = true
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

# The attack and the parry also sit on the mouse; what was really pressed is what gets shown.
func by_mouse(action):
	var button = {"light":MOUSE_BUTTON_LEFT,"parry":MOUSE_BUTTON_RIGHT}.get(action,0)
	return button and Input.is_mouse_button_pressed(button) and not Input.is_physical_key_pressed(Hints.keys[action])

func advance_frame(held := {}):
	if not f.boss.intro and (not training or elapsed or pending or held.has("repeat_light")):
		elapsed += 1
	while log_hits and elapsed - log_hits.front().x >= 600:
		recent -= log_hits.pop_front().y
	age_effects()
	queue_redraw()
	if freeze:
		freeze -= 1
		stall += 1
		return
	stall = maxf(0,stall-feel.stall.recover)
	if slow:
		slow -= 1
		# Time drops at once and comes back gradually.
		var u = 1-float(slow)/maxi(1,slow_time)
		fraction += lerpf(feel.slow_from,1.0,u*u*u)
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
	var stood = f.grounded
	var faced = f.face
	came = [old_p,old_b]
	var was = trace.state(f)
	f.step(pending)
	trace.note(f,pending,was)
	for item in f.cast.log:
		if item[0]=="begin": art.begin(self,item[1],item[2])
		else: art.blow(self,item[1],item[2],item[3])
	var arts = f.weapon.config.get("skills",[])
	if f.weapon.move in arts and before!=f.weapon.move:
		art.begin(self,int(f.weapon.config.slot)*4+arts.find(f.weapon.move),f.p-Vector2(0,21))
	var own = f.SKILLS.find(f.weapon.move)
	if own>=0:
		if before!=f.weapon.move: art.begin(self,own*4,f.p-Vector2(0,21))
		if f.weapon.age==f.weapon.stats.wind+1 and own!=2:
			art.blow(self,own*4,f.weapon.aim if own==3 else Vector2(f.p.x+(0 if own else f.face*40),f.p.y-21),true)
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
		effects.append({"at":f.boss.spot(f)-Vector2(35*f.boss.face if f.weapon.move=="counter" else 6-side,minf(96,f.boss.cfg.height)+18),"life":34,"duration":34,"kind":"damage","amount":damage,"counter":f.weapon.move=="counter" or f.boss.stun>0 or f.boss.winded or "core" in f.events})
	if f.time - f.roll_at < f.cfg.roll:
		ghosts.push_front(old_p)
		if ghosts.size()>8:
			ghosts.pop_back()
	else:
		ghosts.clear()
	if f.weapon.move and f.weapon.age==f.weapon.stats.wind+1:
		fx.swing("hero",f.weapon.move,f.p,f.face,f.weapon.stats.active,f.weapon.stats.get("reach",40),{"level":f.weapon.get("level") if f.weapon.get("level")!=null else 0})
		if f.weapon.move in ["quake","smash3","collapse","drop","crush","bulwark","fall","scale"] or f.weapon.move in feel.slams:
			shockwave(f.p+Vector2(f.face*36,0))
	if f.weapon.move and f.weapon.config.get("id")=="hammer" and f.weapon.age==f.weapon.stats.wind+1 and f.weapon.move not in ["h1","h2","uplift"]:
		jolt("medium" if f.weapon.level<3 else "strong",Vector2.DOWN)
	if f.weapon.move in feel.slams and f.weapon.age==f.weapon.stats.wind+1:
		jolt("strong" if f.weapon.move in feel.strong else "medium",Vector2.DOWN)
	if f.time==f.landing and f.weapon.config.get("id") in ["hammer","great"]:
		# Heavy iron comes down with its owner.
		fx.mark(Vector2(f.p.x,f.cfg.floor),12)
		fx.ring(Vector2(f.p.x,f.cfg.floor),34,fx.DUST,14,0.22,3)
		for side in [-1,1]: fx.spray(Vector2(f.p.x,f.cfg.floor),Vector2(side,-0.2),7,4,0.3,fx.DUST,"smoke",24)
	if f.time == f.roll_at or f.time == f.landing:
		burst("dust",old_p)
	kick_up(stood,faced)
	turning_points()
	if f.weapon.move=="flash" and f.weapon.age==f.weapon.stats.wind+1:
		freeze = maxi(freeze,int(f.weapon.config.flash_stop[f.weapon.level-1]))
		punch = int(feel.zoom_ticks)
		jolt("medium",Vector2(f.face,0))
		if f.weapon.level==3:
			accent(true,3)
	pending.clear()
	for event in f.events:
		if f.boss.cfg.beats.has(event) and event==f.boss.id:
			boss_swing(event)
		match event:
			"strike": connect_hit(f.impacts.pop_front())
			"milestone":
				sound_requested.emit("combo_milestone")
				burst("milestone",f.p,30)
			"perfect":
				sound_requested.emit("parry_perfect")
				jolt("medium")
				freeze = int(feel.parry)
				shockwave(f.p-Vector2(0,24))
				fx.spray(f.p+Vector2(f.face*16,-28),Vector2(f.face,-0.4),22,8,0.9,GOLD)
				fx.flare(f.p+Vector2(f.face*14,-28),70,GOLD,9)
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
				shockwave(f.b-Vector2(0,30))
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
				hurt = HURT
				burst("hurt",old_p-Vector2(0,24))
			"miss": sound_requested.emit("parry_miss")
			"roar":
				sound_requested.emit("boss_roar")
				shockwave(f.b-Vector2(0,40))
				fx.ring(f.b-Vector2(0,40),150,SILVER,26,1.0,6)
				fx.spray(Vector2(f.b.x,f.cfg.floor),Vector2.UP,24,5,1.4,SKY,"smoke",30)
			"slump":
				# The assault is spent: the body sags and the dust comes up.
				sound_requested.emit("boss_stagger")
				jolt("weak",Vector2.DOWN)
				for side in [-1,1]: fx.spray(Vector2(f.b.x,f.cfg.floor),Vector2(side,-0.3),10,4,0.5,fx.DUST,"smoke",30)
			"critical": burst("critical",f.b-Vector2(0,f.boss.cfg.height*0.6),20)
			"thunder":
				sound_requested.emit("bolt")
				burst("thunder",f.b,12)
			"reflected": sound_requested.emit("hit_heavy")
			"bolt","spark","blade","current": sound_requested.emit("bolt")
			"clang":
				sound_requested.emit("parry_guard")
				freeze = maxi(freeze,5)
				var plate_ = f.b+Vector2(f.boss.face*24,-34)
				fx.ring(plate_,30,GOLD,12)
				fx.spray(plate_,Vector2(f.boss.face,-0.3),18,7,0.9,GOLD)
			"crack": sound_requested.emit("parry_guard")
			"lantern","curse_on","flame": sound_requested.emit("lantern")
			"toll":
				sound_requested.emit("bell")
				jolt("medium",Vector2.DOWN)
				for side in [-1,1]: fx.spray(Vector2(240+side*140,f.cfg.floor),Vector2.UP,10,4,1.2,SILVER,"smoke",22)
			"pillar":
				sound_requested.emit("pillar")
				jolt("strong",Vector2.DOWN)
				var stone_ = Vector2(f.b.x,f.cfg.floor)
				fx.spray(stone_-Vector2(0,60),Vector2.UP,40,9,1.6,fx.STONE,"chip",46)
				fx.spray(stone_,Vector2.UP,16,5,1.4,fx.DUST,"smoke",36)
			"spike":
				sound_requested.emit("sand")
				var foot_ = Vector2(f.b.x,f.cfg.floor)
				for i in 5: fx.spray(foot_+Vector2((i-2)*8,0),Vector2.UP,6,9-absi(i-2)*2,0.2,Color("e0ab6a") if i%2 else Color("ffe9bd"),"chip",26)
				fx.ring(foot_,34,Color("ffe9bd"),12,0.3,4)
			"snap":
				sound_requested.emit("snap")
				jolt("medium",Vector2.UP)
				preload("res://marionetta_fx.gd").snapped(fx,Vector2(f.boss.cut[1],f.cfg.floor),f.boss.cut[2])
			"chill":
				sound_requested.emit("petal")
				fx.ring(f.b-Vector2(0,30),60,SKY,20,1.0,4)
				for i in 6: fx.spray(f.b-Vector2(0,i*9),Vector2.RIGHT.rotated(i),4,4,1.2,Color("cfeeff"),"chip",30)
			"meteor":
				sound_requested.emit("bolt")
				effects.append({"kind":"meteor","at":f.b-Vector2(0,minf(40,f.boss.cfg.height*0.5)),"life":14,"duration":14})
			"thorns":
				sound_requested.emit("snap")
				for i in 10: fx.spray(f.p-Vector2(0,20),Vector2.RIGHT.rotated(i*TAU/10),2,7,0.2,Color("c9b48a"),"chip",20)
			"aegis":
				sound_requested.emit("clank")
				fx.ring(f.p-Vector2(0,22),34,Color("9fc8ff"),16,1.0,4)
			"school_full":
				sound_requested.emit("coil2")
				fx.ring(f.p-Vector2(0,22),30,f.school.tint,14,1.0,3)
			"school_spend":
				fx.flare(f.p-Vector2(0,24),54,f.school.tint,9)
				fx.ring(f.p-Vector2(0,24),44,f.school.tint,12,1.0,4)
			"breather":
				for i in 8: fx.spray(f.p-Vector2(i%4*5-8,4),Vector2.UP,2,3,0.4,Color("8fe0b0"),"spark",26)
			"phoenix":
				sound_requested.emit("combo_milestone")
				jolt("strong")
				slow = 24
				fx.flare(f.p-Vector2(0,24),150,Color("ffd08a"),16)
				for k in 3: fx.ring(f.p-Vector2(0,24),60+k*34,Color("ff9a4a"),18+k*5,1.0,5)
				fx.spray(f.p,Vector2.UP,40,8,1.2,Color("ffb45e"),"ember",50)
			"twin":
				effects.append({"kind":"twin","at":f.b-Vector2(0,minf(40,f.boss.cfg.height*0.5)),"life":12,"duration":12,"dir":-f.face})
			"thread":
				sound_requested.emit("silk")
				var chest_ = f.b-Vector2(0,minf(40,f.boss.cfg.height*0.5))
				for i in 3: fx.spray(chest_,Vector2.RIGHT.rotated(i*2.1+f.time),5,8,0.1,Color("ffe3a0"),"spark",18)
				fx.ring(chest_,30,Color("ffe3a0"),12,1.0,3)
			"turn":
				# The wind-up changes its mind: a spark in the new colour.
				var tone = preload("res://telegraph.gd").COLORS[f.boss.beat.color]
				var palm = f.b+Vector2(f.boss.face*18,-f.boss.cfg.height*0.7)
				sound_requested.emit("parry_miss")
				fx.ring(palm,30,tone,10,0.8,4)
				fx.flare(palm,30,tone,6)
			"blank":
				var muzzle = hero.world(f.p,f.face,hero.tip) if hero else f.p
				fx.flare(muzzle,34,f.weapon.tint,6)
				fx.spray(muzzle,Vector2(f.face,0),7,7,0.5,fx.WHITE,"spark",12)
			"gale":
				sound_requested.emit("combo_milestone")
				for k in 3: fx.ring(f.p-Vector2(0,6+k*13),40+k*14,f.weapon.tint,18+k*4,0.35,4)
				fx.spray(f.p,Vector2.UP,20,7,1.4,f.weapon.tint,"spark",30)
			"pressure_echo": fx.ring(f.p-Vector2(0,20),f.weapon.stats.reach,f.weapon.tint,10,0.7,4)
			"coil1","coil2","coil3","coil4": sound_requested.emit(event)
			"vent": sound_requested.emit("steam")
			"core":
				sound_requested.emit("core")
				var heart_ = f.b-Vector2(0,60)
				fx.ring(heart_,40,GOLD,12,1.0,4)
				fx.spray(heart_,Vector2(-f.face,-0.4),14,8,0.9,GOLD)
			"fall","step": sound_requested.emit("petal" if event=="fall" else "combo_milestone")
			"echo":
				var at_ = f.b-Vector2(0,minf(40,f.boss.cfg.height*0.5))
				fx.ring(at_,34,SILVER,14,1.0,3)
				effects.append({"kind":"echo","at":at_,"life":14,"duration":14,"dir":f.face})
			"plated":
				fx.ring(f.p-Vector2(0,20),26,GOLD,16,1.0,3)
				sound_requested.emit("clank")
			_: sound_requested.emit(f.boss.cfg.beats.get(event,{}).get("sound","boss_attack"))
		if event in ["perfect","block"]:
			guarding = 4
			var contact = Vector2(Pose.GUARD[2],-Pose.GUARD[3])*preload("res://rig.gd").HERO_SCALE + Vector2.RIGHT.rotated(deg_to_rad(Pose.GUARD[4]))*12
			if f.weapon.config.get("id")=="bow":
				contact = Vector2(30,-28)
			contact.x *= f.face
			burst(event,f.p+contact.round(),24)
		elif event in ["miss","stun"]:
			burst(event,f.p if event=="miss" else f.b,24)
	if f.hp <= 0 or f.boss.hp <= 0:
		result = "승리" if f.hp > 0 else "패배"
		sound_requested.emit("victory" if f.hp > 0 else "defeat")
		if f.hp>0: begin_finale()
		concluded()
	queue_redraw()


const RUSHES = ["rush","rush2","dash","dash2","dive","glide","spin","stance"]

# Bosses start their arcs on the very frame the hit can land.
func boss_swing(event):
	var g = f.boss
	var key = event
	if g.get("poses")!=null:
		key = Pose.attack(event,g.index)
	elif event in ["bite2","bite3"]:
		key = "bite"
	var extra = {"holds":event} if event in RUSHES else {}
	fx.swing("boss",key,f.b,g.face,90 if extra else mini(12,int(g.beat.get("active",4))),g.beat.get("radius",g.beat.get("width",60)),extra)
	if g.beat.has("quake"):
		shockwave(Vector2(g.target,f.cfg.floor-10))
		jolt(g.beat.quake,Vector2.DOWN)
		sound_requested.emit("crash")
		if g.beat.quake=="strong": accent()
	if event in ["slam","pounce","burrow","blast","blades","duel","dive"]:
		shockwave(f.b-Vector2(0,10))
		jolt("strong" if event in ["blast","slam"] else "medium",Vector2.DOWN)
		if event in ["blast","slam","duel","pounce","burrow"]:
			accent()
	elif event in ["chop","cut_late","rise","hunt","tail","spin","dash","dash2","rush","rush2"]:
		jolt("weak",Vector2(g.face,0))

func shockwave(at):
	wave_at = at
	wave = 15

# What the hero visibly wears.
func look():
	return {}

func concluded():
	pass

# Every weapon reports its hits here; timing and shake strength come from feel.json.
func connect_hit(impact):
	var w = f.weapon
	var id = impact[0]
	var light = id in feel.light
	var finisher = id in feel.finisher
	var skill = id in feel.skill
	var stop = int(feel.stops[id])
	if id=="flurry":
		var last = w.hits>=w.stats.get("hits",99)
		art.blow(self,8,f.b-Vector2(0,f.boss.cfg.height*0.5),last)
		light = not last
	freeze = maxi(freeze,brief(stop) if light else stop)
	blink = true
	glint = maxf(glint,feel.glint.light if light else feel.glint.heavy)
	struck = id
	hit_age = 0
	var dir = Vector2(1 if f.b.x>=f.p.x else -1,0)
	nudge = dir.x*feel.recoil["light" if light else "strong" if id in feel.strong else "heavy"]
	if finisher:
		jolt("weak",dir)
	elif not light:
		jolt("strong" if id in feel.strong else "medium",dir)
	if skill:
		punch = int(feel.zoom_ticks)
	var contact = impact[1].intersection(f.body(f.boss.spot(f),f.boss.cfg))
	var at = contact.get_center().round() if contact.has_area() else f.boss.spot(f)-Vector2(0,35)
	if w.config.has("id") and id in w.config.moves:
		burst(id,at)
	else:
		burst("hit" if light else "heavy",at)
	fx.spray(at,(dir+Vector2(0,-0.35)).normalized(),8 if light else 22,5 if light else 8,0.7,w.tint,"spark",15 if light else 20)
	if not light:
		fx.ring(at,44,w.tint,14)
		fx.flare(at,56,w.tint,8)
		fx.spray(at,(dir+Vector2(0,-0.6)).normalized(),8,6,0.8,RUST,"chip",30)
	if id=="boom":
		shockwave(at)
		fx.ring(at,70,preload("res://equipment.gd").FIRE,18,1.0,6)
		fx.mark(Vector2(at.x,f.cfg.floor),40,"scorch")
		fx.spray(at,Vector2.UP,26,8,PI,preload("res://equipment.gd").FIRE,"ember",34)
	if id in feel.inverts:
		accent()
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
	# What is left of the old shake decides, not what it began with.
	if shake and data[1]*feel.shake_scale<shake_power*pow(float(shake)/shake_time,2):
		return
	shake = int(data[0])
	shake_time = shake
	shake_power = data[1]*feel.shake_scale
	shake_dir = dir

# One hard kick along the blow, then a damped swing back. Without a direction it circles.
func shake_offset():
	if not shake:
		return Vector2.ZERO
	var t = shake_time-shake
	var left = float(shake)/shake_time
	var power = shake_power*left*left*[1.0,0.5,0.0][Hints.shake]
	var turn = t*feel.shake_speed
	if not shake_dir: return (Vector2.RIGHT.rotated(turn+0.6)*power).round()
	return (shake_dir*power*cos(turn)+shake_dir.orthogonal()*power*0.3*sin(turn*1.7)).round()

# A heavy blow darkens what lies behind the fighters. Only the greatest turn the picture negative, and rarely.
func accent(grand := false,ticks := 2):
	dim = maxf(dim,feel.dim.grand if grand else feel.dim.heavy)
	if grand and elapsed-inverted_at>=feel.invert_rest:
		inverted_at = elapsed
		invert = maxi(invert,ticks)

# Small stops shrink while many of them follow each other; the heavy ones stand out more for it.
func brief(ticks):
	return mini(ticks,1) if stall>=feel.stall.limit else ticks

# Air and ground answer the feet: take-off, the second jump, a turn on the heel.
func kick_up(stood,faced):
	var foot = f.p
	if f.time==f.flip_at:
		fx.ring(foot,feel.steps.leap,SILVER,12,0.3,3)
		fx.spray(foot,Vector2.DOWN,5,3,0.9,SILVER,"spark",12)
	elif stood and not f.grounded and f.vy<0:
		for side in [-1,1]: fx.spray(foot,Vector2(side,-0.25),int(feel.steps.dust),3,0.3,fx.DUST,"smoke",18)
	elif f.grounded and walking and f.face!=faced and not f.weapon.move:
		fx.spray(foot,Vector2(-f.face,-0.4),int(feel.steps.dust),3,0.3,fx.DUST,"smoke",16)

# The moment worth striking back: a guard broken by a perfect answer.
func turning_points():
	var open = f.boss.bared if "bared" in f.boss else 0
	if open>bared:
		var at = heart()
		fx.ring(at,feel.bared.ring,GOLD,14,1.0,4)
		fx.spray(at,Vector2(-f.boss.face,-0.5),int(feel.bared.shards),6,1.2,GOLD,"chip",26)
	bared = open

# A gold rim, fading as the guard closes again.
func open_rim(at,face):
	if not bared or finale or result: return
	var k = minf(1,bared/float(feel.bared.fade))*(0.8+0.2*sin(f.time*0.5))
	for side in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1)]: knight.paint(self,at+side*2,face,Color(12,7,1.5,0.8*k))

# The last blow: everything holds in the dark, then the boss falls in slow motion.
func begin_finale():
	finale = int(feel.finale.hold)
	freeze = 0
	slow = 0
	accent(true,2)
	dim = feel.finale.dark
	split = int(feel.split)
	jolt("skill",Vector2(1 if f.b.x>=f.p.x else -1,0))
	shockwave(heart())

func heart():
	# The puppeteer herself falls, not the doll that was struck.
	if knight and "now" in knight and knight.now is Dictionary and knight.now.has("body"): return knight.now.body.o
	return f.b-Vector2(0,minf(70,f.boss.cfg.height*0.5))

func hold_finale():
	finale -= 1
	age_effects()
	close = lerpf(close,1.0,feel.finale.near)
	dim = feel.finale.dark*minf(1,finale/10.0+0.35)
	if finale==0:
		var tone = aura()
		fx.calm = false
		fx.ring(heart(),110,tone,24,1.0,6)
		fx.ring(Vector2(f.b.x,f.cfg.floor),130,SILVER,26,0.2,4)
		fx.spray(heart(),Vector2.UP,40,8,PI,tone,"ember",44)
		fx.flare(heart(),130,tone,12)
	queue_redraw()

func aura():
	return knight.AURA.get(f.boss.data_file().get_file().get_basename(),GOLD) if knight else GOLD

# What the boss was drifts upward in its own colour.
func dissolve():
	if dead<12 or dead>54 or dead%2: return
	var g = f.boss
	for i in int(feel.finale.motes):
		var at = f.b+Vector2(fx.rng.randf_range(-0.6,0.6)*g.cfg.width,-fx.rng.randf()*minf(46,g.cfg.height*0.5))
		fx.spray(at,Vector2.UP,1,2.4,0.5,aura(),"ember",34)

# The cut itself, drawn over the darkened scene while everything holds.
func finale_front():
	if not finale: return
	var k = 1-float(finale)/feel.finale.hold
	var open = 1-pow(1-minf(1,k*4),3)
	var thin = 1-smoothstep(0.35,1,k)
	var tone = f.weapon.tint
	var at = heart()
	if f.weapon.config.get("id","katana") in ["katana","dual","great","sickle"]:
		for i in 2 if f.weapon.config.get("id")=="dual" else 1:
			var dir = Vector2(f.face,-0.42 if i==0 else 0.42).normalized()*300
			art.streak(self,at-dir*open,at+dir*open,11*thin,tone,minf(1,thin*1.6))
	else:
		art.star(self,at,14,14,210*open,14*thin,tone,minf(1,thin*1.4))
	lights.append(["soft",at,90*(0.7+0.3*thin),Color(tone,0.35*thin)])

func burst(kind,at,life=16):
	effects.append({"kind":kind,"at":at,"life":life,"duration":life})

func age_effects():
	blink = false
	invert = maxi(0,invert-1)
	shake = maxi(0,shake-1)
	punch = maxi(0,punch-1)
	split = maxi(0,split-1)
	wave = maxi(0,wave-1)
	fx.step(self)
	art.step(self)
	hit_age += 1
	if hit_age>feel.recoil.ticks:
		nudge = 0
	if not finale and result=="":
		glint = 0.0 if glint<0.08 else glint*feel.glint.fade
		dim = move_toward(dim,0.0,feel.dim.fade)
	# The frame of the screen breathes in and out instead of switching.
	var pain = pow(float(hurt)/HURT,1.5)
	var want = maxf(pain,minf(1,slow/8.0)*0.8)
	if pain>0: edge_tint = Color("ae2334")
	elif slow: edge_tint = INK
	edge = want if want>edge else move_toward(edge,want,feel.edge_fade)
	cool = move_toward(cool,feel.cool if slow and f.time-f.roll_at<90 and not f.boss.stun else 0.0,0.12)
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
	var flip = invert>0 and Hints.flash==0
	glow.modulate = Color.WHITE*art.light()
	var gray = smoothstep(0,36,dead) if result=="패배" else 0.0
	filter.visible = flip or split>0 or wave>0 or gray>0 or cool>0
	filter.material.set_shader_parameter("mono",gray)
	filter.material.set_shader_parameter("cool",cool)
	filter.material.set_shader_parameter("invert",flip)
	filter.material.set_shader_parameter("split",ceilf(split/4.0) if result=="" else 0.0)
	var g = f.boss
	var w = f.weapon
	if not hero:
		hero = w.create_rig()
		hero.wear = look()
		knight = g.create_rig()
	var zoom = (1+0.13*sin(PI*g.roar/g.cfg.roar))*(1+feel.zoom*push(1-punch/float(feel.zoom_ticks)))*(1+feel.finale.zoom*close)
	scale = Vector2.ONE*zoom
	position = (-f.b*(zoom-1)).round()+shake_offset()-Vector2(cam,0)
	var center = wave_at*zoom+position
	filter.material.set_shader_parameter("wave",Vector4(center.x,center.y,8+(15-wave)*10,6.0*wave/15 if not result else 0.0))
	for layer in [overlay,filter]:
		layer.scale = Vector2.ONE/zoom
		layer.position = -position/zoom
	g.scenery(self,f)
	if dim>0.01: draw_rect(Rect2(cam-40,-20,560,320),Color(Color("12131f"),dim))
	if dead<60: art.back(self,f)
	var stage = mini(8,1+floori(dead/7.5))
	var spin = 0.0
	if not f.grounded and f.time-f.flip_at<18 and not w.move and not w.charging and not ghosts and not hurt and not result:
		spin = TAU*floor((f.time-f.flip_at)/3.0)/6
	if not dead and w.move:
		spin = w.spin_angle(f)
	var face = f.face
	if w.config.has("id"):
		hero.white_hot = w.move=="collapse"
	hero.walking = walking and f.grounded and not w.move and not w.charging and not hurt and not guarding and not result
	hero.bare = w.get("thrown")==true
	settle()
	var go = Pose.carry(w) if not result and not hurt else [0.0,0.0,0.0]
	var stance_ = blend("hero",Pose.hero(f,walking,stage if result=="패배" else 0,hurt,guarding),[w.move,w.charging,f.guard>=0,guarding>0,hurt>0,f.grounded,f.time-f.roll_at<f.cfg.roll,f.drink_until>0,f.miss_until>f.time,w.stance_until>f.time,walking],0.3 if hurt else 0.52)
	hero.sway = swing_of[0].round()
	hero.attack_motion(w,go)
	hero.bake(stance_,f.time,spin,f.drink_until>0,w.stance_until>f.time,w.sheathed(),0)
	fx.follow(self,stance_,go,spin)
	knight.bare = g.get("unarmed")==true
	var striking = g.id!="" and not g.warn
	var body = g.pose(f,marching,stage if result=="승리" else 0)
	if g.winded and not g.stun and g.gap>8 and not result:
		# Nearly the beaten stance, breathing hard.
		g.stun = 1
		var spent = g.pose(f,false,0)
		g.stun = 0
		# The late fight wears it down further.
		var low = 0.95 if g.stage()==g.TIRED else 0.75
		body = joined(body,shrink(apart(spent,body),low+0.12*sin(f.time*0.16)))
	if body is Dictionary:
		# Loose parts trail behind: robe and hair, or the tail.
		if body.has("sway"):
			body.sway += boss_sway.x*0.9
		elif body.has("tail") and body.tail is Array:
			body.tail[2] += boss_sway.y*1.6
		elif body.has("tail"):
			body.tail += boss_sway.y*1.6
	knight.bake(blend("boss",body,[g.id,g.index,body is Dictionary and g.warn>0,g.stun>0,g.reel>0,g.roar>0,g.intro>0,g.winded and g.gap>8,marching],0.4 if striking else 0.76),f.time-g.intro,0,false,false)
	fx.back(self)
	# Knocked back at once, eased home.
	var home = pow(1-minf(1,hit_age/float(feel.recoil.ticks)),2)
	var jitter = Vector2(roundf(nudge*home)+(freeze%2)*signf(nudge),0)
	# In slow motion both glide between two ticks.
	var glide = 1-fraction if slow and not freeze else 0.0
	var hero_at = f.p+(came[0]-f.p).limit_length(24)*glide
	var boss_at_ = f.b+(came[1]-f.b).limit_length(24)*glide
	if training:
		draw_dummy()
	else:
		# A colossus steps back into the gloom while the player stands before it.
		var before = g.cfg.height>100 and absf(f.p.x-f.b.x)<g.cfg.width/2+75
		hero.rim = move_toward(hero.rim,1.0 if before else 0.0,0.1)
		var gloom = 1-0.2*hero.rim
		if w.config.get("id")=="charge" and not w.lift_offset and f.time-w.lifted<w.config.airtime:
			jitter.y -= roundi(w.config.lift*sin(PI*(f.time-w.lifted)/w.config.airtime))
		fury(g)
		open_rim(boss_at_+jitter,g.face)
		knight.paint(self,boss_at_+jitter,g.face,struck_tint(lit(f.b)*Color(gloom,gloom,gloom)))
		if not dead: g.decoration(self,f)
		for spot in g.get("decoys") if g.get("decoys")!=null else []:
			knight.paint(self,spot,1 if f.p.x>=spot.x else -1,lit(spot))
		if hero.rim>0:
			for k in 5: draw_circle((f.p-Vector2(0,21)).round(),31-k*4,Color(0.03,0.04,0.1,0.17*hero.rim))
	if (g.winded and g.gap>8 or g.stage()==g.TIRED and not g.warn and not g.roar) and not g.stun and not result:
		# Puffs of breath mark the long openings, and all of the late fight.
		for i in 3:
			var age = posmod(f.time+i*13,39)/39.0
			var puff = f.b+Vector2(g.face*(g.cfg.width*0.3+6+age*16),-minf(130,g.cfg.height*0.86)-age*9)
			art.cloud(self,puff,Vector2(1.5,1)*(8+age*16),SILVER,0.8*(1-age))
	if ghosts and not dead:
		var n = 4 if slow else 2
		for i in range(n,0,-1):
			var pos = ghosts[mini(ghosts.size()-1,2*i-1)]
			hero.paint(self,pos,face,Color(0.25,2.5,2.4,0.68-i*0.12))
	if w.config.get("id")!="charge": w.paint_extra(self,f)
	if w.move!="shadow" or w.age>w.stats.wind:
		var lift = Vector2(roundf(go[0]*f.face),-roundf(go[1]))
		if not g.get("belly"): hero.paint(self,hero_at+lift,face*fx.facing(go[2]),worn_tint(lit(f.p)*Color(1+0.22*hero.rim,1+0.22*hero.rim,1+0.22*hero.rim)),f.dodge_grade()>0)
	if w.config.get("id")=="charge": w.paint_extra(self,f)
	if dead<60:
		fx.front(self)
		finale_front()
	if (w.charging or w.stance_until>f.time) and not result and not w.config.has("id"):
		var at = hero.world(f.p,face,hero.grip if w.charging else hero.tip)
		var size = 3+f.time%5
		if w.charging:
			size += mini(6,int(6*(f.time-w.charge_at)/w.config.charge))
		halo(at,SILVER,size*2)
		T.star(self,at,SILVER,size)
	feedback()

# In fast, out slow.
static func push(u):
	return smoothstep(0,0.18,u)*pow(1-clampf((u-0.18)/0.82,0,1),2)

# Heavy hits turn the boss white for a moment, light ones only brighten it. The finishing blow holds the white.
func struck_tint(base):
	var k = 1.0 if finale>feel.finale.hold*0.55 else glint
	return base*(1+9*k*k) if k>0 else base

# One red pulse that fades, then a soft shimmer for as long as nothing can hurt.
func worn_tint(base):
	if hurt: return base.lerp(Color(3,0.32,0.32),smoothstep(0,1,float(hurt)/HURT))
	if f.hits and f.immune_until>f.time and not result: base.a = 0.78+0.22*cos(f.time*0.5)
	return base

# In a frenzy the boss drags its own shadow behind and sheds embers; awakened, it burns.
func fury(g):
	wake.push_front(f.b)
	if wake.size()>13: wake.pop_back()
	if result or g.stun or g.winded or g.roar or g.stage() not in [g.FRENZY,g.AWAKENED]: return
	var awake = g.stage()==g.AWAKENED
	var tone = knight.AURA[g.data_file().get_file().get_basename()]
	if awake: halo(f.b-Vector2(0,g.cfg.height*0.5),tone.darkened(0.55),g.cfg.height*(0.75+0.08*sin(f.time*0.2)))
	for i in ([12,8,4] if awake else [8,4]):
		if i<wake.size() and wake[i].distance_to(f.b)>4 and wake[i].distance_to(f.b)<160:
			knight.paint(self,wake[i],g.face,Color(tone,0.42-i*0.025))
	for i in (14 if awake else 6):
		var age = posmod(f.time*(1.6 if awake else 1.0)+i*37,60)/60.0
		var at = f.b+Vector2((fposmod(i*0.618,1.0)-0.5)*g.cfg.width*1.3+4*sin(f.time*0.1+i),-age*g.cfg.height*1.25)
		draw_rect(Rect2(at.round(),Vector2.ONE*(2 if age<0.6 else 1)),Color(tone,0.9*(1-age)))

# A change of pose never jumps: the old pose fades out over a few ticks.
func blend(who,pose,key,rate):
	var s = posed.get(who)
	if result or s==null:
		posed[who] = {"key":key,"off":null,"out":pose,"time":f.time}
		return pose
	if s.time==f.time and s.key==key:
		return s.out
	if s.key!=key:
		s.off = apart(s.out,pose)
		s.key = key
	if s.off!=null:
		s.off = shrink(s.off,rate)
		pose = joined(pose,s.off)
	s.out = pose
	s.time = f.time
	return pose

func apart(a,b):
	if a is Dictionary:
		var out = {}
		for key in b:
			if key!="hide" and a.has(key) and not b[key] is bool and not b[key] is String:
				out[key] = apart(a[key],b[key])
		return out
	if a is Array:
		var out = []
		for i in mini(a.size(),b.size()):
			var d = apart(a[i],b[i])
			# Index 4 of a fighter's pose is the blade angle: take the short way round.
			out.append(wrapf(d,-180,180) if i==4 and b.size()==11 else d)
		return out
	return a-b

func shrink(d,rate):
	if d is Dictionary:
		for key in d:
			d[key] = shrink(d[key],rate)
		return d
	if d is Array:
		return d.map(func(x): return shrink(x,rate))
	return d*rate

func joined(pose,d):
	if pose is Dictionary:
		var out = pose.duplicate()
		for key in d:
			if out.has(key):
				out[key] = joined(out[key],d[key])
		return out
	if pose is Array:
		var out = []
		for i in pose.size():
			var v = joined(pose[i],d[i]) if i<d.size() else pose[i]
			out.append(roundi(v) if pose.size()==11 else v)
		return out
	return pose+d

# Scarf, cape, robe and tail hang on a soft spring and swing after the body stops.
func settle():
	if sway_time==f.time or not hero:
		return
	sway_time = f.time
	for who in 2:
		var now = f.p if who==0 else f.b
		var moved = now-last_at[who]
		last_at[who] = now
		if moved.length()>40:
			moved = Vector2.ZERO
		var goal = Vector2(-moved.x*(f.face if who==0 else f.boss.face),-moved.y)*1.7
		goal = goal.clamp(Vector2(-11,-9),Vector2(9,9))
		spring[who] = (spring[who]+(goal-swing_of[who])*0.2)*0.8
		swing_of[who] += spring[who]
	boss_sway = swing_of[1]
	knight.sway = swing_of[1].round()

# Flashes light up whoever stands near them.
func lit(pos):
	var k = 0.0
	for s in fx.flares:
		k = maxf(k,(1-float(s.age)/s.life)*clampf(1-s.p.distance_to(pos-Vector2(0,24))/(s.r*1.8),0,1))
	return Color.WHITE.lerp(Color(1.9,1.8,1.6),k)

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
	var pt = Vector2(clampf(at.x-width/2,cam+2,cam+478-width),maxf(52,at.y-rise)).round()
	var fade = minf(1,(34-age)/8.0)
	draw_string_outline(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(Color("181d30"),fade))
	draw_string(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(GOLD if special else Color.WHITE,fade))

func impact(fx,age):
	var at = fx.at
	if age<4:
		var size = (26 if fx.strong else 14)-age*3
		for i in 4:
			var ray = Vector2.RIGHT.rotated(i*PI/4+fx.seed*0.7)*size*(1.0 if i%2==0 else 0.5)
			art.streak(self,at-ray,at+ray,9 if fx.strong else 5,fx.color,1-age*0.12)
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
		particles(Vector2(at.x,f.cfg.floor),age,8,SKY,"dust")

func caption(at,word,c,size=12):
	var font = TEXT
	var width = font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pt = Vector2(clampf(at.x-width/2,cam+2,cam+478-width),maxf(48,at.y)).round()
	draw_string_outline(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("181d30"))
	draw_string(font,pt,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func feedback():
	if dead<60 and hero: art.front(self,f)
	if edge>0.02 and not result:
		for i in 16:
			draw_rect(Rect2(cam+i,i,480-2*i,270-2*i),Color(edge_tint,(16-i)*0.049*edge),false,1)
	if pulse and not dead:
		T.star(self,f.p-Vector2(5,26),SILVER,3)
	if f.boss.stun and not dead:
		for i in 3:
			var orbit = Vector2.RIGHT.rotated(f.time*0.12+i*TAU/3)
			T.star(self,(f.b-Vector2(0,72)+orbit*Vector2(14,5)).round(),GOLD,3)
	for fx in effects:
		var at = fx.at
		var age = fx.get("duration",25)-fx.life
		match fx.kind:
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
				art.ribbon(self,path,11,SKY,SILVER,1-age/12.0)
				draw_polyline(path,Color.WHITE if age<5 else SILVER,3)
				lights.append([path,Color(SILVER,0.3*(1-age/12.0)),12])
			"evade": caption(f.p-Vector2(0,68),"완벽 회피",JADE)
			"stun": caption(at-Vector2(0,126),f.boss.cfg.get("stun_word","그로기!"),GOLD,24)
			"miss":
				var center = f.p-Vector2(0,62)
				var start = age*0.5
				draw_arc(center,7,start,start+5,18,INK,4)
				draw_arc(center,7,start,start+5,18,SKY,2)
				draw_arc(center,3,start+PI,start+PI+4,12,SHADE,2)
				particles(at,age,6,MIST,"dust")
			"echo":
				# The double steps through and is gone.
				var u = age/14.0
				var x_ = fx.dir
				self.fx.sweep(self,at,Vector2(40*x_,30),-2.4,3.4,minf(1,0.5+u),u,13,Color("cfe0ff"),1-u)
				self.fx.sweep(self,at,Vector2(34*x_,36),1.4,-3.2,minf(1,0.4+u),u*0.8,9,Color("9a86e8"),1-u)
				hero.paint(self,Vector2(at.x-x_*(26-u*20),f.p.y),x_,Color(0.8,1.0,2.2,0.6*(1-u)))
			"meteor":
				var u = age/14.0
				var from_ = at+Vector2(-70,-150)
				art.streak(self,from_.lerp(at,maxf(0,u*1.6-0.6)),from_.lerp(at,minf(1,u*2.4)),13*(1-u),Color("d9b6ff"),1-u*u)
				if u>0.35:
					T.star(self,at,Color.WHITE,int(18*(1-u)))
					draw_arc(at,30*u,0,TAU,30,Color(Color("ffe9a8"),1-u),2)
			"twin":
				var u = age/12.0
				self.fx.sweep(self,at,Vector2(38*fx.dir,34),-2.2,3.2,minf(1,0.4+u*1.4),u,11,Color("20202e"),1-u)
				hero.paint(self,Vector2(at.x-fx.dir*(30-u*14),f.p.y),fx.dir,Color(0.12,0.1,0.2,0.75*(1-u)))
			"dust","slam": particles(at,age,14,SKY,fx.kind)
			"hurt": particles(at,age,11,Color("b33831"),"hurt")
			"hit","heavy":
				particles(at,age,5,RUST,"rust")
				if age<8:
					particles(at,age,5,Color("f3fcff"),"spark")
			"perfect","block":
				var perfect = fx.kind=="perfect"
				var c = GOLD if perfect else SILVER
				if perfect and age<6:
					tile(cam,0,480,270,Color(SILVER,[0.22,0.1,0.0][Hints.flash]*(1-age/6.0)))
				if age<16:
					particles(at,age,16 if perfect else 5,c,"spark")
					var r = (16+age*3) if perfect else (5+age)
					if not perfect:
						draw_arc(at,r,0,TAU,56,INK,4)
					draw_arc(at,r,0,TAU,56,Color(c,1-age/18.0),3 if perfect else 2)
					if perfect:
						art.arc(self,at,Vector2.ONE*(r+4),age*0.22,5.6,1,0,7,GOLD,1-age/16.0)
					halo(at,c,13)
					T.star(self,at,c,maxi(2,11-age))
				caption(at-Vector2(0,43),"패링!" if perfect else "방어",c)

			_:
				preload("res://weapon_motion.gd").impact(self,fx.kind,at,age)

func foreground():
	var g = f.boss
	if result=="":
		if not training and g.rule and not g.intro and not g.roar:
			var msg = g.notice if f.time<g.until else g.rule.hint if f.time<f.cfg.hint_ticks and not g.until else ""
			if msg: plate(roundi(240-TEXT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x/2),54,msg,GOLD)
		var tip = knight.world(f.b,g.face,knight.tip)
		if g.warn and g.area.has_area():
			T.paint(overlay,g.beat.color,g.area,g.warn,tip,f.time,1-float(g.warn)/g.duration,f.b.x)
			if g.id=="slam":
				T.paint(overlay,g.beat.color,g.wave,g.warn,tip,f.time)
		g.omen(overlay,f)
		for item in g.zones:
			T.zone(overlay,seen(item),f.time)
		for shot in g.shots:
			T.shot(overlay,seen(shot),f.time)
	if debug:
		diagnostics()
	if f.boss.roar and result=="": act_card()
	if finale or result=="승리" and close>0.05: bars(20*close)
	if f.boss.intro and not training: entrance()
	hud()
	combo_hud()

# The warning layer does not scroll, so its things are moved into view.
func seen(item):
	if not cam: return item
	var out = item.duplicate()
	out.rect = Rect2(item.rect.position-Vector2(cam,0),item.rect.size)
	return out

# A new phase narrows the frame while the boss roars; nothing is written.
func act_card():
	var g = f.boss
	var t = 1-float(g.roar)/g.cfg.roar
	var k = smoothstep(0,0.18,t)*(1-smoothstep(0.82,1,t))
	bars(20*k)

func bars(high):
	for y in [36,270-roundi(high)]: overlay.draw_rect(Rect2(0,y,480,roundi(high)),INK)

# The arena opens out of the dark while both salute.
func entrance():
	var t = 1-float(f.boss.intro)/f.boss.cfg.salute
	bars(20*(1-smoothstep(0.55,1,t)))
	var dark = 1-smoothstep(0,0.3,t)
	if dark>0: overlay.draw_rect(Rect2(0,36,480,234),Color(INK,dark))

func trace_hud(y,count):
	if Hints.trace==0 and result=="" and not paused and not f.boss.intro: trace.paint(overlay,6,y,f.time,count)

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
	# Low health beats in the bar itself, where the eye already looks for it.
	var weak = f.hp<f.max_hp*LOW and f.hp>0
	bar(6,4,184,10,f.hp/f.max_hp,Color("ff6a5a") if weak and f.time%30<15 else Color("b33831"),drain_hp/f.max_hp)
	var life = "%d/%d" % [ceili(f.hp),f.max_hp]
	var from = Vector2(98-SMALL.get_string_size(life,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x/2,13).round()
	overlay.draw_string_outline(SMALL,from,life,HORIZONTAL_ALIGNMENT_LEFT,-1,10,3,INK)
	label(from.x,from.y,life,10,Color.WHITE)
	resource(w)
	if training:
		label(260,14,"DPS %.1f   10s %.1f" % [total*60/maxi(1,elapsed),recent*60/clampi(elapsed,1,600)],10,GOLD)
		label(260,29,Hints.text("%.1fs   %d   {potion} 초기화   Esc 메뉴") % [elapsed/60.0,total])
		bar(260,32,210,2,boss.meter/boss.limit,GOLD)
		if paused:
			pause_panel()
		return
	label(279,12,boss.cfg.name,12)
	var left = str(ceili(boss.hp))
	label(474-SMALL.get_string_size(left,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x,11,left)
	bar(280,15,194,6,boss.hp/boss.cfg.hp,RUST,drain_boss/boss.cfg.hp)
	for mark in boss.phases:
		overlay.draw_rect(Rect2(280+roundf(194*mark),15,1,6),INK)
	# The curses it fights under, as small tiles.
	for i in boss.curses.size() if not result else 0:
		var curse = boss.Curses.K[boss.curses[i]]
		Glyph.tile(overlay,curse.glyph,Vector2(466-i*21,46),Color(curse.color))
		if f.time<f.cfg.hint_ticks or paused:
			label(474-TEXT.get_string_size(curse.name,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,70+i*14,curse.name,12,Color(curse.color))
	# What burns on the hero's side for the moment.
	if not result:
		var lit = []
		# What the school has gathered comes first, with its count.
		if f.school and f.school.stack:
			var s = f.school
			lit.append([s.glyph,s.tint if s.stacks else Color("6d7088"),s.stacks/float(s.stack.max)])
		if f.time<f.surge_until: lit.append(["burst",GOLD,(f.surge_until-f.time)/300.0])
		if f.time<f.feast_until: lit.append(["venom",Color("8fe0b0"),(f.feast_until-f.time)/600.0])
		if f.gear.streak and f.flawless: lit.append(["sun",Color("c9a6ff"),f.flawless/5.0])
		if f.gear.aegis and f.time>=f.aegis_at: lit.append(["shield",Color("9fc8ff"),1.0])
		for i in lit.size():
			Glyph.tile(overlay,lit[i][0],Vector2(14+i*21,68),lit[i][1])
			overlay.draw_rect(Rect2(6+i*21,78,17,3),INK)
			overlay.draw_rect(Rect2(7+i*21,79,roundf(15*lit[i][2]),1),lit[i][1])
		if f.school and f.school.stacks: label(17,76,str(f.school.stacks),10,Color.WHITE)
	bar(280,25,194,5,boss.meter/boss.limit,Color.WHITE if boss.stun and f.time%10 < 5 else GOLD)
	if not f.build and not w.config.has("id") and w.ready_at > f.time:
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

# The three skill keys beside the weapon gauge: picture, key, seconds left.
func skill_line(potions):
	var build = f.build
	var x = 92 if build.slot else 48
	overlay.draw_rect(Rect2(x-9,17,188 if build.slot else 232,18),Color("3e3546") if not training else Color("1d2136"))
	if build.active<0:
		label(x-8,31,Hints.text("{skill} 수련장에서 해금"),12,SKY)
		x += 132
	else:
		var able = f.weapon.accepts(build.active) if build.slot==7 else build.slot or build.active or f.weapon.energy
		x = chip(x,"{skill}",Glyph.SKILL[build.slot][build.active],GOLD,f.weapon.ready_at,able)
	for i in 2:
		var id = build.elements[i]
		if id:
			x = chip(x,"{element%d}" % (i+1),Glyph.ELEMENT[id],Color(build.E.kinds[id].color),f.cast.ready[i],true)
	if potions: label(x-4,31,Hints.text("{potion} 약")+"×%d" % potions,12,GOLD if f.hp<f.max_hp*LOW and f.time%30<15 else SILVER)

func chip(x,key,picture,color,ready_at,able):
	var wait = (ready_at-f.time)/60.0
	var lit = wait<=0 and able
	Glyph.tile(overlay,picture,Vector2(x,26),color,1,lit)
	if lit and f.time-ready_at<14: overlay.draw_rect(Rect2(x-9,17,18,18),Color(1,1,1,0.7*(1-(f.time-ready_at)/14.0)))
	# The seconds stand on the picture, so the key never disappears.
	if wait>0:
		var word = str(ceili(wait))
		var at = Vector2(x-roundf(TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x/2),31)
		overlay.draw_rect(Rect2(x-8,18,16,16),Color(INK,0.6))
		overlay.draw_string_outline(TEXT,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,12,3,INK)
		label(at.x,at.y,word,12,Color.WHITE)
	label(x+12,31,Hints.text(key),12,color if lit else SKY)
	return x+40

func results():
	label(50,79,result,24,GOLD)

# Every move of the weapon in hand: basics, then links, over two columns.
func move_table():
	const L = preload("res://loadout.gd")
	overlay.draw_rect(Rect2(24,8,432,254),Color("5f5c7d"))
	overlay.draw_rect(Rect2(25,9,430,252),Color("2e2c42"))
	overlay.draw_rect(Rect2(25,9,430,31),Color("22213a"))
	overlay.draw_rect(Rect2(25,40,430,1),Color(GOLD,0.5))
	label(136,33,L.NAMES[L.slot],12,GOLD)
	label(36,54,Hints.text(L.COMMON),12)
	label(36,68,Hints.text(L.COMMON_MORE),12)
	var rows = [["기본",""]]+L.named(L.CONTROLS[L.slot][0])+[["연계",""]]+L.links(L.slot)+L.school_links(L.slot)
	var half = maxi(11,ceili(rows.size()/2.0))
	var tight = half>11
	# A heading does not stay behind at the foot of the first column.
	if half<rows.size() and not rows[half-1][1]: half -= 1
	for i in rows.size():
		var at = Vector2(36+int(i>=half)*212,(82 if tight else 86)+(i-half*int(i>=half))*(12 if tight else 13))
		if not rows[i][1]:
			label(at.x,at.y,rows[i][0],12,SKY if i==0 else Color("ff9a6b"))
			continue
		label(at.x,at.y,rows[i][0],12,GOLD)
		label(at.x+6+TEXT.get_string_size(rows[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x,at.y,rows[i][1],12)
	label(36,240,L.GAUGE[L.slot],12,JADE)

func pause_panel():
	move_table()
	label(36,34,"일시정지",24,GOLD)
	label(36,255,"Esc 계속",12,GOLD)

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

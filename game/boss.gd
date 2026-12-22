extends RefCounted
# Shared boss flow: an assault of patterns with barely a breath between them, then one long opening.
# How long both last depends on the stage of the fight. Bosses override the small hooks.

const LEVELS = ["easy","normal","hard","night","abyss"]
static var FLOW = JSON.parse_string(FileAccess.get_file_as_string("res://data/flow.json"))
enum {OPENING,FRENZY,TIRED,AWAKENED}
var awards := []
var notice := ""
var until := 0
var rule := {}
var cfg: Dictionary
var mod: Dictionary
var level := "normal"
var pos := Vector2.ZERO
var burn := 0
var wet := 0
var slow_until := 0
var toxin := 0
var hp := 0.0
var phase := 1
var phases := []
var meter := 0.0
var limit := 0.0
var stun := 0
var reel := 0
var intro := 0
var roar := 0
var gap := 0
var pattern := {}
var previous := ""
var repeats := 0
# Stage the numbers in mod were last set for, and the numbers before any stage.
var pace := -1
var calm: Dictionary
# The assault is over: wait for the last shots, then stand open.
var spent := false
var lull := 0
var assaults := 0
var burnt := false
# Tricks of the current attack: the beat it turns into, ticks it still holds its breath, ticks held so far.
var into := ""
var hold := 0
var held := 0
# Counts every warning given, a turned one twice.
var serial := 0
# A new phase opens with one of its own attacks.
var fresh := false
# Blows thrown in this assault.
var run := 0
# Perfect answers in this assault: each one saves the player a blow, up to a share of the assault.
var answers := 0
var answered_to := -1
# Thrown off by a perfect answer: its guard does not hold until this runs out.
var bared := 0
# Out of breath after an assault: stands still, wide open.
var winded := false
var index := 0
var id := ""
var beat := {}
var face := -1
var warn := 0
var finish := -100
var last := ""
var active := 0
var duration := 0
var target := 0.0
var origin := 0.0
var area := Rect2()
var wave := Rect2()
var hitbox := Rect2()
var landed := false
var shots := []
var zones := []
var recent := []
# How often the player has parried or dodged lately.
var parrying := 0.0
var dodging := 0.0
var ring := 0.0

# Rules laid on top (see curses.gd), their clock, and the poison left to run.
const Curses = preload("res://curses.gd")
var curses := []
var haunt := 0
var venom := 0

func data_file():
	return "res://data/garon.json"

func _init(difficulty := "normal"):
	level = difficulty
	cfg = JSON.parse_string(FileAccess.get_file_as_string(data_file()))
	rule = cfg.get("gimmick",{})
	var scale = JSON.parse_string(FileAccess.get_file_as_string("res://data/difficulty.json"))[level]
	mod = cfg.normal.duplicate()
	# Beyond hard the bosses keep their own corrections for hard.
	var own = cfg.get("hard" if level in ["night","abyss"] else level,{})
	for key in ["warning","damage","gap"]:
		mod[key] *= scale[key]*(own.get(key,1.0) if level!="normal" else 1.0)
	if scale.has("awaken") and not cfg.has("awaken"): cfg.awaken = scale.awaken.duplicate()
	for key in ["bout","open","link"]: mod[key] = scale[key]
	mod.least_warning = roundi(scale.least_warning*60)
	mod.trick = scale.trick
	mod.hold = scale.hold
	# What this boss alone gets on night and abyss: [life, damage].
	var deep = cfg.get("deep",{}).get(level,[1,1])
	mod.damage *= deep[1]
	cfg.hp = roundf(cfg.hp*scale.hp*deep[0])
	for item in cfg.patterns:
		item.twists = read(item.beats)
		item.twists_of = item.get("variants",[]).map(read)
	hp = cfg.hp
	limit = cfg.limit
	intro = int(cfg.salute)
	phases = [cfg.phase]+([cfg.awaken.at] if cfg.has("awaken") else scale.phases)
	calm = mod.duplicate()
	curses = Curses.of(data_file().get_file().get_basename(),level)
	settle_pace()

# The tower sets its own strength and its own curses.
func temper(life,force,list):
	cfg.hp = roundf(cfg.hp*life)
	hp = cfg.hp
	calm.damage *= force
	curses = list
	pace = -1
	settle_pace()

func stage():
	if burnt: return TIRED
	if phase==3 and cfg.has("awaken"): return AWAKENED
	if hp<=cfg.hp*cfg.tire: return TIRED
	return OPENING if phase==1 else FRENZY

func settle_pace():
	if pace==stage(): return
	pace = stage()
	var now = FLOW.stages[pace]
	mod.warning = calm.warning*now.warning
	mod.damage = calm.damage*now.damage*(cfg.awaken.get("damage",1) if pace==AWAKENED else 1)
	mod.bout = ceili(calm.bout*now.bout)
	mod.open = roundi(calm.open*now.open*60)
	mod.link = roundi(calm.link*now.link*60)
	if "haste" in curses:
		mod.link = roundi(mod.link*Curses.K.haste.link)
		mod.open = roundi(mod.open*Curses.K.haste.open)

# The assault ends here and the long opening begins.
func open_up(ticks):
	collect()
	spent = true
	gap = int(ticks)
	if pace==AWAKENED:
		assaults += 1
		if assaults>=cfg.awaken.bouts:
			burnt = true
			gap = roundi(calm.open*FLOW.collapse*60)

# Back on its feet, with a fresh assault ahead.
func collect():
	run = 0
	answers = 0
	lull = 0
	spent = false
	winded = false

# A perfect dodge or parry. Many shots from one attack count once.
func answered():
	bared = int(FLOW.bared)
	if (run or id) and serial!=answered_to:
		answers += 1
		answered_to = serial

func tired_out():
	return run+mini(answers,floori(mod.bout*FLOW.cut))>=mod.bout

# Tricks are written into the beat's name: "a+" holds before it falls, "a>b" turns into b
# halfway, "a|b" is a for someone close and b for someone far. Leaves plain names behind.
static func read(beats):
	var out := {}
	for i in beats.size():
		var word = beats[i]
		if word.ends_with("+"):
			out[i] = {"hold":true}
			beats[i] = word.trim_suffix("+")
		for mark in [">","|"]:
			if word.contains(mark):
				var pair = word.trim_suffix("+").split(mark)
				out.get_or_add(i,{})["into" if mark==">" else "far"] = pair[1]
				beats[i] = pair[0]
	return out

func allowed(item):
	return item.phase<=phase and (pace!=TIRED or item.beats.size()<=FLOW.short) and not (level=="easy" and item.get("easy",true)==false) and item.name not in recent

# Distance, position and the player's habits make some attacks likelier.
func weight(item,f):
	var out = float(item.weight)*(FLOW.favor if pace==AWAKENED and item.phase==3 else 1.0)
	if f==null or not item.has("favor"):
		return out
	var gap_ = absf(f.p.x-f.b.x)-cfg.width/2
	var now = ["near" if gap_<60 else ("mid" if gap_<170 else "far")]
	if not f.grounded or f.p.y<f.cfg.floor-20:
		now.append("air")
	if signf(f.p.x-f.b.x)==-face:
		now.append("behind")
	if parrying>2.5:
		now.append("parry")
	if dodging>2.5:
		now.append("dodge")
	for key in now:
		out *= item.favor.get(key,1.0)
	return out

func choose(f=null):
	var pool := []
	var total := 0.0
	for item in cfg.patterns:
		if allowed(item) and (not fresh or item.phase==phase):
			pool.append([item,weight(item,f)])
			total += pool.back()[1]
	if pool.is_empty() and fresh:
		fresh = false
		choose(f)
		return
	fresh = false
	var roll := randf()*total
	for entry in pool:
		roll -= entry[1]
		if roll<=0:
			pattern = entry[0]
			break
	# The same attack can continue in different ways.
	if pattern.has("variants"):
		var options = [pattern.beats]+pattern.variants
		var pick = randi()%options.size()
		pattern = pattern.duplicate()
		pattern.beats = options[pick]
		if pick: pattern.twists = pattern.twists_of[pick-1] if pattern.has("twists_of") else {}
	repeats = repeats+1 if previous==pattern.name else 1
	previous = pattern.name
	# Each attack shows up at most once in any four.
	recent.append(pattern.name)
	if recent.size()>3:
		recent.pop_front()
	index = 0

func begin(f):
	var twist = pattern.get("twists",{}).get(index,{}) if mod.trick else {}
	var far = twist.has("far") and absf(f.p.x-f.b.x)-cfg.width/2>cfg.get("reach",80)
	raise(f,twist.far if far else pattern.beats[index])
	if twist.has("into") and randf()<mod.trick: into = twist.into
	elif twist.has("hold") or phase>=2 and beat.color in ["red","purple"] and beat.get("fraction",1) and randf()<mod.hold:
		hold = randi_range(18,30)

# Starts one warning.
func raise(f,what):
	id = what
	beat = cfg.beats[id]
	into = ""
	hold = 0
	held = 0
	serial += 1
	face = 1 if f.p.x>=f.b.x else -1
	origin = f.b.x
	target = origin
	warn = maxi(roundi(beat.warn*mod.warning),mod.least_warning)
	duration = warn
	active = 0
	landed = false
	area = Rect2()
	prepare(f)

func reset_attack(f):
	cleared(f)
	pattern = {}
	into = ""
	hold = 0
	id = ""
	beat = {}
	warn = 0
	active = 0
	hitbox = Rect2()
	area = Rect2()
	wave = Rect2()
	grounded(f)

func buildup(f,amount):
	if stun or roar or intro:
		return
	meter += amount*f.gear.breaks/beat.get("resist",1)
	if meter>=limit:
		meter = limit
		collect()
		stun = int(cfg.stun)
		reel = 0
		gap = 0
		shots = shots.filter(func(x): return x.get("mine",false))
		zones.clear()
		reset_attack(f)
		f.events.append("stun")

func reward(f,key,message):
	if key not in awards and awards.size()<2:
		awards.append(key)
	notice = message
	until = f.time+int(f.cfg.notice_ticks)

func gimmick_stun(f,ticks):
	if not stun:
		buildup(f,limit*beat.get("resist",1)/f.gear.breaks+1)
	stun = int(ticks)

func decoration(_canvas,_f): pass
func perfect(_f,_data): pass
func contact(_f,_box): return false
func sheltered(_f,_data): return false
func swallow(_f,_data): return false
func struggle(_f,_keys): return false
func terrain(_f): return []

# Boss-specific hooks.
func prepare(_f): pass
func windup(_f,_t): pass
func fire(_f): pass
func act(_f): return active>=beat.get("active",1)
func grounded(f): f.b.y = f.cfg.floor
func rest(_f): pass
func approach(_f): return false
func fallen(_f): pass
func finished(_f): pass
func cleared(_f): pass
func always(_f): pass
# True when a hit bounces off.
func deflect(_f,_buildup): return false
func mirrored(_f): pass
func exposed(_f): return stun>0 or winded
# Whether a blow reaches the boss, and where its mark belongs.
func meets(f,box): return box.intersects(f.body(f.b,cfg))
func spot(f): return f.b
# Share of damage and of stagger a hit is worth where it landed.
func armor(_f,_amount): return 1.0
func worth(_f): return [1.0,1.0]
# Where a player who knows this boss goes right now, or null.
func lure(_f): return null
# Extra dangers the simulated player should know about.
func omens(_f): return []

# Braced in the middle of an assault, soft once it is spent; a perfect parry gets through the guard.
func give():
	if winded: return FLOW.bare
	return FLOW.guard if (run or id) and not reel and not bared else 1.0

func in_circle(f,center,radius):
	var body = f.body(f.p,f.cfg)
	return center.distance_to(center.clamp(body.position,body.end))<radius

# One step of a shot that bounces off walls, floor and platforms.
func bounce(f,shot):
	var r = shot.rect
	var v = shot.velocity
	if shot.has("weight"):
		v.y += shot.weight
	var next = Rect2(r.position+v,r.size)
	var hit = false
	if (next.position.x<0 and v.x<0) or (next.end.x>f.cfg.arena and v.x>0):
		v.x = -v.x
		hit = true
	var ground = f.cfg.floor
	for ledge in f.cfg.ledges:
		if r.end.y<=ledge[2] and next.end.y>=ledge[2] and next.get_center().x>ledge[0] and next.get_center().x<ledge[1]:
			ground = ledge[2]
	if (next.end.y>ground and v.y>0) or (next.position.y<38 and v.y<0):
		v.y = -shot.get("hop",absf(v.y)) if v.y>0 else -v.y
		hit = true
	if hit and not shot.has("weight"):
		shot.bounces -= 1
		if shot.bounces<0:
			shot.erase("bounces")
	shot.velocity = v

func shoot(at,velocity,data,extra={}):
	var size = Vector2(data.width,data.tall) if data.has("tall") else Vector2.ONE*data.get("size",9)
	var shot = {"rect":Rect2(at-size/2,size),"velocity":velocity,"data":data}
	shot.merge(extra)
	shots.append(shot)

func zone(rect,data,wait,life,extra={}):
	var item = {"rect":rect,"data":data,"warn":int(wait),"total":maxi(1,int(wait)),"life":int(life),"hit":false}
	item.merge(extra)
	zones.append(item)

# A perfectly parried yellow lantern flies back and burns through blue ones.
func reflect(f,data):
	var at = f.p-Vector2(0,24)
	shoot(at,at.direction_to(f.b-Vector2(0,cfg.height/2))*7,data,{"mine":true})

func redirect(_f,_shot): return false

func update_shots(f):
	for shot in shots.duplicate():
		if stun and not shot.get("mine",false):
			continue
		if shot.get("mine",false):
			if redirect(f,shot): continue
			if shot.get("wait",0)>0:
				shot.wait -= 1
			else:
				shot.velocity = shot.rect.get_center().direction_to(f.b-Vector2(0,cfg.height/2))*7
			shot.rect.position += shot.velocity
			for other in shots.duplicate():
				if not other.get("mine",false) and other.data.color=="blue" and other.rect.grow(12).intersects(shot.rect):
					shots.erase(other)
			if shot.rect.intersects(f.body(f.b,cfg)):
				shots.erase(shot)
				var own = shot.has("own")
				f.weapon.hit_kind = "rune" if own else "reflect"
				f.weapon.box = shot.rect
				f.strike(shot.data.get("reflect",shot.data.damage)*(1.0 if own else f.gear.reflect),shot.data.get("reflect_break",0))
				if not own:
					mirrored(f)
					f.events.append("reflected")
			continue
		# Left behind in the air, then it wakes and flies at the player.
		if shot.has("delay"):
			shot.delay -= 1
			if not shot.delay:
				shot.velocity = shot.rect.get_center().direction_to(f.p-Vector2(0,18))*shot.data.speed
				shot.erase("delay")
		if shot.has("turn"):
			var want = shot.rect.get_center().direction_to(f.p-Vector2(0,18))*shot.velocity.length()
			shot.velocity = shot.velocity.slerp(want,shot.turn) if shot.velocity.dot(want)>-0.99*want.length_squared() else shot.velocity.rotated(0.05)
		if shot.has("bounces"):
			bounce(f,shot)
		if shot.has("fall"): shot.velocity.y += shot.fall
		if shot.has("back"):
			# Thrown blades slow down, turn and come home.
			if shot.back.has("home"):
				var home = f.b-Vector2(0,cfg.height*0.55)
				shot.velocity = shot.rect.get_center().direction_to(home)*minf(7,shot.velocity.length()+0.18)
				if shot.rect.get_center().distance_to(home)<14:
					shots.erase(shot)
					continue
			else:
				shot.velocity -= shot.back.dir*shot.back.pull
				if shot.velocity.dot(shot.back.dir)<=0:
					shot.back.home = true
					shot.data = cfg.beats[shot.back.data]
		if shot.has("life"):
			shot.life -= 1
		shot.rect.position += shot.velocity
		if shot.get("life",1)<=0 or not shot.rect.intersects(Rect2(0,-60,f.cfg.arena,f.cfg.floor+60)):
			shots.erase(shot)
		elif shot.rect.intersects(f.body(f.p,f.cfg)) and f.hp>0:
			shots.erase(shot)
			f.receive(shot.data)

func update_zones(f):
	for item in zones.duplicate():
		if item.warn:
			item.warn -= 1
			if not item.warn:
				if not item.get("quiet",false):
					f.events.append(item.get("cue","bolt"))
				if item.has("drop"):
					shoot(Vector2(item.rect.get_center().x,42),Vector2(0,item.drop),item.data)
					zones.erase(item)
			continue
		item.life -= 1
		if item.life<0:
			zones.erase(item)
			continue
		if item.rect.intersects(f.body(f.p,f.cfg)):
			if item.data.color=="green":
				f.poison(item.data.damage*mod.damage/60.0)
			elif not item.hit:
				item.hit = true
				f.receive(item.data)

func tick(f):
	hitbox = Rect2()
	bared = maxi(0,bared-1)
	parrying = parrying*0.995+float(f.guard==f.time)
	dodging = dodging*0.995+float(f.roll_at==f.time)
	settle_pace()
	always(f)
	if intro:
		intro -= 1
		return
	if stun:
		stun -= 1
		fallen(f)
		update_shots(f)
		if not stun:
			meter = 0
			limit = minf(limit+cfg.limit*cfg.growth,cfg.limit*cfg.cap)
		return
	# Never cuts an opening short; the awakening comes as it gets up from one.
	if phase<=phases.size() and hp<=cfg.hp*phases[phase-1] and not spent and not winded and (phase==1 or not cfg.has("awaken") or not run and not gap and pattern.is_empty()):
		phase += 1
		fresh = true
		roar = int(cfg.roar)
		shots.clear()
		zones.clear()
		reset_attack(f)
		collect()
		gap = mod.link
		reel = 0
		f.events.append("roar")
	if roar:
		roar -= 1
		return
	update_shots(f)
	update_zones(f)
	if curses: Curses.tick(self,f)
	if stun or hp<=0:
		return
	if reel:
		reel -= 1
		if not warn:
			return
	if gap:
		if spent:
			if lull<FLOW.lull*60 and (shots.any(func(x): return not x.get("mine",false)) or zones.any(func(x): return x.data.color!="green")):
				lull += 1
				rest(f)
				return
			spent = false
			winded = true
			f.events.append("slump")
			shots = shots.filter(func(x): return x.get("mine",false))
			zones.clear()
		gap -= 1
		var stood = f.b.x
		var look = face
		rest(f)
		if winded:
			# Rooted until it gets up, and getting up is the sign that the next assault is coming.
			if gap>FLOW.rise*60:
				f.b.x = stood
				face = look
			else: winded = false
		return
	if pattern.is_empty():
		choose(f)
	if id=="":
		if index==0 and approach(f):
			return
		begin(f)
		return
	if warn:
		if into and warn<=duration*0.5:
			# The same wind-up, another blow: a full warning in its own colour.
			f.events.append("turn")
			raise(f,into)
			return
		# The pose freezes well before the white flash, so the flash never lies.
		if hold and warn==20 and area.has_area():
			hold -= 1
			held += 1
			windup(f,1.0-float(warn)/duration)
			return
		warn -= 1
		windup(f,1.0-float(warn)/duration)
		if stun: return
		if warn:
			return
		f.events.append(id)
		fire(f)
	active += 1
	var done = act(f)
	if stun:
		return
	var player = f.body(f.p,f.cfg)
	if not landed and (hitbox.intersects(player) or wave.intersects(player)):
		landed = true
		f.receive(beat)
		if stun:
			return
	if done:
		finish = f.time
		if curses: Curses.after(self,f,beat,area)
		last = id
		index += 1
		run += 1
		id = ""
		active = 0
		area = Rect2()
		wave = Rect2()
		var size = pattern.beats.size()
		if index>=size:
			# A heavier last pattern leaves it open a little longer.
			if tired_out() or beat.has("core") and pace in [OPENING,TIRED]: open_up(mod.open+pattern.gap*mod.gap*0.5)
			else: gap = mod.link
			finished(f)
			pattern = {}

func create_rig():
	return preload("res://rig.gd").new(true)

func pose(f,moving,death):
	return preload("res://poses.gd").knight(f,moving,death)

func omen(_canvas,_f): pass
func scenery(canvas,f): canvas.courtyard(f)

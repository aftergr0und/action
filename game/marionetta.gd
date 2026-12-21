extends "res://boss.gd"
# Marionetta, the puppeteer: out of reach above the stage, three puppets below. Knock one down, cut its string;
# with all three cut she falls herself. One puppet leads at a time, and the fight's boss position is its feet.

const P = preload("res://marionetta_rig.gd")
const FX = preload("res://marionetta_fx.gd")
var puppets := []
var lead := 0
# She lies on the stage.
var down := false
var ties := 0
var seen := 0.0
var seen_phase := 1
# The puppet the last blow met (-1: the leading one), and whether it met the string above it.
var met := -1
var high := false
var met_at := Vector2.ZERO
var met_time := -10
var caught := -1
# Last string cut: time, place, height.
var cut := [-999,0.0,0.0]

func data_file():
	return "res://data/marionetta.json"

func _init(difficulty := "normal"):
	super(difficulty)
	for i in cfg.kinds.size(): puppets.append({"kind":cfg.kinds[i],"x":float(cfg.stand[i]),"live":true,"cord":0.0,"meter":0.0})
	tie_all()
	seen = hp

func cord_full(): return cfg.cord*cfg.hp*(1+cfg.retie*maxi(0,ties-1))

func tie_all():
	ties += 1
	for p in puppets: p.merge({"live":true,"cord":cord_full(),"meter":0.0},true)

func living(): return range(puppets.size()).filter(func(i): return puppets[i].live)
func playable(beats):
	return beats.all(func(b): return not cfg.beats[b].has("who") or puppets[cfg.kinds.find(cfg.beats[b].who)].live)

func allowed(item):
	return super(item) and playable(item.beats)

func choose(f=null):
	# shortcut: only a test can leave nothing to play; then every string is tied again.
	if not cfg.patterns.any(allowed): tie_all()
	super(f)
	if not playable(pattern.beats):
		for item in cfg.patterns:
			if item.name==pattern.name: pattern = item

func take(f,i):
	if not down: puppets[lead].x = f.b.x
	lead = i
	f.b = Vector2(puppets[i].x,f.cfg.floor)
	pos = f.b
	meter = puppets[i].meter

func back_up(f):
	down = false
	tie_all()
	for i in puppets.size(): puppets[i].x = float(cfg.enter[i])
	lead = 0
	take(f,0)
	gap = maxi(gap,60)

func always(f):
	seen = hp
	if stun or hp<=0: return
	if down or phase!=seen_phase:
		seen_phase = phase
		back_up(f)
	if not puppets[lead].live:
		var near_ = living()
		near_.sort_custom(func(a,b): return absf(puppets[a].x-f.p.x)<absf(puppets[b].x-f.p.x))
		take(f,near_[0])
	puppets[lead].x = f.b.x
	puppets[lead].meter = meter
	# The others hang about, clear of the player and of each other.
	for i in living():
		if i==lead: continue
		var p = puppets[i]
		if id=="union" and warn:
			p.x = move_toward(p.x,clampf(target+(40 if i>lead else -40),30,f.cfg.arena-30),3.0)
			continue
		var push = 0.0
		for x in [f.p.x]+living().filter(func(j): return j!=i).map(func(j): return puppets[j].x):
			if absf(p.x-x)<72: push += 1.0 if p.x>x or p.x==x and i>lead else -1.0
		p.x = clampf(p.x+clampf(push,-1,1)*0.8,34,f.cfg.arena-34)

func rest(f):
	var gap_ = absf(f.p.x-f.b.x)
	face = 1 if f.p.x>=f.b.x else -1
	f.b.y = move_toward(f.b.y,f.cfg.floor,6)
	if gap_>cfg.engage+16: f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speeds[lead]/60.0*0.4),cfg.width)

func approach(f):
	var who = cfg.beats[pattern.beats[0]].get("who","")
	if who and puppets[lead].kind!=who: take(f,cfg.kinds.find(who))
	if pattern.beats[0] in ["cleave","crush","whirl"] and absf(f.p.x-f.b.x)>cfg.engage:
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speeds[lead]/60.0),cfg.width)
		return true
	return false

func begin(f):
	var who = cfg.beats[pattern.beats[index]].get("who","")
	if who and puppets[lead].kind!=who: take(f,cfg.kinds.find(who))
	super(f)

func prepare(f):
	focus = spot_x(f) if cheering(f) else -1.0
	caught = f.hits
	var ground = f.cfg.floor
	if beat.has("step"):
		# A step never carries it through the player.
		target = f.bound(origin+face*minf(beat.step,maxf(0,(f.p.x-origin)*face-cfg.min_gap)),cfg.width)
		var edge = target+face*beat.width
		area = Rect2(minf(target,edge),ground-beat.height,beat.width,beat.height)
	match id:
		"lunge","lunge2":
			target = f.bound(f.p.x+face*beat.past,cfg.width)
			area = Rect2(minf(origin,target),ground-beat.height,absf(target-origin),beat.height)
		"whirl": area = Rect2(origin-beat.width/2,ground-beat.height,beat.width,beat.height)
		"net":
			# The way out is never further than two steps.
			var wide = f.cfg.arena/beat.columns
			var here = clampi(int(f.p.x/wide),0,int(beat.columns)-1)
			var free = clampi(here+[-2,1].pick_random(),0,int(beat.columns-beat.open))
			for i in int(beat.columns):
				if i<free or i>=free+beat.open: zone(Rect2(i*wide+3,38,wide-6,ground-38),beat,warn,beat.hold,{"cue":"net"})
			target = (free+beat.open/2.0)*wide
		"lights":
			for i in 3:
				var x = (focus if focus>=0 else f.p.x)+[0,1,-1][i]*beat.spacing
				if x>12 and x<f.cfg.arena-12: zone(Rect2(x-beat.size/2,38,beat.size,ground-38),beat,warn+i*beat.stagger,0,{"drop":beat.speed,"cue":"fall"})
		"needles": shower(f,0)

func shower(f,turn):
	var step = f.cfg.arena/beat.columns
	var open = randi_range(0,int(beat.columns-beat.open))
	for i in int(beat.columns):
		if i<open or i>=open+beat.open:
			zone(Rect2(step*(i+0.25+turn*0.5)-6,38,12,f.cfg.floor-38),beat,warn if turn==0 else beat.wait,0,{"drop":beat.speed,"cue":"fall"})

func windup(f,t):
	match id:
		"hop","kick","hand","hand2","union","tie":
			# Follows the player, then commits well before the flash.
			if warn>(38 if id=="union" else 20): target = f.bound(focus if focus>=0 else f.p.x,beat.width*0.5 if id!="tie" else 20.0)
			area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
			if id in ["hop","kick"]:
				var leap = clampf((t-0.45)/0.55,0,1)
				var to = target-face*(0 if id=="hop" else 22)
				f.b.x = lerpf(origin,to,leap)
				f.b.y = f.cfg.floor-beat.rise*sin(leap*PI*0.82)
			elif id=="union": f.b.x = f.bound(move_toward(f.b.x,target,3.0),cfg.width)
		"cleave","cleave2","crush": f.b.x = lerpf(origin,target,smoothstep(0.35,1,t))
		"balls","bombs": face = 1 if f.p.x>=f.b.x else -1

func fire(f):
	caught = f.hits
	if id in ["hop","kick"]: f.b.y = f.cfg.floor

func act(f):
	match id:
		"balls":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				shoot(f.b-Vector2(-face*14,44),Vector2(face*beat.speed*(1+0.3*n),-2.0),beat,{"bounces":int(beat.bounces),"weight":beat.weight,"hop":beat.hop-0.5*n,"life":int(beat.life)})
		"bombs":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				var kind = cfg.beats.bigbomb if n==2 else beat
				var from = f.b-Vector2(-face*12,52)
				var to = Vector2((focus if focus>=0 else f.p.x)+[0,1,0][n]*face*beat.spread,f.cfg.floor-14)
				shoot(from,Vector2((to.x-from.x)/kind.flight,(to.y-from.y)/kind.flight-kind.fall*kind.flight/2),kind,{"fall":kind.fall})
		"needles":
			if active==int(beat.wait)-10: shower(f,1)
		"net","lights": pass
		_:
			if beat.has("past"): f.b.x = lerpf(origin,target,minf(1,active/5.0))
			hitbox = area if active<=5 else Rect2()
	if id=="tie" and landed and f.hits>caught:
		caught = f.hits
		f.bound_until = f.time+int(beat.hold)
	return active>=beat.get("active",1)

# --- What a blow meets: a puppet, or from the air the string above it.
func figure(f,i):
	return f.body(f.b if i==lead else Vector2(puppets[i].x,f.cfg.floor),cfg)

func meets(f,box):
	if curtain: return false
	met = -1
	high = false
	met_time = f.time
	met_at = f.b
	if down: return box.intersects(Rect2(f.b-Vector2(cfg.trunk[0]/2,cfg.trunk[1]),Vector2(cfg.trunk[0],cfg.trunk[1])))
	var order = [lead]+living().filter(func(i): return i!=lead)
	if not f.grounded and not stun:
		for i in order:
			var body_ = figure(f,i)
			if puppets[i].live and box.get_center().y<body_.position.y+6 and box.intersects(Rect2(body_.get_center().x-6,36,12,body_.position.y-36)):
				return meet(i,body_.get_center().x,body_.position.y+10,true)
	for i in order:
		var body_ = figure(f,i)
		if box.intersects(body_): return meet(i,body_.get_center().x,f.cfg.floor,false)
	return false

func meet(i,x,y,above):
	met = -1 if i==lead else i
	high = above
	met_at = Vector2(x,y)
	return true

func spot(f): return met_at if f.time-met_time<3 else f.b

func worth(_f):
	if down: return [cfg.bare/cfg.vulnerable,1.0]
	return [cfg.high,cfg.high] if high else [1.0,1.0]

func buildup(f,amount):
	var i = met if met>=0 else lead
	var above = high
	met = -1
	high = false
	var dealt = maxf(0,seen-hp)
	seen = hp
	if down or hp<=0: return
	if stun and i==lead or above:
		puppets[i].cord -= dealt*(cfg.fray if above else 1.0)
		if puppets[i].cord<=0:
			snap(f,i)
			return
	if i!=lead and not stun and not roar and not intro:
		var p = puppets[i]
		p.meter += amount*f.gear.breaks
		if p.meter<limit: return
		reset_attack(f)
		take(f,i)
		amount = 0.0
	if not stun: cfg.stun_word = "실을 끊어라!"
	super(f,amount)
	if stun and not down:
		for p in puppets: p.meter = minf(p.meter,limit*0.5)

func snap(f,i):
	var p = puppets[i]
	p.live = false
	p.meter = 0.0
	if i==lead: p.x = f.b.x
	cut = [f.time,p.x,f.cfg.floor-cfg.height]
	f.events.append("snap")
	if not living(): collapse(f)
	elif stun:
		if i==lead: stun = mini(stun,26)
	elif i==lead or not pattern.is_empty() and not playable(pattern.beats):
		reset_attack(f)
		gap = maxi(mod.rest,60)

# No string left to hold on to.
func collapse(f):
	reset_attack(f)
	shots.clear()
	zones.clear()
	down = true
	cfg.stun_word = cfg.fall_word
	f.b = Vector2(CENTRE,f.cfg.floor)
	pos = f.b
	stun = int(cfg.fall)
	gap = 0
	run = 0
	linked = 0
	winded = false
	reel = 0
	f.events.append("pillar")
	f.events.append("stun")

const CENTRE = 240.0

# The arrows on the floor say where to stand.
func lure(f):
	var half = f.cfg.arena/cfg.beats.net.columns*cfg.beats.net.open/2-18
	return clampf(f.p.x,target-half,target+half) if id=="net" else null

func create_rig(): return P.new()
func pose(f,_moving,death): return P.pose(self,f,death)
func scenery(canvas,f): preload("res://theatre.gd").paint(canvas,f)

func omen(canvas,f):
	if id=="net" and warn: FX.way_out(canvas,target,f.cfg.arena/beat.columns*beat.open,f.cfg.floor,f.time)
	if id=="tie" and warn: FX.shadow(canvas,f,target,1-float(warn)/duration)
	if id in ["hop","kick"] and warn: FX.landing(canvas,f.b,Vector2(target,f.cfg.floor),f.time)

var scene := 0
var curtain := 0
var focus := -1.0

func terrain(_f):
	return rule.stairs if scene==0 else []

func spot_x(f):
	return rule.spots[(f.time/int(rule.light))%rule.spots.size()]

func cheering(f):
	return absf(f.p.x-spot_x(f))<=rule.radius

func armor(f,_amount):
	var gain = rule.range_bonus if scene==2 and f.weapon.config.get("id") in ["bow","sickle"] else 1.0
	if cheering(f):
		if "cheer" not in awards: reward(f,"cheer","관객 환호  ·  피해 +15%")
		return gain*rule.bonus
	return gain

func sheltered(f,data):
	if scene==1 and data in [cfg.beats.tie,cfg.beats.net]:
		for x in rule.trees:
			if absf(f.p.x-x)<=rule.cover:
				if "tree" not in awards: reward(f,"tree","나무 뒤에서 실 방어")
				return true
	return false

func tick(f):
	if phase<=phases.size() and hp<=cfg.hp*phases[phase-1]:
		super(f)
		return
	if not curtain and scene<2 and hp<=cfg.hp*(2-scene)/3.0 and not stun and not roar and not down and not id:
		curtain = int(rule.curtain)
		reset_attack(f)
		shots.clear()
		zones.clear()
		gap = mod.rest
	if curtain:
		curtain -= 1
		if curtain==rule.curtain/2:
			scene += 1
			for i in puppets.size(): puppets[i].x = rule.marks[scene][i]
			f.b.x = puppets[lead].x
		return
	if scene==2: f.shove += rule.wind*sin(TAU*f.time/rule.period)
	super(f)

func decoration(c,f):
	preload("res://marionetta_fx.gd").gimmick(c,f)

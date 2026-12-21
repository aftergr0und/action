extends "res://boss.gd"
# Serin, the moonshadow sword dancer: quick strings, honest feints, and a six-step duel.

const P = preload("res://serin_rig.gd")
const FX = preload("res://serin_fx.gd")
var vanish := 0
var decoys := []
var fake := Rect2()
var moved := false
var caught := -1
# The duel: how many of the six were parried perfectly, and which.
var steps := []
var counted := 0

func data_file():
	return "res://data/serin.json"

func dancing():
	return id.begins_with("dance") or (id=="" and index>0 and not pattern.is_empty() and pattern.beats[0]=="dance1")

# Each perfect parry of the duel is worth a sixth of her balance; all six break it whatever was there before.
func always(f):
	moon = 0 if phase==1 or id in ["cross","cross2"] else (f.time/int(rule.period))%3
	vanish = maxi(0,vanish-1)
	if dancing() and steps.size()<6:
		reel = mini(reel,6)
		if f.parries>counted:
			counted = f.parries
			steps.append(true)
			f.events.append("step")
			meter = minf(limit-0.5,meter+limit/6)
			if steps.size()==6 and not false in steps:
				var full = 2*limit/f.gear.breaks
				steps = []
				buildup(f,full)

func fallen(f):
	f.b.y = move_toward(f.b.y,f.cfg.floor,7)

func rest(f):
	f.b.y = move_toward(f.b.y,f.cfg.floor,7)
	face = 1 if f.p.x>=f.b.x else -1
	# She circles at sword's length, drifting back when crowded.
	var gap_ = absf(f.p.x-f.b.x)
	var want = f.b.x if gap_>46 and gap_<96 else f.p.x-face*62
	f.b.x = f.bound(move_toward(f.b.x,clampf(want,40,f.cfg.arena-40),cfg.speed/60.0*0.45),cfg.width)

func approach(f):
	f.b.y = f.cfg.floor
	if absf(f.p.x-f.b.x)>cfg.engage and pattern.beats[0] in ["moon1","half","snare","dance1","oathmoon"]:
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
		return true
	return false

func cleared(f):
	decoys.clear()
	fake = Rect2()
	f.b.y = f.cfg.floor

func prepare(f):
	var ground = f.cfg.floor
	moved = false
	decoys.clear()
	fake = Rect2()
	if id=="dance1":
		steps = []
		counted = f.parries
	if beat.has("step"):
		# A step never carries her through the player, only up to sword's length.
		var room = maxf(0,(f.p.x-origin)*face-cfg.min_gap)
		target = f.bound(origin+face*minf(beat.step,room),cfg.width)
		var edge = target+face*beat.width
		area = Rect2(minf(origin,edge),ground-beat.height-beat.get("base",0),absf(edge-origin),beat.height)
	match id:
		"whirl": area = Rect2(origin-beat.width/2,ground-beat.height,beat.width,beat.height)
		"shade","shade2":
			var side = -f.face if id=="shade" else f.face
			if f.p.x+side*beat.behind<20 or f.p.x+side*beat.behind>f.cfg.arena-20:
				side = -side
			target = f.p.x+side*beat.behind
			face = -side
			area = Rect2(minf(target,target+face*beat.width),ground-beat.height,beat.width,beat.height)
		"cross","cross2":
			# Two of her come from both sides; only the true one will flash.
			var side = 1 if randf()<0.5 else -1
			var real = f.bound(f.p.x+side*beat.away,cfg.width)
			var shadow = f.bound(f.p.x-side*beat.away,cfg.width)
			var seam = f.p.x-side*beat.over
			vanish = 14
			f.b.x = real
			origin = real
			target = seam
			face = -side
			decoys = [Vector2(shadow,ground)]
			area = Rect2(minf(real,seam),ground-beat.height,absf(real-seam),beat.height)
			fake = Rect2(minf(shadow,seam),ground-beat.height,absf(shadow-seam),beat.height)
		"petals": shower(f,0)
		"pool":
			var first = clampf(f.p.x-beat.width/2,0,f.cfg.arena-beat.width)
			var second = first+(beat.width+60)*(1 if first<f.cfg.arena/2-beat.width/2 else -1)
			for x in [first,clampf(second,0,f.cfg.arena-beat.width)]:
				zone(Rect2(x,ground-beat.height,beat.width,beat.height),beat,warn,beat.life,{"cue":"curse_on"})
		"chase":
			var height = minf(f.p.y,ground-12)
			target = f.bound(f.p.x-face*20,cfg.width)
			area = Rect2(f.p.x-beat.width/2,maxf(40,height-beat.height+24),beat.width,beat.height)

func shower(f,turn):
	var step = f.cfg.arena/beat.columns
	var open = randi_range(0,int(beat.columns-beat.open))
	for i in int(beat.columns):
		if i>=open and i<open+beat.open:
			continue
		zone(Rect2(step*(i+0.5)-7,38,14,f.cfg.floor-38),beat,warn if turn==0 else beat.wait,0,{"drop":beat.speed,"cue":"fall"})

func windup(f,t):
	match id:
		"shade","shade2":
			# Gone at once, back where the shadow lies well before the blade falls.
			if t<0.45: vanish = 14
			elif not moved:
				moved = true
				f.b.x = target
				vanish = 14
		"feint":
			# A twitch, a held breath, then the real lunge.
			f.b.x = lerpf(origin,target,smoothstep(0.86,1,t))
		"chase":
			var leap = clampf((t-0.5)/0.5,0,1)
			f.b.x = lerpf(origin,target,leap)
			f.b.y = lerpf(f.cfg.floor,minf(f.cfg.floor,area.end.y),sin(leap*PI/2))
		_:
			if beat.has("step"): f.b.x = lerpf(origin,target,smoothstep(0.35,1,t))
			elif id not in ["cross","cross2","whirl"]: face = 1 if f.p.x>=f.b.x else -1

func fire(f):
	caught = f.hits
	if beat.has("tall"):
		shoot(f.b+Vector2(face*26,-beat.tall/2-1),Vector2(face*beat.speed,0),beat)
	elif id=="boltmoon":
		for i in int(beat.count):
			var x = f.p.x+ceilf(i/2.0)*beat.spacing*(1 if i%2 else -1)
			if x>beat.width/2 and x<f.cfg.arena-beat.width/2:
				zone(Rect2(x-beat.width/2,36,beat.width,f.cfg.floor-36),beat,beat.wait+i*beat.stagger,9)

func act(f):
	match id:
		"cross","cross2":
			f.b.x = lerpf(origin,target-signf(target-origin)*-30,minf(1,active/4.0))
			for i in decoys.size(): decoys[i].x = lerpf(fake.position.x if fake.get_center().x<target else fake.end.x,target,minf(1,active/4.0))
			hitbox = area
		"petals":
			if active%int(beat.wait)==0 and active/int(beat.wait)<beat.waves:
				shower(f,1)
		"orbs","lampmoon":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				var kind = cfg.beats.fullmoon if n%3==1 else beat
				var dir = Vector2(sin((n-2)*0.6),-1).normalized()
				shoot(f.b+Vector2((n%2*2-1)*20,-50),dir*kind.speed,kind,{"turn":kind.steer,"life":int(kind.life)})
		"pool","boltmoon","wave1","wave2": pass
		_: hitbox = area
	if id=="snare" and landed and f.hits>caught:
		f.bound_until = f.time+int(beat.hold)
	var done = active>=beat.get("active",1)
	if done and dancing() and steps.size()<int(id.right(1)):
		steps.append(false)
	if done:
		decoys.clear()
		if id=="dance6" and meter>=limit-1: buildup(f,limit)
	return done

func create_rig():
	return P.new()

func pose(f,moving,death):
	return P.pose(self,f,moving,death)

func scenery(canvas,f):
	preload("res://scenery.gd").moonbridge(canvas,f)

func omen(canvas,f):
	var T = preload("res://telegraph.gd")
	var ready = 1-float(warn)/duration if warn else 1.0
	match id:
		"shade","shade2":
			if warn: FX.shadow(canvas,Vector2(target,f.cfg.floor),ready,f.time)
		"cross","cross2":
			# The false side fills alike but never turns white.
			if warn and fake.has_area(): T.paint(canvas,"red",fake,20,Vector2.ZERO,f.time,ready,decoys[0].x if decoys else null)
		"snare":
			if not warn: FX.ribbon(canvas,f.b+Vector2(face*14,-34),Vector2(f.b.x+face*beat.width,f.cfg.floor-22),f.time)
	if dancing() or steps.size()==6 and f.time-finish<60:
		FX.beads(canvas,f.b-Vector2(0,76),steps,f.time)

var moon := 0
var moon_until := 0
var reflection

func mirror_x():
	var t = 1.0-float(maxi(0,warn-int(rule.lead)))/maxi(1,duration)
	var x = pos.x
	if warn:
		if id in ["shade","shade2"] and t>=0.45: x = target
		elif id=="chase": x = lerpf(origin,target,smoothstep(0.5,1,t))
		elif id in ["cross","cross2"] and warn<=rule.lead:
			x = lerpf(origin,target+signf(target-origin)*30,minf(1,(rule.lead-warn+1)/4))
		elif beat.has("step"): x = lerpf(origin,target,smoothstep(0.86 if id=="feint" else 0.35,1,t))
	return 2*origin-x if moon==2 and id else x

func preview(f):
	var ahead = int(rule.lead)
	var left = maxi(0,warn-ahead)
	if hold and left<20: left = mini(20,left+hold)
	var state = {"id":id,"warn":left,"duration":duration,"active":active+maxi(0,ahead-warn-hold)+int(warn>0),"stun":stun,"reel":maxi(0,reel-ahead),"roar":roar,"vanish":maxi(0,vanish-ahead)}
	return P.pose(state,{"time":f.time+ahead},false,0)

func perfect(f,data):
	if data==beat and data.color=="red":
		moon_until = f.time+int(rule.opening)
		reward(f,moon,["보름달","그믐","반달"][moon]+" 간파  ·  2초간 피해 +35%")

func worth(f):
	return [rule.bonus if f.time<moon_until else 1.0,1.0]

func decoration(c,f):
	preload("res://serin_fx.gd").gimmick(c,f)

extends "res://boss.gd"
# Orgon, the clockwork colossus: an armoured body, and a core that opens only for a moment.

const P = preload("res://orgon_rig.gd")
const FX = preload("res://orgon_fx.gd")
var core_until := 0
var jam_until := 0
var turned := 0
var wrecked := false
# Which hand acts: -1 left, 1 right.
var hand := 1
var ray := 0.0
var way := 1
var caught := -1

func data_file():
	return "res://data/orgon.json"

func exposed(f):
	return stun>0 or winded or f.time<core_until

# How far the shutters stand open.
func opening(f):
	return 1.0 if exposed(f) else (float(cfg.half) if wrecked else 0.0)

# His plates and his core already make that difference.
func give(): return 1.0

func core_rect():
	var size = cfg.core_box
	return Rect2(pos.x-size[0]/2,pos.y-size[1]-12,size[0],size[1])

func worth(f):
	if f.weapon.hit_kind=="reactor_blast": core_until = maxi(core_until,f.time+int(f.weapon.config.core))
	if rewind and stun: return [cfg.core,1.0]
	if f.weapon.hit_kind=="reflect":
		return [1.0,1.0]
	var k = opening(f)
	# An arrow stops at the plates; what counts is the line it flew on.
	var box = f.weapon.box.grow_individual(32,0,32,0) if f.weapon.config.get("id")=="bow" else f.weapon.box
	if k and box.intersects(core_rect()):
		return [lerpf(cfg.body,cfg.core,k),lerpf(1,2,k)]
	return [cfg.body,1.0]

func jammed(f):
	return f.time<jam_until

# The gear platforms ride up and down and carry whoever stands on them.
func always(f):
	clockwork(f)
	if phase==3 and not wrecked:
		wrecked = true
	var lift = cfg.lift
	if not jammed(f):
		turned += 1
	for i in f.cfg.ledges.size():
		var ledge = f.cfg.ledges[i]
		var old = ledge[2]
		var goal = f.cfg.floor if jammed(f) else lift.middle+lift.swing*sin(turned*lift.pace+i*PI)
		# Eighths of a pixel survive the 32-bit player position, so nobody slips through.
		ledge[2] = snappedf(move_toward(old,goal,lift.jam_speed),0.125)
		if f.grounded and absf(f.p.y-old)<0.01 and f.p.x>=ledge[0] and f.p.x<=ledge[1]:
			f.p.y = ledge[2]

# The shutters slam shut again when the assault goes on.
func finished(f):
	if not spent: core_until = f.time

func slide(f,speed):
	f.b.x = move_toward(f.b.x,clampf(f.p.x,cfg.rail[0],cfg.rail[1]),speed)

func rest(f):
	if not exposed(f):
		slide(f,cfg.speed/60.0)

func prepare(f):
	hand = 1 if f.p.x>=f.b.x else -1
	if id in ["fist2","palm_back"]:
		hand = -hand
	match id:
		"palm","palm_back":
			hand = 1 if f.p.x>f.cfg.arena/2 else -1
			if id=="palm_back": hand = -hand
			area = Rect2(0.0 if hand<0 else f.cfg.arena-beat.width,f.cfg.floor-beat.height,beat.width,beat.height)
			target = area.get_center().x
		"spin_low","spin_low2": area = Rect2(0,f.cfg.floor-beat.height,beat.width,beat.height)
		"spin_high": area = Rect2(0,f.cfg.floor-beat.above-beat.height,beat.width,beat.height)
		"gaze":
			way = 1 if f.p.x>f.cfg.arena/2 else -1
			ray = 8.0 if way>0 else f.cfg.arena-8.0
		"cogs": way = 1 if f.p.x>f.cfg.arena/2 else -1
		"pendulum","pendulum2": way = -1 if id=="pendulum2" else 1
		"steam":
			var width = f.cfg.arena/beat.pipes
			var here = clampi(int(f.p.x/width),0,int(beat.pipes)-1)
			var pipes = range(int(beat.pipes)).filter(func(i): return i!=here)
			pipes.shuffle()
			for i in [here]+pipes.slice(0,int(beat.open)-1):
				zone(Rect2(i*width,f.cfg.floor-beat.height,width,beat.height),beat,warn,beat.life,{"cue":"steam"})

func windup(f,_t):
	if id in ["smash","fist","fist2","fist3","clap","seize","pendulum","pendulum2"]:
		# Follows the player, then commits well before the flash.
		if warn>16:
			target = f.bound(f.p.x,beat.width)
		area = Rect2(target-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
		slide(f,1.4)
	elif id=="overload":
		slide(f,0.8 if warn>30 else 0.0)

func heart():
	return pos-Vector2(0,66)

func fire(f):
	caught = f.hits
	if beat.has("core"):
		core_until = f.time+int(beat.core)
	if id=="jam":
		jam_until = f.time+int(beat.life)

func act(f):
	match id:
		"gaze":
			ray += way*beat.speed
			hitbox = Rect2(ray-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)
			return ray<0 or ray>f.cfg.arena
		"cogs":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				var edge = beat.size/2
				shoot(Vector2(edge if way>0 else f.cfg.arena-edge,f.cfg.floor-edge),Vector2(way*(beat.speed+n%2*beat.faster),0),beat)
		"missiles":
			var n = active/int(beat.every)
			if active%int(beat.every)==1 and n<beat.count:
				# Every third one is wound too tight: it can be sent back.
				var kind = cfg.beats.spring if n%3==2 else beat
				var side = -1 if n%2 else 1
				shoot(f.b+Vector2(side*52,-132),Vector2(side*(0.5+n*0.12),-1).normalized()*kind.speed,kind,{"turn":kind.steer,"life":int(kind.life)})
		"overload":
			if active==1 and in_circle(f,heart(),beat.radius):
				landed = true
				f.receive(beat)
		"bell":
			if active%int(beat.every)==1 and active/int(beat.every)<beat.tolls:
				zone(Rect2(0,f.cfg.floor-beat.height,f.cfg.arena,beat.height),beat,beat.wait,beat.life,{"cue":"toll"})
		"steam","jam": pass
		_: hitbox = area
	if id=="seize" and landed and f.hits>caught:
		f.bound_until = f.time+int(beat.hold)
	return active>=beat.get("active",1)

# Moving dangers that have no warned rectangle, for the simulated player.
func omens(f):
	if id=="gaze" and not warn and not landed:
		var eta = (way*(f.p.x-ray)-beat.width/2-9)/beat.speed
		if eta>-2 and f.p.y>f.cfg.floor-beat.height:
			return [{"key":"gaze%d" % (f.time-active),"eta":maxf(0,eta),"color":"blue","id":"gaze"}]
	if id=="overload" and warn and in_circle(f,heart(),beat.radius+6):
		return [{"key":"overload%d" % (f.time+warn),"eta":warn,"color":"purple","id":"overload"}]
	return []

func create_rig():
	return P.new()

func pose(f,_moving,death):
	if rewind and stun and history and not death:
		var frame = history[roundi((history.size()-1)*stun/rule.rewind)].duplicate()
		frame.core = 1.0
		return frame
	return P.pose(self,f,death)

func scenery(canvas,f):
	preload("res://scenery.gd").clocktower(canvas,f)

func omen(canvas,f):
	var T = preload("res://telegraph.gd")
	var left = int(rule.period)-f.time%int(rule.period)
	if winding and left<=rule.warn:
		T.paint(canvas,"white" if T.flash(left) else "green",Rect2(0,f.cfg.floor-rule.height,f.cfg.arena,rule.height),left,f.b,f.time,1-left/rule.warn)
	var ready = 1-float(warn)/duration if warn else 1.0
	match id:
		"overload": T.circle(canvas,heart(),beat.radius,warn,duration,f.time)
		"gaze": FX.gaze(canvas,canvas.get_parent().knight.eyes(f.b),Vector2(ray,f.cfg.floor),way,warn,ready,f.time)
		"pendulum","pendulum2": FX.weight(canvas,Vector2(target,f.cfg.floor-28),way,ready if warn else 1.0+active*0.05,f.time)
		"bell":
			for item in zones:
				if item.warn and item.data==beat: FX.dial(canvas,Vector2(410 if f.b.x<240 else 70,84),1-float(item.warn)/item.total,f.time)
		"jam":
			if warn:
				for ledge in f.cfg.ledges: T.crumble(canvas,ledge,ready,f.time)
	if exposed(f) and hp>0:
		FX.aim(canvas,heart()+Vector2(0,12),f.time,stun if stun else gap if winded else core_until-f.time)

var turns := 0
var history := []
var rewind := false
var minute := -1
var winding := false
var struck := false

func key_at():
	return pos-Vector2(face*rule.key[0],rule.key[1])

func contact(f,box):
	if phase<2 or stun or f.p.y>key_at().y+rule.radius*2 or not box.grow(rule.radius).has_point(key_at()): return false
	turns += 1
	if turns>=rule.hits:
		turns = 0
		rewind = true
		reward(f,"key","역회전  ·  4초 무방비")
		gimmick_stun(f,rule.rewind)
	return true

func blade(f):
	var x = f.cfg.arena*minute/rule.sweep
	var h = rule.height+rule.key[1]*sin(PI*minute/rule.sweep)*0.65
	return Rect2(x-rule.width/2,f.cfg.floor-roundf(h),rule.width,rule.height)

func terrain(f):
	if minute<0: return []
	var r = blade(f)
	return [[r.position.x,r.end.x,r.position.y]]

func clockwork(f):
	if not stun: rewind = false
	if id:
		if warn==duration: history.clear()
		history.append(P.pose(self,f,0))
	if intro or roar or stun:
		minute = -1
		winding = false
		return
	var t = f.time%int(rule.period)
	if t==rule.period-rule.warn: winding = true
	if t==0 and winding:
		winding = false
		minute = 0
		struck = false
	elif minute>=0:
		var old = blade(f)
		minute += 1
		if minute>rule.sweep:
			minute = -1
			return
		var r = blade(f)
		if f.grounded and f.p.y==old.position.y and absf(f.p.x-old.get_center().x)<=rule.width/2:
			f.p += r.position-old.position
			f.p.x = f.bound(f.p.x,f.cfg.width)
			if "ride" not in awards: reward(f,"ride","분침 탑승  ·  등 열쇠를 노리세요")
		elif not struck and absf(f.p.x-r.get_center().x)<rule.width/2 and f.p.y>f.cfg.floor-rule.height:
			struck = true
			f.receive({"color":"green","damage":rule.damage,"parry":false})

func decoration(c,f):
	preload("res://orgon_fx.gd").gimmick(c,f)

extends "res://boss.gd"
# Attacks written as data: a beat's "kind" says how the boss moves and where the blow lands.
# The bosses beyond the moon bridge are built on this; what is special about each stays in its own script.

var moved := false
var vanish := 0
var caught := -1

func kind():
	return beat.get("kind","")

func muzzle(_f):
	return pos+Vector2(face*cfg.width*0.5,-cfg.height*0.6)

func down(f):
	f.b.y = move_toward(f.b.y,f.cfg.floor,7)

func fallen(f): down(f)

func always(_f):
	vanish = maxi(0,vanish-1)

# It keeps its favourite distance while it waits.
func rest(f):
	down(f)
	face = 1 if f.p.x>=f.b.x else -1
	var gap_ = absf(f.p.x-f.b.x)
	var want = f.b.x if gap_>cfg.keep-22 and gap_<cfg.keep+26 else f.p.x-face*cfg.keep
	f.b.x = f.bound(move_toward(f.b.x,clampf(want,40,f.cfg.arena-40),cfg.speed/60.0*0.45),cfg.width)

func approach(f):
	down(f)
	var first = cfg.beats[pattern.beats[0]]
	if first.get("kind")=="swing" and absf(f.p.x-f.b.x)>(first.width/2-14 if first.get("both",false) else cfg.engage):
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = f.bound(move_toward(f.b.x,f.p.x,cfg.speed/60.0),cfg.width)
		return true
	return false

func cleared(f):
	f.b.y = f.cfg.floor

func box_at(f,x):
	return Rect2(x-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height)

func prepare(f):
	var ground = f.cfg.floor
	moved = false
	caught = f.hits
	match kind():
		"swing":
			if beat.get("both",false):
				area = box_at(f,origin)
				return
			# A step never carries it through the player.
			target = f.bound(origin+face*minf(beat.get("step",0),maxf(0,(f.p.x-origin)*face-cfg.min_gap)),cfg.width)
			var edge = target+face*beat.width
			area = Rect2(minf(origin,edge),ground-beat.height-beat.get("base",0),absf(edge-origin),beat.height)
		"rush":
			target = f.bound(f.p.x+face*beat.past,cfg.width)
			area = Rect2(minf(origin,target),ground-beat.height,absf(target-origin),beat.height)
		"blink":
			var side = -f.face if not beat.get("front",false) else f.face
			if f.p.x+side*beat.behind<24 or f.p.x+side*beat.behind>f.cfg.arena-24: side = -side
			target = f.p.x+side*beat.behind
			face = -side
			area = Rect2(minf(target,target+face*beat.width),ground-beat.height,beat.width,beat.height)
		"floor": area = Rect2(0,ground-beat.height,f.cfg.arena,beat.height)
		"rain": shower(f,0)
		"pool":
			var first = clampf(f.p.x-beat.width/2,0,f.cfg.arena-beat.width)
			var side = 1 if first<f.cfg.arena/2-beat.width/2 else -1
			for i in int(beat.count):
				zone(Rect2(clampf(first+side*i*(beat.width+beat.apart),0,f.cfg.arena-beat.width),ground-beat.height,beat.width,beat.height),beat,warn,beat.life,{"cue":"curse_on"})

func shower(f,turn):
	var step = f.cfg.arena/beat.columns
	var open = randi_range(0,int(beat.columns-beat.open))
	for i in int(beat.columns):
		if i<open or i>=open+beat.open:
			zone(Rect2(step*(i+0.25+turn%2*0.5)-7,38,14,f.cfg.floor-38),beat,warn if turn==0 else beat.wait,0,{"drop":beat.speed,"cue":"fall"})

func windup(f,t):
	if beat.has("lift"): f.b.y = lerpf(f.b.y,f.cfg.floor-beat.lift,0.12)
	elif kind()!="leap": down(f)
	match kind():
		"swing":
			if beat.has("step"): f.b.x = lerpf(origin,target,smoothstep(0.35,1,t))
		"leap","mark":
			# Follows the player, then commits well before the flash.
			if warn>beat.get("lock",20): target = f.bound(f.p.x,beat.width*0.5)
			area = box_at(f,target)
			if kind()=="leap":
				var leap = clampf((t-0.45)/0.55,0,1)
				f.b.x = lerpf(origin,target-face*beat.get("short",0),leap)
				f.b.y = f.cfg.floor-beat.rise*sin(leap*PI*0.82)
		"blink":
			if t<0.45: vanish = 14
			elif not moved:
				moved = true
				f.b.x = f.bound(target,cfg.width)
				vanish = 14
		"rush","floor","rain","pool": pass
		_: face = 1 if f.p.x>=f.b.x else -1

func fire(f):
	caught = f.hits
	match kind():
		"leap": f.b.y = f.cfg.floor
		"wave":
			for side in ([-1,1] if beat.get("both",false) else [face]):
				shoot(Vector2(f.b.x+side*(cfg.width/2+6),f.cfg.floor-beat.tall/2-1),Vector2(side*beat.speed,0),beat)
		"columns":
			for i in int(beat.count):
				var x = f.p.x+ceilf(i/2.0)*beat.spacing*(1 if i%2 else -1)
				if x>beat.width/2 and x<f.cfg.arena-beat.width/2:
					zone(Rect2(x-beat.width/2,f.cfg.floor-beat.height,beat.width,beat.height),beat,beat.wait+i*beat.stagger,beat.stay,{"cue":beat.get("cue","bolt")})

func act(f):
	match kind():
		"swing","leap","mark","floor","blink": hitbox = area if active<=8 else Rect2()
		"rush":
			f.b.x = lerpf(origin,target,minf(1,active/5.0))
			hitbox = area if active<=8 else Rect2()
		"rain":
			if active%int(beat.wait)==0 and active/int(beat.wait)<beat.waves: shower(f,active/int(beat.wait))
		"volley":
			if active%int(beat.every)==1 or int(beat.every)==1: volley(f,active/int(beat.every))
	return active>=beat.get("active",1)

# "fan" opens towards the player, "ring" goes out to all sides, "rise" floats up and then turns after the player.
func volley(f,n):
	if n>=beat.count: return
	var own = cfg.beats[beat.gold] if beat.has("gold") and n%int(beat.get("turnover",3))==1 else beat
	var from = muzzle(f)
	var extra = {}
	if own.has("steer"): extra = {"turn":own.steer,"life":int(own.life)}
	match beat.get("aim","fan"):
		"ring":
			for i in int(beat.arms): shoot(from,Vector2.RIGHT.rotated(TAU*(i+n*0.5)/beat.arms)*own.speed,own,extra)
		"rise": shoot(from,Vector2(sin((n-1.5)*0.8),-1).normalized()*own.speed,own,extra)
		_:
			var side = from.direction_to(f.p-Vector2(0,18))
			for i in int(beat.get("arms",1)): shoot(from,side.rotated(deg_to_rad(beat.get("spread",0))*(i-(beat.get("arms",1)-1)/2.0))*own.speed,own,extra)

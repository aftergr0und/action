extends "res://tactics.gd"
# Nidgran of the frost wings. Parry her dive and she crashes; when the white storm comes, only the ice she grew herself gives shelter.

const P = preload("res://nidgran_rig.gd")
const FX = preload("res://nidgran_fx.gd")
# Pillars of ice: x, when they grew, when they broke.
var ice := []
var crashes := 0
var sheltering := false

func data_file():
	return "res://data/nidgran.json"

func muzzle(f):
	return f.b+Vector2(face*44,-66)

func prepare(f):
	super(f)
	if id!="blizzard":
		if ice and ice[0].broken<0: shatter(f)
		return
	# She crosses to the far side; the ice stands between her and whoever finds it.
	var side = 1 if f.p.x<f.cfg.arena/2 else -1
	target = f.cfg.arena/2+side*(f.cfg.arena/2-46)
	sheltering = false
	ice.clear()
	var first = clampf(f.p.x+[-64,46].pick_random()*side,78,f.cfg.arena-78)
	for x in [first,first+side*132]:
		if x>70 and x<f.cfg.arena-70: ice.append({"x":x,"born":f.time,"broken":-1})
	area = Rect2(0,f.cfg.floor-beat.height,f.cfg.arena,beat.height)
	face = -side

func windup(f,t):
	super(f,t)
	if id=="blizzard":
		f.b.x = lerpf(origin,target,smoothstep(0,0.4,t))
		f.b.y = f.cfg.floor-52*smoothstep(0.1,0.5,t)
		face = 1 if t<0.35 and target>origin or t>=0.35 and target<f.cfg.arena/2 else -1

func act(f):
	if id=="blizzard":
		hitbox = area if active<=6 else Rect2()
		f.b.y = f.cfg.floor-52*(1-smoothstep(0.6,1,active/float(beat.active)))
	var done = super(f)
	if done and id=="blizzard": shatter(f)
	return done

func shatter(f):
	for p in ice:
		if p.broken<0: p.broken = f.time
	f.events.append("crack")

func cleared(f):
	super(f)
	ice.clear()

# Behind the ice, seen from where she hangs in the air.
func shade_of(p):
	return p.x-signf(pos.x-p.x)*(rule.shade[0]+rule.shade[1])/2.0

func behind(f):
	return ice.any(func(p): return p.broken<0 and absf(f.p.x-shade_of(p))<=(rule.shade[1]-rule.shade[0])/2.0)

func sheltered(f,data):
	if data!=cfg.beats.blizzard or not behind(f): return false
	reward(f,"shelter","얼음 기둥 뒤로  ·  니드그란이 숨을 헐떡인다")
	f.events.append("clang")
	buildup(f,limit*rule.share)
	return true

func perfect(f,data):
	if data==beat and id in ["dive","dive2"]:
		reward(f,"crash","급강하 격추")
		crashes += 1
		if crashes<=rule.crashes: gimmick_stun(f,rule.crash)

func lure(f):
	if id=="blizzard" and warn and ice:
		var near_ = ice.map(shade_of)
		near_.sort_custom(func(a,b): return absf(a-f.p.x)<absf(b-f.p.x))
		return near_[0]
	return null

func create_rig(): return P.new()
func pose(f,moving,death): return P.pose(self,f,moving,death)
func scenery(canvas,f): preload("res://heights.gd").glacier(canvas,f)
func decoration(canvas,f): FX.pillars(canvas,f)

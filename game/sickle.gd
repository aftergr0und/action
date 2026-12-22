extends "res://action_weapon.gd"
# Chain and sickle: long whips, and a hook that pulls its owner across the arena or ties the boss down.

const FX = preload("res://sickle_fx.gd")
const READY = [18,4,14,23,-48,-5,20,10,0,-10,0]
const HANG = [20,-5,7,43,-84,1,38,7,6,-9,3]
const FLY = [16,15,20,31,-12,17,24,-4,9,-13,5]
const PAIRS = {
	"w1":[[16,-5,-13,24,-204,9,25,10,0,-12,0],[15,10,20,25,-2,-8,21,15,0,-13,0],[14,12,1,13,120,-11,24,15,0,-11,0]],
	"w2":[[15,10,-9,13,150,-11,24,12,0,-13,0],[17,2,16,32,-38,-11,20,12,0,-12,0],[19,-4,-8,39,-202,-12,18,11,0,-10,0]],
	"w3":[[20,-8,-10,40,-236,6,32,8,6,-10,8],[13,13,20,17,14,-10,17,16,0,-14,0],[12,15,3,9,120,-12,20,16,0,-13,0]],
	"s1":[[17,-4,-12,26,-206,9,24,9,0,-11,0],[15,10,17,20,20,-7,22,14,0,-13,0],[14,12,-2,12,128,-10,24,14,0,-11,0]],
	"s2":[[14,10,-9,13,152,-10,24,12,0,-13,0],[17,3,15,31,-40,10,21,12,0,-12,0],[19,-3,-9,38,-204,12,19,11,0,-10,0]],
	"a1":[[17,-3,-11,30,-210,8,26,9,6,-8,6],[16,9,18,18,24,-10,24,8,8,-10,3],[15,11,0,11,124,-11,25,8,8,-10,4]],
	"a2":[[15,9,-9,13,150,-9,24,8,8,-9,6],[18,1,14,33,-42,-11,20,7,4,-8,9],[19,-4,-8,39,-202,-11,19,7,4,-8,9]],
	"a3":[[18,-7,-10,39,-232,5,31,9,7,-8,8],[14,12,17,14,36,-9,19,9,4,-10,4],[13,14,2,8,124,-11,20,9,4,-10,4]],
	"throw":[[17,-6,-12,30,-214,10,25,10,0,-11,0],[15,10,22,28,-6,-9,20,16,0,-12,0]],
	"reap":[[14,10,-12,18,-196,13,22,13,0,-14,0],[13,12,19,20,10,-12,22,16,0,-14,0],[13,14,-3,13,138,-12,24,16,0,-12,0]],
	"wheel":[[15,6,-12,22,-178,-2,20,13,0,-13,0],[15,4,18,24,0,10,21,14,0,-13,0]],
	"lash":[[17,-3,-8,32,-150,12,22,11,0,-11,0],[16,7,20,26,-8,-9,24,14,0,-12,0]],
	"plumb":[[18,-5,0,42,-100,3,36,8,9,-8,8],[12,12,16,9,60,9,12,14,0,-14,0]],
	"recoil":[[14,12,-8,12,148,-9,20,14,0,-13,0],[17,-5,18,33,-24,-11,22,13,5,-10,0]],
	"tempest":[[15,6,-10,30,-170,9,28,12,0,-12,0],[17,0,7,43,-88,-4,34,12,0,-12,0]],
	"plummet":[[18,-5,2,42,-92,5,38,8,9,-8,9],[11,13,16,8,66,10,10,15,0,-14,0]],
	"cage":[[17,-5,-8,38,-150,4,36,10,0,-12,0],[14,11,21,16,24,18,18,16,0,-13,0]],
	"ricochet":[[15,-4,-12,24,-170,11,26,11,0,-12,0],[15,11,22,26,-10,-7,20,16,0,-13,0]]
}
const THROWN = ["w1","w2","w3","a1","a2","a3","lash","recoil","tempest","cage","ricochet","plumb"]

# What the chain holds: "", "boss" or "bind". Swinging from an anchor is the move "swing".
var hook := ""
var hook_until := 0
var bind_ready := 0
var press_at := 0
var target := Vector2.ZERO
var aims := ""
var length := 60.0
var angle := 0.0
var turn := 0.0
var flown := 0
var land_until := 0
var cage_until := 0
var rest_at := 0
var air_chain := false
var now := 0
# View: the sickle has left the hand.
var thrown := false
# Speed kept after letting go, per tick.
var drift := 0.0
var free_until := 0

func _init():
	super("sickle")

func share():
	return energy/float(config.capacity)

func start(f,id,rate=1.0):
	super.start(f,id,rate)
	stats.reach *= 1+config.longer*share()
	stats.damage *= 1+config.stronger*share()

func cancel():
	super.cancel()
	chain = 0
	press_at = 0
	if hook=="boss": hook = ""

func roll(f):
	cancel()
	if not f.grounded and f.vy<0: f.vy *= 0.5

func hurt():
	energy /= 2
	cancel()

func answering(_f,keys): return keys.has("heavy") and hook=="boss"

func invulnerable():
	return move=="fly" and flown<config.safe or move=="plummet" and age==0 and flown<config.safe

func evaded(_f):
	energy = mini(config.capacity,energy+int(config.evade))

func guarded(f,perfect,_automatic):
	if perfect: bind(f)

func gravity(f):
	if move in ["swing","fly"]: return 0.0
	return config.float if not f.grounded and move in ["a1","a2","a3","throw"] and f.vy>=0 else 1.0

func movement():
	return 1.0 if not move else 0.0

func chest(f):
	return f.b-Vector2(0,f.boss.cfg.height*0.5)

func hand(f):
	return f.p+Vector2(facing*14,-34)

# --- Hook.
func anchor(f):
	var best = null
	for spot in f.cfg.get("anchors",[]):
		var at = Vector2(spot[0],spot[1])
		var away = at-f.p
		# Just let go of this one: reach for the next.
		if at==target and f.time<free_until: continue
		if (away.y<-30 or away.y<14 and absf(away.x)>24) and away.x*f.face>-14 and away.length()<config.hook and (best==null or away.length()<(best-f.p).length()): best = at
	return best

func cast(f,down):
	var near = f.face*(f.b.x-f.p.x)
	var boss_near = near>-10 and near<config.hook+f.boss.cfg.width/2.0
	var spot = anchor(f)
	aims = "anchor" if spot!=null and (not f.grounded and not down or not boss_near) else "boss"
	target = spot if aims=="anchor" else Vector2(f.p.x+f.face*config.hook,f.p.y-30)
	start(f,"throw")
	if aims=="boss": target.y = clampf(chest(f).y,f.p.y-70,f.p.y-18) if boss_near else f.p.y-30

func bind(f):
	if hook=="bind" or f.boss.stun: return
	hook = "bind"
	press_at = 0
	hook_until = f.time+int(config.bind)
	f.boss.slow_until = maxi(f.boss.slow_until,hook_until)
	f.announce("휘감기")

# The tied boss is yanked closer and shaken when the chain comes loose.
func loosen(f):
	hook = ""
	bind_ready = f.time+int(config.bind_cooldown)
	var dir = signf(f.p.x-f.b.x)
	if not f.boss.id and not f.boss.cfg.has("rooted"): f.b.x = f.bound(f.b.x+dir*minf(config.pull,absf(f.p.x-f.b.x)*0.5),f.boss.cfg.width)
	hit_kind = "yank"
	f.strike_box(Rect2(chest(f)-Vector2(6,6),Vector2(12,12)),config.moves.yank.damage*(1+config.stronger*share()),config.moves.yank.breaks)

func fly(f):
	hook = ""
	press_at = 0
	move = "fly"
	flown = 0
	age = 0
	f.face = 1 if f.b.x>=f.p.x else -1
	facing = f.face
	f.grounded = false
	f.vy = 0
	f.announce("당겨 날아가기")

func swing(f):
	move = "swing"
	age = 0
	var away = f.p-target
	length = away.length()
	angle = atan2(away.x,away.y)
	turn = f.face*config.push
	f.grounded = false
	f.vy = 0
	f.extra = true

func let_go(f,boost=0.0):
	move = ""
	age = 0
	free_until = f.time+40
	facing = 1 if turn>=0 else -1
	f.face = facing
	f.vy = minf(-turn*sin(angle)*length*60*0.5,0)-boost
	drift = turn*cos(angle)*length

func leap(f):
	if move!="swing": return false
	let_go(f,config.boost)
	return true

# --- Keys.
func input(f,keys):
	now = f.time
	if f.time>=chain_until or air_chain==f.grounded: chain = 0
	if move=="swing":
		if keys.has("light") or keys.has("skill"): let_go(f)
		elif keys.has("heavy"): let_go(f,config.boost*1.25)
		if not keys.has("light"): return
	if move: return
	if hook=="boss":
		if press_at:
			if keys.has("held") and f.time>=bind_ready:
				if f.time-press_at>=config.hold: bind(f)
				return
			if not keys.has("held") or f.time-press_at>=config.hold:
				fly(f)
			return
		if keys.has("heavy"):
			press_at = f.time
			return
	if keys.has("skill"):
		skill(f,0)
	elif keys.has("heavy"):
		if chain==3 and not f.grounded:
			chain = 0
			start(f,"plumb")
			f.vy = config.fall_speed
		else: cast(f,keys.has("down"))
	elif keys.has("light"):
		if f.time<land_until:
			land_until = 0
			start(f,"wheel")
		elif hook=="bind": start(f,"lash")
		elif f.grounded and after_roll(f): start(f,"recoil")
		elif not f.grounded:
			air_chain = true
			chain = chain%3+1
			start(f,"a"+str(chain))
		else:
			air_chain = false
			var close = absf(f.b.x-f.p.x)-f.boss.cfg.width/2.0<config.close
			chain = chain%(2 if close else 3)+1
			start(f,("s" if close else "w")+str(chain))

func skill(f,i):
	if f.time<ready_at: return
	var id = config.skills[i]
	cancel()
	start(f,id)
	ready_at = f.time+int(config.cooldowns[i])
	if id=="plummet":
		flown = 0
		f.grounded = false
		f.vy = -config.leap

# --- Time.
func tick(f):
	now = f.time
	if hook=="boss" and (f.time>=hook_until or absf(f.b.x-f.p.x)>config.hook+80): hook = "" if not press_at else hook
	if hook=="bind" and (f.time>=hook_until or f.boss.stun): loosen(f)
	if energy and f.time>=rest_at and f.time%2==0: energy -= 1
	if f.grounded or move=="fly": drift = 0.0
	elif move!="swing" and drift:
		f.p.x = f.bound(f.p.x+drift,f.cfg.width)
		drift *= 0.985
	match move:
		"swing":
			age += 1
			length = move_toward(length,clampf(length,44,config.rope),4)
			turn += -sin(angle)*config.sway/length
			turn *= 0.998
			angle += turn
			f.p = target+Vector2(sin(angle),cos(angle))*length
			f.p.x = f.bound(f.p.x,f.cfg.width)
			f.vy = 0
			f.grounded = false
			if f.p.y>=f.cfg.floor-2 or age>=config.hang: let_go(f)
			thrown = true
			return
		"fly":
			flown += 1
			var goal = Vector2(f.bound(f.b.x-facing*(f.boss.cfg.width/2.0+12),f.cfg.width),minf(f.b.y,f.cfg.floor))
			f.p = f.p.move_toward(goal,config.fly)
			f.vy = 0
			if f.p.distance_to(goal)<2 or flown>40:
				start(f,"reap")
				land_until = f.time+int(config.follow)
			thrown = true
			return
	if move=="plummet" and age==0:
		flown += 1
		if f.vy<0: f.p.x = f.bound(move_toward(f.p.x,f.b.x-f.face*14,3.5),f.cfg.width)
		else:
			f.p.x = f.bound(move_toward(f.p.x,f.b.x-f.face*10,7),f.cfg.width)
			f.vy = maxf(f.vy,config.fall_speed)
		if not f.grounded: return
	if move=="plumb" and not f.grounded: return
	if move=="recoil" and age>=stats.wind and age<stats.wind+stats.active: f.p.x = f.bound(f.p.x-facing*config.retreat/float(stats.active),f.cfg.width)
	if move=="cage" and age==stats.wind:
		cage_until = f.time+int(config.cage)
		f.boss.slow_until = maxi(f.boss.slow_until,cage_until)
	super.tick(f)
	if move=="tempest": f.boss.shots = f.boss.shots.filter(func(x): return x.get("mine",false) or not box.intersects(x.rect))
	thrown = hook!="" or (move in THROWN or links.trait_of(self,"thrown",false)) and age>stats.wind and age<stats.wind+stats.active+stats.end*0.7 or move=="throw" and age>stats.wind

func center(f):
	return chest(f) if move in ["cage","ricochet"] else super.center(f)

# The thrown hook travels; everything else lands at once.
func attack(f):
	if move!="throw":
		if not super.attack(f): return false
		rest_at = f.time+int(config.rest)
		# Every hit in the air holds you up a little longer.
		if move in ["a1","a2","a3"]: f.vy = minf(f.vy,-config.lift)
		return true
	var out = config.hook*(age-stats.wind+1)/float(stats.active)
	if aims=="anchor":
		if out<target.distance_to(hand(f)) and age<stats.wind+stats.active-1: return false
		swing(f)
		return true
	box = Rect2(f.p.x-(out if facing<0 else 0.0),f.p.y-72,out,74)
	hit_kind = "throw"
	if not f.strike_box(box,stats.damage,stats.breaks): return false
	energy = mini(config.capacity,energy+6)
	rest_at = f.time+int(config.rest)
	hook = "boss"
	hook_until = f.time+int(config.taut)
	age = stats.wind+stats.active+stats.end-3
	return true

# --- View.
func pose(f,guarding,moving):
	if move=="swing":
		var hang = HANG.duplicate()
		hang[7] += sin(angle)*7
		hang[10] += absf(sin(angle))*5
		return hang
	if move=="fly":
		var pull = FLY.duplicate()
		pull[1] -= 4*smoothstep(0,8,flown)
		pull[10] += 4*sin(flown*0.4)
		return pull
	if not move:
		var base = READY.duplicate()
		var since = f.time-(bind_ready-config.bind_cooldown)
		if bind_ready>0 and since<10 and f.grounded and not guarding:
			return Motion.P.mix_pose([14,-7,-9,23,-125,5,21,14,0,-11,0],READY,smoothstep(0,10,since))
		if hook:
			base[2] = 18
			base[3] = 29
			base[4] = -10
		return Motion.idle(f,guarding,moving,base,"sickle")
	if move=="plummet" and age==0: return PAIRS.plummet[0]
	var pair = PAIRS[move]
	if move=="wheel" and age>stats.wind: return Motion.spin_pose(self,READY,pair[1],2)
	if move=="tempest" and age>stats.wind and age<stats.wind+stats.active:
		var p = pair[1].duplicate()
		p[1] += 3*sin(age*0.9+0.5)
		p[2] += roundi(cos(age*0.9)*8)
		p[3] -= absi(roundi(sin(age*0.9)*4))
		return p
	if move=="lash" and age>stats.wind and age<stats.wind+stats.active:
		var beat = (age-stats.wind-1)*TAU*stats.hits/stats.active
		return Motion.P.chain(pair[0],pair[1],1,0.5+0.5*cos(beat+0.5),0.5+0.5*cos(beat))
	return Motion.act(self,READY,pair,move in ["plumb"])

func spin_angle(f):
	if move=="swing": return -angle*0.6*f.face
	if move=="plummet" and age==0 and f.vy<0: return f.face*TAU*(f.time%14)/14.0
	return 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	c.bar(6,22,48,7,share(),tint if energy<config.capacity or c.f.time%16<11 else Color.WHITE)
	var wait = clampf((bind_ready-c.f.time)/float(config.bind_cooldown),0,1)
	c.overlay.draw_rect(Rect2(58,21,22,8),c.INK)
	c.overlay.draw_rect(Rect2(59,22,20*(1-wait),6),tint if wait<=0 else Color("6d7088"))

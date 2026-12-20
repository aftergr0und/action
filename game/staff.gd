extends "res://action_weapon.gd"
# The staff: both ends strike, and planted in the ground it carries kicks, a vault and a perch.
# Whatever differs from the last three blows fills the flow.

const FX = preload("res://staff_fx.gd")
const READY = [18,4,11,25,-58,3,18,11,0,-10,0]
# Cocked, contact, then where the swing runs on to. Angles count one way through the whole turn.
const PAIRS = {
	"t1":[[17,-3,0,31,-192,-6,25,9,0,-10,0],[15,9,16,25,14,5,20,15,0,-13,0],[14,11,9,19,64,0,18,15,0,-11,0]],
	"t2":[[14,9,7,17,128,0,18,12,0,-13,0],[18,0,14,31,-30,4,24,13,0,-12,0],[20,-5,2,37,-118,-4,30,11,0,-10,0]],
	"t3":[[15,5,-3,23,-186,-8,21,12,0,-12,0],[14,10,18,25,6,8,23,16,0,-14,0],[15,6,10,23,128,4,22,14,0,-12,0]],
	"t4":[[21,-5,2,42,-560,-4,36,8,0,-9,0],[12,13,17,16,-336,8,16,16,0,-15,0],[12,14,16,14,-331,7,15,16,0,-14,0]],
	"halo":[[18,4,9,28,-120,2,24,10,9,-8,5],[17,5,11,27,-58,3,22,12,10,-6,12]],
	"v1":[[19,8,9,33,94,7,26,7,0,-12,4],[25,-13,2,36,92,1,28,19,26,18,21],[23,-10,3,34,91,2,26,17,18,13,12]],
	"v2":[[20,7,8,33,88,7,26,9,0,-9,3],[24,-12,3,36,88,3,28,20,24,-5,12],[22,-8,4,34,88,4,26,15,14,-7,6]],
	"v3":[[16,11,12,28,98,10,21,11,0,-13,0],[26,-16,0,37,86,0,29,19,29,19,23],[23,-9,3,34,88,2,26,17,16,12,10]],
	"vault":[[14,11,13,27,74,11,20,13,0,-14,0],[21,-14,-5,24,116,-5,17,16,20,9,16],[18,8,13,25,-24,4,20,12,12,-8,14]],
	"alight":[[19,-6,5,31,-148,-2,25,16,16,-5,8],[14,-6,-4,24,-166,-9,21,18,8,-9,0],[13,3,2,20,-176,-5,18,17,0,-12,0]],
	"perch":[[14,8,13,24,-20,-11,23,3,0,-4,3],[18,2,15,31,-12,-13,30,1,0,-3,10]],
	"heel":[[21,-8,-4,34,-142,-10,27,15,28,-9,6],[14,-4,-5,24,-160,-11,20,17,0,-9,3],[12,6,3,18,-172,-6,16,16,0,-13,0]],
	"spring":[[12,11,12,19,82,10,12,12,0,-14,0],[24,-13,1,35,104,-1,26,12,32,-5,12],[21,-4,8,30,20,2,24,12,14,-8,12]],
	"trip":[[14,8,-5,18,-190,-9,16,12,0,-13,0],[11,14,18,13,14,9,12,16,0,-15,0],[12,12,12,12,118,5,12,15,0,-13,0]],
	"fell":[[21,-7,-1,42,-222,-7,36,6,0,-7,0],[12,13,17,16,24,8,15,16,0,-15,0],[12,14,16,14,29,7,14,16,0,-14,0]],
	"ward":[[17,4,14,27,-58,8,24,12,0,-11,0],[17,3,15,27,-58,9,24,12,0,-11,0]],
	"gyre":[[15,5,-4,24,-180,-9,22,12,0,-12,0],[16,0,16,24,0,8,24,9,0,-9,0]],
	"meteor":[[20,4,6,32,-96,2,26,11,9,-8,14],[13,-5,-6,23,-160,-12,20,17,0,-8,3],[12,6,2,17,-174,-7,15,16,0,-13,0]],
	"extend":[[16,-3,-3,24,0,-9,23,10,0,-13,0],[14,12,21,27,0,12,24,16,0,-15,0]],
	"carousel":[[16,4,13,28,-16,-12,27,5,0,-5,4],[20,-9,9,34,-14,-16,30,19,18,0,0]]
}
# Feet off the ground, all the weight on the planted staff.
const PLANTED = ["v1","v2","v3"]
const PERCHED = ["perch","carousel"]
const KICKS = ["v1","v2","v3","alight","heel","spring","meteor","carousel"]
const NEXT = {"v1":"v2","v2":"v3"}
const DEFLECTS = ["ward","gyre"]

var now := 0
var recent := []
var flow_until := 0
var queued := false
var lit := 0
var lit_at := -1
var foot := 0.0
var linked := ""
var link_until := 0

func _init():
	super("staff")

func flowing(): return now<flow_until

func start(f,id,rate=1.0):
	super.start(f,id,rate)
	now = f.time
	queued = false
	if id in PERCHED: foot = f.p.y
	if id in KICKS and flowing(): stats.damage *= config.flow_kick
	linked = id if id in ["trip","heel"] else ""
	link_until = f.time+int(stats.wind+stats.active+stats.end+config.link)

func cancel():
	super.cancel()
	queued = false

func can_cancel():
	if move in ["ward","perch"]: return true
	if move=="vault": return age>stats.wind+6
	return flowing() and age>stats.wind or super.can_cancel()

func nimble():
	return move in ["ward","perch"] or move!="" and flowing() and age>stats.wind and move not in PLANTED and move!="vault"

# Space while the staff stands in the ground: up onto its end.
func leap(f):
	if move not in PLANTED or age<stats.wind: return false
	start(f,"perch")
	return true

func movement():
	return config.walk if move=="ward" else 1.0 if move=="halo" else 0.6 if move=="gyre" else super.movement()

func gravity(_f):
	return 0.0 if move in PERCHED else 0.55 if move=="halo" else 1.0

func fill(amount):
	if not flowing(): energy = mini(config.capacity,energy+int(amount))

func evaded(_f): fill(config.evade)

func guarded(_f,perfect,_automatic):
	if perfect: fill(config.parried)

func input(f,keys):
	now = f.time
	lit = lit+1 if keys.has("repeat_light") else 0
	if lit: lit_at = f.time
	if f.time>=chain_until: chain = 0
	if f.time>=link_until: linked = ""
	if move=="vault":
		if age>stats.wind+3 and not f.grounded:
			if keys.has("light"):
				start(f,"halo")
				stats.damage *= config.vaulted
			elif keys.has("heavy"): drop(f)
		return
	if move in NEXT:
		queued = queued or keys.has("heavy")
		if queued and age>=stats.wind+stats.active+1:
			start(f,NEXT[move])
			return
	if move and not (move in ["ward","perch"] or flowing() and age>stats.wind+1): return
	if keys.has("skill"): skill(f,0)
	elif keys.has("light") or keys.has("heavy"):
		if after_parry(f): start(f,"trip")
		elif linked=="trip": start(f,"fell")
		elif linked=="heel" or move=="perch" and keys.has("heavy"): start(f,"spring")
		elif move=="perch": drop(f)
		elif not f.grounded:
			if keys.has("light"): start(f,"halo")
			else: drop(f)
		elif keys.has("light"):
			chain = chain%4+1
			start(f,"t"+str(chain))
			return
		elif chain>=2: start(f,"v3")
		elif keys.has("left")!=keys.has("right"): start(f,"vault")
		else: start(f,"v1")
		chain = 0
	elif lit>=config.hold and f.grounded and not move: start(f,"ward")

func drop(f):
	start(f,"heel")
	f.vy = config.fall_speed

func skill(f,i):
	if f.time<ready_at: return
	cancel()
	start(f,config.skills[i])
	ready_at = f.time+int(config.cooldowns[i])
	if move=="meteor":
		f.vy = -config.leap
		f.grounded = false

func tick(f):
	now = f.time
	if flow_until:
		energy = ceili(config.capacity*maxf(0,(flow_until-now)/float(config.flow)))
		if not energy: flow_until = 0
	elif energy>=config.capacity:
		flow_until = now+int(config.flow)
		recent.clear()
		f.announce("흐름 개방")
	if not move:
		super.tick(f)
		return
	if move in ["heel","meteor"] and not f.grounded:
		if move=="meteor" and f.vy<0: return
		f.vy = maxf(f.vy,config.fall_speed)
		f.p.x = f.bound(move_toward(f.p.x,f.b.x-facing*14,config.chase),f.cfg.width)
		return
	if move=="vault" and vaulting(f): return
	if move in PERCHED and age<stats.wind+stats.active:
		f.p.y = move_toward(f.p.y,foot-config["perch" if move=="perch" else "spin_height"],11)
		f.vy = 0
		f.grounded = false
	if move=="spring" and age==stats.wind:
		f.grounded = false
		f.vy = -sqrt(2*f.cfg.gravity*config.rebound)
	approach(f)
	if move=="ward" and lit_at==f.time and age==stats.wind+stats.active-1:
		age = int(stats.wind)
		hits = 0
		next_hit = age
	if move in DEFLECTS and age>=stats.wind and age<stats.wind+stats.active: deflect(f)
	super.tick(f)

# Over the boss and down on the far side, heel first.
func vaulting(f):
	if age<stats.wind: return false
	if age==stats.wind:
		f.grounded = false
		f.vy = -sqrt(2*f.cfg.gravity*config.vault)
	elif f.grounded:
		f.face = 1 if f.b.x>=f.p.x else -1
		start(f,"alight")
		return false
	if facing*(f.p.x-f.b.x)<config.past: f.p.x = f.bound(f.p.x+facing*config.vault_speed,f.cfg.width)
	age = mini(age+1,int(stats.wind+stats.active)-1)
	return true

# The spinning staff bats shots back. Purple and green ones go through, as with a parry.
func deflect(f):
	var r = stats.reach
	var zone = Rect2(f.p.x-(r if move=="gyre" or facing<0 else 10.0),f.p.y-62,r*2 if move=="gyre" else r+10,66)
	for shot in f.boss.shots.duplicate():
		if shot.get("mine",false) or shot.data.color in ["purple","green"] or not zone.intersects(shot.rect): continue
		f.boss.shots.erase(shot)
		var back = shot.data.duplicate()
		back.reflect = config.deflect
		back.reflect_break = config.deflect_break
		var at = shot.rect.get_center()
		f.boss.shoot(at,at.direction_to(f.b-Vector2(0,f.boss.cfg.height/2))*7,back,{"mine":true})

func attack(f):
	if not super.attack(f): return false
	if hits==0:
		fill(config.stale if move in recent else config.fresh)
		recent.append(move)
		if recent.size()>3: recent.pop_front()
	return true

# 1: the lower end stands on the floor. 2: the staff stands under the feet.
func planted():
	if move in PERCHED: return 2
	if move in PLANTED or move=="vault" and age<=stats.wind+5: return 1
	return 0

func pose(f,guarding,moving):
	if not move and f.grounded and (guarding or f.guard>=0):
		# The parry flicks the lower end up from the floor.
		return Motion.P.beyond(PAIRS.t2[0],PAIRS.t2[1 if guarding else 2],1.0 if guarding else smoothstep(0,7,f.time-f.guard+2))
	if not move: return Motion.idle(f,guarding,moving,READY,"staff")
	var keys = PAIRS[move]
	var k = age-stats.wind
	if move=="vault":
		if k<=0: return Motion.P.beyond(READY,keys[0],smoothstep(0,1,age/float(stats.wind)))
		return Motion.P.beyond(Motion.P.beyond(keys[0],keys[1],smoothstep(0,5,k)),keys[2],smoothstep(-120,90,f.vy))
	if move in ["heel","meteor"] and not f.grounded: return keys[0]
	if move=="gyre" and k>0: return Motion.spin_pose(self,READY,keys[1],3)
	var last = stats.wind+stats.active
	var p
	if k<=0:
		var x = age/maxf(1,stats.wind)
		if x>=1 and keys.size()>2: return Motion.P.beyond(keys[0],keys[1],0.16)
		return Motion.P.beyond(READY,keys[0],smoothstep(0,0.85,x))
	if keys.size()==2:
		p = Motion.P.beyond(keys[0],keys[1],minf(1,k/3.0))
		if move in ["halo","ward"]: p[4] = -58+mini(k,int(stats.active))*(42 if move=="ward" else 48)
		elif move=="extend":
			var beat = fposmod((k-1)*stats.hits/float(stats.active),1.0)
			p = Motion.P.beyond(keys[1],keys[0],smoothstep(0.3,0.9,beat) if age<last else 0.0)
	else:
		p = Motion.P.beyond(keys[0],keys[1],[0.0,0.9,1.0][k] if k<3 else 1.0)
		if k>2: p = Motion.P.beyond(p,keys[2],smoothstep(0,1,(k-2)/maxf(2,stats.active-2+stats.end*0.35)))
	if age<=last: return p
	var rest = p.duplicate()
	rest[4] = READY[4]+wrapf(p[4]-READY[4],-180,180)
	return Motion.P.settle(rest,READY,smoothstep(0.25,1,(age-last)/maxf(1,stats.end)),false)

func spin_angle(f):
	if move=="meteor" and not f.grounded and f.vy<0: return -f.face*TAU*(f.time%18)/18.0
	return 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	var full = flowing() and c.f.time%12<6
	c.bar(6,22,48,7,float(energy)/config.capacity,Color.WHITE if full else tint)
	# The last three blows: a repeated one fills next to nothing.
	for i in 3:
		c.overlay.draw_rect(Rect2(58+i*8,21,7,8),c.INK)
		if flowing() or i<recent.size(): c.overlay.draw_rect(Rect2(59+i*8,22,5,6),c.GOLD if flowing() else tint)

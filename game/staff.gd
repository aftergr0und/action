extends "res://action_weapon.gd"
# The staff: both ends strike, and planted in the ground it carries kicks, a vault and a perch.

const FX = preload("res://staff_fx.gd")
const READY = [18,1,6,46,0,-5,46,11,0,-10,0]
const REST = [READY,[13,9,13,17,42,3,22,11,0,-10,0],[18,4,14,26,-58,6,20,11,0,-10,0]]
# Cocked, contact, then where the swing runs on to. Angles count one way through the whole turn.
const PAIRS = {
	"low1":[[15,-1,-4,23,-165,-8,22,11,0,-10,0],[12,10,18,12,17,8,15,11,0,-10,0],[13,7,10,16,145,6,19,11,0,-10,0]],
	"low2":[[13,6,6,17,145,3,20,11,0,-10,0],[11,12,17,13,12,9,15,11,0,-10,0],[15,-2,1,22,-130,-6,19,11,0,-10,0]],
	"low3":[[16,-4,-6,24,-188,-8,23,11,0,-10,0],[11,13,19,11,15,9,15,11,0,-10,0],[12,10,13,15,174,6,17,11,0,-10,0]],
	"jab1":[[17,-3,0,25,10,-7,22,11,0,-10,0],[16,8,21,25,-1,11,25,11,0,-10,0]],
	"jab2":[[17,-3,0,32,-12,-7,22,11,0,-10,0],[16,9,21,32,-8,11,32,11,0,-10,0]],
	"jab3":[[17,-3,0,18,10,-7,22,11,0,-10,0],[16,10,21,18,6,11,18,11,0,-10,0]],
	"jab4":[[17,-3,0,28,-12,-7,22,11,0,-10,0],[16,11,21,28,-4,11,28,11,0,-10,0]],
	"jab5":[[17,-3,0,24,10,-7,22,11,0,-10,0],[13,12,21,24,0,11,24,11,0,-10,0]],
	"pole_plunge":[[17,6,15,36,56,8,42,12,7,-7,11],[12,12,18,21,63,12,30,11,0,-10,0],[12,9,15,18,78,13,26,11,0,-10,0]],
	"pole_pierce":[[18,0,8,30,-192,0,26,11,0,-10,0],[13,14,23,24,0,13,24,11,0,-10,0],[14,11,20,21,8,10,23,11,0,-10,0]],
	"plant":[[18,-2,4,40,-110,-2,32,11,0,-10,0],[13,10,16,25,82,14,18,11,0,-10,0],[24,-12,3,36,90,1,28,19,26,18,21]],
	"shield":[READY,[14,9,16,24,23,7,22,11,0,-10,0],[17,3,15,27,396,9,24,11,0,-10,0]],
	"pole_rise":[[16,8,18,23,0,8,22,11,0,-10,0],[15,10,19,17,14,9,20,11,0,-10,0],[18,-3,5,42,-164,-5,34,11,0,-10,0]],
	"pole_whirl":[REST[1],[12,11,18,13,16,9,15,11,0,-10,0],[18,3,15,27,-370,9,24,11,0,-10,0]],
	"slide":[REST[2],[13,11,18,16,198,8,18,11,0,-10,0],[11,13,14,12,332,6,16,11,0,-10,0]],
	"t1":[[17,-3,0,31,-192,-6,25,9,0,-10,0],[15,9,16,25,14,5,20,15,0,-13,0],[14,11,9,19,64,0,18,15,0,-11,0]],
	"t2":[[14,9,7,17,142,0,18,12,0,-13,0],[18,0,14,31,-30,4,24,13,0,-12,0],[20,-5,2,37,-118,-4,30,11,0,-10,0]],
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
const NEXT = {"v1":"v2","v2":"v3"}
const TRANSITIONS = [["","plant","shield"],["vault","","pole_whirl"],["pole_rise","slide",""]]
const LIGHTS = [["t1","t3","t4"],["low1","low2","low3"],["jab1","jab2","jab3","jab4","jab5"]]
const DEFLECTS = ["ward","gyre","shield","pole_whirl"]
var stance := 0
var connected := 0
# Ticks left of the full-flow state.
var flow := 0
var queued := false
var foot := 0.0
var linked := ""
var link_until := 0

func _init():
	super("staff")

func flowing(): return flow>0

func set_stance(i):
	stance = i
	config.bonus = config.parry_bonus if i==2 else 0.0
	chain = 0
	connected = 0

func start(f,id,rate=1.0):
	super.start(f,id,rate)
	queued = false
	if id in PERCHED: foot = f.p.y
	if id=="halo" and stance==0: stats.hits = config.air_hits
	if id in ["trip","fell"] and stance==2: stats.damage *= config.counter
	linked = id if id in ["trip","heel"] else ""
	link_until = f.time+int(stats.wind+stats.active+stats.end+config.link)

func cancel():
	super.cancel()
	connected = 0
	queued = false

func can_cancel():
	if move=="vault": return age>=stats.wind+stats.active
	return nimble() or super.can_cancel()

func nimble(): return move in ["ward","perch"]

func leap(f):
	if stance!=1 or move not in PLANTED or age<stats.wind: return false
	start(f,"perch")
	return true

func movement():
	return config.walk if move=="ward" else 0.6 if move=="gyre" else super.movement()

func gravity(_f):
	return 0.0 if move in PERCHED else 0.55 if move=="halo" else 1.0

func input(f,keys):
	if f.time>=chain_until:
		chain = 0
		connected = 0
	if f.time>=link_until: linked = ""
	var reverse = keys.has("reverse_staff") or keys.has("down") and keys.has("heavy")
	if reverse or keys.has("switch_staff") or keys.has("down") and keys.has("light"):
		if not move or nimble() or move in LIGHTS[stance] and age>stats.wind:
			var to = (stance+(2 if reverse else 1))%3
			var id = TRANSITIONS[stance][to]
			# The vault keeps its arc.
			start(f,id,config.quick if flowing() and id!="vault" else 1.0)
			if connected>=2: stats.damage *= config.flow_bonus if flowing() else config.transition_bonus
			set_stance(to)
			gather(config.fresh)
		return
	if move=="vault":
		if age>=stats.wind+stats.active and not f.grounded:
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
	if move=="ward":
		if not keys.has("held") and age>stats.wind: start(f,"pole_pierce")
		return
	if move and move!="perch": return
	if not keys.has("light") and not keys.has("heavy"): return
	if linked=="trip": start(f,"fell")
	elif after_parry(f): start(f,"trip")
	elif linked=="heel" or move=="perch" and keys.has("heavy"): start(f,"spring")
	elif move=="perch": drop(f)
	elif not f.grounded:
		if keys.has("light"): start(f,"halo")
		else: drop(f)
	elif keys.has("light"):
		var series = LIGHTS[stance]
		chain = chain%series.size()+1
		if chain==1: connected = 0
		start(f,series[chain-1])
		return
	elif stance==0:
		start(f,"pole_plunge")
		f.vy = -config.plunge_speed
		f.grounded = false
	elif stance==1: start(f,"v1")
	else: start(f,"ward")
	chain = 0
	connected = 0

func drop(f):
	start(f,"heel")
	f.vy = config.fall_speed

func accepts(i): return int(config.skill_stance[i]) in [-1,stance]

func gather(n):
	if not flowing(): energy = mini(config.capacity,energy+int(n))

func fill(_f,amount): gather(amount)
func brimming(): return flowing()

func skill(f,i):
	if f.time<ready_at or not accepts(i): return
	cancel()
	start(f,config.skills[i])
	ready_at = f.time+int(config.cooldowns[i])
	if move=="meteor":
		f.vy = -config.leap
		f.grounded = false

func tick(f):
	if flow:
		flow -= 1
		energy = ceili(config.capacity*flow/config.flow)
	elif energy>=config.capacity:
		flow = int(config.flow)
		f.announce("흐름 개방")
	if not move:
		super.tick(f)
		return
	if move in ["heel","meteor","pole_plunge"] and not f.grounded:
		if f.vy<0: return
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
	if move=="ward" and age==stats.wind+stats.active-1:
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
	if age<stats.wind+stats.active: return false
	age = mini(age+1,int(stats.wind+stats.active+stats.end))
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
	if hits==0 and move not in ["plant","vault","shield","pole_rise","pole_whirl","slide"]:
		if move in LIGHTS[stance]: connected += 1
		gather(config.stale)
	return true

# 1: the lower end stands on the floor. 2: the staff stands under the feet.
func planted():
	if move in PERCHED: return 2
	if links.trait_of(self,"planted",false) and age>=stats.wind and age<stats.wind+stats.active: return 1
	if move in PLANTED or move=="plant" and age>=stats.wind or move=="vault" and age<=stats.wind+5: return 1
	return 0

func pose(f,guarding,moving):
	if not move and f.grounded and (guarding or f.guard>=0):
		# The parry flicks the lower end up from the floor.
		return Motion.P.beyond(PAIRS.t2[0],PAIRS.t2[1 if guarding else 2],1.0 if guarding else smoothstep(0,7,f.time-f.guard+2))
	var base = REST[stance]
	if not move:
		var idle = Motion.idle(f,guarding,moving,base,"staff")
		if idle:
			if stance==1 and moving: idle[0] -= 4
			for j in range(2,7): idle[j] = base[j]
			var a = TAU*(f.time%26)/26
			if stance==2:
				idle[4] += rad_to_deg(a)-12*sin(2*a)
				idle[2] += 3*cos(a)
				idle[3] += 3*sin(a)
			elif moving:
				idle[2] += 2*cos(a)
				idle[3] += 2*sin(a)
				idle[4] += 6*sin(a-0.5)
		return idle
	var keys = PAIRS[move]
	var k = age-stats.wind
	if move=="vault":
		if k<=0: return Motion.P.beyond(base,keys[0],smoothstep(0,1,age/float(stats.wind)))
		return Motion.P.beyond(Motion.P.beyond(keys[0],keys[1],smoothstep(0,5,k)),keys[2],smoothstep(-120,90,f.vy))
	if move=="pole_plunge" and not f.grounded:
		var coil = smoothstep(-config.plunge_speed,0,f.vy)
		var tuck = Motion.P.beyond([17,5,8,34,-44,2,28,10,3,-9,5],[19,-4,4,41,-113,-1,34,9,9,-8,12],coil)
		return Motion.P.beyond(tuck,keys[0],smoothstep(0,config.fall_speed,f.vy))
	if move in ["heel","meteor"] and not f.grounded: return keys[0]
	if move=="gyre" and k>0: return Motion.spin_pose(self,base,keys[1],3)
	var last = stats.wind+stats.active
	if move in ["t1","t2","t3","t4","low1","low2","low3","trip","fell","pole_pierce"] or move.begins_with("jab"):
		var swing = Motion.act(self,base,keys)
		var lift = sin(PI*clampf(age/maxf(1,stats.wind),0,1))
		swing[8] += (6 if move in ["t4","fell"] else 2)*lift
		swing[0] += 3*lift if stance==0 else 0
		return swing
	var p
	if k<=0:
		var x = age/maxf(1,stats.wind)
		if x>=1 and keys.size()>2: return Motion.P.beyond(keys[0],keys[1],0.16)
		return Motion.P.beyond(base,keys[0],smoothstep(0,0.85,x))
	if keys.size()==2:
		p = Motion.P.beyond(keys[0],keys[1],minf(1,k/3.0))
		if move in ["halo","ward"]:
			var turn = TAU*minf(1,k/float(stats.active))*(2 if move=="halo" else 2.5)
			p[4] = -58+rad_to_deg(turn)-11*sin(2*turn)
			p[2] += 3*cos(turn)
			p[3] += 4*sin(turn)
			p[1] += 3*cos(turn+0.4)
			p[8] += 4*maxf(0,sin(turn))
		elif move=="carousel":
			var beat = TAU*stats.hits*minf(1,(k-1)/float(stats.active))
			p = Motion.P.beyond(keys[0],keys[1],0.55+0.45*cos(beat))
			p[8] += 6*sin(beat)
		elif move=="perch":
			p[1] += 3*sin(k*0.16)
			p[3] += 2*cos(k*0.16)
		elif move=="extend":
			var beat = fposmod((k-1)*stats.hits/float(stats.active),1.0)
			p = Motion.P.beyond(keys[1],keys[0],smoothstep(0.3,0.9,beat) if age<last else 0.0)
	else:
		p = Motion.P.beyond(keys[0],keys[1],[0.0,0.9,1.0][k] if k<3 else 1.0)
		if k>2: p = Motion.P.beyond(p,keys[2],Motion.P.run(k-2,stats.active,stats.end))
		if move in PLANTED:
			var flick = sin(PI*clampf(k/float(stats.active),0,1))
			p[8] += 5*flick
			p[9] -= 9*flick
	if age<=last: return p
	var rest = p.duplicate()
	rest[4] = base[4]+wrapf(p[4]-base[4],-180,180)
	return Motion.P.settle(rest,base,smoothstep(0.25,1,(age-last)/maxf(1,stats.end)),false)

func spin_angle(f):
	if move=="meteor" and not f.grounded and f.vy<0: return -f.face*TAU*(f.time%18)/18.0
	return 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	c.bar(6,22,39,7,float(energy)/config.capacity,Color.WHITE if flowing() else tint)
	for i in 3:
		var x = 45+i*12
		c.overlay.draw_rect(Rect2(x,19,12,13),c.GOLD if stance==i else c.INK)
		c.label(x+1,30,["천","지","인"][i],10,c.INK if stance==i else c.SILVER)

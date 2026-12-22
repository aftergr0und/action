extends "res://action_weapon.gd"
# Gauntlets: the shortest reach and the hardest blows. Parries and weaves turn the next punch into the real one.

const FX = preload("res://knuckle_fx.gd")
const READY = [16,6,12,30,0,17,27,11,0,-11,0]
const LIFT = [[15,3,-6,25,0,17,28,12,0,-12,0],[14,0,-12,24,0,18,29,14,0,-13,0]]
const WEAVE = [11,9,11,22,0,15,19,13,0,-13,0]
const PAIRS = {
	"p1":[[15,-2,-9,26,0,20,27,10,0,-13,0],[15,12,28,30,0,-5,27,16,0,-13,0]],
	"p2":[[15,10,20,28,0,-12,24,15,0,-13,0],[14,13,-3,27,0,30,29,16,0,-13,0]],
	"p3":[[16,-4,-15,24,-190,19,27,12,0,-12,0],[13,12,21,33,10,-6,25,16,0,-14,0],[13,14,14,15,100,-10,27,16,0,-13,0]],
	"p4":[[11,12,-6,11,160,8,14,15,0,-14,0],[20,-4,12,45,-70,-8,26,8,0,-9,5],[21,-7,2,48,-130,-10,24,7,2,-7,9]],
	"blow":[[14,-3,-15,25,0,20,28,12,0,-14,0],[13,15,31,26,0,-8,24,16,0,-15,0]],
	"iron":[[13,-5,-16,24,0,20,29,13,0,-14,0],[12,17,33,25,0,-9,23,18,0,-15,0]],
	"finish":[[17,-8,-14,32,-210,17,34,12,0,-12,0],[12,16,31,20,10,-8,24,17,0,-15,0],[12,17,18,10,80,-10,24,17,0,-15,0]],
	"cjab":[[12,10,5,18,0,17,20,15,0,-13,0],[14,11,28,31,0,6,24,14,0,-13,0]],
	"cblow":[[12,11,-5,16,0,16,20,15,0,-13,0],[17,0,16,46,0,5,26,12,0,-12,0]],
	"flow":[[13,8,4,22,0,16,24,15,0,-13,0],[13,12,28,28,0,10,26,15,0,-13,0]],
	"rush":[[15,4,-5,27,0,17,28,14,0,-13,0],[13,12,29,29,0,11,27,15,0,-13,0]],
	"ascend":[[11,12,9,14,0,8,14,15,0,-14,0],[22,-5,6,48,0,-4,27,8,4,-8,12]],
	"barrage":[[17,4,1,27,0,16,24,9,7,-9,5],[17,10,26,22,0,14,24,11,6,-9,9]],
	"dunk":[[18,-5,1,44,0,-5,42,9,9,-8,11],[11,14,19,9,0,14,10,15,0,-14,0]],
	"whitehot":[[14,2,-11,26,0,17,28,14,0,-13,0],[13,12,30,28,0,11,27,15,0,-13,0]],
	"dragon":[[11,12,9,13,0,9,15,15,0,-14,0],[23,-6,5,49,0,-6,26,8,6,-8,13]],
	"stomp":[[20,-4,10,36,0,-4,36,14,14,-8,0],[13,8,17,22,0,-5,20,15,0,-13,0]],
	"release":[[13,-3,-15,25,0,18,30,15,0,-14,0],[13,15,32,25,0,-3,22,16,0,-14,0]]
}
const DRIVES = ["rush","flow","whitehot","release"]
const COUNTERS = ["cjab","cblow","rush","ascend","flow"]
const FLURRIES = ["rush","flow","whitehot","barrage"]

var counter_until := 0
var follow_until := 0
var lifted := false
var frenzy_until := 0
var frenzied := false

func _init():
	super("knuckle")

func start(f,id,rate=1.0):
	super.start(f,id,rate)
	if frenzied: stats.breaks *= config.frenzy_breaks

func movement():
	return config.walk if charging else super.movement()

func gravity(f):
	return config.float if move=="barrage" and not f.grounded and f.vy>=0 else 1.0

func invulnerable():
	return move in ["ascend","dragon"] and age<config.safe

func spirit(f,amount):
	if frenzied: return
	energy = mini(config.capacity,energy+int(amount))
	if energy==config.capacity:
		frenzied = true
		frenzy_until = f.time+int(config.frenzy)
		f.announce("폭주")

func fill(f,amount): spirit(f,amount)
func brimming(): return frenzied

func answering(f,keys): return super(f,keys) or f.time<counter_until

func evaded(f):
	counter_until = f.time+int(config.counter)
	spirit(f,config.evade)

func guarded(f,perfect,_automatic):
	if perfect: spirit(f,config.parried)

# A punch thrown in the counter window cuts the weave short.
func roll_input(f,keys):
	if f.time<counter_until: f.roll_at = f.time-int(f.cfg.roll)

func input(f,keys):
	if move: return
	if f.time>=chain_until: chain = 0
	if charging:
		level = int(f.time-charge_at>=config.charge)
		if keys.has("held"): return
		var part = minf(1,(f.time-charge_at)/float(config.charge))
		start(f,"iron" if level else "blow")
		if not level: stats.damage *= 1+part*config.part
		return
	var counter = f.time<counter_until
	if keys.has("skill"):
		skill(f,0)
	elif keys.has("light"):
		if after_parry(f): start(f,"rush")
		elif lifted and not f.grounded:
			lifted = false
			start(f,"barrage")
		elif f.time<follow_until:
			follow_until = 0
			start(f,"flow")
		elif counter:
			turn(f)
			start(f,"cjab")
		else:
			chain = chain%4+1
			start(f,"p"+str(chain))
			return
		chain = 0
	elif keys.has("heavy"):
		if after_parry(f):
			start(f,"ascend")
		elif counter:
			turn(f)
			start(f,"cblow")
		elif not f.grounded:
			start(f,"dunk")
			f.vy = config.fall_speed
		elif chain==4: start(f,"finish")
		else:
			charging = true
			charge_at = f.time
			level = 0
		chain = 0

func turn(f):
	counter_until = 0
	follow_until = f.time+int(config.follow)
	f.face = 1 if f.b.x>=f.p.x else -1

func skill(f,i):
	var id = config.skills[i]
	if f.time<ready_at or (id=="release" and energy<config.least): return
	cancel()
	start(f,id)
	ready_at = f.time+int(config.cooldowns[i])
	if id=="release":
		stats.damage *= 0.5+energy/float(config.capacity)
		energy = 0
		frenzied = false

func tick(f):
	if frenzied:
		energy = ceili(config.capacity*maxf(0,(frenzy_until-f.time)/float(config.frenzy)))
		if energy==0: frenzied = false
	if f.grounded and move!="ascend": lifted = false
	if move=="dunk" and not f.grounded: return
	if move in ["ascend","dragon"] and age==stats.wind:
		f.grounded = false
		f.vy = -sqrt(2*f.cfg.gravity*config.heights[move])
		lifted = true
	if move in DRIVES and age<stats.wind+stats.active:
		var goal = f.b.x-facing*(f.boss.cfg.width/2.0+12)
		if facing*(goal-f.p.x)>0: f.p.x = f.bound(move_toward(f.p.x,goal,config.drive),f.cfg.width)
	super.tick(f)

func attack(f):
	if not super.attack(f): return false
	energy -= int(stats.get("gain",config.heat)) if not frenzied else 0
	spirit(f,stats.get("gain",config.heat))
	return true

func center(f):
	return f.p-Vector2(0,10) if move=="stomp" else super.center(f)

func pose(f,guarding,moving):
	if f.time-f.roll_at<f.cfg.roll:
		# Ducks under the blow instead of rolling.
		var x = (f.time-f.roll_at)/float(f.cfg.roll)
		return Motion.P.mix_pose(READY,WEAVE,sin(PI*pow(x,0.7)))
	if charging:
		var coil = Motion.P.mix_pose(LIFT[0],LIFT[1],smoothstep(0,config.charge,f.time-charge_at))
		return Motion.P.walk(f.time,moving,coil,"knuckle" if not moving else "")
	if not move: return Motion.idle(f,guarding,moving,READY,"knuckle")
	if move in FLURRIES and age>stats.wind and age<stats.wind+stats.active:
		# Left and right by turns.
		var p = PAIRS[move][1].duplicate()
		var beat = (age-stats.wind-1)*float(stats.hits)/stats.active
		var reach = 1.0-smoothstep(0.05,0.85,fposmod(beat,1.0))
		var near = int(beat)%2==0
		p[0] -= 1.5*reach
		p[1] += 3*cos(PI*beat+0.45)
		p[10] += 3*reach
		p[2] = roundi(lerpf(8,p[2],reach if near else 0.0))
		p[5] = roundi(lerpf(7,29,0.0 if near else reach))
		p[3] += [0,4,-4,2][int(beat)%4]
		p[6] += [3,0,-3,4][int(beat)%4]
		return p
	var strike = Motion.act(self,READY,PAIRS[move],move=="dunk")
	if move in ["p2","p3","iron","blow","finish","cjab","cblow","release"]:
		var guard = smoothstep(0,1,age/maxf(1,stats.wind))*(1-smoothstep(stats.wind+stats.active,stats.wind+stats.active+stats.end,age))
		var hand = 2 if move=="p2" else 5
		strike[hand] = lerpf(strike[hand],strike[1]+4,guard)
		strike[hand+1] = lerpf(strike[hand+1],strike[0]+14,guard)
	return strike

func spin_angle(f):
	if move=="dragon" and age>stats.wind: return 0.0
	if move=="dunk" and not f.grounded: return TAU*(f.time%10)/10.0
	return 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	var full = frenzied and c.f.time%12<6
	c.bar(6,22,48,7,float(energy)/config.capacity,Color.WHITE if full else tint)
	c.overlay.draw_rect(Rect2(58,21,22,8),c.INK)
	if charging: c.overlay.draw_rect(Rect2(59,22,20*minf(1,(c.f.time-charge_at)/float(config.charge)),6),Color.WHITE if level else tint)
	elif c.f.time<counter_until or c.f.time-c.f.perfect_at<config.after_parry: c.overlay.draw_rect(Rect2(59,22,20,6),c.GOLD)

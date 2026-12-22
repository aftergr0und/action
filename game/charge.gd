extends "res://action_weapon.gd"
const FX = preload("res://charge_fx.gd")
const READY = [15,8,3,19,0,16,24,14,0,-13,0]
const BRACE = [11,-5,-14,22,0,14,29,17,0,-15,0]
const PAIRS = {
	"e1":[[15,4,1,19,0,11,24,12,0,-13,0],[14,10,3,19,0,28,29,15,0,-13,0]],
	"e2":[[15,3,-4,21,0,19,25,12,0,-13,0],[14,12,27,29,0,6,21,15,0,-13,0]],
	"e3":[[14,4,2,19,0,6,18,12,0,-13,0],[12,12,4,19,0,28,21,16,0,-14,0]],
	"e4":[[14,7,-4,19,130,17,25,13,0,-13,0],[15,8,23,33,20,5,21,15,0,-13,0]],
	"jet":[[12,2,-9,23,0,16,24,13,3,-13,0],[11,17,32,24,0,-9,21,17,0,-16,0]],
	"bodyblow":[[10,4,-7,14,0,12,21,12,0,-13,0],[9,14,28,15,0,5,19,16,0,-15,0]],
	"hammerfall":[[17,-4,0,43,0,4,40,9,7,-9,5],[12,15,20,7,0,17,10,12,4,-11,6]],
	"rebound":[[13,9,19,22,0,11,20,9,6,-9,5],[17,-3,-6,12,0,8,12,12,9,-8,7]],
	"tackle":[[12,0,6,24,0,14,22,12,0,-13,0],[11,17,9,21,0,5,17,15,0,-14,0]],
	"reactor_blast":[[13,-5,-12,20,0,-7,27,11,0,-14,0],[11,16,31,24,0,29,19,17,0,-15,0],[14,-4,9,30,0,11,23,14,0,-13,0]],
	"piston":[[13,-3,-15,21,0,20,28,12,0,-14,0],[11,17,32,24,0,-9,21,17,0,-16,0]],
	"cannon":[[13,-4,-12,20,0,-7,27,11,0,-14,0],[13,12,28,26,0,26,21,17,0,-14,0],[15,-5,16,30,0,13,27,14,0,-12,0]],
	"nova":[[20,-6,-4,46,-110,-4,30,9,0,-9,0],[11,17,18,9,90,-11,24,17,0,-15,0]],
	"crater":[[18,-5,1,44,-100,-5,42,9,9,-8,11],[11,16,19,9,90,-9,22,15,0,-14,0]],
	"surge":[[13,11,9,18,0,7,17,13,0,-13,0],[18,-6,14,34,-50,-13,33,13,0,-13,0]],
	"volley":[[14,2,-11,24,0,17,27,14,0,-13,0],[13,13,30,27,0,10,25,16,0,-14,0]],
	"siphon":[[15,-2,-7,22,0,17,28,12,0,-13,0],[14,5,4,20,0,26,31,15,0,-13,0]],
	"overdrive":[[10,13,9,13,0,8,14,15,0,-14,0],[18,-7,12,39,-70,-11,37,11,0,-11,0]]
}
const JABS = ["e1","e2","e3","e4","jet","bodyblow","hammerfall"]
var progress := 0.0
var hot := 0
var now := 0
var surge_until := 0
var resume_until := -1
var armed := ""
var bounced := false
var lifted := -100
var lift_offset := 0.0
var echoes := 0
var released := false
var vent_at := -100

func _init():
	super("charge")
	config.moves.reactor_blast.damage = config.moves.nova.damage*config.critical

func cells(): return int(energy/config.cell)
# The highest stage the pressure can pay for.
func limit(): return 1+cells()
func short(): return charging and level==limit() and level<4
func perfect(): return level==4 and hot<config.limit
func surging(): return now<surge_until

func evaded(_f):
	energy = mini(config.capacity,energy+config.evade)

func guarded(_f,good,_automatic):
	if good: energy = mini(config.capacity,energy+config.parried)

func absorb(f):
	if armed!="siphon": return false
	armed = ""
	level = 2
	progress = config.charge[1]
	energy = mini(config.capacity,energy+int(config.cell))
	resume_until = f.time+int(config.resume)
	f.events.append("coil2")
	f.announce("역류 흡수")
	return true

func movement():
	if charging: return config.walk
	return config.jab_walk if move in JABS else super.movement()

func reset_charge():
	level = 0
	progress = 0
	hot = 0
	charging = false
	released = false
	resume_until = -1

func cancel():
	super.cancel()
	reset_charge()
	echoes = 0

func hurt():
	if not charging:
		cancel()
		return
	level = maxi(0,level-1)
	progress = config.charge[level-1] if level else 0.0
	hot = 0

func input(f,keys):
	now = f.time
	if move: return
	if f.time>=chain_until: chain = 0
	if charging:
		if keys.has("light"):
			resume_until = now+int(config.resume)
			start(f,"e1")
		elif released or not keys.has("held"): release(f)
	elif keys.has("light"):
		if not f.grounded:
			start(f,"hammerfall")
		elif after_roll(f): start(f,"bodyblow")
		elif not chain and keys.has("left")!=keys.has("right"):
			chain = 1
			start(f,"jet")
		else:
			chain += 1
			start(f,"e"+str(chain))
			if chain==4: chain = 0
	elif keys.has("heavy"):
		chain = 0
		if now>resume_until: reset_charge()
		released = false
		charging = true
		charge_at = now
		resume_until = -1
		if not keys.has("held"): release(f)

func release(f):
	var stage = level
	var good = perfect()
	reset_charge()
	if not stage:
		if f.grounded: start(f,"tackle")
		elif not bounced:
			bounced = true
			f.vy = -config.kickback
			start(f,"rebound")
		return
	energy -= (stage-1)*config.cell
	start(f,["piston","cannon","nova" if f.grounded else "crater","reactor_blast"][stage-1])
	if move=="crater":
		f.vy = config.fall_speed
	if stage>=3 and armed=="volley":
		echoes = 2
		armed = ""
	if stage==4 and armed=="overdrive":
		stats.damage *= config.burst_gain
		armed = ""
	if good:
		stats.damage *= config.limit_gain
		f.announce("완벽 방출")

func skill(f,i):
	if f.time<ready_at or charging: return
	cancel()
	start(f,config.skills[i])
	ready_at = f.time+int(config.cooldowns[i])

func tick(f):
	now = f.time
	if f.grounded: bounced = false
	# Only displace a resting target. A warning keeps its original position.
	if lift_offset and f.b.y==f.cfg.floor-lift_offset: f.b.y = f.cfg.floor
	lift_offset = 0
	if now-lifted<config.airtime and f.boss.gap and f.b.y==f.cfg.floor:
		lift_offset = roundf(config.lift*sin(PI*(now-lifted)/config.airtime))
		f.b.y -= lift_offset
	if resume_until>=0 and now>resume_until: reset_charge()
	if charging and now>=f.locked and not released:
		if level<4:
			if level<limit(): progress += config.speedup if surging() else 1.0
			if progress>=config.charge[level]:
				level += 1
				f.events.append("coil"+str(level))
		else:
			hot += 1
			if hot>config.overheat and armed!="overdrive":
				reset_charge()
				energy = 0
				f.hp = maxf(minf(1,f.hp),f.hp-config.cost)
				f.locked = now+int(config.jam)
				vent_at = now
				f.events.append("vent")
				f.announce("과열")
	if move:
		if move=="crater" and not f.grounded: return
		if age==stats.wind:
			if move=="hammerfall" and not f.grounded: f.vy = config.fall_speed
			if move=="surge": surge_until = now+int(config.surge)
			elif move in config.skills: armed = move
		if echoes and age==stats.wind+(3-echoes)*config.volley_beat:
			echoes -= 1
			hit_kind = "pressure_echo"
			f.events.append(hit_kind)
			var r = stats.reach
			box = Rect2(f.p.x-r,f.p.y-f.cfg.height*stats.tall,2*r,f.cfg.height*stats.tall)
			f.strike_box(box,stats.damage*config.echo_gain,stats.breaks*config.echo_gain)
		if move=="cannon" and age>stats.wind and age<=stats.wind+config.recoil_ticks:
			f.p.x = f.bound(f.p.x-facing*config.recoil,f.cfg.width)
		approach(f)
	super.tick(f)

func attack(f):
	stats.gain = config.heat if move in JABS else stats.get("gain",0)
	var hp = f.boss.hp
	if not super.attack(f): return false
	if f.boss.hp<hp:
		if move=="e4": lifted = f.time
		if move=="tackle": f.b.x = f.bound(f.b.x+facing*config.push,f.boss.cfg.width)
	return true

func pose(f,guarding,moving):
	if not move:
		var p = Motion.idle(f,guarding,moving,READY,"charge")
		if charging and p:
			# Pressure can pause at a cell limit or accelerate during surge.
			var load_ = sqrt(clampf(progress/config.charge[-1],0,1))
			var brace = Motion.P.mix_pose(READY,BRACE,load_)
			if moving:
				for j in range(7,11): brace[j] = p[j]
			brace[3] += load_*sin(f.time*0.35)
			return brace
		return p
	if move=="volley" and age>stats.wind and age<stats.wind+stats.active:
		var p = PAIRS[move][1].duplicate()
		var beat = (age-stats.wind-1)/float(stats.active)
		p[1] += 3*cos(PI*beat+0.45)
		p[2] = roundi(lerpf(p[2],6,smoothstep(0.35,0.95,beat)))
		p[5] = 5
		return p
	if move in ["piston","cannon","nova","reactor_blast","crater","jet","bodyblow","hammerfall"]:
		var stage = ["piston","cannon","nova","reactor_blast"].find(move)
		var base = READY
		if stage>=0 and age<=stats.wind:
			base = Motion.P.mix_pose(READY,BRACE,sqrt(config.charge[stage]/config.charge[-1]))
		var p = Motion.act(self,base,PAIRS[move],move=="crater",2)
		var k = age-stats.wind
		if k>0:
			var shock = sin(PI*clampf(k/5.0,0,1))
			p[0] -= 2*shock
			p[1] += 2*shock
			p[10] += 4*shock
		return p
	return Motion.act(self,READY,PAIRS[move])

func spin_angle(f):
	return TAU*(f.time%12)/12.0 if move=="crater" and not f.grounded else 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	for i in 3: c.bar(6+i*15,18,13,5,clampf(energy/config.cell-i,0,1),FX.WHITE if charging and i<level-1 else FX.VOLT)
	for i in 4:
		var lo = config.charge[i-1] if i else 0
		c.bar(6+i*11,26,10,6,clampf((progress-lo)/(config.charge[i]-lo),0,1),FX.HOT)
	if level==4:
		c.label(51,30,"방출!" if perfect() else "임계",10,FX.HOT)
		if armed!="overdrive": c.bar(51,31,28,2,maxf(0,1.0-hot/config.overheat),FX.HOT)
	elif short() and now%20<12: c.label(49,30,"칸 부족",10,FX.VOLT)
	elif charging or level: c.label(54,30,str(level)+"단",10,FX.HOT)
	else: c.label(54,30,"압력",10,FX.VOLT)
	if armed or surging(): c.label(179,13,config.calls[armed if armed else "surge"],10,FX.HOT)

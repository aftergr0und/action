extends "res://action_weapon.gd"
# The charge gauntlets: light jabs fill three cells, and K spends every full cell in one blow.
# Three full cells held too long overheat.

const FX = preload("res://charge_fx.gd")
const READY = [15,8,3,19,0,16,24,14,0,-13,0]
const PAIRS = {
	"e1":[[15,4,1,19,0,11,24,12,0,-13,0],[14,10,3,19,0,28,29,15,0,-13,0]],
	"e2":[[15,3,-4,21,0,19,25,12,0,-13,0],[14,12,27,29,0,6,21,15,0,-13,0]],
	"e3":[[14,4,2,19,0,6,18,12,0,-13,0],[12,12,4,19,0,28,21,16,0,-14,0]],
	"e4":[[14,7,-4,19,130,17,25,13,0,-13,0],[15,8,23,33,20,5,21,15,0,-13,0]],
	"flick":[[17,4,1,25,0,15,24,9,7,-9,5],[17,10,26,20,0,14,22,11,6,-9,9]],
	"cuff":[[15,-1,-12,24,0,19,26,10,0,-13,0],[14,12,22,29,60,-2,21,16,0,-14,0]],
	"piston":[[13,-3,-15,21,0,20,28,12,0,-14,0],[11,17,32,24,0,-9,21,17,0,-16,0]],
	"jolt":[[12,11,-3,17,0,17,22,15,0,-13,0],[13,14,30,30,0,-2,21,17,0,-14,0]],
	"cannon":[[13,-4,-12,20,0,-7,27,11,0,-14,0],[13,12,28,26,0,26,21,17,0,-14,0],[15,-5,16,30,0,13,27,14,0,-12,0]],
	"nova":[[20,-6,-4,46,-110,-4,30,9,0,-9,0],[11,17,18,9,90,-11,24,17,0,-15,0]],
	"crater":[[18,-5,1,44,-100,-5,42,9,9,-8,11],[11,16,19,9,90,-9,22,15,0,-14,0]],
	"surge":[[13,11,9,18,0,7,17,13,0,-13,0],[18,-6,14,34,-50,-13,33,13,0,-13,0]],
	"volley":[[14,2,-11,24,0,17,27,14,0,-13,0],[13,13,30,27,0,10,25,16,0,-14,0]],
	"siphon":[[15,-2,-7,22,0,17,28,12,0,-13,0],[14,5,4,20,0,26,31,15,0,-13,0]],
	"overdrive":[[10,13,9,13,0,8,14,15,0,-14,0],[18,-7,12,39,-70,-11,37,11,0,-11,0]]
}
const JABS = ["e1","e2","e3","e4","flick"]
const RELEASES = ["piston","jolt","cannon","nova","crater"]
const FLURRIES = ["volley","flick"]

var now := 0
var hot := 0
var jam_until := 0
var surge_until := 0
var open_until := 0
# Cells the current blow burns when it fires.
var spend := 0
var limited := false

func _init():
	super("charge")

func cells(): return int(energy/config.cell)
func jammed(): return now<jam_until
func surging(): return now<surge_until
# The last moments before the overheat.
func brink(): return hot>=config.overheat-config.limit

func fill(amount):
	energy = mini(config.capacity,energy+int(amount*(config.surge_gain if surging() else 1.0)))

func evaded(f):
	fill(config.evade)
	open_until = f.time+int(config.open)

func guarded(_f,perfect,_automatic):
	if perfect: fill(config.parried)

# A parried yellow shot goes into the cells instead of flying back.
func absorb(f):
	fill(config.absorbed)
	f.announce("흡수")
	return true

func roll(f):
	super.roll(f)
	hot = maxi(0,hot-int(config.cool))

# A release straight out of a perfect dodge cuts the roll short.
func roll_input(f,keys):
	if keys.has("heavy") and f.time<open_until: f.roll_at = f.time-int(f.cfg.roll)

func movement():
	return config.jab_walk if move in JABS else super.movement()

func gravity(f):
	return config.float if move=="flick" and f.vy>=0 else 1.0

func start(f,id,rate=1.0):
	super.start(f,id,rate)
	spend = 0
	limited = false

func input(f,keys):
	now = f.time
	if f.time>=chain_until: chain = 0
	if move and not (keys.has("heavy") and move in JABS and hits and age>stats.wind+1): return
	if keys.has("skill"): skill(f,0)
	elif keys.has("light"):
		if not f.grounded: start(f,"flick")
		else:
			chain = chain%4+1
			start(f,"e"+str(chain))
	elif keys.has("heavy"):
		release(f)
		chain = 0

func release(f):
	var n = cells()
	if jammed() or n==0:
		start(f,"cuff")
		return
	var edge = brink()
	if n<3 and f.time<open_until:
		f.face = 1 if f.b.x>=f.p.x else -1
		start(f,"cannon")
		stats.wind = int(config.open_wind)
		next_hit = stats.wind
		n = 1
	elif n==3:
		start(f,"nova" if f.grounded else "crater")
		if move=="crater": f.vy = config.fall_speed
	else: start(f,"cannon" if n==2 else "jolt" if chain==3 else "piston")
	open_until = 0
	spend = n
	limited = edge
	if edge:
		stats.damage *= config.limit_gain
		f.announce("한계 방출")

func skill(f,i):
	if f.time<ready_at: return
	cancel()
	var n = cells()
	start(f,config.skills[i])
	ready_at = f.time+int(config.cooldowns[i])
	if move=="volley":
		# One punch for each cell; without any, a weak one.
		if jammed(): n = 0
		if n==0: stats.damage *= config.weak_volley
		stats.hits = maxi(1,n)
		stats.active = stats.hits*config.volley_beat
		spend = n
	elif move=="overdrive":
		stats.damage = (stats.damage+n*config.burst)*(config.burst_gain if jammed() or brink() else 1.0)

func tick(f):
	now = f.time
	if energy<config.capacity: hot = 0
	elif move not in RELEASES and move not in ["volley","overdrive"]:
		hot += 1
		if hot>=config.overheat:
			hot = 0
			energy -= int(config.cell)
			jam_until = f.time+int(config.jam)
			f.announce("과열")
	if not move:
		super.tick(f)
		return
	if move=="crater" and not f.grounded: return
	if age==stats.wind: fire(f)
	if move=="volley" and spend and age>=stats.wind and int(age-stats.wind)%int(config.volley_beat)==0 and age<stats.wind+stats.active:
		energy = maxi(0,energy-int(config.cell))
	if move=="cannon" and age>stats.wind and age<=stats.wind+config.recoil_ticks:
		f.p.x = f.bound(f.p.x-facing*config.recoil,f.cfg.width)
	if move=="siphon" and age>=stats.wind and age<stats.wind+stats.active: swallow(f)
	approach(f)
	super.tick(f)

func fire(f):
	match move:
		"piston","jolt","cannon","nova","crater":
			energy = maxi(0,energy-spend*int(config.cell))
			hot = 0
			if move=="cannon" and not f.grounded: f.vy = -config.kickback
		"surge": surge_until = f.time+int(config.surge)
		"overdrive":
			f.hp = maxf(minf(1,f.hp),f.hp-config.burst_cost)
			energy = 0
			hot = 0
			jam_until = 0

# Takes one shot in. Purple and green ones go through, as with a parry.
func swallow(f):
	if spend<0: return
	var zone = Rect2(f.p.x-(stats.reach if facing<0 else 12.0),f.p.y-62,stats.reach+12,66)
	for shot in f.boss.shots:
		if shot.get("mine",false) or shot.data.color in ["purple","green"] or not zone.intersects(shot.rect): continue
		f.boss.shots.erase(shot)
		spend = -1
		absorb(f)
		return

func attack(f):
	var had = energy
	if not super.attack(f): return false
	energy = had
	fill(config.heat if move in JABS else stats.get("gain",0))
	return true

func pose(f,guarding,moving):
	if not move: return Motion.idle(f,guarding,moving,READY,"charge")
	if move in FLURRIES and age>stats.wind and age<stats.wind+stats.active:
		# Left and right by turns, each punch drawn back before the next.
		var p = PAIRS[move][1].duplicate()
		var beat = (age-stats.wind-1)*float(stats.hits)/stats.active
		var reach = 1.0-smoothstep(0.35,0.95,fposmod(beat,1.0))
		var near = int(beat)%2==0
		p[1] += 3*cos(PI*beat+0.45)
		p[2] = roundi(lerpf(6,p[2],reach if near else 0.0))
		p[5] = roundi(lerpf(5,27,0.0 if near else reach))
		p[6] += 0 if near else 3
		return p
	return Motion.act(self,READY,PAIRS[move],move=="crater")

func spin_angle(f):
	return TAU*(f.time%12)/12.0 if move=="crater" and not f.grounded else 0.0

func paint_extra(c,f):
	FX.state(c,f,self)

func hud(c):
	var blink = c.f.time%12<6
	for i in 3:
		c.bar(6+i*17,22,14,7,clampf(energy/config.cell-i,0,1),Color.WHITE if cells()==3 and blink else FX.HOT if jammed() else tint)
	# Heat: the bright end is the moment for a release at the limit.
	c.bar(58,22,22,7,(jam_until-now)/float(config.jam) if jammed() else hot/float(config.overheat),Color.WHITE if brink() and blink else FX.HOT)

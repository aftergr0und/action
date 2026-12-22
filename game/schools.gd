extends RefCounted
# A school: one way of fighting with a weapon. data/schools.json holds three for each; what its open steps change
# is merged here, and the fight tells it what happens (see event).

const D = preload("res://data/schools.json").data
# How near and how far away from the boss's side counts.
const NEAR = 40
const FAR = 60
var id := ""
var type := ""
var index := 0
var level := 0
var glyph := ""
var tint := Color.WHITE
var when := []
var stack := {}
var energy := {}
var heal := {}
var ready := {}
var echo := {}
var changes := []
var stacks := 0
var until := 0
var spending := []
# What the move that spent the stacks is worth, and until when.
var burst := {}
var burst_until := 0
var seen = null

static func all(type): return D[type]

static func opened(level): return D.steps.filter(func(n): return level>=n).size()

func _init(weapon,which,mastery):
	type = weapon
	index = which
	level = mastery
	var data = D[type][index]
	id = data.id
	glyph = data.glyph
	tint = Color(data.color)
	for step in data.steps.slice(0,opened(level)):
		changes.append(step)
		when.append_array(step.get("when",[]))
		stack.merge(step.get("stack",{}),true)
		for part in [["energy",energy],["heal",heal],["ready",ready],["echo",echo]]: part[1].merge(step.get(part[0],{}),true)
	spending = stack.get("spend","").split(" ",false)
	echo.moves = echo.get("moves","").split(" ",false)

func apply(f):
	f.school = self
	teach(f.weapon)
	var w = f.weapon.config
	for step in changes:
		for names in step.get("moves",{}):
			for move in names.split(" "):
				for key in step.moves[names]:
					var now = w.moves[move][key]*step.moves[names][key]
					w.moves[move][key] = maxi(1,roundi(now)) if key in ["wind","end"] and w.moves[move][key]>0 else now
		for key in step.get("config",{}):
			var by = step.config[key]
			w[key] = range(w[key].size()).map(func(i): return w[key][i]*(by[i] if by is Array else by)) if w[key] is Array else w[key]*by
		for key in step.get("plus",{}): w[key] += step.plus[key]
		for key in step.get("set",{}): w[key] = step.set[key]
		for key in step.get("gear",{}): f.gear[key] += step.gear[key]

# The links of this school. They come before the growth that changes every move alike.
func teach(w): w.links.learn(w,w.links.taught(type,index,level))

func full(): return stack!={} and stacks>=int(stack.max)

func holds(f,what):
	var g = f.boss
	match what:
		"air": return not f.grounded
		"ground": return f.grounded
		"near": return absf(f.b.x-f.p.x)-g.cfg.width/2.0<=NEAR
		"far": return absf(f.b.x-f.p.x)-g.cfg.width/2.0>=FAR
		"slow": return f.time<g.slow_until
		"down": return g.stun>0 or g.winded
		"up": return not (g.stun>0 or g.winded)
		"gauge": return f.weapon.brimming()
	return true

func factor(f,kind):
	var sum = 1+stacks*stack.get("damage",0.0)
	for one in when:
		if holds(f,one["if"]): sum += one.damage
	return sum*(burst.get(kind,1.0) if f.time<burst_until else 1.0)

# Share of a blow that lands a second time, or nothing.
func again(f,kind):
	if not kind in echo.moves or echo.get("full",false) and not full() or not holds(f,echo.get("if","always")): return 0.0
	return echo.share

# "hit", "air", the name of a move that landed, "@" and a move begun, "perfect", "dodge", "parry", "endure", "spend".
func event(f,what):
	if stack.get("on",{}).has(what):
		var was = full()
		stacks = mini(int(stack.max),stacks+int(stack.on[what]))
		until = f.time+int(stack.keep)
		if full() and not was: f.events.append("school_full")
	if energy.has(what): f.weapon.fill(f,energy[what])
	if heal.has(what) and f.hp>0: f.hp = minf(f.max_hp,f.hp+heal[what])
	if ready.has(what) and f.weapon.ready_at>f.time: f.weapon.ready_at = maxi(f.time,f.weapon.ready_at-int(ready[what]))

func hurt(): stacks = int(stacks*stack.get("hurt",0))

# Called every tick between the weapon's keys and its move.
func tick(f):
	if stacks and f.time>=until: stacks = 0
	var w = f.weapon
	if not w.move or w.age or is_same(w.stats,seen): return
	seen = w.stats
	var rate = 1+stacks*stack.get("speed",0.0)
	if rate>1:
		w.stats.wind = ceili(w.stats.wind/rate)
		w.stats.end = floori(w.stats.end/rate)
		if "next_hit" in w: w.next_hit = w.stats.wind
	if stack.has("burst") and (w.move in spending or w.links.spends(w)):
		burst = {w.move:1+stacks*stack.burst}
		burst_until = f.time+240
		if stacks:
			stacks = 0
			f.events.append("school_spend")
			event(f,"spend")
	event(f,"@"+w.move)

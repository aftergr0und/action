extends RefCounted
# What the fighter brings besides equipment: the weapon's skill tree and up to two elements.

const K = preload("res://data/skills.json").data
const E = preload("res://data/elements.json").data
var slot = 0
var ranks = [0,0,0,0,0,0,0,0]
var active = -1
# Ids worn on Q and E, and the level of each.
var elements = ["",""]
var levels = {}
var saved = false
# The way of fighting chosen for this weapon.
var school = null

static func available(tree,i):
	return i not in [5,6] or tree[i-1]>0

static func strength(id,level):
	return E.grades[E.kinds[id].grade].power*(1+E.step*(level-1))

func apply(f):
	f.build = self
	var w = f.weapon.config
	if school: school.teach(f.weapon)
	for move in w.moves.values():
		if move.has("reach"): move.reach *= 1+ranks[5]*K.reach
		for id in ["wind","end"]:
			move[id] = roundi(move[id]*(1-ranks[6]*K.speed))
	if slot==3: w.speed *= 1+ranks[5]*K.reach
	var style = K.style_gain[slot]*ranks[7]
	match slot:
		0: w.bonus += style
		1: f.gear.breaks *= 1+style
		2: w.heat += style
		3: w.boost += style
		5: w.stronger += style
		6:
			for id in ["cjab","cblow","flow","rush","ascend","barrage"]: w.moves[id].damage *= 1+style
		7: w.fresh += style
		8: w.heat += style
		4: w.charge = w.charge.map(func(x): return roundi(x*(1-style)))
	if has("wind"):
		f.gear.speed += E.speed*power("wind")
		f.cfg.inv_end += E.evade*power("wind")
	if school: school.apply(f)

func has(id):
	return id in elements

func power(id):
	return strength(id,levels.get(id,1))

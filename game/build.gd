extends RefCounted
# What the fighter brings besides equipment: the weapon's skill tree and up to two elements.

const K = preload("res://data/skills.json").data
const E = preload("res://data/elements.json").data
var slot = 0
var ranks = [0,0,0,0,0,0,0,0]
var active = -1
var elements = {}
var equipped = [null,null]
var saved = false

func available(i):
	return i not in [5,6] or ranks[i-1]>0

func apply(f):
	f.build = self
	var w = f.weapon.config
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

func has(id,node):
	return elements.has(id) and node in elements[id].nodes

func scale_of(id,passive):
	var tree = elements[id]
	var bonus = int(has(id,4 if passive else 5))+int(has(id,6 if passive else 7))
	return E.scale[tree.grade-1]*(1+bonus*E.bonus)

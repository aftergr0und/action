extends "res://pilot_school.gd"
# The same person, who also knows the links and goes for one in most openings.

const KNOWS := 0.75
var before := ""
var want := ""

func drive(a,slot):
	var held = super(a,slot)
	var f = a.f
	var g = f.boss
	var w = f.weapon
	if w.move!=before:
		before = w.move
		if w.move and (g.winded or g.stun>0 or g.reel>0 or g.bared>0 or g.gap>30) and rng.randf()<KNOWS: want = w.move
	if not w.move or w.move!=want or w.age<=w.stats.wind or w.charging: return held
	if a.pending.has("parry") or a.pending.has("dodge") or a.pending.has("jump"): return held
	want = ""
	var list = w.links.known.values().filter(func(x): return w.move in x.after.split(" ") and x.get("air",not f.grounded)!=f.grounded)
	if not list: return held
	for key in ["light","heavy","skill"]: a.pending.erase(key)
	held.erase("down")
	a.pending[list.back().press] = true
	return held



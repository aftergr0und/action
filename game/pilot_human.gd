extends "res://pilot.gd"
# An ordinary person: sees late, presses a little early or late, overlooks warnings, and
# cannot take back a swing. Every balance target is measured with this player.

const REACTION := 15
const JITTER := 5.0
const MISS := 0.2
const MISS_CROWDED := 0.4
const SETTLE := 12
var first := {}
var asked := {}
var open_at := -1
var now := 0
# Share of held blows answered at the usual moment, too early.
const FOOLED := 0.35
var fooled := {}

func _init(sample,_error=0.0):
	super(sample,MISS)
	sight = 40
	sight_zone = 40

# A warning exists for a quarter of a second before it is understood.
func noticed(f,list):
	now = f.time
	for d in list:
		if not first.has(d.key):
			# The beat's own warning began when it was first drawn, wherever the player stood.
			first[d.key] = f.time-(f.boss.duration-f.boss.warn if d.key.begins_with("beat") else 0)
	for d in list:
		if d.key.begins_with("beat") and f.boss.held:
			if not fooled.has(d.key): fooled[d.key] = rng.randf()<FOOLED
			if fooled[d.key]: d.eta -= f.boss.held
	return list.filter(func(d): return f.time-first[d.key]>=REACTION)

# Aims for the middle of the window; a second warning within half a second is often overlooked.
func plan(_slot,d,_danger):
	var crowded = asked.values().any(func(t): return absf(t-(now+d.eta))<30)
	asked[d.key] = now+d.eta
	return {"lead":8+rng.randfn(0,JITTER),"miss":rng.randf()<(MISS_CROWDED if crowded else MISS),"block":rng.randf()<0.5}

func stuck(f): return f.weapon.move!="" and not f.weapon.nimble()

func may_attack(f,danger):
	var g = f.boss
	# Shots come from outside the reach of most warnings.
	if f.weapon.config.get("slot")==3: return danger.is_empty() or danger[0].eta>20
	var open = g.stun>0 or g.reel>0 or g.gap>0 or g.pattern.is_empty() or (not g.warn and danger.is_empty())
	if not open:
		open_at = -1
		# A warning not yet understood does not stop anyone mid-string.
		return danger.is_empty() and g.warn>0 and g.duration-g.warn<REACTION and f.weapon.chain>0
	if open_at<0: open_at = f.time
	return f.time-open_at>=SETTLE and danger.is_empty()

# Nobody sees the timer, only how long such rests usually last.
func left(g):
	return maxi(0,g.mod.get("rest",60)-(now-open_at)) if g.gap and open_at>=0 else 0

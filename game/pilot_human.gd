extends "res://pilot.gd"
# An ordinary person: sees late, presses a little early or late, overlooks warnings, and
# cannot take back a swing. Every balance target is measured with this player.

const REACTION := 15
const JITTER := 5.0
const MISS := 0.2
const MISS_CROWDED := 0.4
const SETTLE := 12
var use_gimmicks := false
var first := {}
var asked := {}
var open_at := -1
var now := 0
var preview_at := {}
# Share of held blows answered at the usual moment, too early.
const FOOLED := 0.35
# How often a short breath is taken for an opening.
const GREED := 0.35
# Someone who never waits: swings through every warning until the blow is nearly there.
var masher := false
var gap_seen := -1
var tempted := false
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
	if masher: return danger.is_empty() or danger[0].eta>14
	if use_gimmicks and g.warn:
		# Keep pressing a known weak point until the next warning is understood.
		if danger.is_empty() and (g.duration-g.warn<REACTION or g.awards) and not g.has_method("spot_x"): return true
		if danger and danger[0].eta>26: return true
	# Shots come from outside the reach of most warnings.
	if f.weapon.config.get("slot")==3: return danger.is_empty() or danger[0].eta>20
	# The breath between two patterns is too short to swing in; a person falls for it now and then.
	if g.gap and not g.winded and gap_seen!=g.serial:
		gap_seen = g.serial
		tempted = rng.randf()<GREED
	var open = g.stun>0 or g.reel>0 or g.bared>0 or g.winded or tempted and (g.gap>0 or g.pattern.is_empty() or not g.warn and danger.is_empty())
	if not open:
		open_at = -1
		# A warning not yet understood does not stop anyone mid-string.
		return danger.is_empty() and g.warn>0 and g.duration-g.warn<REACTION and f.weapon.chain>0
	if open_at<0: open_at = f.time
	var exploit = use_gimmicks and (g.stun or g.awards or g.reel or g.gap)
	return (exploit or f.time-open_at>=SETTLE) and danger.is_empty()

# Nobody sees the timer, only how long such rests usually last.
func left(g):
	return maxi(0,g.mod.open-(now-open_at)) if g.winded and open_at>=0 else 0

func drive(a,slot):
	var f = a.f
	var g = f.boss
	if slot==8 and f.weapon.charging and f.weapon.level==4 and f.weapon.hot<SETTLE and not g.warn:
		var reaction = super(a,slot)
		reaction.held = true
		return reaction
	if not use_gimmicks or g.intro or g.roar: return super(a,slot)
	if not g.warn: preview_at.clear()
	if g.get("belly"):
		if f.time%8==0: a.pending.light = true
		return {}
	var held = super(a,slot)
	# Buffer the next blow while an exposed target is still in reach.
	if g.awards and (g.stun or g.reel or g.gap) and f.weapon.move and f.weapon.can_cancel() and absf(f.p.x-f.b.x)<g.cfg.width/2+36:
		a.pending.light = true
	var goal = null
	var object = null
	if g.has_method("wall") and g.wall() and g.warn>10:
		goal = f.b.x-g.face*g.cfg.width
		if g.duration-g.warn>=REACTION: a.pending.dodge = true
	elif g.has_method("lamp") and not g.stun and g.lit.has(true) and (g.gap or not f.grounded or g.warn>30):
		var i = g.lit.find(true)
		for n in 3:
			if g.lit[n] and absf(f.p.x-g.lamp(n).x)<absf(f.p.x-g.lamp(i).x): i = n
		if absf(f.p.x-g.lamp(i).x)<85: object = g.lamp(i)
	elif g.has_method("prize"):
		var gold = g.prize(f)
		if gold!=null and g.duration-g.warn>=REACTION: object = gold
	elif g.has_method("ground_dive"):
		var rod = g.rule.rods[0 if f.p.x<f.cfg.arena/2 else 1]
		if g.id=="dive" and g.warn or not g.stun and absf(rod-f.b.x)<105 and g.gap and absf(rod-f.p.x)>g.rule.radius:
			goal = rod
			if g.id=="dive" and absf(rod-f.p.x)>g.rule.radius and g.duration-g.warn==REACTION: a.pending.dodge = true
		if g.id=="dive" and absf(g.mark.x-rod)<=g.rule.radius and g.warn<14: a.pending.erase("dodge")
	elif g.has_method("key_at") and g.phase>=2 and not g.stun:
		if g.minute>=0 or not f.grounded or g.gap and not g.exposed(f): object = g.key_at()
		if g.minute>=0 and f.grounded and f.p.y==f.cfg.floor and absf(g.blade(f).get_center().x-f.p.x)<85: a.pending.jump = true
	elif g.id=="jaws" and g.phase>=2:
		goal = g.target
		a.pending.erase("dodge")
	elif g.has_method("spot_x"):
		if g.scene==1 and g.id in ["net","tie"]:
			goal = g.rule.trees[0 if f.p.x<f.cfg.arena/2 else 1]
		elif absf(g.spot_x(f)-f.b.x)<55 and absf(g.spot_x(f)-f.p.x)>g.rule.radius: goal = g.spot_x(f)
		if g.focus>=0 and g.warn and g.id in ["hand","hand2","tie","hop","kick","union"] and g.duration-g.warn>=REACTION:
			goal = g.focus+(g.beat.width/2+20)*(1 if g.focus<240 else -1)
		if g.cheering(f) and not g.down and not g.warn and not f.weapon.move:
			for puppet in g.puppets:
				if puppet.live and absf(puppet.x-f.p.x)<50:
					goal = puppet.x if f.face*(puppet.x-f.p.x)<0 else f.p.x
					a.pending.light = true
					break
	elif g.has_method("preview") and g.warn and g.warn<=g.rule.lead and g.beat.color=="red" and g.area.intersects(f.body(f.p,f.cfg)):
		# The early reflection helps, but the hand still lands a few frames off.
		if not preview_at.has(g.duration): preview_at[g.duration] = [clampi(roundi(7+rng.randfn(0,JITTER)),1,int(g.rule.lead)),rng.randf()<MISS_CROWDED]
		var plan = preview_at[g.duration]
		if g.warn==plan[0] and not stuck(f) and not plan[1]: a.pending.parry = true
	if object!=null:
		goal = object.x
		if absf(f.p.x-goal)<55 and not f.weapon.move and f.guard<0:
			for key in ["heavy","light","skill"]: a.pending.erase(key)
			if f.grounded or f.extra and f.vy>=0 and f.p.y>object.y+30:
				a.pending.jump = true
			elif f.p.y<=object.y+45: a.pending.light = true
	if goal!=null:
		held.erase("left")
		held.erase("right")
		if absf(goal-f.p.x)>8: held["right" if goal>f.p.x else "left"] = true
	return held

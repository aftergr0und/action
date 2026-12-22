extends RefCounted
# A skilled player for simulations: reads warnings, shots and hazards, then attacks in the openings.
# pilot_human.gd plays like a person and is what the balance is measured with.

var rng := RandomNumberGenerator.new()
var slip := 0.05
var spread := 2
var seen := {}
var next := 0
var hold_until := 0
# How many ticks ahead flying shots and falling bolts are read.
var sight := 12
var sight_zone := 6

func _init(sample,error=0.05):
	rng.seed = 4000+sample
	slip = error

func threats(f):
	var g = f.boss
	var body = f.body(f.p,f.cfg)
	var out = []
	if g.warn and g.area.has_area():
		var eta = g.warn
		if g.id in ["dash","dash2","rush","rush2","glide"]:
			eta += maxf(0,absf(g.pos.x-f.p.x)-g.cfg.width/2)/g.beat.speed
		if g.area.grow_individual(6,0,6,0).intersects(body):
			out.append({"key":"beat%d" % g.serial,"eta":eta,"color":g.beat.color,"id":g.id})
	elif g.id in ["dash","dash2","glide"] and not g.warn:
		out.append({"key":"dash%d" % (f.time-g.active),"eta":maxf(0,absf(g.pos.x-f.p.x)-50)/g.beat.speed,"color":g.beat.color,"id":g.id})
	if g.id=="slam" and g.warn and not g.area.intersects(body):
		out.append({"key":"wave%d" % (f.time+g.warn),"eta":g.warn,"color":"jump","id":"slam"})
	if g.id=="blast" and g.warn and g.in_circle(f,g.pos-Vector2(0,34),g.beat.radius+6):
		out.append({"key":"blast%d" % (f.time+g.warn),"eta":g.warn,"color":"purple","id":"blast"})
	if g.id=="chain" and g.warn:
		out.append({"key":"chain%d" % (f.time+g.warn),"eta":g.warn,"color":"purple","id":"chain"})
	if g.id=="dive" and g.get("mark")!=null:
		var dist = g.pos.distance_to(f.p)-40
		if absf(g.mark.x-f.p.x)<60:
			out.append({"key":"dive%d" % (f.time+g.warn-g.active),"eta":g.warn+maxf(0,dist)/g.beat.speed,"color":"purple","id":"dive"})
	if g.id=="beam" and not g.warn and not g.landed:
		var to = (f.p-Vector2(0,18)-g.lantern_at(f)).angle()
		for n in range(1,14):
			var later = lerpf(g.origin,PI-g.origin,smoothstep(0,1,float(g.active+n)/g.beat.active))
			if (later-to)*(g.ray-to)<=0 or absf(later-to)<0.09:
				out.append({"key":"beam%d" % (f.time-g.active),"eta":n,"color":"blue","id":"beam"})
				break
	if g.id=="storm":
		var dist = (f.p-Vector2(0,18)).distance_to(g.pos-Vector2(0,30))-11
		var eta = g.warn+(dist-(g.ring if not g.warn else 0.0))/g.beat.speed
		if eta>=0:
			out.append({"key":"storm%d" % roundi((f.time+eta)/12),"eta":eta,"color":"purple","id":"storm"})
	out.append_array(g.omens(f))
	for shot in g.shots:
		if shot.get("mine",false):
			continue
		for n in range(1,sight+1):
			if Rect2(shot.rect.position+shot.velocity*n,shot.rect.size).intersects(body):
				out.append({"key":"shot%d" % shot.get_or_add("tag",rng.randi()),"eta":n,"color":"jump" if shot.data.color=="purple" else shot.data.color,"id":"shot"})
				break
	for item in g.zones:
		if item.data.color!="green" and not item.has("drop") and item.rect.grow_individual(3,0,3,0).intersects(body) and item.warn<=(34 if item.data.color=="purple" else sight_zone):
			out.append({"key":"zone%d" % item.get_or_add("tag",rng.randi()),"eta":item.warn,"color":"jump" if item.data.color=="purple" else "blue","id":"zone"})
	out.sort_custom(func(x,y): return x.eta<y.eta)
	return out

# Nearest x that no ground hazard covers; also pulls out of the vortex.
func refuge(f):
	var g = f.boss
	var bait = g.lure(f)
	if bait!=null: return bait if absf(bait-f.p.x)>4 else null
	if g.id=="drain":
		return f.p.x+(120 if f.p.x>=f.b.x else -120)
	var bad = []
	for item in g.zones:
		if item.data.color=="green" or item.has("drop") or item.warn:
			bad.append(Vector2(item.rect.position.x-13,item.rect.end.x+13))
	var ok = func(x): return not bad.any(func(r): return x>r.x and x<r.y)
	if ok.call(f.p.x):
		return null
	for d in range(4,240,4):
		for side in [1,-1]:
			var x = f.p.x+d*side
			if x>12 and x<f.cfg.arena-12 and ok.call(x):
				return x
	return null

# Ticks until a bullet lands if the player walks left, stays, or walks right.
func walk_time(f,dir):
	var body = f.body(f.p,f.cfg).grow(2)
	for n in range(1,26):
		var here = Rect2(Vector2(clampf(body.position.x+dir*2.25*n,0,f.cfg.arena-body.size.x),body.position.y),body.size)
		for shot in f.boss.shots:
			if not shot.get("mine",false) and Rect2(shot.rect.position+shot.velocity*n,shot.rect.size).intersects(here):
				return n
	return 26

# How this player means to answer a warning.
func plan(slot,_d,_danger):
	return {"lead":(3 if slot in [1,4] else 5)+rng.randi_range(-spread,spread),"miss":rng.randf()<slip}

func noticed(_f,list): return list
# Too deep in a swing to answer at all.
func stuck(_f): return false
func may_attack(_f,_danger): return true
# The archer runs back and forth past the middle distance; below zero means closing in.
var lane := 1
func archer_range(f,distance):
	var edge = f.p.x<34 or f.p.x>f.cfg.arena-34
	if distance>150 or edge and distance>60: lane = -1
	elif distance<(30 if f.boss.stun or left(f.boss)>30 else 52): lane = 1
	return -1 if lane<0 else 999

# String held while running, drawn in the rests, loosed before an answer is due.
func archer(a,_distance,busy,held):
	var f = a.f
	var w = f.weapon
	if f.time-f.roll_at==1: a.pending.light = true
	if w.charging:
		if not busy and w.drawn(f)<1: held.held = true
	elif not f.boss.intro and not f.boss.roar and f.time>=next: held.repeat_light = true

# Ticks the boss will still rest, as far as this player can tell.
func left(g): return g.gap

func drive(a,slot):
	var f = a.f
	var w = f.weapon
	var g = f.boss
	var held = {}
	f.aim = f.b
	var room = g.cfg.get("near",g.cfg.width)/2-22.5
	var distance = absf(f.b.x-f.p.x)-room
	var toward = "right" if f.b.x>=f.p.x else "left"
	var away = "left" if toward=="right" else "right"
	var target = 65 if slot==3 else 50 if slot==4 else 78 if slot==5 else 26 if slot==6 else 34 if slot==7 else 28 if slot==8 else 36
	if slot==3: target = archer_range(f,distance)
	var danger = noticed(f,threats(f))
	var busy = false
	for d in danger:
		if not seen.has(d.key):
			seen[d.key] = plan(slot,d,danger)
		var how = seen[d.key]
		if how.has("done"):
			continue
		if d.eta<=how.lead+12:
			busy = true
		if how.miss or d.eta>how.lead+(5 if d.color=="jump" else 0):
			continue
		if stuck(f):
			break
		if slot==4 and w.charging and d.color=="purple":
			a.pending.jump = true
			break
		how.done = true
		if d.color=="jump":
			a.pending.jump = true
		elif d.color=="purple" or (slot==2 and d.id not in ["shot","zone"] and not how.get("block",false)) or f.time-f.roll_at<f.cfg.roll:
			if d.id=="rush" and distance>80:
				a.pending.jump = true
			else:
				a.pending.dodge = true
				held[toward] = true
		else:
			a.pending.parry = true
		break
	var safe = refuge(f)
	if safe!=null:
		held.clear()
		held["right" if safe>f.p.x else "left"] = true
		if g.id=="drain" and g.warn==0 and distance<40 and f.time>=hold_until:
			hold_until = f.time+26
			a.pending.dodge = true
	elif distance>target+3 or f.face*(f.b.x-f.p.x)<0:
		held[toward] = true
	elif slot==3: held[toward if target<0 else away] = true
	if safe==null and f.boss.shots and not w.move and not g.stun and not a.pending.has("dodge"):
		var best = walk_time(f,0)
		if best<22:
			var go = 0
			for dir in [-1,1]:
				var time = walk_time(f,dir)
				if time>best+2:
					best = time
					go = dir
			if go:
				held.erase("left")
				held.erase("right")
				held["right" if go>0 else "left"] = true
	if slot==2 and f.time<w.boost_until:
		a.pending.light = true
	if slot==3: archer(a,distance,busy,held)
	if w.charging and ((slot==1 and f.time-w.charge_at<w.config.charge[2] and not busy and not (g.warn and g.warn<14) and not g.stun)):
		held.held = true
	if slot==8 and w.charging:
		# One more hit buys the next stage: jab without letting the charge go.
		var nearly = w.level<3 and int(w.energy)%int(w.config.cell)>=w.config.cell-w.config.heat and distance<44 and f.grounded
		if (not busy or not w.level) and (w.level<w.limit() and (w.level<3 or g.stun or left(g)>30) or w.level==w.limit() and nearly):
			held.held = true
			if w.level==w.limit() and not a.freeze: a.pending.light = true
	if slot==4: held.merge(greatsword(a,distance,busy))
	if slot==5 and w.hook=="boss": held.merge({"held":f.time>=w.bind_ready} if w.press_at else {})
	if slot==7 and (w.move in w.NEXT or w.linked): a.pending.heavy = true
	if slot==6:
		if w.charging and not busy and f.time-w.charge_at<w.config.charge: held.held = true
		if f.time<w.counter_until: a.pending.heavy = true
	var body_top = f.b.y-g.cfg.height
	var above = f.b.y<f.p.y-f.cfg.height+4
	if above and slot!=3 and distance<60 and not busy and safe==null and not w.charging and not w.move:
		if f.grounded or (f.extra and f.vy>-60):
			a.pending.jump = true
	if g.id=="stance" and not g.warn and slot!=1:
		return held
	if g.intro or g.roar or f.time<next or a.freeze or w.charging or (w.move and not (slot==3 and w.nimble())):
		return held
	if not may_attack(f,danger):
		return held
	next = f.time+rng.randi_range(3,7)
	if f.hp<=f.max_hp-35 and f.potions and not busy and (left(g)>20 or g.stun):
		a.pending.potion = true
		return held
	var windup = [8,14,5,5,8,7,4,6,5][slot]
	if not danger.is_empty() and danger[0].eta<=windup+(24 if danger[0].color=="jump" else 7):
		return held
	if f.build and distance<110:
		for k in 2:
			if f.build.elements[k] and f.time>=f.cast.ready[k]: a.pending["element"+str(k+1)] = true
	var unlocked = not f.build or f.build.active>=0
	var level = not above and f.p.y>body_top
	match slot:
		0:
			if unlocked and w.energy==3 and distance<110 and level:
				a.pending.skill = true
			elif level and w.chain==2 and distance<55 and (g.stun or left(g)>24):
				a.pending.heavy = true
			elif level and (distance<65 or f.time<w.counter_until):
				a.pending.light = true
		1:
			if unlocked and f.time>=w.ready_at and distance<150 and f.b.y>=f.cfg.floor and f.grounded:
				a.pending.skill = true
			elif distance<78 and level:
				if f.grounded and (w.energy==w.config.capacity or (w.chain==2 and (g.stun or left(g)>30)) or f.time<w.boost_until or left(g)>70):
					a.pending.heavy = true
					held.held = true
				else:
					a.pending.light = true
		2:
			if f.time<w.boost_until:
				a.pending.light = true
			elif unlocked and distance<145 and level and f.time>=w.ready_at and w.energy==100:
				a.pending.skill = true
			elif distance<58 and level:
				a.pending["heavy" if w.chain==3 and (g.stun or left(g)>48) else "light"] = true
		3:
			if unlocked and f.time>=w.ready_at and (not g.warn or g.warn>30):
				a.pending.skill = true
			elif w.move: pass
			elif f.time<f.hush_until: pass
			elif f.time<w.boost_until or w.gap(f)<=w.config.kick_near and f.grounded and (g.stun or left(g)>12 or rng.randf()<0.4):
				a.pending.heavy = true
			elif f.grounded and f.time-f.roll_at<f.cfg.roll+14 and rng.randf()<0.6: a.pending.heavy = true
			elif (g.stun or left(g)>24 or w.gale()) and rng.randf()<0.45:
				a.pending.heavy = true
				held.held = not w.gale()
			elif not busy and f.grounded and rng.randf()<0.22: a.pending.jump = true
	if slot==4 and level and f.grounded:
		if unlocked and f.time>=w.ready_at and distance<110 and w.config.skills[maxi(0,f.build.active if f.build else 0)]!="unleash":
			a.pending.skill = true
		elif distance<95:
			a.pending.heavy = true
			held.held = true
	if slot==6:
		if f.time-f.perfect_at<w.config.after_parry: a.pending.heavy = true
		elif w.lifted and not f.grounded: a.pending.light = true
		elif level and distance<56:
			if unlocked and f.time>=w.ready_at: a.pending.skill = true
			elif w.chain==4 or (g.stun and w.chain==0 and f.grounded):
				a.pending.heavy = true
				held.held = true
			else: a.pending.light = true
	if slot==7:
		if f.time-f.perfect_at<w.config.after_parry: a.pending.light = true
		elif not f.grounded: a.pending.light = true
		elif distance<65 and w.chain>=2:
			held.down = true
			a.pending.light = true
		elif level and unlocked and f.time>=w.ready_at and distance<60 and w.accepts(f.build.active if f.build else 0): a.pending.skill = true
		elif distance<65 or w.stance==2 and distance<80: a.pending.light = true
	if slot==8 and (level or not f.grounded):
		if not f.grounded and above and not w.bounced and f.vy>=0:
			a.pending.heavy = true
		elif not f.grounded and distance<50 and f.vy>0: a.pending.light = true
		elif f.time<=w.resume_until:
			a.pending.heavy = true
			held.held = true
		elif unlocked and f.time>=w.ready_at and distance<66: a.pending.skill = true
		elif f.time-f.roll_at<f.cfg.roll+w.config.after_roll and distance<75: a.pending.light = true
		elif f.grounded and distance<22 and not w.chain and not w.cells(): a.pending.heavy = true
		elif w.cells()>=2 or w.cells() and (g.stun or left(g)>20 or w.surging()):
			a.pending.heavy = true
			held.held = true
		elif distance<100: a.pending.light = true
	if slot==5 and level:
		if w.hook=="boss": a.pending.heavy = true
		elif unlocked and f.time>=w.ready_at and distance<110: a.pending.skill = true
		elif w.hook=="" and f.time>=w.land_until and distance<140 and (distance>95 or f.time>=w.bind_ready or g.stun): a.pending.heavy = true
		elif distance<105: a.pending.light = true
	if slot==3 and not a.pending.has("heavy") and level and not busy:
		held.repeat_light = true
	return held

# Holds every charge to the top, joins the next one, and closes gaps with the shoulder charge.
func greatsword(a,distance,busy):
	var w = a.f.weapon
	if w.charging:
		var ready = a.f.time-w.charge_at>=w.config.charge[2]
		if ready and distance>72 and not busy: a.pending.dodge = true
		return {} if ready and distance<=80 else {"held":true}
	if w.move in w.JOINS and not a.pending.has("parry") and not a.pending.has("dodge"):
		a.pending.heavy = true
		return {"held":true}
	return {}

extends SceneTree
const Loadout = preload("res://loadout.gd")
const Arena = preload("res://arena.gd")
const Training = preload("res://training.gd")

func trial(slot,sample,dummy):
	seed(8000+sample)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4000+sample
	Loadout.slot = slot
	var a = Training.new() if dummy else Arena.new()
	if not dummy:
		a.f = a.Fight.new(Loadout.equipped())
	var f = a.f
	var w = f.weapon
	var g = f.boss
	var respond = 0
	var response = ""
	var deadline = 3600 if dummy else 10800
	var target = 65 if slot==3 else 36
	if dummy:
		f.p.x = f.b.x-target
	var next = 0
	while not a.result and a.elapsed<deadline:
		var held = {}
		f.aim = f.b
		var distance = absf(f.b.x-f.p.x)
		var toward = "right" if f.b.x>=f.p.x else "left"
		if distance>target+3 or f.face*(f.b.x-f.p.x)<0:
			held[toward] = true
		if g.warn and g.warn==g.duration:
			response = "parry" if g.beat.parry and slot!=2 else "dodge"
			var lead = 3 if slot==1 and response=="parry" else 5
			respond = f.time+g.warn-lead+rng.randi_range(-2,2)
			if g.id=="fan" or (g.id=="rush" and distance>80):
				response = "jump"
				respond -= 5
		if slot==2 and f.time<w.boost_until:
			a.pending.light = true
		if slot==3 and g.warn and g.beat.parry and g.id!="fan" and not g.area.intersects(f.body(f.p,f.cfg)):
			response = ""
		if slot==3 and g.warn>16 and not w.charging and not w.energy and f.time>=w.boost_until and not w.move:
			held.repeat_light = true
		if g.warn and f.time>=respond and response:
			a.pending[response] = true
			if response=="dodge":
				held[toward] = true
			response = ""
		if w.charging:
			if slot==3 or (slot==1 and f.time-w.charge_at<w.config.charge[2] and not g.warn and not g.stun):
				held.held = true
		if slot==3 and f.time<w.boost_until and not w.move and (not g.warn or g.warn>14):
			a.pending.heavy = true
		if slot==3 and f.time-f.roll_at==1:
			a.pending.light = true
		if not g.intro and not g.roar and f.time>=next and not a.freeze:
			next = f.time+(1 if dummy else rng.randi_range(6,10))
			if w.charging or w.move:
				a.advance_frame(held)
				continue
			if f.hp<=65 and f.potions and (g.gap or g.stun):
				a.pending.potion = true
			elif not g.warn or g.warn>[23,21,16,16][slot]:
				match slot:
					0:
						if w.chain==2 and (g.stun or g.gap>24 or dummy):
							a.pending.heavy = true
						elif w.energy==3 and distance<110:
							a.pending.skill = true
						elif distance<65 or f.time<w.counter_until:
							a.pending.light = true
					1:
						if f.time>=w.ready_at and distance<150 and f.b.y==f.cfg.floor:
							a.pending.skill = true
						elif distance<78:
							if w.energy==w.config.capacity or (w.chain==2 and g.stun) or f.time<w.boost_until:
								a.pending.heavy = true
								held.held = true
							else:
								a.pending.light = true
					2:
						if f.time<w.boost_until:
							a.pending.light = true
						elif distance<145 and f.time>=w.ready_at and w.energy==100:
							a.pending.skill = true
						elif distance<58 or f.time<w.boost_until:
							if w.chain==3 and (g.stun or g.gap>48):
								a.pending.heavy = true
							else:
								a.pending.light = true
					3:
						if f.time>=w.ready_at and (not g.warn or g.warn>30):
							a.pending.skill = true
						elif w.energy or f.time<w.boost_until or (not g.warn and distance>=60):
							a.pending.heavy = true
							held.held = true
						else:
							a.pending.light = true
		a.advance_frame(held)
	var row = [a.total*60/a.elapsed,a.elapsed/60.0,int(g.hp<=0)]
	a.free()
	return row

func _init():
	var count = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 40
	var practice = []
	var combat = []
	for slot in 4:
		var dummy = trial(slot,0,true)
		var dmg = 0.0
		var seconds = 0.0
		var wins = 0
		for i in count:
			var row = trial(slot,i,false)
			dmg += row[0]
			seconds += row[1]
			wins += row[2]
		practice.append(dummy[0])
		combat.append(dmg/count)
		print("balance ",Loadout.NAMES[slot]," dummy=%.3f Garon=%.3f seconds=%.2f wins=%d/%d" % [dummy[0],dmg/count,seconds/count,wins,count])
	for series in [practice,combat]:
		print("spread %.2f%%" % ((series.max()/series.min()-1)*100))
	quit(1 if practice.max()>practice.min()*1.10 or combat.max()>combat.min()*1.10 else 0)

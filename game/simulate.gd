extends SceneTree

const Arena = preload("res://arena.gd")
const RUNS = 40
var rng := RandomNumberGenerator.new()

func trial(level, sample):
	seed(8300 + sample * 10 + level)
	rng.seed = 4200 + sample * 10 + level
	var a = Arena.new()
	var f = a.f
	var g = f.boss
	var next_attack := 0
	var next_guard := -1
	var response := ""
	var previous_warn := 0
	var miss = [0.32,0.25,0.19,0.15,0.11,0.05][level]
	var spread = [10,9,8,7,6,4][level]
	while a.result == "" and a.elapsed < 14400:
		var held := {}
		var distance = absf(f.b.x-f.p.x)
		if g.warn > previous_warn:
			# Read the windup, then anticipate impact with timing jitter.
			var reaction = rng.randi_range(12,18) if level == 5 else rng.randi_range(15,24)
			var lead = 5 + rng.randi_range(-spread,spread)
			response = "parry" if g.beat.color == "red" else "dodge"
			if g.id == "fan" or (g.id == "rush" and distance > 97.5):
				response = "jump"
				lead += 6
			if rng.randf() < miss:
				response = ""
			next_guard = f.time + maxi(reaction,g.warn-lead)
		previous_warn = g.warn
		if f.time >= next_guard and next_guard >= 0 and response != "":
			a.pending[response] = true
			next_guard = -1
		if distance > 34.5 or f.face * (f.b.x-f.p.x) < 0:
			held["right" if f.b.x > f.p.x else "left"] = true
		if not g.intro and a.elapsed >= next_attack:
			next_attack = a.elapsed + rng.randi_range(6,10) + (5-level)
			if f.hp <= 65 and f.potions and (g.gap or g.stun or g.roar):
				a.pending.potion = true
			elif not g.roar and (not g.warn or g.warn > 22):
				if f.weapon.energy == 3 and distance < 99:
					a.pending.skill = true
				elif distance < 60 or f.weapon.counter_until > f.time:
					a.pending.light = true
		a.advance_frame(held)
	var won = f.boss.hp <= 0
	var seconds = a.elapsed / 60.0
	if level == 5:
		print("expert ",sample," ",a.result," %.2fs avg=%.2f last10=%.2f hits=%d parries=%d dodges=%d" % [seconds,(g.cfg.hp-g.hp)/seconds,a.recent/10,f.hits,f.parries,f.dodges])
	a.free()
	return seconds if won else 0.0

func _init():
	var cleared := {}
	for level in range(6):
		var times := []
		for sample in range(RUNS):
			var seconds = trial(level,sample)
			if seconds:
				times.append(seconds)
				if level < 5:
					cleared[sample] = true
		times.sort()
		var mid = floori(times.size()/2.0)
		var median = (times[mid]+times[floori((times.size()-1)/2.0)])/2 if times else 0
		var mean = times.reduce(func(x,y): return x+y,0.0)/maxi(times.size(),1)
		print("level=%d wins=%d/%d cumulative=%s median=%.2f mean=%.2f" % [
			level,times.size(),RUNS,str(cleared.size()) if level<5 else "-",median,mean])
	quit()

extends SceneTree
# Tower floors against a person-like player whose strength is exactly what the floor asks for: -- <runs> <from> <to> [weapon]

const Loadout = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Tower = preload("res://tower.gd")
const Arena = preload("res://arena.gd")
const Human = preload("res://pilot_human.gd")

# The recommended kit of the difficulty, grown evenly to the strength wanted.
func kit(want,level,arm):
	var out = P.recommended(level,arm).duplicate()
	var low = 0.5
	var high = 2.0
	var now = out
	for i in 20:
		var x = (low+high)/2
		now = out.duplicate()
		now.attack *= x
		now.defense *= sqrt(x)
		if P.strength(now)<want: low = x
		else: high = x
	return now

func climb(n,slot,sample):
	seed(9000+sample)
	Loadout.slot = slot
	Loadout.carry = {}
	var floor_ = Tower.floor_of(n)
	var hp = 0.0
	var potions = 0
	var seconds = 0.0
	for which in floor_.bosses.size():
		Loadout.enter(n,which)
		var a = Arena.new()
		a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
		a.f.outfit(kit(floor_.want,floor_.level,P.G.weapons.keys()[slot]))
		Loadout.trained().apply(a.f)
		if which:
			a.f.hp = minf(a.f.max_hp,hp+a.f.max_hp*Tower.D.rest)
			a.f.potions = potions
		var pilot = Human.new(sample+which*50)
		while not a.result and a.elapsed<21600: a.advance_frame(pilot.drive(a,slot))
		var left = a.f.boss.hp/a.f.boss.cfg.hp
		hp = a.f.hp
		potions = a.f.potions
		seconds += a.elapsed/60.0
		a.free()
		if left>0: return [0,seconds,(left+floor_.bosses.size()-1-which)/floor_.bosses.size()]
	return [1,seconds,0.0]

func _init():
	var args = Array(OS.get_cmdline_user_args()).map(func(x): return int(x))
	for n in range(args[1],args[2]+1):
		var floor_ = Tower.floor_of(n)
		var sum = [0,0.0,0.0]
		var tries = 0
		for slot in ([args[3]] if args.size()>3 else range(9)):
			for i in args[0]:
				var row = climb(n,slot,i)
				tries += 1
				for k in 3: sum[k] += row[k]
		print("%02d | %s %s | want %d | %d/%d = %d%% | %.0fs | left %.0f%% | %s" % [n,"+".join(floor_.bosses),floor_.level,floor_.want,sum[0],tries,100*sum[0]/tries,sum[1]/tries,100*sum[2]/tries,floor_.curses])
	quit()

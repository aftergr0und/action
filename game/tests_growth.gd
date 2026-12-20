extends SceneTree
# Weapon skills: every one of the sixteen starts, hits and ends.

const L = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
var checks = 0
var failures = 0

func check(ok,what):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",what)

func skills():
	for slot in 4:
		for active in 4:
			var name = str([slot,active])
			var f = Fight.new(L.TYPES[slot].new())
			var build = preload("res://build.gd").new()
			build.slot = slot
			build.apply(f)
			f.boss.intro = 0
			f.boss.gap = 9999
			f.p.x = f.b.x-60
			f.aim = f.b
			f.weapon.energy = f.weapon.config.capacity
			f.step({"skill":true})
			check(not f.weapon.move and f.cast.id<0,"locked skill "+name)
			build.ranks[active] = 1
			build.active = active
			if slot==0 and active==2:
				# Dives from a jump only.
				f.step({"jump":true})
				for tick in 10: f.step()
			f.step({"skill":true})
			check(f.weapon.move or f.cast.id>=0,"starts "+name)
			for tick in 260: f.step()
			check(f.boss.hp<f.boss.cfg.hp,"hits "+name)
			check(f.cast.id<0 and f.weapon.move=="","ends "+name)

func _init():
	skills()
	print("Growth checks = %d failures = %d" % [checks,failures])
	quit(failures)

extends SceneTree
# Paired trials with identical equipment, build and pattern seed across the five elements.
const A = preload("res://arena.gd")
const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	L.level = 1
	L.boss = 0
	for slot in 4:
		L.slot = slot
		for element in 5:
			var time = 0
			var wins = 0
			for sample in 10:
				var a = A.new()
				a.f = a.Fight.new(L.equipped(),L.enemy())
				var f = a.f
				f.outfit(P.recommended(L.level_id(),P.G.weapons.keys()[slot]))
				var r = preload("res://run.gd").new()
				r.slot = slot
				r.level = 16
				r.points = 35
				for i in [0,4,5,6,7]:
					r.learn(i)
					r.learn(i)
				r.offer = [element,2]
				r.accept(0)
				r.invest(element,0,0)
				r.invest(element,1,0)
				r.apply(f)
				f.hp = f.max_hp
				var pilot = Pilot.new(sample)
				seed(9000+sample)
				while not a.result and a.elapsed<14400:
					var held = pilot.drive(a,slot)
					held.element1 = true
					a.advance_frame(held)
				if f.boss.hp<=0:
					wins += 1
					time += a.elapsed
				a.free()
			print("%d,%d,%d,%.2f" % [slot,element,wins,time/60.0/maxi(1,wins)])
	quit()

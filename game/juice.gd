extends SceneTree
# How hard the screen works during real fights: -- [seconds]. Per weapon: share of time frozen, full-screen flashes, shake.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Arena = preload("res://arena.gd")
const Pilot = preload("res://pilot.gd")

func _init():
	var args = OS.get_cmdline_user_args()
	var ticks = int(args[0] if args else 60)*60
	print("weapon | frozen % | longest stop | stops/min | inverts/min | most flashes in 1 s | shaking % | px travelled/s by shake | hits/min")
	for slot in L.TYPES.size():
		var sum = [0,0,0,0,0,0,0.0,0,0]
		for boss in [0,2,6]:
			seed(40+boss)
			L.slot = slot
			L.boss = boss
			L.level = 1
			var a = Arena.new()
			a.f = a.Fight.new(L.equipped(),L.enemy())
			a.f.outfit(P.recommended(P.G.levels[1],P.G.weapons.keys()[slot]))
			L.trained().apply(a.f)
			a.f.boss.intro = 1
			var pilot = Pilot.new(1,0.05)
			var was = Vector2.ZERO
			var stop = 0
			var flashes = []
			var lit = false
			for i in ticks:
				a.f.hp = a.f.max_hp
				a.f.boss.hp = maxf(a.f.boss.hp,a.f.boss.cfg.hp*0.3)
				var frozen = a.freeze>0
				a.advance_frame(pilot.drive(a,slot))
				sum[0] += int(frozen)
				stop = stop+1 if frozen else 0
				sum[1] = maxi(sum[1],stop)
				sum[2] += int(stop==1)
				var now = a.invert>0
				if now and not lit:
					sum[3] += 1
					flashes.append(i)
				lit = now
				sum[4] = maxi(sum[4],flashes.filter(func(t): return i-t<60).size())
				var at = a.shake_offset()
				sum[5] += int(a.shake>0)
				sum[6] += at.distance_to(was)
				was = at
				sum[8] += int("strike" in a.f.events and not frozen)
			a.free()
		var t = ticks*3.0
		print("%s | %.1f | %d | %.0f | %.1f | %d | %.0f | %.0f | %.0f" % [L.NAMES[slot],100*sum[0]/t,sum[1],sum[2]*3600/t,sum[3]*3600/t,sum[4],100*sum[5]/t,sum[6]*60/t,sum[8]*3600/t])
	quit()

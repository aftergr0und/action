extends SceneTree
# Every weapon against every boss and difficulty: -- <runs> [boss] [level] [share of warnings missed; -1 = plays like a person]

const Loadout = preload("res://loadout.gd")
const Profile = preload("res://profile.gd")
const Arena = preload("res://arena.gd")
const Pilot = preload("res://pilot.gd")
const Human = preload("res://pilot_human.gd")

var dealt := 0.0
var charged := 0.0
var switches := 0
var usage := [0,0,0]
var wounds := {}
var runs_ := 1
# Flow: damage dealt to an open boss, hits taken mid-swing, and how long rests last, in thirds of a second.
var opened := 0.0
var greedy := 0
var rests := {}
# Per stage: ticks, damage taken, damage dealt.
var stages := []

func trial(slot,boss,level,sample,error):
	seed(8000+sample)
	Loadout.slot = slot
	Loadout.boss = boss
	Loadout.level = level
	var a = Arena.new()
	a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
	a.f.outfit(Profile.recommended(Profile.G.levels[level],Profile.G.weapons.keys()[slot]))
	Loadout.trained().apply(a.f)
	var hp = a.f.boss.hp
	var pilot = Human.new(sample) if error<0 else Pilot.new(sample,error)
	if error<0:
		pilot.use_gimmicks = OS.get_cmdline_user_args().has("g1")
		# "masher" never waits for an opening, to see what that costs.
		pilot.masher = OS.get_cmdline_user_args().has("masher")
	var travel = 0.0
	var still = 0
	var lived = 0
	var rest = 0
	while not a.result and a.elapsed<21600:
		var held = pilot.drive(a,slot)
		var at = a.f.p
		var then = a.f.time
		var stance = a.f.weapon.stance if slot==7 else -1
		var g = a.f.boss
		var open = g.stun>0 or g.reel>0 or g.winded
		var before = g.hp
		var health = a.f.hp
		var at_stage = g.stage() if g.has_method("stage") else 0
		var hurt = a.f.hits
		var swinging = a.f.weapon.move!="" or a.f.weapon.charging
		a.advance_frame(held)
		if open: opened += before-g.hp
		if then!=a.f.time and not g.roar:
			stages[at_stage][0] += 1
			stages[at_stage][1] += maxf(0,health-a.f.hp)
			stages[at_stage][2] += maxf(0,before-g.hp)
		if swinging: greedy += a.f.hits-hurt
		if then!=a.f.time:
			if g.gap or g.stun: rest += 1
			elif rest:
				rests[rest/20] = rests.get(rest/20,0)+1
				rest = 0
		if slot==7 and then!=a.f.time and not a.f.boss.intro and not a.f.boss.roar:
			usage[a.f.weapon.stance] += 1
			if stance!=a.f.weapon.stance: switches += 1
		travel += at.distance_to(a.f.p)
		# Hit stops and entrances are nobody's choice.
		if a.f.time!=then and not a.f.boss.roar:
			lived += 1
			still += int(at==a.f.p)
	var row = [int(a.f.boss.hp<=0),a.elapsed/60.0,a.f.hits,a.f.parries,a.f.dodges,a.f.best_combo,a.f.boss.hp/a.f.boss.cfg.hp,travel*60/a.elapsed,float(still)/lived]
	for key in a.f.taken:
		wounds[key] = wounds.get(key,0)+a.f.taken[key]/runs_
	dealt += hp-a.f.boss.hp
	charged += a.f.charged_damage
	a.free()
	return row

func _init():
	var args = OS.get_cmdline_user_args()
	var runs = int(args[0]) if args else 6
	var started = Time.get_ticks_msec()
	for boss in Loadout.BOSSES.size():
		if args.size()>1 and int(args[1])>=0 and int(args[1])!=boss:
			continue
		for level in Profile.G.levels.size():
			if args.size()>2 and int(args[2])>=0 and int(args[2])!=level:
				continue
			for slot in (range(4) if args.size()<5 else [int(args[4])] if int(args[4])>=0 else range(Loadout.TYPES.size())):
				dealt = 0
				charged = 0
				switches = 0
				usage.fill(0)
				wounds.clear()
				opened = 0.0
				greedy = 0
				rests.clear()
				stages = range(4).map(func(_i): return [0,0.0,0.0])
				runs_ = runs
				var sum = [0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
				for i in runs:
					var row = trial(slot,boss,level,i,float(args[3]) if args.size()>3 else 0.05)
					for k in row.size():
						sum[k] += row[k]
				print("%s | %s | %s | %d/%d | %.0fs | hit %.1f | parry %.1f | dodge %.1f | combo %.0f | left %.0f%% | %.0f px/s | still %.0f%%" % [Loadout.BOSS_NAMES[boss],Loadout.LEVEL_NAMES[level],Loadout.NAMES[slot],sum[0],runs,sum[1]/runs,sum[2]/runs,sum[3]/runs,sum[4]/runs,sum[5]/runs,100*sum[6]/runs,sum[7]/runs,100*sum[8]/runs]," | ",JSON.stringify(wounds.keys().reduce(func(d,k): d[k]=roundi(wounds[k]); return d,{})))
				var keys = rests.keys()
				keys.sort()
				print("flow | open damage %.0f%% | hit mid-swing %.0f%% | rests per third of a second " % [100*opened/dealt,100*greedy/maxf(1,sum[2])],keys.map(func(k): return "%d:%d" % [k,rests[k]]))
				print("stage | "," | ".join(stages.map(func(x): return "%d %d %d" % x)))
				if slot==8: print("W2 ",charged," / ",dealt)
				if slot==7: print("W1 ",switches," ",usage)
	print("took %.0fs" % ((Time.get_ticks_msec()-started)/1000.0))
	quit()

extends "res://sweep_school.gd"
# What the links are worth: every school without links, with a player who only stumbles on them, and with one who
# goes for them. -- <runs> <weapon> <boss> <level> [mastery]

const Knows = preload("res://pilot_links.gd")
var mode := 0

func trial(slot,index,sample,mastery):
	seed(7000+sample)
	Loadout.slot = slot
	var type = P.G.weapons.keys()[slot]
	var a = Arena.new()
	a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
	a.f.outfit(P.recommended(P.G.levels[Loadout.level],type))
	var build = Loadout.trained()
	if index>=0: build.school = School.new(type,index,mastery)
	build.apply(a.f)
	var known = a.f.weapon.links.known
	if mode==0: known.clear()
	var pilot = (Knows if mode==2 else Pilot).new(sample)
	if index>=0: pilot.habit = type+" "+School.D[type][index].id
	var hp = a.f.boss.hp
	var used = 0
	while not a.result and a.elapsed<14400:
		var was = a.f.weapon.move
		a.advance_frame(pilot.drive(a,slot))
		used += int(a.f.weapon.move!=was and known.has(a.f.weapon.move))
	var out = [int(a.f.boss.hp<=0),(hp-a.f.boss.hp)/a.elapsed*60,a.f.hits,used]
	a.free()
	return out

func _init():
	var args = OS.get_cmdline_user_args()
	var runs = int(args[0])
	var slot = int(args[1])
	Loadout.boss = int(args[2])
	Loadout.level = int(args[3])
	var type = P.G.weapons.keys()[slot]
	for index in range(-1,3):
		var line = "%-8s %-6s" % [type,School.D[type][index].name if index>=0 else "없음"]
		var base = 0.0
		for m in 3:
			mode = m
			var sum = [0,0.0,0.0,0.0]
			for i in runs:
				var row = trial(slot,index,i,int(args[4]) if args.size()>4 else 40)
				for k in 4: sum[k] += row[k]
			if not m: base = sum[1]
			line += " | win %2d dps %5.1f %+4.0f%% links %4.1f" % [sum[0],sum[1]/runs,100*(sum[1]/base-1),sum[3]/runs]
		print(line)
	quit()

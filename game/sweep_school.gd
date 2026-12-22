extends SceneTree
# Every school of a weapon against a person-like player: -- <runs> <weapon> <boss> <level> [mastery]

const Loadout = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Arena = preload("res://arena.gd")
const Pilot = preload("res://pilot_school.gd")
const School = preload("res://schools.gd")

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
	var pilot = Pilot.new(sample)
	if index>=0: pilot.habit = type+" "+School.D[type][index].id
	var hp = a.f.boss.hp
	var spent = 0
	while not a.result and a.elapsed<14400:
		a.advance_frame(pilot.drive(a,slot))
		if "school_spend" in a.f.events: spent += 1
	var out = [int(a.f.boss.hp<=0),(hp-a.f.boss.hp)/a.elapsed*60,a.f.hits,spent]
	a.free()
	return out

func _init():
	var args = OS.get_cmdline_user_args()
	var runs = int(args[0])
	var slot = int(args[1])
	Loadout.boss = int(args[2])
	Loadout.level = int(args[3])
	var base = 0.0
	for index in range(-1,3):
		var sum = [0,0.0,0.0,0.0]
		for i in runs:
			var row = trial(slot,index,i,int(args[4]) if args.size()>4 else 40)
			for k in 4: sum[k] += row[k]
		if index<0: base = sum[1]
		var type = P.G.weapons.keys()[slot]
		print("%s | %s | win %d/%d | dps %.1f = %+.0f%% | hit %.1f | spent %.1f" % [type,School.D[type][index].name if index>=0 else "없음",sum[0],runs,sum[1]/runs,100*(sum[1]/base-1),sum[2]/runs,sum[3]/runs])
	quit()

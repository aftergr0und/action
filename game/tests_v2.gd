extends SceneTree
# Anatomy, hit feel, combo and input rules added in V2.

const Pose = preload("res://poses.gd")
const Motion = preload("res://weapon_motion.gd")
const Equipment = preload("res://equipment.gd")
const Rig = preload("res://rig.gd")
var checks := 0
var failures := 0
var loose := []

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func body(rig,p,label,grounded=true):
	rig.bake(p,checks,0,false,false)
	check(rig.joints.size()==4,label+" has four limbs")
	for limb in rig.joints:
		var a = limb.a
		var b = limb.b
		var j = limb.j
		var bone = (rig.LEG if limb.leg else rig.ARM)*rig.scale_factor
		check(absf(a.distance_to(j)-bone)<1.5 and absf(j.distance_to(b)-bone)<1.5,label+" bone length "+str(limb))
		var side = (b-a).cross(j-a)
		check(side<=0.5 if limb.leg else side>=-0.5,label+(" knee bends forward" if limb.leg else " elbow bends back"))
		if limb.leg:
			check(b.y<=rig.ORIGIN.y-1 and j.y<=rig.ORIGIN.y,label+" leg above the floor")
	for side in [[1,9],[2,7]]:
		if p[side[1]+1]==0:
			var wanted = rig.point(p[side[1]],2)
			check(rig.joints[side[0]].b.distance_to(wanted)<=1.5,label+" planted foot moved "+str(rig.joints[side[0]].b-wanted)+str(p))
	if rig.grip.distance_to(rig.point(p[2],p[3]))>4:
		loose.append(label+str(rig.grip-rig.point(p[2],p[3])))
	if grounded:
		var low = rig.page.get_used_rect().end.y-rig.ORIGIN.y
		check(low<=3 and low>=-6,label+" feet on the floor "+str(low))

func anatomy():
	# A swing arrives within two frames, and a heavy head stays where it fell.
	for heft in 3:
		var ready = Pose.MOVES.j1[0]
		var strike = Pose.MOVES.j1[1]
		var hit = Pose.swing(Pose.REST,ready,strike,8,6,5,15,heft)
		check(absf(hit[4]-strike[4])<=absf(ready[4]-strike[4])*0.15,"the blade arrives in two frames")
		check(Pose.swing(Pose.REST,ready,strike,26,6,5,15,heft)[4]==Pose.REST[4],"back on guard")
	check(Pose.swing(Pose.REST,Pose.MOVES.j1[0],Pose.MOVES.j1[1],13,6,5,15,2).slice(0,9)==Pose.MOVES.j1[1].slice(0,9),"a hammer stays stuck")
	var katana = Rig.new()
	body(katana,Pose.REST,"rest")
	body(katana,Pose.GUARD,"guard")
	for id in Pose.MOVES:
		for p in Pose.MOVES[id]:
			body(katana,p,"katana "+id)
	for t in 8:
		body(katana,Pose.walk(t*4,true,Pose.REST),"run "+str(t))
	for id in Motion.READY:
		var rig = Equipment.new(id)
		var poses = [Motion.READY[id]]
		for t in 8:
			poses.append(Pose.walk(t*4,true,Motion.READY[id]))
		if id=="hammer":
			poses += Motion.LIFT
		for key in Motion.PAIRS:
			if id!="bow" and (key in ["h1","h2","drop","quake"])==(id=="hammer"):
				poses += Motion.PAIRS[key]
		if id=="bow":
			poses += Motion.SHOTS.values()
		for p in poses:
			body(rig,p,id+str(p),false)
	# Newer weapons keep their poses beside their code.
	for type in preload("res://loadout.gd").TYPES.slice(4):
		var all = type.get_script_constant_map()
		var rig = type.new().create_rig()
		var poses = all.get("LIFT",[])+[all.READY]
		for key in ["RAM","HANG","FLY","WEAVE"]:
			if all.has(key): poses.append(all[key])
		for pair in all.PAIRS.values(): poses += pair
		for t in 8: poses.append(Pose.walk(t*4,true,all.READY))
		for p in poses: body(rig,p,type.resource_path+str(p),false)
	var knight = Rig.new(true)
	body(knight,Pose.KNIGHT,"Garon rest")
	for t in 8:
		body(knight,Pose.walk(t*4,true,Pose.KNIGHT),"Garon walk")
	for id in Pose.BEATS:
		for p in Pose.BEATS[id]:
			body(knight,p,"Garon "+id,false)
	# Facing left mirrors the finished frame, so every joint keeps its order.
	for limb in knight.joints:
		var right = knight.world(Vector2(200,200),1,limb.j)-knight.world(Vector2(200,200),1,limb.a)
		var left = knight.world(Vector2(200,200),-1,limb.j)-knight.world(Vector2(200,200),-1,limb.a)
		check(right*Vector2(-1,1)==left,"whole body mirrors")

func arena(slot,distance=40):
	var a = preload("res://arena.gd").new()
	a.f = a.Fight.new(preload("res://loadout.gd").TYPES[slot].new())
	a.f.boss.intro = 0
	a.f.boss.gap = 9999
	a.f.b.x = a.f.p.x+distance
	return a

func until_hit(a,key,held={}):
	a.pending[key] = true
	for i in 120:
		a.advance_frame(held if i<a.get_meta("hold",0) else {})
		if a.hit_age==0:
			return true
	return false

func combo():
	var a = arena(0)
	var f = a.f
	for i in 9:
		f.strike(10,0)
	check(is_equal_approx(f.boss.cfg.hp-f.boss.hp,90) and f.combo==9,"no bonus before ten")
	f.strike(10,0)
	check(is_equal_approx(f.boss.cfg.hp-f.boss.hp,100.5) and "milestone" in f.events,"+5% at ten")
	for i in 15:
		f.strike(0,0)
	var hp = f.boss.hp
	f.strike(10,0)
	check(is_equal_approx(hp-f.boss.hp,11) and f.combo==26,"+10% at 25")
	for i in 24:
		f.strike(0,0)
	hp = f.boss.hp
	f.strike(10,0)
	check(is_equal_approx(hp-f.boss.hp,11.5),"+15% at 50")
	for i in 119:
		f.step()
	check(f.combo==51,"two seconds")
	f.step()
	check(f.combo==0 and f.best_combo==51,"combo expires")
	f.strike(1,0)
	f.receive(f.boss.cfg.beats.cut)
	check(f.combo==0,"hurt breaks combo")
	a.free()

func hitstop():
	var feel = JSON.parse_string(FileAccess.get_file_as_string("res://data/feel.json"))
	for slot in preload("res://loadout.gd").TYPES.size():
		var w = preload("res://loadout.gd").TYPES[slot].new()
		for id in w.config.moves:
			check(feel.stops.has(id),"hitstop entry "+id)
	var a = arena(0)
	check(until_hit(a,"light") and a.freeze==3 and a.nudge and not a.shake,"light hit")
	var time = a.f.time
	var life = a.effects.back().life
	for i in 3:
		a.advance_frame()
	check(a.f.time==time and a.effects.back().life==life-3,"fighters stop, sparks move")
	for i in 2:
		for n in 25:
			if not a.freeze and not a.f.weapon.move:
				break
			a.advance_frame()
		check(until_hit(a,"light"),"chain hit")
	check(a.freeze==5 and a.shake and a.shake_power==1,"third hit")
	a.free()
	a = arena(1)
	a.set_meta("hold",95)
	check(until_hit(a,"heavy",{"held":true}) and a.freeze==10 and a.shake_power==5,"full charge")
	a.free()
	a = arena(0)
	a.f.boss.meter = a.f.boss.limit-1
	a.f.weapon.start(a.f,"upper")
	for i in 20:
		a.advance_frame()
		if a.f.boss.stun:
			break
	check(a.freeze==14 and a.slow==30 and a.punch,"stagger")
	a.free()
	a = arena(0)
	a.f.boss.gap = 0
	a.f.boss.pattern = a.f.boss.cfg.patterns[3]
	for i in 80:
		a.advance_frame()
		if a.hurt:
			break
	check(a.freeze==6 and a.split and a.shake_power==5 and a.hurt==12,"big hit on the player")
	a.free()

func buffer():
	for early in [8,12]:
		var a = arena(0)
		var f = a.f
		f.step({"light":true})
		while f.weapon.move:
			var left = f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-f.weapon.age
			f.step({"light":true} if left==early else {})
		f.step()
		check((f.weapon.move=="j2")==(early==8),"buffer "+str(early))
		a.free()
	var a = arena(0)
	a.f.step({"light":true})
	a.f.step({"parry":true})
	for i in 20:
		a.f.step()
	check(a.f.guard<0 and a.f.miss_until==0,"parry is never delayed")
	a.free()

func leaving():
	var a = load("res://arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.f.boss.intro = 0
	current_scene = a
	Input.action_press("interact")
	a._physics_process(0)
	await process_frame
	await process_frame
	check(is_instance_valid(a) and current_scene==a,"E does nothing in a fight")
	Input.action_release("interact")
	await process_frame
	a.paused = true
	Input.action_press("interact")
	a._physics_process(0)
	Input.action_release("interact")
	await process_frame
	await process_frame
	check(current_scene!=a and current_scene.scene_file_path=="res://hub.tscn","E leaves from pause")

func run():
	anatomy()
	combo()
	hitstop()
	buffer()
	await leaving()
	print("grip clamped: ",loose)
	var rig = Equipment.new("hammer")
	var from = Time.get_ticks_usec()
	for i in 1000:
		rig.bake(Pose.walk(i,true,Motion.READY.hammer),i,0,false,false)
	var each = (Time.get_ticks_usec()-from)/1000.0
	print("bake %.0f us" % each)
	check(each<4000,"bake cost")
	print("V2 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("run")

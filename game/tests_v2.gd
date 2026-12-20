extends SceneTree
# Anatomy, hit feel, combo and input rules added in V2.

const Pose = preload("res://poses.gd")
const Motion = preload("res://weapon_motion.gd")
const Equipment = preload("res://equipment.gd")
const Rig = preload("res://rig.gd")
var checks := 0
var failures := 0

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
	if grounded:
		var low = rig.page.get_used_rect().end.y-rig.ORIGIN.y
		check(low<=3 and low>=-6,label+" feet on the floor "+str(low))

func anatomy():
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

func run():
	anatomy()
	print("V2 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("run")

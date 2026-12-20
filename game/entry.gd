extends "res://arena.gd"

const Loadout = preload("res://loadout.gd")
var selecting := true
var previews := []

func _ready():
	super()
	if get_tree().has_meta("retry"):
		get_tree().remove_meta("retry")
		selecting = false
		f = Fight.new(Loadout.equipped())
		return
	for type in Loadout.TYPES:
		var w = type.new()
		var rig = w.create_rig()
		var pose = preload("res://weapon_motion.gd").READY.get(w.config.get("id",""),Pose.REST)
		rig.bake(pose,0,0,false,false)
		previews.append(rig)

func _unhandled_key_input(event):
	if not selecting or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1,KEY_2,KEY_3,KEY_4: Loadout.slot = event.keycode-KEY_1
		KEY_A,KEY_LEFT: Loadout.slot = posmod(Loadout.slot-1,4)
		KEY_D,KEY_RIGHT: Loadout.slot = (Loadout.slot+1)%4
		KEY_T: get_tree().change_scene_to_file("res://training.tscn")
		KEY_ENTER,KEY_KP_ENTER:
			selecting = false
			f = Fight.new(Loadout.equipped())
			hero = null
		KEY_ESCAPE: get_tree().quit()
	queue_redraw()

func _physics_process(delta):
	if not selecting or result or not f.boss.intro:
		super(delta)

func _draw():
	if not selecting or result or not f.boss.intro:
		super()
		return
	filter.visible = false
	overlay.queue_redraw()
	tile(0,0,480,270,INK)
	for i in 4:
		var x = 12+i*115
		var chosen = i==Loadout.slot
		tile(x,51,109,112,GOLD if chosen else STONE)
		tile(x+2,53,105,108,Color("afc4d1") if chosen else Color("728098"))
		tile(x+2,136,105,25,SHADE)
		previews[i].paint(self,Vector2(x+47,128),1,Color.WHITE)

func foreground():
	if not selecting or result or not f.boss.intro:
		super()
		return
	label(14,29,"무기 선택",24,GOLD)
	label(311,27,"A / D    1   2   3   4",12)
	for i in 4:
		label(23+i*115,153,str(i+1)+"   "+Loadout.NAMES[i],12,GOLD if i==Loadout.slot else SILVER)
	label(17,187,Loadout.INFO[Loadout.slot],12,GOLD)
	label(17,211,"J 공격    K 강공격    L 기술    Q 방어    Shift 회피",12)
	label(17,249,"Enter   가론 전투          T   훈련 허수아비          Esc   종료",12,SILVER)

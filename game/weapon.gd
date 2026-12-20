extends RefCounted

var config: Dictionary
var energy := 0
var move := ""
var age := 0
var box := Rect2()
var charging := false
var stance_until := 0
var ready_at := 0
var hit_kind := ""
var tint := Color("89cdf8")

func input(_fight, _keys: Dictionary):
	pass

func tick(_fight):
	pass

func cancel():
	move = ""
	charging = false
	stance_until = 0
	box = Rect2()

func can_cancel():
	return move.is_empty()

func guarded(_fight, _perfect: bool, _automatic: bool):
	pass

func evaded(_fight):
	pass

func sheathed():
	return false

func create_rig():
	return preload("res://rig.gd").new()

func trail(canvas,pos,face):
	canvas.smear(pos,face,move,box.size.x)

func movement():
	return 1.0 if not move and not charging else 0.0

func gravity(_f):
	return 1.0

func roll_input(_f,_keys):
	pass

func hurt():
	cancel()

func invulnerable():
	return false

func pose(_f,_guarding,_moving):
	return []

func spin_angle(_f):
	return 0.0

func paint_extra(_canvas,_f):
	pass

extends RefCounted

var config: Dictionary
var energy := 0
var move := ""
var age := 0
var box := Rect2()
var charging := false
var stance_until := 0
var ready_at := 0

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

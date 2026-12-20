extends Node2D

const T = preload("res://telegraph.gd")
var tick := 0

func _physics_process(_delta):
	tick += 1
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,480,270), Color("2e222f"))
	var i := 0
	for kind in T.COLORS:
		var center = Vector2(80 + 160 * (i % 3), 72 + 126 * floori(i / 3.0))
		var size = Vector2(12,12) if kind in ["yellow","blue"] else Vector2(72,24)
		T.paint(self, kind, Rect2(center-size/2,size), 30, center-Vector2(0,20), tick)
		draw_string(preload("res://assets/fonts/Galmuri11.ttf"), center + Vector2(-36,30), kind, HORIZONTAL_ALIGNMENT_CENTER, 72, 12)
		i += 1

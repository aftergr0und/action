extends "res://arena.gd"

class Dummy extends "res://patterns.gd":
	func _init():
		super()
		intro = 0
		cfg.name = "훈련 허수아비"

	func armor(_f,_amount): return 1.0

	func tick(fight):
		if stun:
			super.tick(fight)
		else:
			update_shots(fight)

func _init():
	training = true
	f = Fight.new(preload("res://loadout.gd").equipped())
	f.boss = Dummy.new()
	f.b.x = f.cfg.arena*0.6

func draw_dummy():
	var at = f.b.round()
	var wood = Color.WHITE if blink else Color("966c6c")
	draw_set_transform(at,0)
	var y = -48 if not f.boss.stun else -34
	tile(-17,-5,34,6,INK)
	tile(-5,y-14,10,-y+12,INK)
	tile(-3,y-13,6,-y+9,wood)
	tile(-26,y,52,9,INK)
	tile(-25,y+1,50,6,wood)
	tile(-10,y-21,20,19,INK)
	tile(-8,y-19,16,15,wood)
	tile(-7,y-15,14,3,INK)
	for i in 4:
		draw_circle(Vector2(0,y+12),20-i*5,[INK,wood,SILVER,RUST][i])
	draw_set_transform(Vector2.ZERO)

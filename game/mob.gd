extends "res://patterns.gd"

var kind
func _init(stage,type,difficulty):
	super(difficulty)
	kind = stage*5+type
	var rules = preload("res://run.gd").C
	cfg.name = "수문장"
	hp = roundf(rules.hp[int(type>=3)]*preload("res://data/difficulty.json").data[level].hp)
	cfg.hp = hp
	intro = 0
	phases = []

func choose(_f=null):
	pattern = {"beats":["cut","cut"],"gap":preload("res://run.gd").C.gap}
	index = 0

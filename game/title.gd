extends "res://hub.gd"
# First screen. Opening it is what turns real saving on.

static var booted := false

func _ready():
	if not P.path:
		P.path = "user://save.json"
	if not booted and not S.path:
		booted = true
		S.path = "user://settings.json"
		S.restore()
		S.adapt()
		if S.size!=1 and not S.web:
			S.apply_window()
	super()
	f.p.x = 345
	menu = Menus.new(self,"title")

func theme():
	return "title"

func leave(scene):
	super(scene)
	spot = 264.0

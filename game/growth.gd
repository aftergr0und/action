extends SceneTree
# How many wins does a new player need to reach each recommended kit? Assumes grade B.

const P = preload("res://profile.gd")

func wins(boss,level):
	P.win(boss,level,999,9,0,0)
	fights += 1

var fights := 0

func spend(target,kind):
	var wear = {"weapon":"katana"}
	for part in P.G.parts:
		wear[part] = kind+"_"+part
	for id in wear.values():
		if not P.owned(id) and not P.craft(id):
			return false
	for step in target:
		for id in wear.values():
			if P.data.items[id].level<=step and not P.upgrade(id):
				return false
	return true

func _init():
	P.data = P.fresh()
	wins("garon","easy")
	for stage in [["garon","normal",3],["garon","normal",6]]:
		var before = fights
		while not spend(stage[2],"garon"):
			wins(stage[0],stage[1])
		print("garon set +%d after %d more wins" % [stage[2],fights-before])
	for boss in ["iella","volkar"]:
		for level in ["easy","normal"]:
			wins(boss,level)
		var before = fights
		while not spend(3,boss):
			wins(boss,"normal")
		print(boss+" set +3 after easy, normal and %d more wins" % (fights-before))
	for boss in P.G.bosses:
		wins(boss,"hard")
	print("total wins to every hard clear: ",fights)
	for level in P.G.levels:
		print(level," ",P.recommended(level)," power ",P.power(P.recommended(level)))
	quit()

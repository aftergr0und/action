extends SceneTree

const Run = preload("res://run.gd")

func _init():
	seed(42)
	for sample in 500:
		var r = Run.new()
		assert(r.rooms.size() in [9,10] and r.visible_rooms().is_empty())
		r.cleared.append(4)
		assert(r.visible_rooms().all(func(i): return i in [4,0,5,8]))
		assert(r.enter(5,null))
		r.cleared.append(5)
		assert(r.enter(4,null))
		r.cleared.append(6)
		assert(not r.enter(7,null))
		r.cleared.append(r.rooms.find_key("key"))
		assert(r.enter(7,null))
		r.loot = {"steel":10}
		assert(r.earned(false).steel==6 and r.earned(true).steel==10)
	print("Run checks passed")
	quit()

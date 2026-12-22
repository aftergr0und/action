extends SceneTree
# How strength grows from a new save to the top of the tower. The player here always wins, takes whatever is
# within reach of its power and spends everything at once: read it as the fewest wins needed.

const P = preload("res://profile.gd")
const Tower = preload("res://tower.gd")
const Board = preload("res://board.gd")
const REACH = 1.05
const GOAL = 650
var wins := 0

func mine(id): return "_" in id and (P.info(id).slot!="weapon" or P.info(id).type=="katana")

func grow():
	for i in 60:
		var spent = false
		if Board.ready(): Board.collect()
		P.dress_up()
		for id in P.catalogue():
			if mine(id) and not P.owned(id) and P.affordable(P.craft_cost(id)) and P.power_with(id)>=P.power()+3:
				P.craft(id)
				P.equip(id)
				spent = true
		var worn = P.data.equipped.values().filter(func(id): return id!="")
		worn.sort_custom(func(a,b): return P.data.items[a].level<P.data.items[b].level)
		for id in worn:
			if P.upgrade(id):
				spent = true
				break
		for kind in P.G.runes: spent = carve(kind,worn) or spent
		for id in P.data.charmed: spent = P.raise_relic(id) or spent
		for way in 4: spent = P.walk(way) or spent
		if not spent: break
	P.dress_up()

# The best rune within reach, as long as a socket is free and it is not worn already.
func carve(kind,worn):
	if not worn.any(func(id): return P.data.items[id].runes.size()<P.slots(id)): return false
	for grade in range(4,0,-1):
		var id = kind+str(grade)
		if P.data.runes.get(id,0) or worn.any(func(x): return id in P.data.items[x].runes): continue
		if P.carve(id): return true
	return false

func levels(boss): return P.G.levels.filter(func(l): return P.open(boss,l) and P.goal(boss,l)<=P.power()*REACH)

func next():
	var best = []
	for level in P.G.levels:
		for boss in P.G.bosses:
			if level in levels(boss) and P.record(boss,level).is_empty(): best = [boss,level]
	if best: return best
	# Nothing new: hunt for the strongest piece still missing, or for what the worn gear needs.
	var boss = P.info(P.data.equipped.weapon if wins%2 else P.data.equipped.armor).boss if P.data.equipped.armor else "garon"
	if randf()<0.5:
		var most = P.power()
		for id in P.catalogue():
			if mine(id) and not P.owned(id) and P.open(P.info(id).boss) and P.power_with(id)>most:
				most = P.power_with(id)
				boss = P.info(id).boss
	return [boss,levels(boss).back() if levels(boss) else "easy"]

func _init():
	var args = OS.get_cmdline_user_args()
	seed(int(args[0]) if args else 3)
	P.data = P.fresh()
	var mark = 150
	while wins<400:
		grow()
		while P.power()>=mark:
			print("power %d | wins %d | tower %d" % [mark,wins,Tower.best()])
			mark += 50
		if P.power()>=GOAL: break
		wins += 1
		if Tower.opened() and Tower.want(Tower.best()+1)<=P.power()*REACH:
			P.hunt(Tower.level(Tower.best()+1),true,1)
			Tower.win(Tower.best()+1,120,6,20,20)
			continue
		var hunt = next()
		P.win(hunt[0],hunt[1],120,6,20,20,1)
		P.hunt(hunt[1],true,1)
		Board.settle({"boss":hunt[0],"level":hunt[1],"arm":"katana","hits":6,"seconds":120.0,"potions":1,"awards":1,"parries":8,"dodges":6})
	print("end | power %d | wins %d | tower %d | %s" % [P.power(),wins,Tower.best(),P.data.equipped])
	quit()

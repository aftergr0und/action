extends RefCounted

const C = preload("res://data/run.json").data
const NAMES = {"start":"출발","fight":"전투","key":"열쇠","chest":"속성","shop":"상점","rest":"휴식","boss":"보스","gold":"보물"}
const SHOP = ["회복약 +1","회복량 +10","체력 50% 회복","스킬 포인트 +1","속성 상자","상자 재굴림","다음 전투 공격 +15%"]
const K = preload("res://data/skills.json").data
var level = 1
var xp = 0
var slot = 0
var ranks = [0,0,0,0,0,0,0,0]
var active = -1

func gain(f):
	var elite = waves.front()>=3
	var reward = K.xp[2 if rooms[here]=="gold" else int(elite)]
	xp += roundi(reward*C.waves/C.hard_waves if short_room else reward)
	if elite: points += 1
	while level<K.max_level and xp>=K.threshold+level*K.slope:
		xp -= int(K.threshold+level*K.slope)
		level += 1
		points += int(K.points)+int(level%int(K.bonus)==0)
		f.max_hp += K.health
		f.hp = minf(f.max_hp,f.hp+f.max_hp*K.recover)

func learn(i):
	if i<4 and ranks[i] and active!=i:
		active = i
		return
	if ranks[i]>=K.rank or points<K.cost[ranks[i]]: return
	points -= int(K.cost[ranks[i]])
	ranks[i] += 1
	if i<4: active = i

func apply(f):
	f.run = self
	if f.boss.has_method("damage_scale"):
		f.gear.attack *= f.boss.damage_scale(slot)
	f.max_hp += (level-1)*K.health
	var w = f.weapon.config
	for move in w.moves.values():
		if move.has("reach"): move.reach *= 1+ranks[5]*K.reach
		for id in ["wind","end"]:
			move[id] = roundi(move[id]*(1-ranks[6]*K.speed))
	if slot==3: w.speed *= 1+ranks[5]*K.reach
	var style = K.style_gain[slot]*ranks[7]
	match slot:
		0: w.bonus += style
		1: f.gear.breaks *= 1+style
		2: w.heat += style
		3: w.boost += style

var short_room = false
var rooms = {}
var cleared = []
var here = 4
var loot = {}
var gold = 0
var points = 0
var upgrades = 0
var boost = false
var waves = []
var rested = false
var rerolls = 0
var chests = 0

func _init():
	var top = [0,1,2] if randi()%2 else [8,9,10]
	var bottom = [8,9,10] if top[0]==0 else [0,1,2]
	rooms = {4:"start",5:"fight",6:"fight",7:"boss"}
	rooms[top[0]] = "fight"
	rooms[top[1]] = "key"
	rooms[bottom[1]] = "shop"
	rooms[bottom[2]] = "chest"
	rooms[[top[2],bottom[0]].pick_random()] = "rest"
	if randi()%2:
		rooms[bottom[2]+1] = "fight"
	if randf()<C.treasure:
		rooms[rooms.keys().filter(func(i): return rooms[i]=="fight").pick_random()] = "gold"

func adjacent(a,b):
	return abs(a%4-b%4)+abs(a/4-b/4)==1

func visible_rooms():
	return rooms.keys().filter(func(i): return i in cleared or cleared.any(func(j): return adjacent(i,j)))

func enter(i,f):
	if here not in cleared or i not in visible_rooms() or (rooms[i]=="boss" and rooms.find_key("key") not in cleared):
		return false
	here = i
	if rooms[i] in ["shop","rest"] and i not in cleared:
		cleared.append(i)
		if rooms[i]=="rest" and not rested:
			rested = true
			f.hp = minf(f.max_hp,f.hp+f.max_hp*C.rest)
	return true

func prepare(hard=false):
	short_room = hard and here in [4,6]
	var kind = rooms[here]
	if kind in ["key","chest"]:
		waves = [3 if kind=="key" else 4]
	elif kind=="boss":
		waves = [-1]
	else:
		var order = [0,1,2]
		order.shuffle()
		waves = order.slice(0,int(C.hard_waves if short_room else C.waves))

func kill(boss):
	var elite = waves.pop_front()>=3
	var treasure = rooms[here]=="gold"
	var id = boss+"1" if elite else "steel"
	loot[id] = loot.get(id,0)+1
	gold += int(C.gold[2 if treasure else int(elite)])
	if not waves:
		cleared.append(here)
		boost = false
		if treasure and randf()<C.rare:
			loot[boss+"2"] = 1
		if rooms[here]=="chest":
			chests += 1

func earned(win):
	var out = {}
	for id in loot:
		var n = loot[id] if win else floori(loot[id]*C.loss)
		if n:
			out[id] = n
	return out

func buy(i,f):
	if gold<C.prices[i]:
		return false
	match i:
		0: f.potions += 1
		1:
			if upgrades>=C.max_upgrade: return false
			upgrades += 1
		2:
			if f.hp>=f.max_hp: return false
			f.hp = minf(f.max_hp,f.hp+f.max_hp*C.heal)
		3: points += 1
		4: chests += 1
		5: rerolls += 1
		6:
			if boost: return false
			boost = true
	gold -= int(C.prices[i])
	return true

const E = preload("res://data/elements.json").data
var elements = {}
var equipped = [null,null]
var offer = []
var saved = false
var chain = 0

func roll(hard):
	var n = randi()%100
	var grade = 1
	for limit in E.odds[int(hard)]:
		if n>=limit: grade += 1
	offer = [randi()%E.names.size(),grade]

func accept(index):
	var id = offer[0]
	if elements.has(id):
		elements[id].grade = mini(4,elements[id].grade+1)
	else:
		if elements.size()==2:
			var old = elements.keys()[index]
			for i in elements[old].nodes: points += int(E.cost[i])
			for i in 2:
				if equipped[i] and equipped[i][0]==old: equipped[i] = null
			elements.erase(old)
		elements[id] = {"grade":offer[1],"nodes":[]}
	offer.clear()

func invest(id,i,key):
	var tree = elements[id]
	if i not in tree.nodes:
		if tree.grade<E.tier[i] or points<E.cost[i]: return false
		tree.nodes.append(i)
		points -= int(E.cost[i])
	if i in [1,2]:
		var pair = [id,i]
		if equipped[1-key]==pair: equipped[1-key] = null
		equipped[key] = pair
	return true

func has(id,node):
	return elements.has(id) and node in elements[id].nodes

func scale_of(id,passive):
	var tree = elements[id]
	var bonus = int(has(id,4 if passive else 5))+int(has(id,6 if passive else 7))
	return E.scale[tree.grade-1]*(1+bonus*E.bonus)

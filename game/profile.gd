extends RefCounted
# Everything the player owns. Without a path nothing is written, so tests and captures never touch a real save.

const Build = preload("res://build.gd")
const K = Build.K
const E = Build.E
static var G: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/growth.json"))
const R = preload("res://data/relics.json").data
static var path := ""
static var data: Dictionary = fresh()

static func fresh():
	var items = {}
	for id in G.weapons:
		items[id] = {"level":0,"runes":[]}
	var mastery = {}
	for type in G.weapons:
		mastery[type] = {"level":1,"xp":0,"ranks":[0,0,0,0,0,0,0,0],"active":-1}
	return {"version":2,"veteran":false,"materials":{},"items":items,"equipped":{"weapon":"katana","helm":"","armor":"","charm":""},"runes":{},"records":{},"mastery":mastery,"elements":{},"worn":["",""],"new":[],
		"tower":{"best":0},"relics":{},"charmed":[],"tally":{},"claimed":[],"contracts":[]}

# --- Items. A weapon is "katana" or "katana_garon", armour is "garon_helm".
static func info(id):
	var bits = id.split("_")
	if G.weapons.has(bits[0]):
		var family = bits[1] if bits.size()>1 else ""
		var item = {"slot":"weapon","type":bits[0],"boss":family if family else "garon","gear":{},"name":G.weapons[bits[0]],"text":"기본 무기","attack":1.0}
		if family:
			var data_ = G.families[family]
			item.name = data_.prefix+" "+item.name
			item.gear = data_.gear[bits[0]]
			item.text = data_.text[bits[0]]
			item.attack = data_.attack
		return item
	var part = G.sets[bits[0]].parts[bits[1]]
	return {"slot":bits[1],"type":bits[0],"boss":bits[0],"gear":part.gear,"name":part.name,"text":G.sets[bits[0]].name+" 세트","attack":0.0}

static func catalogue():
	var all = G.weapons.keys()
	for family in G.families:
		for type in G.weapons:
			all.append(type+"_"+family)
	for kind in G.sets:
		for part in G.parts:
			all.append(kind+"_"+part)
	return all

static func owned(id):
	return data.items.has(id)

static func slots(id):
	return sockets(data.items[id].level)

static func sockets(level):
	return G.upgrade.slots.filter(func(n): return level>=n).size()

# --- Materials. Costs are [steel, common, rare, core] of one boss, then nightmare crystals and eyes of the abyss.
static func amount(id):
	return int(data.materials.get(id,0))

static func bill(cost,boss):
	var need = {}
	for i in cost.size():
		if cost[i]:
			need["steel" if i==0 else boss+str(i) if i<4 else ["night","abyss"][i-4]] = int(cost[i])
	return need

static func affordable(need):
	return need.keys().all(func(id): return amount(id)>=need[id])

static func pay(need):
	if not affordable(need):
		return false
	for id in need:
		data.materials[id] = amount(id)-need[id]
	return true

static func give(loot):
	for id in loot:
		data.materials[id] = amount(id)+loot[id]

static func craft_cost(id):
	var item = info(id)
	return bill(G.craft["weapon" if item.slot=="weapon" else "part"],item.boss)

# A new piece starts four levels below the best one owned for the same place, so trying new gear costs no regrind.
static func begun(id):
	var slot = info(id).slot
	var top = 0
	for other in data.items:
		if info(other).slot==slot: top = maxi(top,int(data.items[other].level))
	return clampi(top-4,0,12)

static func craft(id):
	if owned(id) or not pay(craft_cost(id)):
		return false
	data.items[id] = {"level":begun(id),"runes":[]}
	data.new.append(id)
	store()
	return true

static func upgrade_cost(id):
	var level = int(data.items[id].level)
	return {} if level>=G.upgrade.max else bill(G.upgrade.costs[level],info(id).boss)

static func upgrade(id):
	if not owned(id) or data.items[id].level>=G.upgrade.max or not pay(upgrade_cost(id)):
		return false
	data.items[id].level = int(data.items[id].level)+1
	store()
	return true

static func equip(id):
	if not owned(id):
		return false
	var slot = info(id).slot
	var kit = data.equipped.duplicate()
	kit[slot] = "" if data.equipped[slot]==id and slot!="weapon" else id
	data.items = suited(kit)
	data.equipped = kit
	store()
	return true

# What is owned once this kit is worn: runes of a piece taken off move into the free sockets of the one put on.
static func suited(kit,items=data.items):
	var out = items
	for slot in kit:
		var id = kit[slot]
		var old = data.equipped[slot]
		if not id or id==old: continue
		var mine = out[id] if out.has(id) else {"level":begun(id),"runes":[]}
		var gift = []
		if old:
			for rune in out[old].runes:
				if mine.runes.size()+gift.size()<sockets(mine.level) and not mine.runes.any(func(x): return x.left(-1)==rune.left(-1)): gift.append(rune)
		if out.has(id) and not gift: continue
		if is_same(out,items): out = items.duplicate()
		out[id] = {"level":mine.level,"runes":mine.runes+gift}
		if gift: out[old] = {"level":out[old].level,"runes":out[old].runes.filter(func(x): return x not in gift)}
	return out

# --- Runes. "counter2" is the middle grade of the counter rune.
static func rune_info(id):
	var kind = id.left(-1)
	var grade = int(id.right(1))
	var rune = G.runes[kind]
	var value = rune.values[grade-1]
	return {"kind":kind,"grade":grade,"key":rune.key,"value":value,"boss":rune.from,"name":G.rune_grades[grade-1]+" "+rune.name,"text":rune.text % roundi(value*100 if value<1 else value)}

static func rune_cost(id):
	var rune = rune_info(id)
	return bill(G.rune_costs["steel" if rune.boss=="steel" else "boss"][rune.grade-1],rune.boss)

static func carve(id):
	if not pay(rune_cost(id)):
		return false
	data.runes[id] = int(data.runes.get(id,0))+1
	store()
	return true

static func attach(item,rune):
	if not owned(item) or int(data.runes.get(rune,0))<1 or data.items[item].runes.size()>=slots(item):
		return false
	if data.items[item].runes.any(func(x): return x.left(-1)==rune.left(-1)):
		return false
	data.items[item].runes.append(rune)
	data.runes[rune] -= 1
	store()
	return true

# Put a rune into a socket in one go, taken from the bag or straight out of another piece ("from").
# A rune of the same kind, or the one in the chosen socket when all are full, goes back to the bag.
static func place(item,rune,from="",socket=0,items=data.items,bag=data.runes):
	if not items.has(item) or from==item or G.upgrade.slots.filter(func(n): return items[item].level>=n).is_empty():
		return false
	if not (rune in items[from].runes if items.has(from) else from=="" and int(bag.get(rune,0))>0):
		return false
	var runes = items[item].runes
	var at = -1
	for i in runes.size():
		if runes[i].left(-1)==rune.left(-1): at = i
	if at<0 and runes.size()>=G.upgrade.slots.filter(func(n): return items[item].level>=n).size():
		at = clampi(socket,0,runes.size()-1)
	if from: items[from].runes.erase(rune)
	else: bag[rune] -= 1
	if at<0: runes.append(rune)
	else:
		bag[runes[at]] = int(bag.get(runes[at],0))+1
		runes[at] = rune
	if is_same(items,data.items): store()
	return true

static func seen(id):
	if id in data.new:
		data.new.erase(id)
		store()

# What is still missing, in words.
static func lacking(need):
	return need.keys().filter(func(id): return amount(id)<need[id]).map(func(id): return "%s %d개" % [G.materials[id].name,need[id]-amount(id)])

static func detach(item,rune):
	if not owned(item) or not rune in data.items[item].runes:
		return false
	data.items[item].runes.erase(rune)
	data.runes[rune] = int(data.runes.get(rune,0))+1
	store()
	return true

# --- Weapon mastery: fights with a weapon earn points for its own tree, kept for good.
static func need(level):
	return int(K.mastery.base+K.mastery.slope*level)

static func earned(level):
	var extra = int(level)/int(K.mastery.milestone)*int(K.mastery.milestone_points-K.mastery.points)
	return 1+(int(level)-1)*int(K.mastery.points)+extra

static func spent(ranks):
	var sum = 0
	for rank in ranks:
		for i in int(rank):
			sum += int(K.mastery.cost[i])
	return sum

static func points(type):
	return earned(data.mastery[type].level)-spent(data.mastery[type].ranks)

# The first four nodes are weapon skills; learning one also puts it on the skill key.
static func learn(type,i):
	var m = data.mastery[type]
	if m.ranks[i]>=K.mastery.rank or not Build.available(m.ranks,i) or points(type)<K.mastery.cost[m.ranks[i]]:
		return false
	m.ranks[i] += 1
	if i<4: m.active = i
	store()
	return true

static func ready_skill(type,i):
	if data.mastery[type].ranks[i]<1:
		return false
	data.mastery[type].active = i
	store()
	return true

# Losing teaches a little, more the closer it was.
static func train(type,level,won,rank,share):
	var m = data.mastery[type]
	var gain = roundi(K.mastery.win[level]*(K.mastery.grade[rank] if won else K.mastery.loss+K.mastery.share*share))
	var out = {"gain":gain,"from":m.level,"type":type}
	if m.level<K.mastery.max:
		m.xp += gain
	while m.level<K.mastery.max and m.xp>=need(m.level):
		m.xp -= need(m.level)
		m.level += 1
	if m.level>=K.mastery.max: m.xp = 0
	out.to = m.level
	store()
	return out

# --- Elements, granted by the mage at random and kept for good.
static func commons():
	return G.bosses.reduce(func(sum,id): return sum+amount(id+"1"),0)

# Elements that can still grow, by grade.
static func pool():
	var out = [[],[],[],[]]
	for id in E.kinds:
		if data.elements.get(id,0)<E.max:
			out[E.kinds[id].grade].append(id)
	return out

static func grantable():
	return amount("steel")>=E.cost.steel and commons()>=E.cost.common and pool().any(func(x): return x!=[])

static func grant():
	if not grantable():
		return {}
	data.materials.steel = amount("steel")-int(E.cost.steel)
	# Common boss materials are taken from the largest pile first.
	for i in int(E.cost.common):
		var most = G.bosses.map(func(id): return id+"1")
		most.sort_custom(func(a,b): return amount(a)>amount(b))
		data.materials[most[0]] -= 1
	var left = pool()
	var total = 0
	for i in 4: total += E.grades[i].odds if left[i] else 0
	var roll = randf()*total
	var id = ""
	for i in 4:
		if left[i]:
			id = left[i].pick_random()
			roll -= E.grades[i].odds
			if roll<0: break
	data.elements[id] = int(data.elements.get(id,0))+1
	store()
	return {"id":id,"level":data.elements[id]}

# Put an element on Q (0) or E (1); doing it again takes it off.
static func wear(id,key):
	if not data.elements.has(id):
		return false
	var worn = data.worn
	if worn[key]==id:
		worn[key] = ""
	else:
		if worn[1-key]==id: worn[1-key] = worn[key]
		worn[key] = id
	store()
	return true

# --- What the equipment adds up to inside a fight (see fight.gd, gear).
static func pieces(equipped):
	var count = {}
	for slot in G.parts:
		if equipped[slot]:
			var kind = equipped[slot].split("_")[0]
			count[kind] = count.get(kind,0)+1
	return count

static func grown(level):
	return 1+G.upgrade.step*minf(level,G.upgrade.plain)+G.upgrade.late*maxf(0,level-G.upgrade.plain)

static func ceiling(key,over):
	return G.caps[key]+G.beyond.get(key,0.0)*over/((G.upgrade.max-G.upgrade.plain)*4.0)

# Relics count only for the real kit, never for one made up to compare or to balance.
static func totals(equipped=data.equipped,items=data.items,relics=null):
	var sum = {}
	var add = func(key,value):
		sum[key] = maxf(sum.get(key,0.0),value) if key in G.largest else sum.get(key,0.0)+value
	var weapon = 1.0
	# Every level past +10 lifts the ceilings a little; all four pieces at +20 lift them fully.
	var over = 0
	for slot in equipped:
		var id = equipped[slot]
		if not id:
			continue
		var item = info(id)
		var growth = grown(items[id].level)
		over += maxi(0,int(items[id].level)-int(G.upgrade.plain))
		if slot=="weapon":
			weapon = item.attack*growth
		for key in item.gear:
			add.call(key,item.gear[key]*(growth if slot!="weapon" else 1.0))
		for rune in items[id].runes:
			var r = rune_info(rune)
			add.call(r.key,r.value)
	if relics==null: relics = data.charmed
	for id in relics:
		for key in R.kinds[id].gear: add.call(key,R.kinds[id].gear[key][int(data.relics.get(id,1))-1])
	var sets = pieces(equipped)
	for kind in sets:
		for bonus in [["two",2],["three",3]]:
			if sets[kind]>=bonus[1]:
				for key in G.sets[kind][bonus[0]]:
					add.call(key,G.sets[kind][bonus[0]][key])
	for key in sum:
		if G.caps.has(key):
			sum[key] = minf(sum[key],ceiling(key,over))
	sum.attack = minf(ceiling("attack",over),weapon*(1+sum.get("power",0.0)))
	sum.erase("power")
	for key in ["defense","breaks","reflect","speed"]:
		sum[key] = 1+sum.get(key,0.0)
	sum.cooldown = 1-sum.get("cooldown",0.0)
	sum.health = roundi(sum.get("health",0.0))
	return sum

# One number for everything: attack, defence, life and critical hits multiply, every other effect adds its worth.
static func power(total=totals()):
	return roundi(strength(total))

static func strength(total):
	var extra = 1.0
	for key in G.worth:
		var value = total.get(key,0.0)
		if key in ["breaks","reflect","speed"]: value -= 1
		elif key=="cooldown": value = 1-value
		if value>0.0001: extra += value*G.worth[key][0]+G.worth[key][1]
	return 100*total.attack*total.defense*(1+total.health/100.0)*(1+total.get("crit",0.0)*0.5)*extra

# What one piece is worth on its own, with its upgrades and runes. Something not owned counts as new.
static func item_power(id):
	var slot = info(id).slot
	var worn = {"weapon":"katana","helm":"","armor":"","charm":""}
	worn[slot] = id
	var items = {"katana":{"level":0,"runes":[]}}
	items[id] = data.items[id] if owned(id) else {"level":begun(id),"runes":[]}
	return power(totals(worn,items,[]))-(0 if slot=="weapon" else 100)

# The total with this piece worn instead of what is in its place.
static func power_with(id,items=data.items):
	var worn = data.equipped.duplicate()
	worn[info(id).slot] = id
	return power(totals(worn,suited(worn,items)))

static func goal(boss,level):
	return roundi(power(recommended(level))*G.climb[boss])

# The next fight worth training for.
static func next_goal():
	for level in G.levels.slice(1):
		for boss in G.bosses:
			if open(boss,level) and record(boss,level).is_empty(): return [boss,level]
	return []

# The kit each difficulty is balanced around.
static func recommended(level,type="katana"):
	var kit = G.recommended[level]
	var equipped = {"weapon":type+("_"+kit.weapon if kit.has("weapon") else ""),"helm":"","armor":"","charm":""}
	if kit.parts:
		for part in G.parts:
			equipped[part] = kit.get("set","garon")+"_"+part
	var items = {}
	var order = 0
	var worn = equipped.values().filter(func(x): return x!="")
	for id in worn:
		# Runes are dealt out one round at a time.
		items[id] = {"level":int(kit.level),"runes":range(order,kit.runes.size(),worn.size()).map(func(i): return kit.runes[i])}
		order += 1
	return totals(equipped,items,[])

# --- Relics of the tower: owned once found, raised with seals, a few worn at a time.
static func relic_slots():
	return R.slots.filter(func(n): return data.tower.best>=n).size() if data.relics or data.tower.best else 0

static func relic_cost(id):
	var level = int(data.relics.get(id,0))
	return {} if not level or level>=R.max else {"seal":int(R.cost[level-1])}

static func relic_text(id,level=int(data.relics.get(id,1))):
	var one = R.kinds[id]
	var value = one.gear[one.shows][clampi(level,1,int(R.max))-1]
	return one.text % {"percent":"%d%%" % roundi(value*100),"ticks":"%.1f" % (value/60.0),"number":str(int(value))}[one.unit]

static func raise_relic(id):
	var cost = relic_cost(id)
	if not cost or not pay(cost): return false
	data.relics[id] = int(data.relics[id])+1
	store()
	return true

# Puts a relic on or takes it off; when every place is taken the one worn longest makes room.
static func charm(id):
	if not data.relics.has(id): return false
	if id in data.charmed: data.charmed.erase(id)
	else:
		if data.charmed.size()>=relic_slots(): data.charmed.pop_front()
		data.charmed.append(id)
	store()
	return true

# --- Conveniences.
# The strongest kit from what is owned, for the weapon type in hand: climbs from the worn kit and from every full set.
static func best_kit():
	var type = info(data.equipped.weapon).type
	var mine = {}
	for slot in data.equipped: mine[slot] = data.items.keys().filter(func(id): return info(id).slot==slot and (slot!="weapon" or info(id).type==type))
	var starts = [data.equipped.duplicate()]
	for kind in G.sets:
		if G.parts.keys().all(func(part): return owned(kind+"_"+part)):
			var kit = data.equipped.duplicate()
			for part in G.parts: kit[part] = kind+"_"+part
			starts.append(kit)
	var top = starts[0]
	var most = strength(totals(top,suited(top)))
	for kit in starts:
		var now = strength(totals(kit,suited(kit)))
		var better = true
		while better:
			better = false
			for slot in kit:
				for id in mine[slot]:
					var other = kit.duplicate()
					other[slot] = id
					var then = strength(totals(other,suited(other)))
					if then>now+0.01:
						kit = other
						now = then
						better = true
		if now>most+0.01:
			most = now
			top = kit
	return top

# Wears it and fills empty sockets from the bag. Returns the power gained.
static func dress_up():
	var before = power()
	var kit = best_kit()
	data.items = suited(kit)
	data.equipped = kit
	for id in data.equipped.values():
		while id and data.items[id].runes.size()<slots(id):
			var now = strength(totals())
			var pick = ""
			for rune in data.runes:
				if data.runes[rune]<1 or data.items[id].runes.any(func(x): return x.left(-1)==rune.left(-1)): continue
				data.items[id].runes.append(rune)
				var then = strength(totals())
				data.items[id].runes.pop_back()
				if then>now+0.01:
					now = then
					pick = rune
			if not pick: break
			data.items[id].runes.append(pick)
			data.runes[pick] -= 1
	store()
	return power()-before

# The camp grows with the hunter: a place appears once there is something to do in it.
static func unlocked(place):
	var beat = func(id): return not data.records.get(id,{}).is_empty()
	match place:
		"anvil": return beat.call("garon") or data.items.size()>G.weapons.size()
		"altar": return data.items.values().any(func(x): return x.level>=G.upgrade.slots[0]) or not data.runes.is_empty()
		"mage": return beat.call("iella") or not data.elements.is_empty()
		"board": return beat.call("garon")
		"tower": return not record("orgon","normal").is_empty() or data.tower.best>0
	return true

# One line on what helps most right now, and where: [words, place].
static func advice():
	var B = load("res://board.gd")
	if unlocked("board") and B.ready(): return ["의뢰 보상 %d개 받기" % B.ready().size(),"board"]
	if unlocked("rack"):
		var kit = best_kit()
		var gain = roundi(strength(totals(kit,suited(kit))))-power()
		if gain>=3: return ["더 강한 장비 착용하기 (전투력 +%d)" % gain,"rack"]
	var type = info(data.equipped.weapon).type
	var ranks = data.mastery[type].ranks
	if range(8).any(func(i): return ranks[i]<K.mastery.rank and Build.available(ranks,i) and points(type)>=K.mastery.cost[ranks[i]]):
		return ["숙련 점수로 무기 기술 익히기","dojo"]
	if unlocked("anvil"):
		for id in data.equipped.values():
			if id and data.items[id].level<G.upgrade.max and affordable(upgrade_cost(id)): return ["착용 장비 강화하기","anvil"]
	for id in catalogue():
		if "_" in id and not owned(id) and affordable(craft_cost(id)) and (info(id).slot!="weapon" or info(id).type==type) and power_with(id)>=power()+3:
			return [info(id).name+" 만들기","forge"]
	if unlocked("mage") and data.elements.size()<2 and grantable(): return ["새로운 속성 부여받기","mage"]
	var names = load("res://loadout.gd")
	var next = next_goal()
	if unlocked("tower"):
		var T = load("res://tower.gd")
		var n = T.best()+1
		if not next or T.want(n)<goal(next[0],next[1]): return ["탑 %d층 오르기 (권장 %d)" % [n,T.want(n)],"tower"]
	# A first meeting well above one's strength starts on easy.
	if next and next[1]=="normal" and record(next[0],"easy").is_empty() and power()<goal(next[0],"normal")*0.9: next = [next[0],"easy"]
	if next: return ["%s %s 도전 (권장 %d)" % [names.BOSS_NAMES[G.bosses.find(next[0])].split(" ")[-1],names.LEVEL_NAMES[G.levels.find(next[1])],goal(next[0],next[1])],"door"]
	return ["모든 것을 이뤘습니다","door"]

# --- Progress.
static func record(boss,level):
	return data.records.get(boss,{}).get(level,{})

static func open(boss,level="easy"):
	var place = G.bosses.find(boss)
	if place>G.bosses.find("orgon") and place<=G.bosses.find("serin") and data.veteran: pass
	elif place>0:
		# Most doors ask for any win over the boss before, the ones beyond Serin for a harder one.
		var least = G.levels.find(G.gate.get(boss,"easy"))
		if not data.records.get(G.bosses[place-1],{}).keys().any(func(l): return G.levels.find(l)>=least): return false
	# Easy and normal are open together; every step past them asks for the one before.
	var step = G.levels.find(level)
	return step<2 or not record(boss,G.levels[step-1]).is_empty()

static func grade(boss,seconds,hits,skills,combo):
	var g = G.grading
	var points = g.points
	var score = points.time*clampf((g.slowest-seconds/g[boss].time)/(g.slowest-1),0,1)
	score += maxf(0,points.hits-g[boss].hit*hits)
	score += points.skill*minf(1,float(skills)/g.skill_at)
	score += points.combo*minf(1,float(combo)/g.combo_at)
	for rank in g.ranks:
		if score>=rank[1]:
			return rank[0]
	return "C"

static func loot(boss,level,rank):
	var scale = G.first if record(boss,level).is_empty() else 1
	var cost = []
	for i in G.loot[level].size():
		cost.append(G.loot[level][i]*scale+(G.bonus[rank][i] if i<4 else 0))
	return bill(cost,boss)

const PLACES = {"anvil":"강화 모루","rack":"장비 거치대","mage":"떠돌이 마법사","board":"의뢰 게시판","tower":"심연의 탑"}

static func win(boss,level,seconds,hits,skills,combo,achieved=0):
	seconds = snappedf(seconds,0.1)
	var rank = grade(boss,seconds,hits,skills,combo)
	var before = G.bosses.filter(func(x): return open(x))
	var ways = G.levels.filter(func(x): return open(boss,x))
	var places = PLACES.keys().filter(unlocked)
	var prize = {"grade":rank,"loot":loot(boss,level,rank),"first":record(boss,level).is_empty(),"news":[]}
	if achieved: prize.loot[boss+"1"] = prize.loot.get(boss+"1",0)+clampi(achieved,0,2)
	give(prize.loot)
	var old = record(boss,level)
	var ranks = G.grading.ranks.map(func(x): return x[0])
	prize.best = old.is_empty() or seconds<old.time
	if not data.records.has(boss):
		data.records[boss] = {}
	data.records[boss][level] = {"clears":int(old.get("clears",0))+1,"time":seconds if prize.best else old.time,"grade":rank if old.is_empty() or ranks.find(rank)<ranks.find(old.grade) else old.grade}
	for x in G.bosses:
		if open(x) and not x in before:
			prize.news.append(load("res://loadout.gd").BOSS_NAMES[G.bosses.find(x)].split(" ")[-1]+" 도전 가능")
	for x in G.levels.slice(2):
		if open(boss,x) and not x in ways:
			prize.news.append(load("res://loadout.gd").LEVEL_NAMES[G.levels.find(x)]+" 난이도 도전 가능")
	for x in PLACES:
		if unlocked(x) and not x in places: prize.news.append("캠프: %s 등장" % PLACES[x])
	store()
	return prize

# --- Saving: write beside the old file, then swap, so a crash cannot leave half a save.
static func store():
	if not path:
		return true
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		push_error("저장 실패: "+path)
		return false
	file.store_string(JSON.stringify(data,"\t",true,true))
	file.close()
	return DirAccess.rename_absolute(path+".tmp",path)==OK

static func exists():
	return path!="" and FileAccess.file_exists(path)

static func begin():
	data = fresh()
	store()

static func restore():
	if not exists():
		return false
	var json = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path))==OK:
		var clean = checked(json.data)
		if clean:
			data = clean
			return true
	# Keep an unreadable save for rescue instead of overwriting it.
	DirAccess.rename_absolute(path,path+".broken")
	return false

static func whole(value):
	return int(value) if (value is float or value is int) and value>=0 else 0

# Accept only what the game knows; a damaged or edited file must not crash it.
static func checked(raw):
	if not raw is Dictionary or not raw.get("items") is Dictionary or not raw.get("equipped") is Dictionary:
		return {}
	var out = fresh()
	var part = func(key): return raw[key] if raw.get(key) is Dictionary else {}
	for id in part.call("materials"):
		if G.materials.has(id):
			out.materials[id] = whole(raw.materials[id])
	var runes = []
	for kind in G.runes:
		for n in range(1,G.rune_grades.size()+1):
			runes.append(kind+str(n))
	for id in part.call("runes"):
		if id in runes:
			out.runes[id] = whole(raw.runes[id])
	for id in raw.items:
		if id in catalogue() and raw.items[id] is Dictionary:
			out.items[id] = {"level":mini(whole(raw.items[id].get("level")),int(G.upgrade.max)),"runes":[]}
			var worn = raw.items[id].get("runes")
			if worn is Array:
				out.items[id].runes = worn.filter(func(x): return x in runes).slice(0,G.upgrade.slots.size())
	if raw.get("new") is Array:
		out.new = raw.new.filter(func(x): return x is String and out.items.has(x))
	for slot in out.equipped:
		var id = raw.equipped.get(slot,"")
		if id is String and out.items.has(id) and info(id).slot==slot:
			out.equipped[slot] = id
	for boss in part.call("records"):
		if boss in G.bosses and raw.records[boss] is Dictionary:
			out.records[boss] = {}
			for level in raw.records[boss]:
				var r = raw.records[boss][level]
				if level in G.levels and r is Dictionary and r.get("time") is float and G.bonus.has(r.get("grade")):
					out.records[boss][level] = {"clears":maxi(1,whole(r.get("clears"))),"time":r.time,"grade":r.grade}
	if raw.get("tower") is Dictionary: out.tower.best = mini(whole(raw.tower.get("best")),999)
	for id in part.call("relics"):
		if R.kinds.has(id) and whole(raw.relics[id])>0: out.relics[id] = mini(whole(raw.relics[id]),int(R.max))
	if raw.get("charmed") is Array:
		for id in raw.charmed:
			if id is String and out.relics.has(id) and id not in out.charmed and out.charmed.size()<R.slots.filter(func(n): return out.tower.best>=n).size(): out.charmed.append(id)
	for key in part.call("tally"):
		if key in ["wins","parries","dodges","gimmicks","flawless","contracts"]: out.tally[key] = whole(raw.tally[key])
	if raw.get("claimed") is Array: out.claimed = raw.claimed.filter(func(x): return x is String)
	if raw.get("contracts") is Array:
		var kinds = preload("res://data/bounties.json").data.contracts
		for one in raw.contracts.slice(0,3):
			if one is Dictionary and one.get("boss") in G.bosses and one.get("level") in G.levels and one.get("kind") is String and kinds.has(one.kind) and (one.kind!="weapon" or one.get("arm") is String and G.weapons.has(one.arm)):
				out.contracts.append({"boss":one.boss,"level":one.level,"kind":one.kind,"count":whole(one.get("count")),"arm":one.get("arm","") if one.get("arm") is String else ""})
	# Who beat Orgon before the desert and the theatre existed had Serin open: all doors stay open.
	out.veteran = raw.get("veteran") is bool and raw.veteran or whole(raw.get("version"))<2 and not out.records.get("orgon",{}).is_empty()
	for type in part.call("mastery"):
		var m = raw.mastery[type]
		if G.weapons.has(type) and m is Dictionary and m.get("ranks") is Array:
			var mine = out.mastery[type]
			mine.level = clampi(whole(m.get("level")),1,int(K.mastery.max))
			mine.xp = mini(whole(m.get("xp")),need(mine.level)-1)
			for i in mini(8,m.ranks.size()):
				mine.ranks[i] = mini(whole(m.ranks[i]),int(K.mastery.rank))
			if spent(mine.ranks)>earned(mine.level):
				mine.ranks = [0,0,0,0,0,0,0,0]
			var active = whole(m.get("active")) if m.get("active",-1) is float and m.active>=0 else -1
			mine.active = active if active in range(4) and mine.ranks[active]>0 else -1
	for id in part.call("elements"):
		if E.kinds.has(id) and whole(raw.elements[id])>0:
			out.elements[id] = mini(whole(raw.elements[id]),int(E.max))
	if raw.get("worn") is Array:
		for i in mini(2,raw.worn.size()):
			if raw.worn[i] is String and out.elements.has(raw.worn[i]) and not raw.worn[i] in out.worn:
				out.worn[i] = raw.worn[i]
	return out

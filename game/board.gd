extends RefCounted
# The notice board: three contracts that change as they are kept, and a long list of things to do once.

const D = preload("res://data/bounties.json").data
const P = preload("res://profile.gd")

# How far a quest has come.
static func progress(quest):
	var d = P.data
	match quest.kind:
		"wins","parries","dodges","gimmicks","flawless","contracts": return int(d.tally.get(quest.kind,0))
		"ranks":
			var sum = 0
			for boss in d.records.values():
				for r in boss.values(): sum += int(r.grade=="S")
			return sum
		"level":
			var from = P.G.levels.find(quest.level)
			return P.G.bosses.filter(func(b): return P.G.levels.slice(from).any(func(l): return P.record(b,l)!={})).size()
		"items": return d.items.size()-P.G.weapons.size()
		"upgrade": return d.items.values().map(func(x): return int(x.level)).max()
		"set":
			var worn = P.pieces(d.equipped).values()
			return worn.max() if worn else 0
		"rune":
			var top = 0
			for id in d.runes: if d.runes[id]>0: top = maxi(top,int(id.right(1)))
			for item in d.items.values():
				for id in item.runes: top = maxi(top,int(id.right(1)))
			return top
		"mastery": return d.mastery.values().map(func(x): return int(x.level)).max()
		"arms": return d.mastery.values().filter(func(x): return x.level>=10).size()
		"elements": return d.elements.size()
		"tower": return int(d.tower.best)
		"relics": return d.relics.size()
		"hunter": return int(d.hunter.level)
		"tempered": return d.equipped.values().reduce(func(sum,id): return sum+(P.tempered(id,d.items[id]).size() if id else 0),0)
		"words": return d.equipped.values().reduce(func(sum,id): return sum+(P.words(d.items[id].runes).size() if id else 0),0)
		"lore": return P.G.bosses.map(func(x): return P.lore(x)[0]).max()
		"power": return P.power()
	return 0

static func done(quest): return progress(quest)>=quest.count
static func paid(quest): return quest.id in P.data.claimed

# Finished ones first, then the ones closest to it, paid ones last.
static func quests():
	var keys = {}
	for i in D.quests.size():
		var quest = D.quests[i]
		keys[quest.id] = 9e6+i if paid(quest) else i*0.001-minf(1,progress(quest)/float(quest.count))*(10 if done(quest) else 1)
	var all = D.quests.duplicate()
	all.sort_custom(func(a,b): return keys[a.id]<keys[b.id])
	return all

static func ready(): return D.quests.filter(func(q): return not paid(q) and done(q))

# Everything finished is paid at once.
static func collect():
	var sum = {}
	for quest in ready():
		P.data.claimed.append(quest.id)
		for id in quest.reward: sum[id] = sum.get(id,0)+int(quest.reward[id])
	P.give(sum)
	P.store()
	return sum

# --- Contracts: {boss, level, kind, count}
static func deal():
	var out = P.data.contracts
	while out.size()<3:
		var busy = out.map(func(x): return x.boss)
		var open_ = P.G.bosses.filter(func(b): return P.open(b) and (b not in busy or P.G.bosses.filter(func(x): return P.open(x)).size()<4))
		# The newest two of the bosses within reach turn up more often.
		var boss = (open_+open_.slice(-2)).pick_random()
		var levels = P.G.levels.filter(func(l): return P.open(boss,l) and (l=="easy" or P.goal(boss,l)<=P.power()*1.12))
		var level = levels[maxi(0,levels.size()-1-int(randf()<0.3))]
		var kinds = D.contracts.keys().filter(func(k): return not out.any(func(x): return x.kind==k))
		var kind = kinds.pick_random()
		var step = clampi(P.G.levels.find(level)-1,0,2)
		var deal_ = {"boss":boss,"level":level,"kind":kind,"count":0,"arm":""}
		match kind:
			"weapon": deal_.arm = P.G.weapons.keys().pick_random()
			"swift": deal_.count = roundi(P.G.grading[boss].time*D.contracts.swift.pace/10)*10
			"careful","parry","nimble": deal_.count = int(D.contracts[kind].count[step])
		out.append(deal_)
	return out

static func swap(i):
	P.data.contracts.remove_at(i)
	var fresh_ = deal().pop_back()
	P.data.contracts.insert(i,fresh_)
	P.store()

static func terms(deal_):
	var words = D.contracts[deal_.kind].text
	if deal_.kind=="weapon": return words % P.G.weapons[deal_.arm]
	return words % int(deal_.count) if "%d" in words else words

static func pay(deal_):
	var out = P.bill(D.pay[deal_.level],deal_.boss)
	out.seal = out.get("seal",0)+int(D.seal)
	return out

# "deed": boss, level, arm, hits, seconds, potions, awards, parries, dodges
static func kept(deal_,deed):
	if deal_.boss!=deed.boss or P.G.levels.find(deed.level)<P.G.levels.find(deal_.level): return false
	match deal_.kind:
		"weapon": return deed.arm==deal_.arm
		"careful": return deed.hits<=deal_.count
		"dry": return deed.potions==0
		"swift": return deed.seconds<=deal_.count
		"clever": return deed.awards>=2
		"parry": return deed.parries>=deal_.count
		"nimble": return deed.dodges>=deal_.count
	return false

# After every victory: counts it, and pays for the contracts it kept. Returns lines for the result screen and extra loot.
static func settle(deed):
	var tally = P.data.tally
	var add = func(key,n): tally[key] = int(tally.get(key,0))+n
	add.call("wins",1)
	add.call("parries",int(deed.parries))
	add.call("dodges",int(deed.dodges))
	add.call("gimmicks",int(deed.awards>=2))
	add.call("flawless",int(deed.hits<=2))
	var out = {"news":[],"loot":{}}
	for one in P.data.contracts.duplicate():
		if kept(one,deed):
			var gain = pay(one)
			for id in gain: out.loot[id] = out.loot.get(id,0)+gain[id]
			add.call("contracts",1)
			P.data.contracts.erase(one)
			out.news.append("계약 완료")
	P.give(out.loot)
	P.store()
	return out

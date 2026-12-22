extends RefCounted
# The tower beyond the gate: thirty set floors, then no end. A floor is one boss, or two in a row, under fixed curses.

const D = preload("res://data/tower.json").data
const P = preload("res://profile.gd")
const Curses = preload("res://curses.gd")

static func best(): return int(P.data.tower.best)

static func opened(): return not P.record(D.open,"normal").is_empty() or best()>0

# Strength each floor asks for.
static func want(n):
	return roundi(D.from+D.step*(mini(n,30)-1)+D.deeper*maxi(0,n-30))

static func level(n):
	for step in D.levels:
		if n<=step[0]: return step[1]

static func floor_of(n):
	var out = {"n":n,"ease":1.0,"level":level(n),"want":want(n)}
	if n<=D.floors.size():
		var data = D.floors[n-1]
		out.bosses = data.boss
		out.curses = data.curses.duplicate()
		# Some matches weigh more or less than their number says.
		out.ease = data.get("ease",1.0)
	else:
		# Past the top the tower deals its own hands, the same ones every time.
		var rng = RandomNumberGenerator.new()
		rng.seed = 7919*n
		var all = P.G.bosses.duplicate()
		var pick = func(list): return list.pop_at(rng.randi_range(0,list.size()-1))
		out.bosses = [pick.call(all)]
		if n%5==0: out.bosses.append(pick.call(all))
		var kinds = Curses.K.keys()
		out.curses = range(2 if n<45 else 3).map(func(_i): return pick.call(kinds))
	return out

# The boss of a floor, brought to the strength the floor asks for.
static func enemy(n,which=0):
	var data = floor_of(n)
	var L = load("res://loadout.gd")
	var place = P.G.bosses.find(data.bosses[which])
	var g = L.BOSSES[place].new(data.level)
	var ratio = data.want/float(P.goal(data.bosses[which],data.level))
	g.temper(data.ease*pow(ratio,0.62)*(D.pair if data.bosses.size()>1 else 1.0),data.ease*pow(ratio,0.4),data.curses)
	return g

static func relic(n):
	for id in P.R.kinds:
		if P.R.kinds[id].floor==n: return id
	return ""

static func loot(n):
	var data = floor_of(n)
	var first = n>best()
	var cost = P.G.loot[data.level]
	var out = P.bill(cost.map(func(x): return ceili(x*(1.5 if first else 0.6)*(1.4 if data.bosses.size()>1 else 1.0))),data.bosses[-1])
	P.bountiful(out)
	out.seal = (2+n/5+(5 if n%10==0 else 0)) if first else 1
	return out

# Pays for a floor and opens the next one.
static func win(n,seconds,hits,skills,combo):
	var data = floor_of(n)
	var prize = {"grade":P.grade(data.bosses[-1],seconds/data.bosses.size(),hits/data.bosses.size(),skills,combo),"loot":loot(n),"first":n>best(),"news":[],"best":false}
	P.give(prize.loot)
	if prize.first:
		var room = P.relic_slots()
		P.data.tower.best = n
		var id = relic(n)
		if id:
			P.data.relics[id] = 1
			if P.data.charmed.size()<P.relic_slots(): P.data.charmed.append(id)
			prize.news.append("유물 획득: "+P.R.kinds[id].name)
		if P.relic_slots()>room and room: prize.news.append("유물 칸이 하나 늘었습니다")
	P.store()
	return prize

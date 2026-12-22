extends RefCounted
# What the deep difficulties and the tower lay on a boss. Every rule lives here; boss.gd and fight.gd only ask.

const D = preload("res://data/affixes.json").data
const K = D.kinds

static func of(boss,level):
	return D[level].get(boss,[]).duplicate() if D.has(level) else []

# Called while the boss is on the offensive; its long openings stay clean.
static func tick(g,f):
	if "venom" in g.curses and g.toxin>0:
		g.toxin -= 1
		f.poison(K.venom.damage*g.mod.damage/60.0)
	if g.winded or g.stun or g.roar or f.hp<=0: return
	g.haunt += 1
	if "bolt" in g.curses and g.haunt%int(K.bolt.every)==0:
		var x = clampf(f.p.x,K.bolt.width/2,f.cfg.arena-K.bolt.width/2)
		g.zone(Rect2(x-K.bolt.width/2,36,K.bolt.width,f.cfg.floor-36),K.bolt.data,K.bolt.warn,8,{"cue":"bolt"})
	if "hunter" in g.curses and g.haunt%int(K.hunter.every)==120 and g.shots.size()<14:
		var from = Vector2(f.cfg.arena-24 if f.p.x<f.cfg.arena/2 else 24,70)
		g.shoot(from,from.direction_to(f.p)*K.hunter.speed,K.hunter.data,{"turn":K.hunter.turn,"life":int(K.hunter.life)})

# A blow has just ended: "place" is the ground it covered.
static func after(g,f,data,place):
	if "repeat" in g.curses and data.color=="red" and place.has_area() and data.get("look","")!="echo" and g.index%2==0:
		g.zone(place.intersection(Rect2(0,0,f.cfg.arena,f.cfg.floor)),data,K.repeat.wait,3,{"cue":"silk"})
	if "embers" in g.curses and data.color in ["red","purple"] and not g.zones.any(func(z): return z.has("ember")):
		var x = clampf(f.p.x-K.embers.width/2,0,f.cfg.arena-K.embers.width)
		g.zone(Rect2(x,f.cfg.floor-13,K.embers.width,13),K.embers.data,K.embers.warn,K.embers.life,{"cue":"steam","ember":true})

# The player has been hit.
static func wound(g,_f):
	if "vampire" in g.curses: g.hp = minf(g.cfg.hp,g.hp+g.cfg.hp*K.vampire.share)
	if "venom" in g.curses: g.toxin = int(K.venom.time)

# Share of the boss's damage and of the player's.
static func force(g):
	var out = K.glass.damage if "glass" in g.curses else 1.0
	if "rage" in g.curses and g.hp<=g.cfg.hp*K.rage.at: out *= K.rage.damage
	return out

static func armor(g,f):
	var out = K.glass.damage if "glass" in g.curses else 1.0
	if "plate" in g.curses and not g.exposed(f) and f.time>=f.moon_until and not g.reel: out *= K.plate.armor
	return out

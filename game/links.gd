extends RefCounted
# Links: a move that opens after another one, for every weapon alike. data/links.json holds two plain ones for each weapon
# and two for each of its schools: which move they follow, the key, their numbers, poses and looks.

const D = preload("res://data/links.json").data
const Motion = preload("res://weapon_motion.gd")
const P = preload("res://poses.gd")
var known := {}
# The move a link may follow, until when, and the one already asked for.
var last := ""
var until := 0
var next := ""
var leapt := false
var struck := false
var now := 0

static func basics(type): return D[type].basic

# What a school has opened at this mastery.
static func taught(type,index,level):
	var opened = preload("res://schools.gd").opened(level)
	return D[type].schools[index].filter(func(x): return opened>x.step)

func learn(w,list):
	for one in list:
		if known.has(one.id): continue
		known[one.id] = one
		w.config.moves[one.id] = one.move.duplicate()
		w.config.calls[one.id] = one.name

func clear():
	last = ""
	next = ""

func of(w): return known.get(w.move,{})

func trait_of(w,key,fallback): return of(w).get("do",{}).get(key,fallback)

# --- Keys. True once the press belongs to a link.
func find(f,w,keys):
	if keys.has("down") or not (keys.has("light") or keys.has("heavy")) or w.answering(f,keys): return ""
	# What the school taught last goes before the plain ones.
	var list = known.values()
	for i in range(list.size()-1,-1,-1):
		var one = list[i]
		if not keys.has(one.press) or not last in one.after.split(" "): continue
		if one.has("air") and one.air==f.grounded: continue
		return one.id
	return ""

func input(f,keys):
	var w = f.weapon
	now = f.time
	if w.charging: clear()
	if w.move:
		if w.move!=last or not w.age:
			last = w.move
			next = ""
		until = f.time+int(D.window)
		var fresh = find(f,w,keys)
		if fresh: next = fresh
		if next and w.age>=w.stats.wind+w.stats.active+D.flow:
			begin(f,next)
			return true
		return fresh!=""
	if not last: return false
	if f.time>until:
		clear()
		return false
	var id = next if next else find(f,w,keys)
	if not id: return false
	begin(f,id)
	return true

func begin(f,id):
	var w = f.weapon
	if known[id].get("do",{}).get("turn",false): f.face = 1 if f.b.x>=f.p.x else -1
	if w.has_method("rate"): w.start(f,id,w.rate())
	else: w.start(f,id)
	if "chain" in w: w.chain = 0
	last = id
	next = ""
	leapt = false
	struck = false

# --- Time: what the body does besides the blow, just before the weapon's own tick.
func tick(f):
	var w = f.weapon
	var what = of(w).get("do",{})
	if not what: return
	var s = w.stats
	var k = w.age-s.wind
	if what.has("leap") and not leapt and k>=(-1 if what.has("fall") else 0):
		leapt = true
		f.grounded = false
		f.vy = -sqrt(2*f.cfg.gravity*what.leap)
	if what.has("fall") and not f.grounded and k>=-1:
		# Hangs over the boss until the feet are down; only then does the blow land.
		if f.vy>=0: f.vy = maxf(f.vy,what.fall)
		var goal = f.b.x-w.facing*(f.boss.cfg.width/2.0+14)
		f.p.x = f.bound(move_toward(f.p.x,goal,what.get("chase",0)),f.cfg.width)
		w.age = int(s.wind)-2
		return
	if k<0 or k>=s.active: return
	if k==0 and what.has("lift") and not f.grounded: f.vy = minf(f.vy,-what.lift)
	# One blade cannot meet the same body twice unless the move says so.
	if "contacts" in w and s.get("hits",1)>1 and range(1,int(s.hits)).any(func(n): return k==floori(n*s.active/s.hits)): w.contacts.clear()
	if what.has("travel"):
		var step = what.travel/float(s.active)
		var goal = f.p.x+w.facing*step
		if step>0 and not what.get("through",false):
			var edge = f.b.x-w.facing*(f.boss.cfg.width/2.0+14)
			goal = f.p.x+w.facing*clampf(w.facing*(edge-f.p.x),0,step)
		f.p.x = f.bound(goal,f.cfg.width)

func gravity(w): return trait_of(w,"float",1.0)
func brace(w): return trait_of(w,"armor",1.0)
func safe(w): return known.has(w.move) and w.age<trait_of(w,"safe",0)
func spends(w): return trait_of(w,"spend",false)

# Once for each link that lands.
func landed(f,kind):
	if struck or not known.has(kind): return
	struck = true
	var what = known[kind].get("do",{})
	if what.has("fill"): f.weapon.fill(f,what.fill)
	if what.has("heal") and f.hp>0: f.hp = minf(f.max_hp,f.hp+what.heal)
	if what.has("slow"): f.boss.slow_until = maxi(f.boss.slow_until,f.time+int(what.slow))
	if what.has("ready") and f.weapon.ready_at>f.time: f.weapon.ready_at = maxi(f.time,f.weapon.ready_at-int(what.ready))

# --- View.
static func rest(w):
	match w.config.get("id","katana"):
		"katana": return P.REST
		"hammer","dual","bow": return Motion.READY[w.config.id]
		"staff": return w.REST[w.stance]
	return w.READY

func pose(w,f):
	var pair = known[w.move].pose
	var base = rest(w)
	var s = w.stats
	var k = w.age-s.wind
	var heft = {"hammer":2,"great":1,"charge":2}.get(w.config.get("id"),0)
	if trait_of(w,"fall",0) and k<0 and not f.grounded:
		# Gathered on the way up, over the head on the way down.
		return P.mix_pose(pair[0],pair[1],0.18*smoothstep(0,400,f.vy))
	if s.has("spins") and k>0 and k<=s.active: return P.chain(pair[0],pair[1],1,1,1)
	var n = int(s.get("hits",1))
	if n>1 and k>1 and k<=s.active:
		var beat = 0.5+0.5*cos(TAU*(k-1)*n/float(s.active))
		return P.chain(pair[0],pair[1],1,0.35+0.65*beat,beat)
	return Motion.run_under(w,f,Motion.act(w,base,pair,false,heft)) if w.config.get("id")=="bow" else Motion.act(w,base,pair,trait_of(w,"fall",0)>0,heft)

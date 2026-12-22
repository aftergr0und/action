extends SceneTree

const Loadout = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
const Arena = preload("res://arena.gd")
const BossBase = preload("res://boss.gd")
var FLOW = BossBase.FLOW
const SERIN = 6
# "-- 3" checks one boss only, so all of them can run side by side.
static var only = Array(OS.get_cmdline_user_args()).map(func(x): return int(x))
var checks := 0
var failures := 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL "+label)

static func turn():
	return only if only else range(Loadout.BOSSES.size())

func fight(boss,level="normal",slot=0):
	var f = Fight.new(Loadout.TYPES[slot].new(),Loadout.BOSSES[boss].new(level))
	f.boss.intro = 0
	return f

func use(f,name_):
	for item in f.boss.cfg.patterns:
		if item.name==name_:
			f.boss.pattern = item
	f.boss.phase = 3
	f.boss.gap = 0

func until(f,ready,limit=400):
	for i in limit:
		if ready.call():
			return true
		f.step()
	return ready.call()

func difficulty():
	for boss in turn():
		var fights = [fight(boss,"easy"),fight(boss,"normal"),fight(boss,"hard")]
		var g = fights.map(func(x): return x.boss)
		check(g[0].cfg.hp<g[1].cfg.hp and g[1].cfg.hp<g[2].cfg.hp,"health rises %d" % boss)
		check(g[0].mod.damage<g[1].mod.damage and g[1].mod.damage<g[2].mod.damage,"damage rises %d" % boss)
		check(g[0].mod.warning>g[1].mod.warning and g[1].mod.warning>g[2].mod.warning,"warnings shorten %d" % boss)
		check(g[0].mod.gap>g[2].mod.gap,"openings shrink %d" % boss)
		var wakes = g[1].cfg.has("awaken")
		check(g[1].phases.size()==(2 if wakes else 1) and g[2].phases.size()==2,"hard and the awakened have a third phase %d" % boss)
		var extra = g[2].cfg.patterns.filter(func(x): return x.phase==3)
		check(extra.size()>=1,"third phase pattern %d" % boss)
		g[0].phase = 3
		check(g[0].cfg.patterns.any(func(x): return not g[0].allowed(x)),"easy leaves a pattern out %d" % boss)
		g[1].phase = 2
		check(extra.all(func(x): return not g[1].allowed(x)),"normal never shows phase three %d" % boss)
		for f in fights:
			# The white flash is the last 0.15 seconds whatever the difficulty.
			f.boss.choose(f)
			f.boss.begin(f)
			check(f.boss.duration>=12,"readable warning")
		var f = fights[2]
		f.boss.hp = f.boss.cfg.hp*0.64
		f.step()
		check(f.boss.phase==2 and f.boss.roar>0,"phase two roar %d" % boss)
		f.boss.roar = 0
		f.boss.hp = f.boss.cfg.hp*0.14
		f.boss.gap = 0
		f.step()
		check(f.boss.phase==3,"phase three %d" % boss)

func iella():
	var f = fight(1)
	check(f.cfg.ledges.size()==3,"three platforms")
	for i in 40:
		f.boss.gap = 9
		f.step()
	check(f.b.y<f.cfg.floor and f.b.y>=f.cfg.floor-20,"hovers low enough to hit while resting")
	use(f,"나선 등불")
	check(until(f,func(): return f.boss.shots.size()>=6),"spiral fires")
	check(f.b.y<f.cfg.floor-50,"casts from the air")
	f.boss.buildup(f,999)
	check(f.boss.stun>0 and f.boss.shots.is_empty(),"stagger clears lanterns")
	for i in 30:
		f.step()
	check(f.b.y==f.cfg.floor,"falls to the ground")

	f = fight(1)
	f.p.x = 240
	use(f,"유도 등불")
	check(until(f,func(): return f.boss.shots.size()==3),"three homing lanterns")
	var shot = f.boss.shots[0]
	shot.rect.position = f.p-Vector2(30,20)
	shot.velocity = Vector2(4,0)
	f.boss.shots = [shot]
	f.guard = f.time
	var hp = f.boss.hp
	for i in 60:
		f.step()
		if f.boss.hp<hp:
			break
	check(f.parries==1 and f.boss.hp<=hp-60,"parried lantern flies back")
	check(f.weapon.hit_kind=="reflect","reflection has its own hit kind")

	f = fight(1)
	f.boss.shoot(f.b-Vector2(60,30),Vector2(1,0),f.boss.cfg.beats.spiral)
	f.boss.reflect(f,f.boss.cfg.beats.homing)
	f.boss.shots[-1].rect.position = f.b-Vector2(100,30)
	for i in 12:
		f.boss.update_shots(f)
	check(f.boss.shots.is_empty(),"reflected lantern burns blue ones")

	f = fight(1)
	f.p.x = 200
	use(f,"순간이동 낫")
	f.step()
	check(absf(f.b.x-f.p.x)<60 and signf(f.b.x-f.p.x)==-f.face,"appears behind the player")
	check(f.boss.area.intersects(f.body(f.p,f.cfg)),"warned area covers the player")
	check(until(f,func(): return f.hits==1),"scythe hits a standing player")

	f = fight(1)
	use(f,"저주 장판")
	f.step()
	var floor_ = f.boss.zones[0]
	check(is_equal_approx(floor_.rect.size.x,160),"curse covers a third")
	f.p.x = floor_.rect.get_center().x
	check(until(f,func(): return f.hp<100),"curse hurts")
	var before = f.hp
	for i in 60:
		f.step()
	check(absf(before-f.hp-5*f.boss.mod.damage)<0.6 and f.hits==0,"five a second, no stagger")

	f = fight(1)
	use(f,"등불 비")
	f.step()
	var gaps = 0
	for x in range(10,480,10):
		if not f.boss.zones.any(func(z): return z.rect.grow(9).has_point(Vector2(x,100))):
			gaps += 1
	check(f.boss.zones.size()==7 and gaps>=8,"rain always leaves a gap")

	f = fight(1)
	use(f,"영혼 흡수")
	f.p.x = 120
	check(until(f,func(): return f.boss.active==5),"drain starts")
	var x = f.p.x
	for i in 10:
		f.step()
	check(f.p.x>x+8,"pulls the player in")
	var escape = f.p.x
	for i in 20:
		f.step({"left":true})
	check(f.p.x<escape,"walking away beats the pull")

func volkar():
	var f = fight(2)
	check(f.cfg.ledges.is_empty() and f.boss.cfg.width>=90,"open arena, huge beast")
	f.p.x = 100
	f.b.x = 380
	use(f,"번개 돌진")
	var sparks = [0]
	check(until(f,func():
		sparks[0] = maxi(sparks[0],f.boss.zones.size())
		return f.boss.finish>0),"dash ends")
	check(absf(f.b.x-380)>200 and sparks[0]>=2 and sparks[0]<=4,"dash crosses and leaves spaced sparks")

	f = fight(2)
	f.b.x = 300
	f.p.x = 240
	use(f,"꼬리 휩쓸기")
	until(f,func(): return f.boss.warn==8)
	for i in 20:
		f.step({"jump":true} if i==0 else {})
	check(f.hits==0,"jump clears the tail")
	f = fight(2)
	f.b.x = 300
	f.p.x = 240
	use(f,"꼬리 휩쓸기")
	for i in 60:
		f.step()
	check(f.hits==1,"tail hits a standing player")

	f = fight(2)
	f.p.x = 100
	f.b.x = 400
	use(f,"낙뢰")
	check(until(f,func(): return f.boss.zones.size()==4),"four pillars")
	var waits = f.boss.zones.map(func(z): return z.warn)
	check(waits[0]<waits[1] and waits[2]<waits[3],"pillars strike in turn")
	for i in f.boss.zones.size():
		for j in i:
			check(absf(f.boss.zones[i].rect.position.x-f.boss.zones[j].rect.position.x)>46 or f.boss.zones[i].rect.intersects(f.boss.zones[j].rect),"room between pillars")

	f = fight(2)
	var hunt = f.boss.cfg.patterns.filter(func(x): return x.name=="하늘 사냥")[0]
	var calm = f.boss.weight(hunt,f)
	f.grounded = false
	check(f.boss.weight(hunt,f)>calm,"hunts airborne players")

	f = fight(2)
	f.p.x = 100
	f.b.x = 300
	use(f,"폭풍 포효")
	for i in 110:
		f.step()
	check(f.hits==1,"storm ring hits once")
	f = fight(2)
	f.p.x = 100
	f.b.x = 300
	use(f,"폭풍 포효")
	for i in 110:
		var dist = (f.p-Vector2(0,18)).distance_to(f.b-Vector2(0,30))
		var close = f.boss.id=="storm" and not f.boss.warn and dist-f.boss.ring<40 and dist>f.boss.ring and f.time-f.roll_at>40
		f.step({"dodge":true} if close else {})
	check(f.hits==0 and f.dodges>=1,"storm ring can be dodged")

# The colossus: armour outside, a core that opens, heat that stops him, lifts that carry.
func orgon():
	var hit = func(f,wide):
		f.weapon.hit_kind = "j1"
		f.weapon.box = f.boss.core_rect() if wide else Rect2(f.b.x+40,f.cfg.floor-30,10,20)
		f.immune_until = 0
		var hp = f.boss.hp
		f.combo = 0
		f.strike(100,5)
		return hp-f.boss.hp
	var f = fight(3)
	check(is_equal_approx(hit.call(f,true),60) and is_equal_approx(f.boss.meter,5),"closed core is only armour")
	use(f,"양주먹 내려찍기")
	f.boss.pattern = f.boss.pattern.duplicate()
	f.boss.pattern.beats = ["smash"]
	f.boss.phases = []
	check(until(f,func(): return f.boss.exposed(f)),"the double smash opens the core")
	var left = f.boss.core_until-f.time
	f.boss.gap = 9999
	f.boss.reset_attack(f)
	check(left>170 and left<=180,"open for three seconds")
	f.boss.meter = 0
	check(is_equal_approx(hit.call(f,true),200) and is_equal_approx(f.boss.meter,10),"open core: double damage, double heat")
	check(is_equal_approx(hit.call(f,false),60),"armour stays armour")
	f.gear.crush = 0.2
	check(is_equal_approx(hit.call(f,true),240),"crush gear bites while he is open")
	for i in left+2:
		f.hp = 100
		f.step()
	check(not f.boss.exposed(f),"and closes again")

	f = fight(3)
	f.boss.buildup(f,9999)
	check(f.boss.stun==240 and f.boss.exposed(f) and is_equal_approx(hit.call(f,true),200),"overheating stops him for four seconds, core open")

	f = fight(3,"hard")
	f.boss.hp = f.boss.cfg.hp*0.29
	f.boss.phase = 3
	f.boss.gap = 99
	f.step()
	check(f.boss.wrecked and f.boss.opening(f)==0.4,"awakened: one arm, half-open core")
	check(is_equal_approx(hit.call(f,true),100*lerpf(0.6,2.0,0.4)),"half-open core")

	f = fight(3)
	f.boss.gap = 9999
	var ledge = f.cfg.ledges[0]
	f.p = Vector2(80,ledge[2])
	var low = 999.0
	var high = 0.0
	for i in 700:
		f.step()
		low = minf(low,ledge[2])
		high = maxf(high,ledge[2])
		if not f.grounded or f.p.y!=ledge[2]: break
	check(f.grounded and f.p.y==ledge[2] and high-low>35,"the lift carries whoever stands on it")
	f.boss.jam_until = f.time+60
	for i in 59: f.step()
	check(ledge[2]==f.cfg.floor and f.p.y==f.cfg.floor,"jammed lifts sink to the floor")
	for i in 40: f.step()
	check(ledge[2]<f.cfg.floor-30,"and rise again")

	f = fight(3)
	use(f,"진자 추")
	f.boss.pattern = f.boss.pattern.duplicate()
	f.boss.pattern.beats = ["pendulum"]
	var hp = f.boss.hp
	for i in 160: f.step({"parry":true} if f.boss.warn==6 and f.parries==0 else {})
	check(f.parries==1 and f.boss.hp<hp-100,"a parried pendulum flies into him")

	f = fight(3)
	use(f,"시계 종")
	for i in 180:
		var toll = f.boss.zones.filter(func(z): return z.warn==9)
		f.step({"jump":true} if toll else {})
	check(f.hits==0,"jumping on the beat clears every toll")
	f = fight(3)
	use(f,"시계 종")
	for i in 260: f.step()
	check(f.hits>=2,"standing still does not")

	f = fight(3)
	f.gear.plate = 0.4
	f.weapon.hit_kind = "draw"
	f.weapon.box = f.boss.core_rect()
	f.strike(10,10)
	f.receive(f.boss.cfg.beats.smash)
	check(is_equal_approx(100-f.hp,21*f.boss.mod.damage*0.6) and f.plate_until==0,"a heavy hit shields the next blow, once")

# She follows the player below the sand; a pillar in the way stops her.
func karsha():
	var f = fight(4)
	f.boss.phase = 2
	f.boss.pattern = {"name":"x","phase":1,"gap":60,"beats":["burst"]}
	f.p.x = 106
	var hidden = false
	var hp = f.boss.hp
	for i in 200:
		f.hp = 100
		if f.boss.under():
			hidden = true
			check(not f.strike_box(Rect2(0,f.cfg.floor-110,480,110),50,5) and f.boss.hp==hp,"nothing reaches her below")
		if f.boss.warn and f.boss.locked(): f.step({"right":true})
		else: f.step()
		if f.boss.stun: break
	check(hidden and f.boss.dazed and f.boss.stun>=178 and f.boss.pillars[0].hp==2,"lured into the pillar: three seconds flat")
	check(f.hits==0,"whoever walks away is not hit")
	f.weapon.hit_kind = "j1"
	f.combo = 0
	hp = f.boss.hp
	f.strike(100,5)
	check(is_equal_approx(hp-f.boss.hp,200),"double damage while she lies there")
	f.boss.kept[0] = 31.0
	f.boss.gap = 9999
	for i in 182:
		f.hp = 100
		f.step()
	check(not f.boss.stun and is_equal_approx(f.boss.meter,31) and f.boss.limit==f.boss.cfg.limit,"her balance is as before")
	for n in 2:
		f.boss.id = "burst"
		f.boss.beat = f.boss.cfg.beats.burst
		f.boss.target = 100
		check(f.boss.smash(f),"the pillar takes three blows")
	f.boss.id = "burst"
	f.boss.beat = f.boss.cfg.beats.burst
	f.boss.target = 100
	check(f.boss.pillars[0].hp==0 and f.boss.pits==[104.0] and not f.boss.smash(f),"then only loose sand is left")
	f.boss.reset_attack(f)
	f.boss.stun = 0
	f.boss.gap = 9999
	var pace_ = func(x):
		f.p.x = x
		f.step()
		var from = f.p.x
		for i in 4: f.step({"right":true})
		return f.p.x-from
	check(pace_.call(95.0)<pace_.call(300.0)*0.8,"which slows the feet")
	f = fight(4)
	f.boss.pattern = {"name":"x","phase":1,"gap":60,"beats":["pit","jaws"]}
	f.p.x = 60
	until(f,func(): return f.time<f.boss.pull_until)
	var x = f.p.x
	for i in 10: f.step()
	check(f.p.x>x+8,"the pit pulls to the middle")
	f = fight(4,"hard")
	f.boss.phase = 3
	f.boss.gap = 9999
	f.p.x = 240
	for i in 3: f.step()
	x = f.p.x
	for i in 30: f.step()
	check(absf(f.p.x-x)>8,"in the third phase the whole floor runs")

# Puppets get up again until their string is cut; the last string brings her down.
func marionetta():
	var f = fight(5)
	var g = f.boss
	g.gap = 9999
	for i in 3: f.step()
	var here = func(): return Rect2(f.b.x-10,f.b.y-30,20,20)
	var low = f.cfg.floor
	check(not f.strike_box(Rect2(230,60,20,40),50,5),"she herself hangs out of reach")
	f.strike_box(here.call(),10,500)
	check(g.stun>180 and g.living().size()==3,"a puppet goes down")
	for i in 200:
		f.hp = 100
		f.step()
	check(not g.stun and g.living().size()==3,"and rises while its string holds")
	# From the air the string itself is in reach.
	g.gap = 9999
	var cord = g.puppets[g.lead].cord
	var above = Rect2(f.b.x-10,120,20,16)
	check(not f.strike_box(above,10,0),"standing below, the string is too high")
	f.grounded = false
	check(f.strike_box(above,10,0) and g.puppets[g.lead].cord<cord,"a jumping blow frays it")
	f.grounded = true
	# Any puppet can be chosen, not only the one that acts.
	var other = (g.lead+1)%3
	f.strike_box(Rect2(g.puppets[other].x-5,low-30,10,20),10,500)
	check(g.lead==other and g.stun>180,"the player picks the target")
	var events = []
	for n in 3:
		if not g.stun:
			g.reset_attack(f)
			g.collect()
			g.gap = 9999
			f.step()
			f.strike_box(here.call(),10,500)
		f.combo = 0
		f.strike_box(here.call(),g.cord_full()*1.2,0)
		events += f.events
		check(g.living().size()==2-n,"its string is cut %d stun %d winded %s roar %d" % [n,g.stun,g.winded,g.roar])
		if n<2:
			check(g.allowed({"phase":1,"name":"?","beats":["hand"]}) and g.cfg.patterns.any(g.allowed),"something is left to play")
			for i in 40:
				f.hp = 100
				f.step()
			check(g.puppets[g.lead].live,"another puppet takes over")
	check("snap" in events and g.down and g.stun==300 and f.b.x==240,"with the last string she falls for five seconds")
	var hp = g.hp
	f.weapon.hit_kind = "j1"
	f.combo = 0
	f.strike_box(Rect2(230,low-40,20,20),100,5)
	check(is_equal_approx(hp-g.hp,170),"and takes far more")
	for i in 302:
		f.hp = 100
		f.step()
	check(not g.down and g.living().size()==3,"then she ties them all again")
	g.puppets[1].live = false
	g.gap = 0
	for i in 60:
		g.recent.clear()
		g.choose(f)
		if not g.playable(g.pattern.beats): check(false,"a cut puppet never attacks")
	g.hp = g.cfg.hp*0.45
	g.pattern = {}
	for i in 90:
		f.hp = 100
		f.step()
	check(g.phase==2 and g.living().size()==3,"a new act, new strings")
	# Only one puppet acts at a time, and the net always leaves a way out close by.
	for i in 30:
		f = fight(5)
		f.p.x = randf_range(20,460)
		f.boss.pattern = {"name":"x","phase":1,"gap":60,"beats":["net"]}
		f.step()
		if absf(f.boss.target-f.p.x)>150 or f.boss.zones.size()!=6: check(false,"the way out is near")
	f = fight(5,"hard")
	f.boss.pattern = {"name":"x","phase":3,"gap":60,"beats":["tie"]}
	until(f,func(): return f.hits>0)
	f.step()
	check(f.bound_until-f.time==36,"a tied shadow slows for 0.6 seconds")

# Time to read every attack; assaults without a false opening in them, then an opening worth the wait.
func pace():
	for boss in turn():
		for level in ["easy","normal","hard"]:
			var f = fight(boss,level)
			var g = f.boss
			var rule = JSON.parse_string(FileAccess.get_file_as_string("res://data/difficulty.json"))[level]
			seed(11)
			var quiet = 0
			var was = ""
			var open = 0
			var thrown_ = [0,0,0,0]
			var opened = [0,0,0,0]
			var count = [0,0,0,0]
			for i in 12000:
				f.hp = 100
				f.immune_until = f.time+9
				g.hp = g.cfg.hp*(0.9 if i<3000 else 0.55 if i<6000 else 0.1)
				g.meter = 0
				var before = g.run
				f.step()
				if g.roar or g.get("curtain"):
					quiet = 0
				if g.winded: open += 1
				elif open:
					if not g.roar:
						opened[g.pace] += open
						count[g.pace] += 1
						check(open>=60,"an opening worth the wait %d %s (%d)" % [boss,level,open])
					open = 0
				if g.id=="" and not g.winded and not g.spent and g.gap: quiet += 1
				if g.id and g.id!=was:
					check(g.duration>=roundi(rule.least_warning*60),"time to read %s %s" % [g.id,level])
					check(quiet<=roundi(FLOW.rise*60)+FLOW.stages[2].link*rule.link*60+1,"no false opening before %s %s (%d)" % [g.id,level,quiet])
					quiet = 0
				# The first assault of a stage may have begun in the one before.
				if g.run>before and count[g.pace] or g.spent and before and count[g.pace]: thrown_[g.pace] += 1
				was = g.id
			var length_ = range(3).map(func(i): return float(thrown_[i])/maxi(1,count[i]))
			check(length_[1]>length_[0] and length_[1]>length_[2],"the frenzy throws the longest assaults %d %s %s" % [boss,level,length_])
			check(count[2] and opened[2]/count[2]>opened[1]/maxi(1,count[1]),"the tired boss rests longest %d %s" % [boss,level])
			check((g.assaults>0)==g.cfg.has("awaken"),"only some awaken %d %s" % [boss,level])

# The order of a fight: calm, frenzy, awakening for some, tired; and no opening is ever cut short.
func stages():
	for boss in turn():
		var f = fight(boss)
		var g = f.boss
		var wakes = g.cfg.has("awaken")
		check(g.stage()==g.OPENING,"starts calm %d" % boss)
		g.open_up(200)
		f.step()
		check(g.winded and g.exposed(f),"an opening %d" % boss)
		g.hp = g.cfg.hp*0.6
		var still = f.b.x
		for i in 120: f.step()
		check(g.phase==1 and g.winded and f.b.x==still,"the roar waits for the opening to end %d" % boss)
		check(until(f,func(): return g.roar>0,120) and g.stage()==g.FRENZY,"then the frenzy %d" % boss)
		if wakes:
			g.hp = g.cfg.hp*0.1
			until(f,func(): return not g.roar)
			g.run = 3
			g.gap = 30
			f.step()
			check(g.phase==2,"never awakens in the middle of an assault %d" % boss)
			g.open_up(60)
			check(until(f,func(): return g.stage()==g.AWAKENED and g.roar>0),"rises from an opening, awakened %d" % boss)
			f.step()
			while g.roar: f.step()
			for i in int(g.cfg.awaken.bouts): g.open_up(60)
			check(g.stage()==g.TIRED and g.gap>=300,"and burns out for good %d" % boss)
		else:
			g.hp = g.cfg.hp*0.3
			check(g.stage()==g.TIRED,"tires %d" % boss)
	# Blows count for more on a spent boss than on one in full swing.
	var hurt = func(ready):
		var f = fight(0)
		ready.call(f.boss)
		var hp = f.boss.hp
		f.strike(10,0)
		return hp-f.boss.hp
	var plain = hurt.call(func(_g): pass)
	check(hurt.call(func(g): g.winded = true)>plain and hurt.call(func(g): g.run = 2)<plain,"openings pay, braced armour does not")

func dodge_buffer():
	# A dodge pressed mid-swing waits for the swing to let go.
	var f = fight(0)
	f.boss.gap = 9999
	f.step({"light":true})
	while f.weapon.move and not f.weapon.can_cancel(): f.step({"dodge":true} if f.weapon.age==f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-f.weapon.config.cancel-3 else {})
	for i in 3: f.step()
	check(f.time-f.roll_at<5,"a dodge pressed mid-swing still comes out")

func nidgran():
	var f = fight(7)
	var g = f.boss
	use(f,"눈보라")
	for item in g.cfg.patterns:
		if "blizzard" in item.beats and g.pattern!=item and item.beats[0]=="blizzard": g.pattern = item
	check(until(f,func(): return g.id=="blizzard" and g.warn<40),"the white storm gathers")
	check(g.ice.size()>=1 and g.lure(f)!=null,"ice rises first")
	f.p.x = g.lure(f)
	var hp = f.hp
	check(until(f,func(): return g.id!="blizzard",200) and f.hp==hp,"behind the ice nobody freezes")
	check(g.meter>0 or g.stun>0,"and it costs her breath")
	f = fight(7)
	g = f.boss
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["blizzard"]}
	until(f,func(): return g.id=="blizzard" and g.warn==1)
	f.p.x = 240.0 if not g.ice.any(func(p): return absf(g.shade_of(p)-240)<30) else 300.0
	hp = f.hp
	for i in 12: f.step()
	check(f.hp<hp,"in the open it hits")
	# A dive met with a perfect parry ends on the floor.
	f = fight(7)
	g = f.boss
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["dive"]}
	until(f,func(): return g.id=="dive" and g.warn==1)
	f.face = 1 if f.b.x>f.p.x else -1
	f.step({"parry":true})
	for i in 4: f.step()
	check(g.stun>0,"a perfect parry brings the dive down")

func astra():
	var f = fight(8)
	var g = f.boss
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["chart"]}
	check(until(f,func(): return g.id=="chart" and g.warn<50),"a chart is drawn")
	var gold = g.prize(f)
	check(gold!=null and absf(gold.x-f.p.x)<130 and f.cfg.floor-gold.y<80,"its golden star hangs in reach")
	check(g.crossing(f),"a line runs through a player who stands still")
	var hp = f.hp
	f.strike_box(Rect2(gold-Vector2(4,4),Vector2(8,8)),10,0)
	check(g.severed() and (g.meter>0 or g.stun>0),"cutting it breaks the chart")
	for i in 30: f.step()
	check(f.hp==hp,"and its lines never burn")
	f = fight(8)
	g = f.boss
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["chart"]}
	until(f,func(): return g.id=="chart" and g.warn==1)
	hp = f.hp
	f.step()
	f.step()
	check(f.hp<hp,"left alone they do")
	for id in ["chart","chart2"]:
		for i in 60:
			f = fight(8)
			g = f.boss
			f.p.x = randf_range(20,460)
			g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":[id]}
			until(f,func(): return g.id==id)
			check(g.crossing(f),"always aimed")
			check(g.stars.all(func(s): return Rect2(0,30,480,210).has_point(s)),"inside the arena")
			f.p.x = clampf(g.stars[1].x,20,460)
			check(f.cfg.floor-g.stars[1].y<60,"golden star low enough")

func shade():
	var f = fight(9)
	var g = f.boss
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["echo"]}
	until(f,func(): return g.echoing())
	# Led through the shadow itself, the echo cuts its own master.
	for i in 170:
		f.hp = 100
		f.p.x = f.b.x+6
		f.step()
		if g.stun or not g.echoing(): break
	check(g.meter>0 or g.stun>0,"the echo wounds the shadow")
	f = fight(9)
	g = f.boss
	f.p.x = 60
	g.pattern = {"name":"?","phase":1,"weight":1,"gap":40,"beats":["echo"]}
	until(f,func(): return g.echoing())
	var hp = f.hp
	for i in 90: f.step()
	check(f.hp<hp and g.meter==0,"it cuts whoever stands still")
	for slot in Loadout.TYPES.size():
		f = fight(9,"hard",slot)
		g = f.boss
		g.pattern = {"name":"?","phase":3,"weight":1,"gap":40,"beats":["mirror"]}
		until(f,func(): return g.id=="mirror" and g.warn==5)
		check(g.stolen==f.weapon.config.get("id","katana") and g.pose(f,false,0).arm==g.stolen,"it takes the weapon in the player's hands")

func late_gear():
	var f = fight(0)
	f.boss.gap = 9999
	f.gear.chill = 60
	f.gear.leech = 4
	f.gear.shatter = 0.3
	f.hp = 50
	var hp = f.boss.hp
	f.strike(100,0)
	check(f.boss.hp<hp and f.hp==50,"a small blow gives nothing back")
	for i in 9: f.strike(100,0)
	check(f.hp==54,"life returns with damage given %d" % f.hp)
	f = fight(0)
	f.boss.gap = 9999
	f.gear.meteor = 40
	for i in 15: f.strike(1,0)
	check("meteor" in f.events,"fifteen hits call a star")
	f = fight(0)
	f.boss.gap = 9999
	f.gear.twin = 0.5
	for i in 5: f.strike(10,0)
	check("twin" in f.events and f.combo<=6,"the fifth hit is repeated, never the repeat")

func serin():
	# The duel: "good" lists which of the six are parried perfectly.
	var duel = func(good,resist=1.0,before=0.0):
		var f = fight(SERIN)
		use(f,"검무 결투")
		f.boss.meter = before
		f.b.x = f.p.x+55
		var peak = 0.0
		var answered = ""
		for i in 800:
			var g = f.boss
			var n = int(g.id.right(1)) if g.id.begins_with("dance") else 0
			var act_ = n in good and g.warn==5 and answered!=g.id
			if act_: answered = g.id
			f.immune_until = 0 if n in good else f.time+9
			f.hp = 100
			f.step({"parry":true} if act_ else {})
			peak = maxf(peak,g.meter/g.limit)
			if g.stun: return [f,1.0,true]
			if i>60 and g.pattern.is_empty(): break
		return [f,peak,false]
	var all = duel.call([1,2,3,4,5,6])
	check(all[2] and all[0].parries==6,"six perfect parries break her balance at once")
	var none = duel.call([])
	check(not none[2] and none[1]<0.02,"no parry, no stagger")
	var half = duel.call([1,3,5])
	check(not half[2] and absf(half[1]-0.5)<0.12,"three of six give about half (%.2f)" % half[1])
	var five = duel.call([1,2,3,4,5])
	check(not five[2] and five[1]>half[1]+0.2,"five give more, but not the break (%.2f)" % five[1])
	var late = duel.call([2,3,4,5,6],1.0,40.0)
	check(late[2] and late[0].boss.steps.size()==6,"on an already strained balance five are enough, but only when the dance ends")

	for i in 20:
		var f = fight(SERIN)
		use(f,"분신 교차")
		f.boss.pattern = f.boss.pattern.duplicate()
		f.boss.pattern.beats = ["cross"]
		f.boss.pattern.gap = 999
		f.step()
		var g = f.boss
		if g.decoys.size()!=1 or not g.fake.has_area() or signf(f.b.x-f.p.x)==signf(g.decoys[0].x-f.p.x):
			check(false,"two of her, one on each side")
		for k in 80: f.step()
		if f.hits!=1: check(false,"only the true one cuts (%d)" % f.hits)
	var source = FileAccess.get_file_as_string("res://serin.gd")
	check("T.paint(canvas,\"red\",fake,20" in source,"the false one never turns white")

	var f = fight(SERIN)
	use(f,"그림자 베기")
	f.step()
	var spot = f.boss.target
	for i in 30: f.step()
	check(f.b.x==spot and f.boss.warn>9,"she steps out where the shadow lay, before the flash")

	# Moon silk: a perfect parry sharpens the blade and sends a double after it.
	f = fight(SERIN)
	f.gear.echo = 18
	f.gear.moon = 0.1
	f.b.x = f.p.x+50
	f.shine()
	var hp = f.boss.hp
	f.boss.gap = 99
	for i in 14: f.step()
	check(f.boss.hp<hp and f.moon_until>f.time,"the double cuts a moment later")
	hp = f.boss.hp
	f.shine()
	for i in 14: f.step()
	check(f.boss.hp==hp,"but not twice in a row")

# Plays one attack string over and over; returns the hits taken in 25 seconds.
func exposure(boss,beats,bot,slot=0):
	var hits = 0
	var count = 0
	for sample in 3:
		var a = Arena.new()
		a.f = fight(boss,"normal",slot)
		var f = a.f
		f.cfg.immune = 12
		var g = f.boss
		g.phase = 2
		g.phases = []
		g.cfg.patterns = [{"name":"x","phase":1,"weight":1,"gap":70,"beats":beats}]
		var pilot = preload("res://pilot.gd").new(sample,0.0)
		for i in 1500:
			g.recent.clear()
			g.hp = g.cfg.hp
			g.meter = 0
			f.hp = 100
			f.potions = 0
			a.advance_frame(pilot.drive(a,slot) if bot else {})
		hits += f.hits+int(f.poisoned>0 and not bot)
		count += 1
		a.free()
	return float(hits)/count

func fairness():
	for boss in turn():
		for item in fight(boss).boss.cfg.patterns:
			for beats in [item.beats]+item.get("variants",[]):
				var still = exposure(boss,beats,false)
				var skilled = exposure(boss,beats,true)
				print("%d %s %s standing %.1f skilled %.1f" % [boss,item.name,beats,still,skilled])
				if beats[0]!="stance":
					check(still>0,"%s must threaten a standing player %s" % [item.name,beats])

func variety():
	for boss in turn():
		var f = fight(boss)
		var g = f.boss
		var normal = g.cfg.patterns.filter(func(x): return x.phase<3)
		check(normal.size()>=12,"twelve patterns on normal %d" % boss)
		check(normal.filter(func(x): return x.get("easy",true)).size()>=9,"nine on easy %d" % boss)
		check(normal.filter(func(x): return x.has("variants")).size()>=4,"four branching patterns %d" % boss)
		check(normal.filter(func(x): return x.get("combo",false)).size()>=4,"four combos %d" % boss)
		g.phase = 2
		var past = []
		for i in 900:
			g.choose(f)
			check(g.previous not in past.slice(-3),"no repeat within four %d" % boss)
			past.append(g.previous)
		check(normal.all(func(x): return x.name in past),"every pattern comes up %d" % boss)
		for item in normal:
			for where in item.get("favor",{}):
				f.p = Vector2(240,f.cfg.floor)
				f.grounded = true
				g.parrying = 0.0
				g.dodging = 0.0
				g.face = -1
				f.b.x = 240+g.cfg.width/2+100
				var plain = g.weight(item,f)/item.favor.get("mid",1)
				match where:
					"near": f.b.x = 250+g.cfg.width/2
					"far": f.b.x = 450+g.cfg.width/2
					"air": f.grounded = false
					"behind": g.face = 1
					"parry": g.parrying = 4.0
					"dodge": g.dodging = 4.0
				var now = g.weight(item,f)/(1.0 if where in ["near","far","mid"] else item.favor.get("mid",1))
				check((now>plain)==(item.favor[where]>1),"%s reacts to %s" % [item.name,where])


# Feints, held blows and choices by distance: the flash still comes 0.15 s before every blow, and only then.
func tricks():
	for boss in turn():
		var names = fight(boss).boss.cfg.patterns.filter(func(x): return x.phase<3 and (x.twists or x.twists_of.any(func(y): return y))).map(func(x): return x.name)
		check(names.size()>=4,"four tricky attacks %d" % boss)
		check(fight(boss,"easy").boss.mod.trick==0,"easy plays it straight")
		for level in ["normal","hard"]:
			for name_ in names:
				var item = fight(boss,level).boss.cfg.patterns.filter(func(x): return x.name==name_)[0]
				for k in item.twists_of.size()+1:
					for sample in 3:
						trick(boss,level,name_,k,sample)

func trick(boss,level,name_,k,sample):
	seed(sample*31+k)
	var f = fight(boss,level)
	var g = f.boss
	use(f,name_)
	g.phase = g.pattern.phase
	g.phases = []
	g.mod.trick = 1.0
	if k: g.pattern = g.pattern.merged({"beats":g.pattern.variants[k-1],"twists":g.pattern.twists_of[k-1]},true)
	var twists = g.pattern.twists
	var beats = g.pattern.beats
	var label = "%s %s %s" % [name_,beats,level]
	f.p.x = 240.0 if sample%2 else 60.0
	f.b.x = f.p.x+(60 if sample%2 else 300)
	var flash = -1
	var frozen = 0
	var was = [0,0,""]
	var turns = 0
	for i in 1500:
		f.hp = 100
		f.immune_until = f.time+9
		g.meter = 0
		f.step()
		if g.pattern.is_empty(): break
		if g.serial!=was[0] and g.id:
			frozen = 0
			check(g.duration>=g.mod.least_warning,"time to read "+label)
			if "turn" in f.events:
				turns += 1
				check(was[1]>9,"turns before any flash "+label)
				check(g.id==twists[g.index].into,"turns into the other blow "+label)
			flash = -1
		elif g.warn and g.warn==was[1]:
			frozen += 1
			check(g.warn==20,"holds before the flash "+label)
			check(frozen<=30,"holds no more than half a second "+label)
		if g.warn==9: flash = f.time
		# Dashes and leaps strike on the way; the blow itself starts on this tick.
		if was[1]==1 and not g.warn and g.serial==was[0]: check(f.time-flash==9,"flash 0.15 s before the blow "+label)
		was = [g.serial,g.warn,g.id]
	check(g.pattern.is_empty(),"ends "+label)
	if beats.size() and twists.values().any(func(t): return t.has("into")): check(turns>0,"feints "+label)

# The knight's raised shield: light hits are countered, heavy ones break it.
func shield():
	for heavy in [false,true]:
		var f = fight(0,"normal",1 if heavy else 0)
		use(f,"방패 반격 자세")
		f.p.x = 200
		f.b.x = 250
		until(f,func(): return f.boss.id=="stance" and not f.boss.warn)
		var hp = f.boss.hp
		f.weapon.hit_kind = "smash1" if heavy else "j1"
		f.strike(20,14 if heavy else 2)
		if heavy:
			check(f.boss.hp<hp and f.boss.meter>=28 and f.boss.gap>0,"heavy blow breaks the shield")
		else:
			check(f.boss.hp==hp,"light hit bounces off")
			f.step()
			f.step()
			check(f.boss.id=="riposte","then he counters")
	var f = fight(0)
	use(f,"방패 반격 자세")
	f.p.x = 200
	f.b.x = 250
	check(until(f,func(): return f.boss.gap>0),"waiting it out")
	check(f.hits==0 and f.boss.last=="stance","no counter without a hit")

func witch_tricks():
	var f = fight(1)
	use(f,"발판 붕괴")
	f.p = Vector2(100,176)
	until(f,func(): return f.cfg.ledges.size()==2)
	check(not f.cfg.ledges.any(func(x): return x[0]==54),"the platform under the player falls")
	check(until(f,func(): return f.cfg.ledges.size()==3,300),"and comes back")
	f = fight(1)
	use(f,"등불 분신")
	check(until(f,func(): return f.boss.shots.size()==3),"three casters")
	check(f.boss.shots.filter(func(x): return x.data.color=="yellow").size()==1,"only the real one throws yellow")
	f.boss.reflect(f,f.boss.cfg.beats.mirror)
	check(until(f,func(): return f.boss.decoys.is_empty(),90),"reflection ends the trick")
	f = fight(1)
	use(f,"저주 사슬")
	until(f,func(): return f.bound_until>f.time)
	var x = f.p.x
	f.step({"right":true})
	check(f.p.x-x<1.2,"the chain slows")
	f.step({"dodge":true})
	check(f.bound_until==0,"a dodge breaks it")

func rigs():
	for boss in turn().filter(func(x): return x in [1,2,SERIN,7,8,9]):
		var f = fight(boss,"hard")
		var g = f.boss
		var rig = g.create_rig()
		var states = [func(): pass,func(): g.stun = 9,func(): g.roar = 9,func(): g.reel = 9]
		for id in g.cfg.beats:
			if id not in ["spark","wisp","mirror","throw_back","lamp","spring","fullmoon","bile","bigbomb"]:
				states.append(func():
					g.id = id
					g.beat = g.cfg.beats[id]
					g.duration = 30
					g.warn = 12)
				states.append(func():
					g.id = id
					g.beat = g.cfg.beats[id]
					g.warn = 0)
		for set_ in states:
			g.stun = 0
			g.roar = 0
			g.reel = 0
			g.id = ""
			set_.call()
			# A leap is drawn in the air, where the hammer may hang below the feet.
			if boss==9 and g.id=="smash" and g.warn: continue
			for t in 6:
				f.time = t*9
				rig.bake(g.pose(f,t%2==0,0),0,0,false,false)
				var box = rig.page.get_used_rect()
				check(box.position.x>0 and box.end.x<256 and box.position.y>0 and box.end.y<=(163 if boss==9 else 162),"fits its page %d %s %s" % [boss,g.id,box])
				if boss==2:
					for leg in rig.joints:
						check(absf(leg.a.distance_to(leg.j)-17)<1.2 and absf(leg.j.distance_to(leg.b)-17)<1.2,"bone length "+g.id)
						# Elbows bend back, knees bend forward.
						var side = (leg.j.x-lerpf(leg.a.x,leg.b.x,0.5))
						check(side>=-0.6 if leg.hind else side<=0.6 or absf(leg.a.y-leg.b.y)<14,"joint direction "+g.id)

# Every combination must load, run and reach both endings without an error.
func endings():
	for boss in turn():
		for level in 5:
			for slot in Loadout.TYPES.size():
				Loadout.slot = slot
				Loadout.boss = boss
				Loadout.level = level
				var a = Arena.new()
				a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
				for i in 500:
					a.f.hp = a.f.max_hp
					a.advance_frame({"repeat_light":true})
				check(a.f.time>0,"runs")
				if slot%2:
					a.f.hp = 0
				else:
					a.f.boss.hp = 0
				a.freeze = 0
				a.slow = 0
				a.advance_frame()
				check(a.result==("패배" if slot%2 else "승리"),"ending")
				a.free()

# Every weapon move and boss beat owns a drawn effect, and particles stay under their cap.
func effects_cover():
	var art = preload("res://skill_fx.gd").new()
	var ids = range(Loadout.TYPES.size()*4)
	for kind in Loadout.Profile.E.kinds.values(): ids.append(int(kind.art))
	var frozen = {"freeze":12}
	for id in ids:
		check(art.STAY.has(id),"skill lifetime "+str(id))
		if not art.STAY.has(id): continue
		art.blows.append({"id":id,"age":0,"last":true})
		art.step(frozen)
		check(art.blows[0].age==1 and frozen.freeze==12,"visual time in hit-stop "+str(id))
		for i in art.STAY[id]-1: art.step(frozen)
		check(art.blows.is_empty(),"trail finished "+str(id))
	var source = FileAccess.get_file_as_string("res://fx.gd")+FileAccess.get_file_as_string("res://orgon_fx.gd")+FileAccess.get_file_as_string("res://serin_fx.gd")+FileAccess.get_file_as_string("res://karsha_fx.gd")+FileAccess.get_file_as_string("res://marionetta_fx.gd")+["nidgran","astra","shade"].map(func(x): return FileAccess.get_file_as_string("res://%s_fx.gd" % x)).reduce(func(a,b): return a+b)
	source += FileAccess.get_file_as_string("res://data/links.json") # each link carries its own look
	for slot in range(4,Loadout.TYPES.size()): source += FileAccess.get_file_as_string("res://%s_fx.gd" % preload("res://profile.gd").G.weapons.keys()[slot])
	for slot in Loadout.TYPES.size():
		for id in Loadout.TYPES[slot].new().config.moves:
			if id in ["ram","yank"]: continue
			check(source.contains('"%s"' % id),"effect for move "+id)
	for boss in turn():
		for id in Loadout.BOSSES[boss].new("hard").cfg.beats:
			var key = preload("res://poses.gd").attack(id,0) if boss==0 else ("bite" if id in ["bite2","bite3"] else id)
			check(source.contains('"%s"' % key) or id in ["spark","wisp","mirror","throw_back","lamp","spring","fullmoon","bile","bigbomb"],"effect for beat "+id)
	var fx = preload("res://fx.gd").new()
	for i in 50:
		fx.spray(Vector2.ZERO,Vector2.UP,40,5,1,Color.WHITE)
	check(fx.bits.size()<=fx.MOST,"particle cap")

# Each beat of each boss must give a drawable pose, both while it warns and once it fires.
func poses_cover():
	for boss in turn():
		Loadout.slot = 0
		Loadout.boss = boss
		Loadout.level = 2
		var a = preload("res://arena.gd").new()
		a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
		var g = a.f.boss
		g.intro = 0
		for id in g.cfg.beats:
			if id in ["spark","wisp","mirror","throw_back","lamp","spring","fullmoon","bile","bigbomb"]:
				continue
			for warn in [20,0]:
				g.id = id
				g.beat = g.cfg.beats[id]
				g.duration = 30
				g.warn = warn
				g.active = 0 if warn else 3
				var body = g.pose(a.f,false,0)
				check(body!=null and body.size()>0 and not (body is Array and body.has(null)),"pose for %s %d" % [id,warn])
		a.free()

func _init():
	seed(7)
	if 0 in turn():
		effects_cover()
		dodge_buffer()
		shield()
	poses_cover()
	difficulty()
	for one in [[1,iella],[1,witch_tricks],[2,volkar],[3,orgon],[4,karsha],[5,marionetta],[SERIN,serin],[7,nidgran],[8,astra],[9,shade],[9,late_gear]]:
		if one[0] in turn(): one[1].call()
	pace()
	stages()
	for id in Loadout.Profile.G.bosses:
		check(preload("res://music.gd").TUNES.has(id) and Loadout.Profile.G.grading.has(id) and Loadout.Profile.G.families.has(id) and preload("res://rig.gd").AURA.has(id) and preload("res://menus.gd").FAMILY.has(id),"everything a boss needs "+id)
	variety()
	tricks()
	fairness()
	rigs()
	endings()
	print("M3 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

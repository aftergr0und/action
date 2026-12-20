extends SceneTree

const Loadout = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
const Arena = preload("res://arena.gd")
var checks := 0
var failures := 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL "+label)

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
	for boss in 3:
		var fights = [fight(boss,"easy"),fight(boss,"normal"),fight(boss,"hard")]
		var g = fights.map(func(x): return x.boss)
		check(g[0].cfg.hp<g[1].cfg.hp and g[1].cfg.hp<g[2].cfg.hp,"health rises %d" % boss)
		check(g[0].mod.damage<g[1].mod.damage and g[1].mod.damage<g[2].mod.damage,"damage rises %d" % boss)
		check(g[0].mod.warning>g[1].mod.warning and g[1].mod.warning>g[2].mod.warning,"warnings shorten %d" % boss)
		check(g[0].mod.gap>g[2].mod.gap,"openings shrink %d" % boss)
		check(g[0].phases.size()==1 and g[2].phases.size()==2,"hard has a third phase %d" % boss)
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
		f.boss.hp = f.boss.cfg.hp*0.29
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
	f.boss.effort = 0
	f.boss.pattern = f.boss.cfg.patterns[0]
	for i in 3:
		f.boss.finished(f)
	check(f.boss.panting and f.boss.gap==120,"pants after three patterns")
	f.boss.pattern = f.boss.cfg.patterns[6]
	f.boss.finished(f)
	check(f.boss.gap==180,"long pant after the thunder chain")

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

func rigs():
	for boss in [1,2]:
		var f = fight(boss,"hard")
		var g = f.boss
		var rig = g.create_rig()
		var states = [func(): pass,func(): g.stun = 9,func(): g.roar = 9,func(): g.reel = 9]
		for id in g.cfg.beats:
			if id!="spark":
				states.append(func():
					g.id = id
					g.duration = 30
					g.warn = 12)
				states.append(func():
					g.id = id
					g.warn = 0)
		for set_ in states:
			g.stun = 0
			g.roar = 0
			g.reel = 0
			g.id = ""
			set_.call()
			for t in 6:
				f.time = t*9
				rig.bake(g.pose(f,t%2==0,0),0,0,false,false)
				var box = rig.page.get_used_rect()
				check(box.position.x>0 and box.end.x<256 and box.position.y>0 and box.end.y<=162,"fits its page %d %s" % [boss,g.id])
				if boss==2:
					for leg in rig.joints:
						check(absf(leg.a.distance_to(leg.j)-17)<1.2 and absf(leg.j.distance_to(leg.b)-17)<1.2,"bone length "+g.id)
						# Elbows bend back, knees bend forward.
						var side = (leg.j.x-lerpf(leg.a.x,leg.b.x,0.5))
						check(side>=-0.6 if leg.hind else side<=0.6 or absf(leg.a.y-leg.b.y)<14,"joint direction "+g.id)

# Every combination must load, run and reach both endings without an error.
func endings():
	for boss in 3:
		for level in 3:
			for slot in 4:
				Loadout.slot = slot
				Loadout.boss = boss
				Loadout.level = level
				var a = Arena.new()
				a.f = a.Fight.new(Loadout.equipped(),Loadout.enemy())
				for i in 500:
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

func _init():
	seed(7)
	difficulty()
	iella()
	volkar()
	rigs()
	endings()
	print("M3 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

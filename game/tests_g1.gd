extends SceneTree
const L = preload("res://loadout.gd")
const F = preload("res://fight.gd")
var failures := 0

func check(ok,msg):
	if not ok:
		print("FAIL ",msg," ",L.slot)
		failures += 1

func battle(i):
	L.boss = i
	var f = F.new(L.equipped(),L.enemy())
	f.boss.intro = 0
	f.boss.phase = 2
	f.time = 100
	f.p.x = f.b.x-30
	return f

func _init():
	for slot in L.TYPES.size():
		L.slot = slot
		garon()
		iella()
		volkar()
		orgon()
		karsha()
		marionetta()
		serin()
		weapon_contacts()
	var p = L.Profile
	var base = p.loot("garon","normal",p.grade("garon",90,0,0,0))
	var prize = p.win("garon","normal",90,0,0,0,2)
	check(prize.loot.garon1==base.garon1+2 and p.amount("garon1")==prize.loot.garon1,"payment")
	print("G1 failures = ",failures)
	quit(int(failures>0))

func garon():
	var f = battle(0)
	var g = f.boss
	g.raise(f,"bash")
	f.strike(10,0)
	check(g.hp==g.cfg.hp,"wall")
	f.guard = f.time
	f.receive(g.beat)
	check(g.stun==180,"bash")
	var rear = battle(0)
	rear.boss.raise(rear,"bash")
	rear.p.x = rear.b.x+30
	rear.step()
	check(rear.boss.stun==180,"flank")
	g.hp = g.cfg.hp
	for h in [0,25,25,50]:
		f.p.y = f.cfg.floor-h
		if g.broken[1]>=0: f.p.x = f.b.x+30
		f.strike(g.rule.durability/f.weapon.config.get("might",1)+1,0)
		check(g.armor(f,1)==1.5,"weak")
	check(-100 not in g.broken and g.awards.size()==2,"armor")


func iella():
	var f = battle(1)
	var g = f.boss
	check(not g.contact(f,Rect2(0,0,480,200)),"ground")
	f.grounded = false
	for i in 2: f.strike_box(Rect2(g.lamp(i),Vector2.ONE),10,0)
	g.reflect(f,g.cfg.beats.homing)
	for n in 60: g.update_shots(f)
	check(g.stun==240 and g.awards.size()==2,"lanterns")
	f.weapon.hit_kind = "light"
	check(g.worth(f)[0]==1,"shield open")
	f.time += 1200
	g.always(f)
	check(g.lit.count(true)==1 and g.worth(f)[0]<1,"relight")

func volkar():
	var f = battle(2)
	var g = f.boss
	g.mark = f.p
	check(not g.ground_dive(f),"miss rod")
	g.mark.x = g.rule.rods[0]
	check(g.ground_dive(f) and g.stun==180 and g.hp==g.cfg.hp-g.rule.shock,"rod")
	f.guard = f.time
	f.receive(g.cfg.beats.orbs)
	check(g.worth(f)==[1.2,1.3],"electric")
	f.time += 300
	check(g.worth(f)==[1.0,1.0],"expire")
	g.raise(f,"charge")
	g.fire(f)
	check(g.zones.size()==4,"spread")

func orgon():
	var f = battle(3)
	var g = f.boss
	var box = Rect2(g.key_at(),Vector2.ONE)
	check(not g.contact(f,box),"too low")
	f.p = g.key_at()
	for n in 3: f.strike_box(box,10,0)
	check(g.rewind and g.stun==240,"rewind")
	g.stun = 0
	f.time = 1800-66
	g.clockwork(f)
	f.time = 1800
	g.clockwork(f)
	f.p = Vector2(10,g.blade(f).position.y)
	f.time += 1
	g.clockwork(f)
	check("ride" in g.awards,"minute")
	var missed = battle(3)
	missed.time = 1800
	missed.boss.clockwork(missed)
	check(missed.boss.minute<0,"no sweep without warning")

func karsha():
	var safe = battle(4)
	safe.roll_at = safe.time-4
	safe.inv_end = safe.time+8
	safe.receive(safe.boss.cfg.beats.jaws)
	check(not safe.boss.belly,"dodge jaws")
	for success in [true,false]:
		var f = battle(4)
		var g = f.boss
		f.receive(g.cfg.beats.jaws)
		check(g.belly==180,"swallowed")
		for n in 180:
			f.step({"light":true} if success and n%8==0 else {})
			if not g.belly: break
		check((f.hp==f.max_hp)==success and (g.hp<g.cfg.hp)==success,"escape")

func marionetta():
	var f = battle(5)
	var g = f.boss
	check(not g.sheltered(f,g.cfg.beats.tie),"castle")
	var stair = g.terrain(f)[0]
	f.p = Vector2(stair[1]-1,stair[2])
	f.motion(0,false,false)
	check(f.grounded and f.p.y==stair[2],"stairs")
	f.p.x = g.spot_x(f)
	check(g.armor(f,1)==1.15,"light")
	for scene in [1,2]:
		g.hp = g.cfg.hp*(3-scene)/3.0
		for i in 60: g.tick(f)
		check(g.scene==scene,"act")
		f.p.x = g.rule.trees[0]
		check(g.sheltered(f,g.cfg.beats.net)==(scene==1),"cover")
	g.tick(f)
	check(f.shove!=0,"storm wind")
	f.p.x = 15
	check((g.armor(f,1)>1)==(L.slot in [3,5]),"storm range")

func serin():
	var f = battle(6)
	var g = f.boss
	f.p.x = f.b.x-56
	g.raise(f,"moon1")
	f.guard = f.time-12
	f.receive(g.beat)
	check(g.awards.is_empty(),"ordinary guard")
	g.warn = 19
	var before = g.preview(f)
	g.warn -= 1
	check(before.a!=g.preview(f).a and g.warn==18,"mirror timing")
	g.moon = 2
	check(g.mirror_x()<g.origin or g.face<0 and g.mirror_x()>g.origin,"opposite")
	for n in [1,2]:
		f.time = n*660
		g.always(f)
		check(g.moon==n,"moon")
		f.guard = f.time
		f.receive(g.beat)
	check(g.awards.size()==2,"read both")

func weapon_contacts():
	for i in [1,3]:
		var f = battle(i)
		var g = f.boss
		g.gap = 300
		var target = g.lamp(0) if i==1 else g.key_at()
		f.face = 1 if i==1 else -1
		f.p = target+Vector2(-25*f.face,18)
		f.grounded = false
		f.vy = -100
		for t in 25:
			f.step({"light":true,"repeat_light":true} if t==0 else {})
		check(not g.lit[0] if i==1 else g.turns>0 or g.rewind,"weapon contact "+str(i))

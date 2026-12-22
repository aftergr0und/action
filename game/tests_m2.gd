extends SceneTree
const Fight = preload("res://fight.gd")
const Loadout = preload("res://loadout.gd")
var checks := 0
var failures := 0

func check(ok,label):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func fresh(slot,dist=39):
	var f = Fight.new(Loadout.TYPES[slot].new())
	f.weapon.config.might = 1 # the moves own numbers, before the weapon-wide balance
	f.boss.intro = 0
	# These checks read base damage; tests_v2.gd covers the combo bonus.
	f.cfg.combo_bonus = [0,0,0]
	f.boss.gap = 9999
	f.b.x = f.p.x+dist
	return f

func ticks(f,n,keys={}):
	for i in n:
		f.step(keys)

func finish(f):
	for i in 150:
		if not f.weapon.move:
			return
		f.step()
	check(false,"move timeout "+f.weapon.move)

func roll(f):
	f.step({"dodge":true})
	ticks(f,4)
	f.receive(f.boss.cfg.beats.cut)
	check(f.dodges==1,"perfect dodge")

func hammer():
	var f = fresh(1)
	var w = f.weapon
	f.step({"parry":true})
	ticks(f,5)
	check(f.parry_grade()==2,"hammer 5 frames")
	f.receive(f.boss.cfg.beats.cut)
	check(f.boss.meter==36,"double parry")
	f.step({"parry":true})
	ticks(f,8)
	check(f.parry_grade()==1,"hammer 8 frames")
	f.receive(f.boss.cfg.beats.cut)
	check(f.boss.meter==44,"double guard")
	f = fresh(1)
	for i in 2:
		f.step({"light":true})
		check(f.weapon.move=="h"+str(i+1),"hammer combo")
		finish(f)
	check(f.boss.meter>0 and f.boss.hp==f.boss.cfg.hp-34,"hammer second stagger")
	f.step({"heavy":true})
	check(f.weapon.level==1,"JJ K")
	f = fresh(1)
	roll(f)
	ticks(f,14)
	f.step({"heavy":true})
	check(f.weapon.level==2,"evade K")
	f = fresh(1)
	roll(f)
	f.step({"heavy":true})
	ticks(f,13,{"held":true})
	check(f.weapon.charging and f.weapon.level==2,"queue perfect dodge K")
	for duration in [1,23,24,53,54,89,90]:
		f = fresh(1)
		w = f.weapon
		f.step({"heavy":true})
		ticks(f,duration-1,{"held":true})
		f.step()
		var tier = 3 if duration>=90 else (2 if duration>=54 else (1 if duration>=24 else 0))
		check(w.level==tier and w.move==["tap","smash1","smash2","smash3"][tier],"charge "+str(duration))
		finish(f)
		check(w.energy==w.stats.gain,"charge impact")
	f = fresh(1)
	f.step({"heavy":true})
	f.receive(f.boss.cfg.beats.duel)
	check(f.weapon.charging and is_equal_approx(f.hp,100-25*f.boss.mod.damage*0.7*f.weapon.config.frail),"super armor")
	f.weapon.energy = 100
	f.weapon.cancel()
	f.step({"heavy":true})
	check(f.weapon.move=="collapse" and f.weapon.energy==0,"collapse")
	finish(f)
	check(f.boss.meter==54,"collapse stagger")
	f = fresh(1)
	f.boss.stun = 100
	f.step({"light":true})
	finish(f)
	check(is_equal_approx(f.boss.cfg.hp-f.boss.hp,14*1.69),"hammer stun multiplier")
	for dist in [-85,110]:
		f = fresh(1,dist)
		f.step({"skill":true})
		check(f.weapon.ready_at-f.time==600,"quake cooldown")
		finish(f)
		check(f.boss.cfg.hp-f.boss.hp==40,"both directions")
		f.step({"skill":true})
		check(not f.weapon.move,"cooldown blocks repeat")
	f = fresh(1)
	f.b.y -= 10
	f.step({"skill":true})
	finish(f)
	check(f.boss.meter==0,"no quake in air")
	f.step({"jump":true})
	ticks(f,12)
	f.b.y = f.cfg.floor
	f.step({"heavy":true})
	check(f.weapon.move=="drop" and f.boss.meter==0,"drop waits")
	finish(f)
	check(f.grounded and f.boss.meter>0,"landing hit")

func dual():
	var f = fresh(2)
	for i in 5:
		f.step({"light":true})
		check(f.weapon.move=="d"+str(i+1),"dual "+str(i))
		finish(f)
	check(f.weapon.energy==24,"six connections")
	f.weapon.energy = 50
	check(f.weapon.rate()==1.15,"50 heat")
	f.weapon.energy = 100
	check(f.weapon.rate()==1.3 and f.weapon.movement()==1.1,"100 heat")
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.energy==60,"hurt heat")
	f = fresh(2)
	f.step({"dodge":true})
	f.step({"light":true})
	check(f.weapon.move=="d1" and not f.dodge_grade(),"roll cancel")
	f = fresh(2)
	f.step({"dodge":true})
	ticks(f,23)
	f.step({"dodge":true})
	check(f.roll_at==25,"six recovery frames")
	f = fresh(2,70)
	roll(f)
	check(f.weapon.energy==20,"evade heat")
	f.step({"light":true})
	check(f.weapon.move=="shadow","evade J")
	finish(f)
	check(f.p.x>f.b.x and f.boss.hp<f.boss.cfg.hp,"shadow behind")
	f = fresh(2)
	f.step({"jump":true})
	ticks(f,8)
	f.step({"jump":true})
	for i in 4:
		f.step({"light":true})
		check(f.weapon.move=="a"+str(i+1),"air combo")
		finish(f)
	check(not f.grounded and f.weapon.config.extra_gravity<f.weapon.config.gravity,"double jump float")
	f.step({"heavy":true})
	check(f.weapon.move=="plunge" and f.vy>0,"air chain ends in a dive")
	f = fresh(2)
	f.step({"jump":true})
	ticks(f,8)
	f.step({"heavy":true})
	check(f.weapon.move=="spin" and f.vy<0,"spin lift")
	for extended in [false,true]:
		f = fresh(2)
		for i in (3 if extended else 0):
			f.step({"light":true})
			finish(f)
		var hp = f.boss.hp
		f.step({"heavy":true})
		check(f.weapon.stats.active==(48 if extended else 24),"spin duration")
		finish(f)
		check(hp-f.boss.hp==(36 if extended else 18),"spin damage")
	f = fresh(2,6)
	f.step({"skill":true})
	finish(f)
	check(f.weapon.hits==6,"close flurry stays in range")
	for enhanced in [false,true]:
		f = fresh(2,120)
		f.weapon.energy = 100 if enhanced else 0
		f.step({"skill":true})
		check(f.weapon.energy==(50 if enhanced else 0) and f.weapon.ready_at-f.time==480,"flurry cost and cooldown")
		f.receive(f.boss.cfg.beats.duel)
		check(f.hp==100,"invincible")
		finish(f)
		check(f.weapon.hits==(10 if enhanced else 6) and f.boss.cfg.hp-f.boss.hp==(60 if enhanced else 36),"flurry hits")

func bow():
	# Never rooted: full speed while shooting, 70% while drawing.
	var f = fresh(3,150)
	var c = f.weapon.config
	f.step({"light":true,"left":true})
	check(is_equal_approx(f.p.x,f.cfg.spawn-f.cfg.speed/60) and f.face==1,"moving fire keeps facing the boss")
	var count = 0
	for i in 60:
		if f.weapon.age==1: count += 1
		f.step({"repeat_light":true,"left":true})
	check(count>=4 and f.boss.hp<f.boss.cfg.hp,"rapid fire on the run %d" % count)
	for air in [false,true]:
		f = fresh(3,145)
		if air:
			f.step({"jump":true})
			ticks(f,10)
		f.step({"heavy":true})
		var x = f.p.x
		var y = f.p.y
		ticks(f,20,{"held":true,"left":true})
		check(f.weapon.charging and is_equal_approx(x-f.p.x,20*f.cfg.speed*c.walk*(c.air_run if air else 1.0)/60),"draws on the move")
		if air: check(not f.grounded and f.p.y<y+12,"hangs in the air")
		ticks(f,int(c.charge)-18 if not air else 4,{"held":true})
		f.step()
		check(f.weapon.move==("sky" if air else "pierce"),"full draw")
		if air: check(f.vy<=-c.kickback+30,"the shot lifts the archer")
		ticks(f,40)
		check(f.boss.hp<f.boss.cfg.hp,"drawn arrow hits")
	f = fresh(3,145)
	f.step({"heavy":true})
	f.step()
	check(f.weapon.move=="tap","a short press is a quick shot")
	# Dodge shot, then the landing shot.
	f = fresh(3,145)
	f.step({"dodge":true,"left":true})
	f.step({"light":true})
	check(f.weapon.move=="retreat" and f.weapon.arrows.size()==3 and f.weapon.arrows.all(func(a): return a.v.x>0) and f.face==1,"backflip fan")
	ticks(f,18)
	f.step({"heavy":true})
	ticks(f,2)
	check(f.weapon.move=="snap","landing shot")
	# A dodge cuts a shot short, and so does a jump.
	for key in ["dodge","jump"]:
		f = fresh(3,145)
		f.step({"light":true})
		ticks(f,5)
		f.step({key:true})
		check(f.roll_at==f.time if key=="dodge" else not f.grounded,"shot gives way to "+key)
	# Close in: the kick, the recoil and point blank.
	f = fresh(3,40)
	f.step({"heavy":true})
	check(f.weapon.move=="kick","kick up close")
	var p = f.p
	ticks(f,14)
	check(not f.grounded and f.extra and f.p.x<p.x-10 and f.boss.hp<f.boss.cfg.hp,"kicks off the boss into the air")
	# One more kick in the air, then not until the feet touch the ground; never out of sight.
	var kicks = 0
	var flights = []
	var top = f.p.y
	f = fresh(3,30)
	for i in 900:
		f.boss.gap = 9000
		var was = f.weapon.move
		f.step({"heavy":true,"jump":i%9==0,"right" if f.b.x>f.p.x else "left":true} if i%9==0 else {"heavy":true,"right" if f.b.x>f.p.x else "left":true})
		if f.weapon.move=="kick" and was!="kick": kicks += 1
		if f.grounded:
			flights.append(kicks)
			kicks = 0
		top = minf(top,f.p.y)
	check(flights.max()<=2 and flights.max()>=1,"one kick a flight, besides the one that starts it %s" % flights.max())
	check(f.cfg.floor-top<140,"stays in sight %d" % (f.cfg.floor-top))
	f = fresh(3,60)
	f.step({"heavy":true})
	check(f.weapon.move!="kick","too far for the kick")
	var dealt = []
	for distance in [40,150]:
		f = fresh(3,distance)
		f.step({"light":true})
		ticks(f,25)
		dealt.append(f.boss.cfg.hp-f.boss.hp)
	check(is_equal_approx(dealt[0],dealt[1]*c.point_blank),"point blank")
	# Over the boss's head.
	f = fresh(3,60)
	f.step({"dodge":true,"left":true})
	ticks(f,int(f.cfg.roll))
	f.step({"heavy":true})
	check(f.weapon.move=="flip","somersault after a dodge")
	for i in 90:
		if not f.grounded: f.step()
	check(f.p.x>f.b.x and f.face==-1,"lands behind the boss")
	# Perfect dodge: the boss crawls, the archer does not.
	f = fresh(3,145)
	f.boss.gap = 9000
	f.weapon.evaded(f)
	var rest = f.boss.gap
	ticks(f,40,{"repeat_light":true})
	check(rest-f.boss.gap==16 and f.weapon.move=="focus","time slows to two fifths")
	# Perfect parry: an arrow straight back.
	f = fresh(3)
	f.step({"parry":true})
	ticks(f,8)
	f.receive(f.boss.cfg.beats.cut)
	check(f.weapon.arrows.size()==1 and f.weapon.energy==c.perfect,"parry returns an arrow")
	# Wind gathers on the move only, then becomes a gale.
	var winds = []
	for keys in [{},{"left":true}]:
		f = fresh(3,145)
		for i in 60: f.step({"repeat_light":true}.merged(keys))
		winds.append(f.weapon.energy)
	check(winds[1]>=winds[0]*3+6,"standing still gathers no wind "+str(winds))
	f = fresh(3,145)
	f.weapon.energy = c.capacity
	f.step()
	p = f.p.x
	f.step({"left":true})
	check(f.weapon.gale() and is_equal_approx(p-f.p.x,f.cfg.speed*c.gale_speed/60),"gale")
	f.step({"jump":true})
	var jumps = 0
	for i in 3:
		ticks(f,12)
		f.step({"jump":true})
		jumps += int(f.flip_at==f.time)
	check(jumps==2,"one more jump in the gale %d" % jumps)
	ticks(f,int(c.gale))
	check(not f.weapon.gale() and f.weapon.energy<c.capacity,"gale passes")
	# The branded arrow drinks hits and goes off on R.
	f = fresh(3,145)
	f.weapon.skill(f,1)
	ticks(f,30)
	check(f.weapon.branded_until>f.time,"brand sticks")
	ticks(f,60,{"repeat_light":true})
	var stacks = f.weapon.stacks
	var hp = f.boss.hp
	f.weapon.skill(f,1)
	check(stacks>=4 and hp-f.boss.hp>=(c.moves.detonate.damage+stacks*c.brand_stack)*0.99 and not f.weapon.branded_until,"brand goes off")

func run():
	hammer()
	dual()
	bow()
	for i in Loadout.TYPES.size():
		Loadout.slot = i
		var dummy = load("res://training.tscn").instantiate()
		root.add_child(dummy)
		dummy.f.p.x = dummy.f.b.x-40
		dummy.pending.light = true
		for n in 40:
			dummy.advance_frame()
		check(dummy.total>0 and dummy.recent>0 and dummy.f.boss.hp==dummy.f.boss.cfg.hp,"training "+str(i))
		dummy.free()
	print("M2 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("run")

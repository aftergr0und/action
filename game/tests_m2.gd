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
	ticks(f,6)
	check(f.parry_grade()==1,"hammer 6 frames")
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
	check(f.weapon.charging and is_equal_approx(f.hp,100-25*f.boss.cfg.normal.damage*0.7),"super armor")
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
	check(f.vy<0,"spin lift")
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
	var f = fresh(3,150)
	f.step({"light":true,"right":true})
	check(is_equal_approx(f.p.x,f.cfg.spawn+f.cfg.speed*0.7/60),"moving fire")
	var count = 0
	for i in 60:
		if f.weapon.age==1:
			count += 1
		f.step({"repeat_light":true})
	check(count==4 and f.boss.hp<f.boss.cfg.hp,"four shots per second")
	for delay in [7,8]:
		f = fresh(3)
		var x = f.p.x
		f.step({"parry":true})
		ticks(f,delay)
		f.receive(f.boss.cfg.beats.cut)
		check(f.p.x<x and f.weapon.energy==int(delay==7),"kick window")
		f.step({"heavy":true})
		check(f.weapon.move=="pierce" and f.weapon.energy==int(delay==7),"kick free K")
	f = fresh(3)
	roll(f)
	check(f.weapon.energy==1,"bow dodge charge")
	for i in 4:
		f.weapon.evaded(f)
	check(f.weapon.energy==3,"focus cap")
	ticks(f,14)
	f.step({"heavy":true})
	check(f.weapon.energy==2 and f.weapon.move=="pierce","focus immediate")
	f = fresh(3)
	f.step({"dodge":true,"left":true})
	f.step({"light":true})
	check(f.weapon.arrows.size()==3 and f.weapon.arrows[0].v.x>0 and f.weapon.arrows[0].v.y!=0,"retreat fan")
	for air in [false,true]:
		f = fresh(3,145)
		if air:
			f.step({"jump":true})
			ticks(f,6)
			f.step({"jump":true})
		var p = f.p
		f.step({"heavy":true})
		ticks(f,29 if air else 47,{"held":true,"right":true})
		check(f.weapon.charging and f.p==p,"charge lock")
		f.step({"held":true})
		check(f.weapon.move==("sky" if air else "pierce") and f.p.x<p.x,"charge release")
		ticks(f,13)
		check(f.weapon.arrows.size()==1 and f.weapon.arrows[0].hit,"pierce continues")
		ticks(f,20)
		check(f.boss.cfg.hp-f.boss.hp==f.weapon.stats.damage,"one hit per arrow")
	f = fresh(3)
	f.step({"light":true})
	finish(f)
	check(is_equal_approx(f.boss.cfg.hp-f.boss.hp,0.7*f.weapon.stats.damage),"close penalty")
	f = fresh(3,170)
	f.aim = f.b
	f.step({"skill":true})
	check(f.weapon.ready_at-f.time==720,"rain cooldown")
	ticks(f,7)
	check(f.weapon.target==f.b and f.weapon.rain_until-f.time==180,"mouse rain duration")
	ticks(f,200)
	check(f.boss.cfg.hp-f.boss.hp==45,"rain total")

func run():
	hammer()
	dual()
	bow()
	for i in 4:
		var scene = load("res://arena.tscn").instantiate()
		root.add_child(scene)
		var key = InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_1+i
		scene._unhandled_key_input(key)
		key.keycode = KEY_ENTER
		scene._unhandled_key_input(key)
		check(not scene.selecting and scene.f.weapon.get_script()==Loadout.TYPES[i],"select "+str(i))
		scene.free()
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

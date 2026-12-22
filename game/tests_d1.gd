extends SceneTree
# Keys pressed a moment early are not dropped, perfect answers pay, lost health can be won back.

const Loadout = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
var checks := 0
var failures := 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL "+label)

func fight(boss=0,level="normal",slot=0):
	var f = Fight.new(Loadout.TYPES[slot].new(),Loadout.BOSSES[boss].new(level))
	f.boss.intro = 0
	f.boss.gap = 9999
	return f

func rest(f,n,keys={}):
	for i in n: f.step(keys)

func keys():
	# Away from the boss at the end of a swing goes away, not where the blade points.
	var f = fight()
	f.b.x = f.p.x+60
	f.step({"light":true})
	while not f.weapon.can_cancel(): f.step({"left":true})
	check(f.weapon.move!="","still in the swing")
	f.step({"dodge":true,"left":true})
	check(f.roll_at==f.time and f.roll_face==-1,"dodges where the key points")
	# Dodge and parry pressed while recovering from a dodge.
	for pair in [["dodge",f.cfg.buffer],["parry",f.cfg.parry_buffer]]:
		f = fight()
		f.step({"dodge":true})
		var first = f.roll_at
		rest(f,int(f.cfg.roll+f.cfg.recovery)-4)
		f.step({pair[0]:true})
		rest(f,5)
		check(f.roll_at>first if pair[0]=="dodge" else f.guard>first,pair[0]+" waits for the recovery")
		f = fight()
		f.step({"dodge":true})
		first = f.roll_at
		rest(f,int(f.cfg.roll+f.cfg.recovery-pair[1])-4)
		f.step({pair[0]:true})
		rest(f,20)
		check(f.roll_at==first and f.guard<0,pair[0]+" far too early is forgotten")
	# The later key wins.
	f = fight()
	f.step({"light":true})
	while f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-f.weapon.age>f.weapon.config.cancel+4: f.step()
	f.step({"dodge":true})
	f.step({"parry":true})
	var began = f.time
	while f.time<began+20 and f.guard<0: f.step()
	check(f.guard>=0 and f.roll_at<0,"the parry replaced the dodge")
	# A jump just before landing.
	f = fight()
	f.step({"jump":true})
	rest(f,3)
	f.step({"jump":true})
	while f.p.y+f.vy/60.0*5<f.cfg.floor or f.vy<0: f.step()
	check(not f.grounded and not f.extra,"both jumps are spent")
	f.step({"jump":true})
	rest(f,8)
	check(not f.grounded and f.vy<0 and f.extra,"jumps again on landing")
	f = fight()
	f.step({"jump":true})
	rest(f,50)
	check(f.grounded and f.landing>0,"one press, one jump")
	# Off a ledge.
	f = fight()
	f.p = Vector2(62,195)
	f.step()
	while f.grounded: f.step({"right":true})
	rest(f,2)
	f.step({"jump":true})
	check(f.vy<0 and f.extra,"a late jump off a ledge is a full one")
	# A potion pressed in the middle of a swing.
	f = fight()
	f.hp = 40
	f.step({"light":true})
	while f.weapon.stats.wind+f.weapon.stats.active+f.weapon.stats.end-f.weapon.age>4: f.step()
	f.step({"potion":true})
	rest(f,6)
	check(f.drink_until>f.time and f.potions==f.cfg.potions-1,"the potion follows the swing")
	# The entrance.
	f = fight()
	f.boss.intro = int(f.boss.cfg.salute)
	f.step({"left":true})
	check(f.boss.intro>f.cfg.entrance,"walking does not cut the entrance")
	f.step({"light":true})
	check(f.boss.intro<=f.cfg.entrance,"an action does")

func answers():
	for how in ["dodge","parry"]:
		var f = fight()
		f.step()
		f.boss.id = "cut"
		f.boss.beat = f.boss.cfg.beats.cut
		f.boss.serial = 7
		check(is_equal_approx(f.boss.give(),f.boss.FLOW.guard),"braced")
		if how=="dodge":
			f.roll_at = f.time-3
			f.inv_end = f.cfg.inv_end
		else: f.guard = f.time
		var hp = f.hp
		f.receive(f.boss.beat)
		check(f.hp==hp and f.boss.bared>0 and f.boss.give()==1.0,how+" breaks the guard")
		check(f.boss.answers==1,how+" counts")
		f.boss.answered()
		check(f.boss.answers==1,"once for each attack")
	var g = fight().boss
	g.mod.bout = 8
	g.run = 5
	check(not g.tired_out(),"no answers, a full assault")
	g.answers = 2
	check(not g.tired_out(),"two are not enough")
	g.answers = 8
	check(g.tired_out(),"three blows saved")
	g.run = 4
	check(not g.tired_out(),"never more than the share")
	g.collect()
	check(g.answers==0,"each assault starts anew")

func rally():
	var f = fight()
	f.step()
	f.receive(f.boss.cfg.beats.cut)
	var low = f.hp
	var lost = f.max_hp-low
	check(is_equal_approx(f.rally,lost*f.cfg.rally),"part of the loss can come back")
	f.weapon.hit_kind = "thorns"
	f.strike(500,0)
	check(f.hp==low,"not by things that strike on their own")
	f.weapon.hit_kind = "j1"
	f.strike(10,0)
	check(is_equal_approx(f.hp,low+10*f.cfg.rally_hit),"a blow wins some back")
	f.strike(500,0)
	check(is_equal_approx(f.hp,low+lost*f.cfg.rally) and "rally" in f.events,"never more than that")
	f = fight()
	f.step()
	f.receive(f.boss.cfg.beats.cut)
	low = f.hp
	rest(f,int(f.cfg.rally_time)+1)
	f.weapon.hit_kind = "j1"
	f.strike(500,0)
	check(f.hp==low,"too late")
	f.receive(f.boss.cfg.beats.cut)
	f.hp = 0
	f.strike(500,0)
	check(f.hp==0,"nor from death")

func _init():
	keys()
	answers()
	rally()
	print("D1 checks = %d failures = %d" % [checks,failures])
	quit(1 if failures else 0)

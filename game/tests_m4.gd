extends SceneTree
# Growth rules, saving, and one full trip through the game's screens with real key events.

const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const L = preload("res://loadout.gd")
const Fight = preload("res://fight.gd")
var checks := 0
var failures := 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL "+label)

func rich():
	P.data = P.fresh()
	for id in P.G.materials:
		P.data.materials[id] = 5000

func economy():
	P.data = P.fresh()
	check(P.data.items.size()==P.G.weapons.size() and P.data.equipped.weapon=="katana","start with every basic weapon, katana in hand")
	check(P.catalogue().size()==P.G.weapons.size()*(1+P.G.bosses.size())+P.G.bosses.size()*3,"a weapon of each type per boss, three armour parts")
	check(not P.craft("garon_helm") and P.data.materials.is_empty(),"cannot craft for free")
	P.data.materials = {"steel":3,"garon1":3}
	check(P.craft("garon_helm") and P.amount("steel")==0 and P.amount("garon1")==0,"crafting pays exactly")
	check(not P.craft("garon_helm"),"no double crafting")
	P.data.materials = {"steel":99,"garon1":1}
	var before = P.data.materials.duplicate()
	check(not P.craft("garon_armor") and P.data.materials==before,"a failed purchase takes nothing")
	for id in P.catalogue():
		var info = P.info(id)
		check(info.name!="" and info.text!="","described "+id)
	rich()
	for level in 20:
		var need = P.upgrade_cost("katana")
		check(need.has("garon2")==(level>=3) and need.has("garon3")==(level>=6),"rare from +4, core from +7")
		check(need.has("night")==(level>=10) and need.has("abyss")==(level>=15),"crystals from +11, eyes from +16")
		check(P.slots("katana")==[0,0,0,1,1,1,2,2,2,3,3,3,3,3,3,4,4,4,4,4][level],"rune slots at %d" % level)
		var steel = P.amount("steel")
		check(P.upgrade("katana") and P.amount("steel")==steel-need.steel,"upgrade pays")
	check(not P.upgrade("katana") and P.data.items.katana.level==20 and P.slots("katana")==4,"stops at +20")
	check(is_equal_approx(P.totals().attack,minf(1.9,P.ceiling("attack",10))),"+20 is +90%, under a raised ceiling")
	P.data.items.katana.level = 10
	check(is_equal_approx(P.totals().attack,1.6),"+10 is +60%")

func runes():
	rich()
	for kind in P.G.runes:
		for n in [1,2,3,4,5]:
			var id = kind+str(n)
			var need = P.rune_cost(id)
			check(P.carve(id) and P.data.runes[id]==1 and not need.is_empty(),"carve "+id)
			if P.G.runes[kind].from!="steel":
				check(need.has(P.G.runes[kind].from+str(mini(n,3))),"grade material "+id)
	check(not P.attach("katana","power3"),"no slot before +3")
	for i in 6:
		P.upgrade("katana")
	check(P.attach("katana","power3") and P.data.runes.power3==0,"attach")
	check(not P.attach("katana","power1"),"one of each kind per item")
	check(P.attach("katana","counter3") and not P.attach("katana","life3"),"two slots at +6")
	check(is_equal_approx(P.totals().attack,1.36*1.08) and is_equal_approx(P.totals().counter,0.3),"runes count")
	check(P.detach("katana","power3") and P.data.runes.power3==1 and not P.detach("katana","power3"),"detach returns the rune")
	# Caps.
	var equipped = {"weapon":"katana_volkar","helm":"iella_helm","armor":"iella_armor","charm":"iella_charm"}
	var items = {}
	for slot in equipped:
		items[equipped[slot]] = {"level":10,"runes":["power3","mana3","counter3"]}
	var sum = P.totals(equipped,items)
	check(sum.attack<=1.8001 and sum.cooldown>=0.5999 and sum.counter<=0.6001,"caps hold")
	for item in items.values():
		item.runes = ["wall3","ember3","thunder3"]
	sum = P.totals(equipped,items)
	check(sum.guard==0.9 and sum.ember==3 and sum.breaks<=1.4001,"grades do not stack past the best")

func sets():
	rich()
	for part in ["garon_helm","garon_armor"]:
		P.craft(part)
		P.equip(part)
	check(P.totals().heal==3 and not P.totals().has("vow"),"two parts")
	P.craft("garon_charm")
	P.equip("garon_charm")
	check(P.totals().vow==0.2,"three parts")
	P.equip("garon_charm")
	check(P.data.equipped.charm=="" and not P.totals().has("vow"),"taking a part off")
	check(not P.equip("iella_helm"),"cannot wear what you do not own")

func duel(gear,slot=0):
	var f = Fight.new(L.TYPES[slot].new())
	f.boss.intro = 0
	f.boss.gap = 9999
	f.outfit(gear)
	f.b.x = f.p.x+30
	return f

func wound(f,amount=10.0):
	var hp = f.boss.hp
	f.strike(amount,0)
	return hp-f.boss.hp

func combat():
	var red = {"damage":20,"parry":true,"color":"red"}
	var f = duel({})
	check(is_equal_approx(wound(f),10.0),"bare hands")
	f = duel({"attack":1.5})
	check(is_equal_approx(wound(f),15.0),"attack")
	f = duel({"defense":1.25,"health":20})
	check(f.max_hp==120 and f.hp==120,"health")
	f.receive(red)
	check(is_equal_approx(f.hp,120-20*f.boss.mod.damage/1.25),"defense")
	f = duel({"crit":1.0})
	check(is_equal_approx(wound(f),15.0) and "critical" in f.events,"critical")

	f = duel({"heal":3,"vow":0.2,"guard_energy":1,"counter":0.3})
	f.hp = 50
	f.guard = f.time
	f.receive(red)
	check(f.hp==53 and f.weapon.energy==2,"perfect parry heals and fills energy")
	check(is_equal_approx(wound(f),15.0),"counter rune and vow on the first hit")
	check(is_equal_approx(wound(f),12.0),"only the vow afterwards")
	f.immune_until = 0
	f.receive(red)
	check(is_equal_approx(f.hp,53-10*f.boss.mod.damage),"next hit halved")
	f.immune_until = 0
	var hp = f.hp
	f.receive(red)
	check(is_equal_approx(f.hp,hp-20*f.boss.mod.damage),"but only once")
	f = duel({"vow":0.2})
	f.guard = f.time
	f.receive(red)
	f.time += 181
	check(is_equal_approx(wound(f),10.0),"vow lasts three seconds")

	for guard in [0.0,0.8,0.9]:
		f = duel({"guard":guard})
		f.time = 100
		f.guard = 100-12
		f.receive(red)
		check(is_equal_approx(f.hp,100-20*f.boss.mod.damage*minf(0.3,1-guard)),"wall rune %.1f" % guard)

	f = duel({"ember":2,"lantern":1})
	f.roll_at = f.time-4
	f.inv_end = f.cfg.inv_end
	f.receive(red)
	check(f.dodges==1 and f.boss.shots.size()==3,"perfect dodge fires lanterns")
	hp = f.boss.hp
	for i in 90:
		f.boss.update_shots(f)
	check(is_equal_approx(hp-f.boss.hp,27.0),"lanterns home in")

	f = duel({"double":0.25,"air":0.2})
	f.step({"jump":true})
	for i in 12:
		f.step()
	f.step({"jump":true})
	check(is_equal_approx(wound(f),14.5),"first hit after a double jump")
	check(is_equal_approx(wound(f),12.0),"then only the air bonus")
	f = duel({"double":0.6,"air":0.5,"counter":0.6})
	f.grounded = false
	f.leap_until = 99
	f.riposte_until = 99
	check(is_equal_approx(wound(f),18.0),"situational bonuses stop at +80%")

	f = duel({"storm":18})
	f.grounded = false
	check(is_equal_approx(wound(f),28.0) and is_equal_approx(wound(f),10.0),"lightning every two seconds")
	f.time += 121
	check(is_equal_approx(wound(f),28.0),"lightning again")

	f = duel({"reflect":2.0})
	f.boss = preload("res://iella.gd").new()
	f.boss.intro = 0
	f.boss.reflect(f,f.boss.cfg.beats.homing)
	hp = f.boss.hp
	for i in 90:
		f.boss.update_shots(f)
	check(is_equal_approx(hp-f.boss.hp,120.0),"reflected shots doubled")

	for slot in range(1,L.TYPES.size()):
		f = duel({"cooldown":0.7,"skill_lanterns":2},slot)
		f.weapon.energy = int(f.weapon.config.capacity)
		f.step({"skill":true})
		check(absi(f.weapon.ready_at-f.time-roundi(f.weapon.config.cooldown*0.7))<=1,"shorter cooldown %d" % slot)
		check(f.boss.shots.filter(func(x): return x.has("own")).size()==2,"skill lanterns %d" % slot)
	f = duel({"skill_lanterns":2})
	f.weapon.energy = 1
	f.weapon.decay_at = 999
	f.step({"skill":true})
	check(f.boss.shots.size()==2,"flash lanterns")
	f = duel({"speed":1.1})
	var x = f.p.x
	f.step({"left":true})
	check(is_equal_approx(x-f.p.x,135/60.0*1.1),"speed")

func progress():
	P.data = P.fresh()
	check(P.open("garon") and P.open("garon","normal") and not P.open("garon","hard"),"Garon easy and normal")
	check(not P.open("iella") and not P.open("volkar"),"others locked")
	var prize = P.win("garon","easy",60.0,0,20,50)
	check(prize.grade=="S" and prize.first and prize.loot=={"steel":12,"garon1":6,"garon2":1},"first clear doubles, S adds a rare")
	check(P.open("iella") and not P.open("garon","hard") and prize.news[0]=="이엘라 도전 가능" and "캠프: 강화 모루 등장" in prize.news,"unlocks Iella and the places of the camp")
	for i in range(1,P.G.bosses.size()-1):
		var key = P.G.gate.get(P.G.bosses[i+1],"easy")
		if key!="easy":
			P.win(P.G.bosses[i],"easy",100.0,4,5,20)
			check(not P.open(P.G.bosses[i+1]),"easy is not enough for the door after %d" % i)
		var opened = P.win(P.G.bosses[i],key,100.0,4,5,20)
		check(P.open(P.G.bosses[i+1]) and preload("res://loadout.gd").BOSS_NAMES[i+1].split(" ")[-1] in opened.news[0],"each first win opens the next boss %d" % i)
	prize = P.win("garon","easy",100.0,4,3,20)
	check(not prize.first and prize.loot.steel==6,"second clear pays once")
	check(P.record("garon","easy").grade=="S" and P.record("garon","easy").time==60.0 and P.record("garon","easy").clears==2,"best record stays")
	P.win("garon","normal",90.0,2,9,9)
	check(P.open("garon","hard"),"normal opens hard")
	check(P.loot("garon","hard","C").garon3==2 and not P.loot("garon","normal","S").has("garon3"),"cores only on hard")
	check(P.grade("garon",400.0,30,0,0)=="C" and P.grade("volkar",150.0,0,10,30)=="S","grades")
	for boss in P.G.bosses: check(P.goal(boss,"normal")>0 and P.G.climb[boss]>=1,"goal "+boss)
	var last = 0
	for level in P.G.levels:
		var power = P.power(P.recommended(level))
		check(power>last,"recommended power rises")
		last = power

func saving():
	P.path = "user://test_save.json"
	DirAccess.remove_absolute(P.path)
	check(not P.exists() and not P.restore(),"no save yet")
	rich()
	P.craft("katana_garon")
	P.equip("katana_garon")
	for i in 3:
		P.upgrade("katana_garon")
	P.carve("counter2")
	P.attach("katana_garon","counter2")
	P.win("garon","easy",70.0,1,9,9)
	var before = P.data.duplicate(true)
	var total = P.totals()
	P.data = P.fresh()
	check(P.restore() and P.data==before and P.totals()==total,"save and load give the same game")
	check(not FileAccess.file_exists(P.path+".tmp"),"no leftovers")
	for junk in ["","{","[]","{\"items\":3}"]:
		var file = FileAccess.open(P.path,FileAccess.WRITE)
		file.store_string(junk)
		file.close()
		check(not P.restore() and FileAccess.file_exists(P.path+".broken"),"damaged save is set aside")
	var file = FileAccess.open(P.path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"items":{"katana":{"level":99,"runes":["nope","power1",4]},"gun":{}},"equipped":{"weapon":"gun","helm":"garon_helm"},"materials":{"steel":-5,"gold":3},"records":{"garon":{"easy":{"time":"x"}}}}))
	file.close()
	check(P.restore(),"odd save loads")
	check(P.data.items.katana.level==20 and P.data.items.katana.runes==["power1"] and P.data.equipped.weapon=="katana" and P.data.equipped.helm=="" and P.amount("steel")==0 and P.data.records.garon.is_empty(),"but only with known values")
	DirAccess.remove_absolute(P.path)
	DirAccess.remove_absolute(P.path+".broken")

func settings():
	S.path = "user://test_settings.json"
	var legacy = FileAccess.open(S.path,FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"keys":{"parry":KEY_Q,"skill":KEY_L,"potion":KEY_R,"interact":KEY_E}}))
	legacy.close()
	S.restore()
	check(S.keys==S.defaults and S.keys.skill==KEY_R and S.keys.potion==KEY_C and S.keys.element2==S.keys.interact,"legacy controls migrate")
	check(S.text("{light}/{parry}")=="J/F","hints show keys")
	check(S.rebind("light",KEY_Z) and InputMap.action_get_events("light").any(func(e): return e is InputEventKey and e.physical_keycode==KEY_Z),"rebinding")
	check(InputMap.action_get_events("light").any(func(e): return e is InputEventMouseButton),"mouse stays")
	S.rebind("light",KEY_F)
	check(S.keys.light==KEY_F and S.keys.parry==KEY_Z,"a used key swaps")
	check(not S.rebind("light",KEY_ESCAPE),"Esc is reserved")
	check("F" in L.controls(0)[0][0],"control list follows")
	S.keys = S.defaults.duplicate()
	S.apply_keys()
	S.restore()
	check(S.keys.light==KEY_F and S.keys.parry==KEY_Z,"keys are remembered")
	S.restore()
	check(S.keys.light==KEY_F,"and stay after another start")
	S.keys = S.defaults.duplicate()
	S.apply_keys()
	DirAccess.remove_absolute(S.path)

func press(code):
	var event = InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	current_scene._unhandled_key_input(event)

func settle():
	for i in 3:
		await process_frame

func visit(name_):
	current_scene.quiet = 0
	for place in current_scene.PLACES:
		if place[2]==name_:
			current_scene.f.p.x = place[0]
	Input.action_press("interact")
	current_scene._physics_process(0)
	Input.action_release("interact")
	await process_frame
	check(current_scene.menu!=null and current_scene.menu.kind==name_,"opens "+name_)

func pick(id):
	var menu = current_scene.menu
	for i in 40:
		if menu.current()==id:
			return true
		press(KEY_S)
	check(false,"list has "+id)

# The table of expected results in docs/tasks/M2_M4_full_game.md, in order.
func journey():
	P.path = "user://test_journey.json"
	DirAccess.remove_absolute(P.path)
	S.path = "user://test_settings.json"
	change_scene_to_file("res://title.tscn")
	await scene_changed
	await settle()
	check(current_scene.menu.kind=="title" and current_scene.menu.current()=="새 게임","title")
	press(KEY_W)
	press(KEY_ENTER)
	await settle()
	check(current_scene.scene_file_path=="res://title.tscn","continue needs a save")
	press(KEY_S)
	press(KEY_ENTER)
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn" and P.exists(),"new game starts in camp")
	current_scene.set_physics_process(false)
	current_scene.f.p.x = 264
	current_scene.pending = {"light":true,"jump":true,"dodge":true}
	current_scene.walk({"held":true})
	check(current_scene.f.weapon.move=="" and current_scene.f.grounded and current_scene.f.roll_at<0,"no fighting in camp")
	current_scene.walk({"right":true})
	check(current_scene.f.p.x>264,"walking works")
	current_scene.f.p.x = 90
	current_scene.f.face = -1
	for i in 40:
		current_scene.pending = {"light":true}
		current_scene.walk({})
	check(current_scene.total>0,"the dummy corner allows attacks")

	await visit("rack")
	pick("hammer")
	press(KEY_E)
	check(P.data.equipped.weapon=="hammer" and current_scene.f.weapon.config.id=="hammer","rack swaps to the hammer")
	press(KEY_ESCAPE)
	check(current_scene.menu==null,"Esc closes")
	await visit("door")
	press(KEY_D)
	press(KEY_E)
	check(current_scene.menu.kind=="door" and not current_scene.menu.good,"Iella is locked")
	press(KEY_A)
	while current_scene.menu.row!=0:
		press(KEY_W)
	press(KEY_E)
	await settle()
	check(current_scene.scene_file_path=="res://arena.tscn" and current_scene.f.boss.level=="easy" and current_scene.f.weapon.config.id=="hammer","into the arena")
	await slay()
	check(current_scene.prize.first and P.amount("garon1")>=6 and P.open("iella"),"loot and unlock")
	Input.action_press("interact")
	current_scene._physics_process(0)
	Input.action_release("interact")
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn","back to camp")
	current_scene.set_physics_process(false)
	# The simulated key press is still "just pressed" for the new scene; a real one is not.
	current_scene.menu = null

	P.give({"steel":40,"garon1":30})
	await visit("forge")
	press(KEY_D)
	pick("garon_helm")
	press(KEY_E)
	check(P.owned("garon_helm"),"craft the helmet")
	press(KEY_ESCAPE)
	await visit("anvil")
	var power = P.power()
	pick("garon_helm")
	for i in 3:
		press(KEY_E)
	check(P.data.items.garon_helm.level==3 and P.slots("garon_helm")==1,"+3 opens a slot")
	press(KEY_ESCAPE)
	await visit("altar")
	pick("counter1")
	press(KEY_E)
	check(P.data.runes.counter1==1,"counter rune")
	press(KEY_ESCAPE)
	await visit("anvil")
	press(KEY_D)
	pick("garon_helm")
	press(KEY_E)
	pick("+counter1")
	press(KEY_E)
	check(P.data.items.garon_helm.runes==["counter1"],"rune attached")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	await visit("rack")
	press(KEY_D)
	pick("garon_helm")
	press(KEY_E)
	check(P.data.equipped.helm=="garon_helm" and P.power()>power,"worn and stronger")
	check(is_equal_approx(current_scene.f.gear.counter,0.1),"counts in a fight")
	for tab in L.TYPES.size():
		press(KEY_D)
	press(KEY_ESCAPE)

	await visit("dojo")
	check(current_scene.menu.hand==1 and current_scene.menu.tab==0 and P.points("hammer")>1,"the win taught the hammer")
	press(KEY_E)
	check(P.data.mastery.hammer.ranks[0]==1 and current_scene.f.build.active==0,"first skill learned and ready")
	press(KEY_ESCAPE)
	check(not P.unlocked("mage"),"the mage comes after Iella")
	P.win("iella","easy",90.0,3,10,10)
	P.give({"steel":15,"garon1":3})
	await visit("mage")
	press(KEY_E)
	check(P.data.elements.size()==1 and current_scene.menu.gift,"the mage grants an element")
	press(KEY_E)
	check(current_scene.menu.gift,"the reveal is not skipped at once")
	for i in 60: current_scene._physics_process(0)
	press(KEY_E)
	check(not current_scene.menu.gift and P.data.elements.size()==1,"then any key goes on")
	press(KEY_D)
	pick(P.data.elements.keys()[0])
	press(KEY_Q)
	check(P.data.worn[0]==P.data.elements.keys()[0] and current_scene.f.build.elements[0]==P.data.worn[0],"worn on Q")
	press(KEY_ESCAPE)

	# Quit and continue.
	var before = P.data.duplicate(true)
	P.data = P.fresh()
	press(KEY_ESCAPE)
	change_scene_to_file("res://title.tscn")
	await scene_changed
	await settle()
	check(current_scene.menu.current()=="이어하기","continue comes first")
	press(KEY_ENTER)
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn" and P.data==before,"everything is still there")
	current_scene.set_physics_process(false)

	# A second element on E, then R, Q and E in a real fight through the real keys.
	var second = "fire" if P.data.worn[0]!="fire" else "bolt"
	P.data.elements[second] = 1
	await visit("mage")
	press(KEY_D)
	pick(second)
	press(KEY_E)
	check(P.data.worn[1]==second,"worn on E")
	press(KEY_ESCAPE)
	L.boss = 0
	L.level = 1
	await visit("door")
	press(KEY_E)
	await settle()
	var fight = current_scene.f
	fight.boss.intro = 0
	fight.boss.gap = 9999
	for code in [KEY_R,KEY_Q,KEY_E]:
		var hp = fight.boss.hp
		fight.p.x = fight.b.x-50
		fight.face = 1
		await tap(code,70)
		check(fight.boss.hp<hp,OS.get_keycode_string(code)+" lands in a fight")
	check(fight.cast.ready[0]>0 and fight.cast.ready[1]>0,"both elements recharge")
	await slay()
	check(P.open("garon","hard"),"normal clear opens hard")
	L.level = 2
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	await settle()
	check(current_scene.f.boss.phases.size()==2 and current_scene.f.boss.cfg.patterns.any(func(x): return x.name=="맹세의 칼날"),"hard Garon")
	await slay()
	check(P.amount("garon3")>=2,"cores drop")

	# Losing, retrying, giving up.
	Input.action_press("potion")
	current_scene._physics_process(0)
	Input.action_release("potion")
	await settle()
	check(current_scene.scene_file_path=="res://arena.tscn" and current_scene.result=="","retry")
	current_scene.set_physics_process(false)
	current_scene.f.boss.intro = 0
	current_scene.f.hp = 0
	var steel = P.amount("steel")
	current_scene.advance_frame()
	check(current_scene.result=="패배" and P.amount("steel")==steel,"no loot for losing")
	current_scene.paused = true
	current_scene.dead = 60
	Input.action_press("interact")
	current_scene._physics_process(0)
	Input.action_release("interact")
	await settle()
	check(current_scene.scene_file_path=="res://hub.tscn","back to camp after losing")

	# New game over an old one asks first; settings capture a key.
	change_scene_to_file("res://title.tscn")
	await scene_changed
	await settle()
	press(KEY_S)
	press(KEY_ENTER)
	check(P.amount("steel")==steel and current_scene.menu.ask!="","overwriting asks first")
	press(KEY_S)
	press(KEY_ENTER)
	check(current_scene.menu.kind=="settings","settings")
	pick("light")
	press(KEY_E)
	press(KEY_G)
	check(S.keys.light==KEY_G,"new key")
	pick("reset")
	press(KEY_E)
	check(S.keys.light==KEY_J,"reset keys")
	pick("music")
	press(KEY_A)
	check(S.music==4,"music volume")
	press(KEY_W)
	for i in 3:
		press(KEY_D)
	check(S.sound==10,"volume stops at ten")
	pick("flash")
	press(KEY_D)
	check(S.flash==1,"softer flashes")
	S.flash = 0
	S.restore()
	check(S.flash==1,"and it is remembered")
	press(KEY_D)
	press(KEY_D)
	check(S.flash==0,"flash setting wraps")
	press(KEY_S)
	press(KEY_D)
	check(current_scene.menu.current()=="shake" and S.shake==1,"softer screen shake")
	S.shake = 0
	S.restore()
	check(S.shake==1,"and it is remembered")
	S.shake = 0
	press(KEY_ESCAPE)
	check(current_scene.menu.kind=="title","back to title")
	DirAccess.remove_absolute(P.path)
	DirAccess.remove_absolute(S.path)

# Through the real input queue with the game loop running, so one press is seen by everything that listens.
func tap(code,wait=4):
	for down in [true,false]:
		var event = InputEventKey.new()
		event.pressed = down
		event.physical_keycode = code
		event.keycode = code
		Input.parse_input_event(event)
		for i in (2 if down else wait):
			await physics_frame
			await process_frame

func keyboard():
	P.path = "user://test_keys.json"
	S.path = "user://test_settings.json"
	DirAccess.remove_absolute(P.path)
	change_scene_to_file("res://title.tscn")
	await scene_changed
	await settle()
	await tap(KEY_ENTER,8)
	check(current_scene.scene_file_path=="res://hub.tscn" and current_scene.menu==null,"Enter starts in camp")
	await tap(KEY_ESCAPE)
	check(current_scene.menu!=null and current_scene.menu.kind=="pause","Esc opens the menu")
	await tap(KEY_ESCAPE)
	check(current_scene.menu==null,"Esc closes it and it stays closed")
	current_scene.f.p.x = 362
	await tap(KEY_E)
	check(current_scene.menu!=null and current_scene.menu.kind=="rack","E opens the rack")
	await tap(KEY_ESCAPE)
	check(current_scene.menu==null,"Esc closes the rack only")
	await tap(KEY_ESCAPE)
	await tap(KEY_E)
	check(current_scene.menu==null,"E on continue does not reopen the rack")
	current_scene.f.p.x = 436
	await tap(KEY_E)
	current_scene.menu.tab = 0
	current_scene.menu.row = 0
	await tap(KEY_E,8)
	check(current_scene.scene_file_path=="res://arena.tscn" and current_scene.result=="" and not current_scene.paused,"E enters the fight")
	await tap(KEY_ESCAPE)
	check(current_scene.paused,"Esc pauses")
	await tap(KEY_E)
	check(not current_scene.paused and current_scene.menu==null and current_scene.scene_file_path=="res://arena.tscn","E goes on with the fight")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	check(not current_scene.paused,"Esc goes on and does not pause again")
	await tap(KEY_ESCAPE)
	await tap(KEY_W)
	await tap(KEY_E)
	await tap(KEY_E,8)
	check(current_scene.scene_file_path=="res://hub.tscn" and current_scene.menu==null and P.data.records.is_empty(),"giving up brings no loot")
	DirAccess.remove_absolute(P.path)
	DirAccess.remove_absolute(S.path)

func slay():
	var a = current_scene
	a.set_physics_process(false)
	a.f.boss.intro = 0
	a.f.boss.hp = 0
	a.advance_frame()
	check(a.result=="승리" and not a.prize.is_empty(),"victory")
	for i in 160:
		a._physics_process(0)
	check(a.dead==60 and a.shown>40,"result screen")
	await process_frame

func run():
	economy()
	runes()
	sets()
	combat()
	progress()
	saving()
	settings()
	await journey()
	await keyboard()
	print("M4 checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	seed(5)
	call_deferred("run")

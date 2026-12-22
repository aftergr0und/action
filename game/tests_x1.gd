extends SceneTree
# Curses, the tower, relics, the notice board and the conveniences of the camp.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const Fight = preload("res://fight.gd")
const Curses = preload("res://curses.gd")
const Tower = preload("res://tower.gd")
const Board = preload("res://board.gd")
const Glyph = preload("res://glyphs.gd")
var checks := 0
var failures := 0

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func duel(level="normal",list=[]):
	var f = Fight.new(L.TYPES[0].new(),L.BOSSES[0].new(level))
	f.boss.temper(1,1,list)
	f.boss.intro = 0
	f.boss.gap = 9999
	return f

func curses():
	check(Curses.K.size()==10,"ten curses")
	for id in Curses.K: check(Curses.K[id].text and Color.html_is_valid(Curses.K[id].color),"curse "+id)
	for boss in P.G.bosses:
		check(Curses.of(boss,"night").size()==1 and Curses.of(boss,"abyss").size()==2 and Curses.of(boss,"hard").is_empty(),"curses of "+boss)
		check(Curses.of(boss,"abyss").all(func(x): return Curses.K.has(x)),"known curses "+boss)
		check(L.BOSSES[P.G.bosses.find(boss)].new("abyss").curses==Curses.of(boss,"abyss"),"the boss carries them "+boss)
	# Repeat: a red blow comes back once, in the same place, and its echo does not echo.
	var f = duel("normal",["repeat"])
	var red = {"color":"red","damage":10,"parry":true}
	Curses.after(f.boss,f,red,Rect2(100,180,60,40))
	check(f.boss.zones.size()==1 and f.boss.zones[0].warn>=36,"the cut comes back with a warning of its own")
	Curses.after(f.boss,f,{"color":"purple","damage":10,"parry":false},Rect2(100,180,60,40))
	check(f.boss.zones.size()==1,"only red ones do")
	# Bolt: only on the offensive, and announced for at least 0.6 s.
	f = duel("normal",["bolt"])
	for i in 600: Curses.tick(f.boss,f)
	check(f.boss.zones.size()==2 and f.boss.zones[0].warn>=36,"bolts keep their beat")
	f.boss.zones.clear()
	f.boss.winded = true
	for i in 600: Curses.tick(f.boss,f)
	check(f.boss.zones.is_empty(),"an opening stays clean")
	f = duel("normal",["hunter"])
	for i in 121: Curses.tick(f.boss,f)
	check(f.boss.shots.size()==1,"a hunter is sent")
	f = duel("normal",["embers"])
	for i in 3: Curses.after(f.boss,f,red,Rect2(100,180,60,40))
	check(f.boss.zones.size()==1,"one fire at a time")
	f = duel("normal",["vampire","venom"])
	f.boss.hp -= 500
	var low = f.boss.hp
	Curses.wound(f.boss,f)
	check(f.boss.hp>low and f.boss.toxin>0,"drinks and poisons")
	var life = f.hp
	for i in 400: Curses.tick(f.boss,f)
	check(f.hp<life and f.boss.toxin==0 and f.hp>0,"the poison runs out")
	f = duel("normal",["rage"])
	check(Curses.force(f.boss)==1,"calm above half")
	f.boss.hp *= 0.4
	check(Curses.force(f.boss)>1.1,"angry below it")
	f = duel("normal",["glass"])
	check(Curses.force(f.boss)==1.25 and Curses.armor(f.boss,f)==1.25,"glass cuts both ways")
	f = duel("normal",["plate"])
	check(Curses.armor(f.boss,f)<1,"plated")
	f.boss.reel = 20
	check(Curses.armor(f.boss,f)==1,"but not while it reels")
	check(duel("normal",["haste"]).boss.mod.open<duel().boss.mod.open,"shorter breath")

func tower():
	P.data = P.fresh()
	check(not Tower.opened() and not P.unlocked("tower"),"closed at first")
	P.win("orgon","normal",100,3,10,10)
	check(Tower.opened() and P.unlocked("tower"),"Orgon opens it")
	var last = 0
	for n in range(1,81):
		var one = Tower.floor_of(n)
		check(one.want>last and one.bosses.all(func(b): return b in P.G.bosses) and one.curses.all(func(c): return Curses.K.has(c)),"floor %d" % n)
		check(str(one)==str(Tower.floor_of(n)),"the same floor every time %d" % n)
		check(one.bosses.size()==1 or one.bosses[0]!=one.bosses[1],"two different ones %d" % n)
		last = one.want
		for which in one.bosses.size():
			var g = Tower.enemy(n,which)
			check(g.hp==g.cfg.hp and g.hp>0 and g.curses==one.curses,"enemy of floor %d" % n)
	check(Tower.want(1)<200 and absf(Tower.want(30)-700)<5,"the climb spans the whole growth")
	check(P.R.kinds.size()==15 and P.R.kinds.keys().all(func(id): return Tower.relic(int(P.R.kinds[id].floor))==id),"one relic per floor")
	for n in range(1,31):
		var before = P.data.relics.size()
		var gain = Tower.loot(n)
		check(gain.seal>0 and gain.keys().all(func(id): return P.G.materials.has(id)),"loot %d" % n)
		var prize = Tower.win(n,90,3,20,20)
		check(prize.first and Tower.best()==n and prize.grade in P.G.bonus,"floor %d falls" % n)
		check(P.data.relics.size()==before+int(Tower.relic(n)!=""),"relic of floor %d" % n)
	check(P.data.relics.size()==15 and P.data.charmed.size()==3 and P.relic_slots()==3,"all relics, three worn")
	var again = Tower.win(12,90,3,20,20)
	check(not again.first and Tower.best()==30 and again.loot.seal==1,"climbing again pays a little")
	# Two in a row.
	L.enter(10)
	check(L.climb==10 and L.boss_id()=="orgon" and L.enemy().get_script().resource_path=="res://orgon.gd","first of two")
	L.enter(10,1)
	check(L.boss_id()=="serin" and L.enemy().get_script().resource_path=="res://serin.gd","second of two")
	L.enter(0)
	L.boss = 0
	L.level = 1
	check(L.enemy().get_script().resource_path=="res://patterns.gd" and L.enemy().cfg.hp==L.BOSSES[0].new("normal").cfg.hp,"an ordinary hunt is untouched")

func relics():
	P.data = P.fresh()
	var plain = P.power()
	P.data.tower.best = 30
	for id in P.R.kinds:
		P.data.relics = {id:1}
		P.data.charmed = []
		var none = P.strength(P.totals())
		check(P.charm(id) and P.strength(P.totals())>none,"%s counts" % id)
		check(not "%" in P.relic_text(id).replace("%+","").left(1) and not "{" in P.relic_text(id),"text of "+id)
		P.data.materials = {"seal":28}
		for i in 4: check(P.raise_relic(id),"raise "+id)
		check(P.amount("seal")==0 and not P.raise_relic(id) and P.relic_cost(id).is_empty(),"five levels for 28 seals "+id)
	P.data.relics = {"flask":1,"giant":1,"boots":1,"grail":1}
	P.data.charmed = []
	for id in P.data.relics: P.charm(id)
	check(P.data.charmed==["giant","boots","grail"],"the oldest makes room")
	P.charm("boots")
	check(P.data.charmed==["giant","grail"],"and off again")
	check(not P.charm("crown_") and P.power()>=plain,"only what is owned")
	# In a fight.
	var f = Fight.new(L.TYPES[0].new())
	P.data.relics = {"phoenix":1,"flask":1,"thorns":1}
	P.data.charmed = P.data.relics.keys()
	f.outfit(P.totals())
	check(f.potions==int(f.cfg.potions)+1,"one more potion")
	f.boss.intro = 0
	f.boss.gap = 9999
	var life = f.boss.hp
	f.hp = 1
	f.receive({"color":"red","damage":50,"parry":false})
	for i in 3: f.step({})
	check(f.hp>0 and f.reborn,"the phoenix rises")
	check(f.boss.hp<life,"thorns bite back")
	f.hp = 0
	f.reborn = true
	f.step({})
	check(f.hp<=0,"only once")

func board():
	P.data = P.fresh()
	check(not P.unlocked("board"),"no board before the first win")
	var ids = Board.D.quests.map(func(q): return q.id)
	check(ids.size()>=45 and ids.all(func(id): return ids.count(id)==1),"quests are distinct")
	for q in Board.D.quests:
		check(q.reward.keys().all(func(id): return P.G.materials.has(id)) and q.text and Board.progress(q)<q.count,"quest "+q.id)
	P.win("garon","easy",90,3,20,20)
	Board.settle({"boss":"garon","level":"easy","arm":"katana","hits":1,"seconds":90.0,"potions":0,"awards":2,"parries":9,"dodges":4})
	check(P.data.tally=={"wins":1,"parries":9,"dodges":4,"gimmicks":1,"flawless":1},"counted")
	check(Board.ready().size()>0 and Board.quests()[0] in Board.ready(),"finished ones come first")
	var had = P.amount("steel")
	var sum = Board.collect()
	check(P.amount("steel")==had+sum.get("steel",0) and Board.ready().is_empty() and Board.collect().is_empty(),"paid once")
	for level in P.G.levels:
		for boss in P.G.bosses: P.win(boss,level,90,3,20,20)
	for i in 60:
		P.data.contracts = []
		seed(i)
		var list = Board.deal()
		check(list.size()==3 and list.all(func(x): return P.open(x.boss,x.level) and Board.terms(x) and not "%" in Board.terms(x)),"contracts %d" % i)
		check(list[0].kind!=list[1].kind and list[1].kind!=list[2].kind,"different terms %d" % i)
	var old = P.data.contracts.duplicate()
	Board.swap(1)
	check(P.data.contracts.size()==3 and P.data.contracts[0]==old[0] and P.data.contracts[2]==old[2],"swap one")
	var deed = {"boss":"garon","level":"hard","arm":"katana","hits":3,"seconds":100.0,"potions":0,"awards":2,"parries":10,"dodges":10}
	for row in [["weapon",0,"katana",true],["weapon",0,"bow",false],["careful",3,"",true],["careful",2,"",false],["dry",0,"",true],["swift",100,"",true],["swift",90,"",false],["clever",0,"",true],["parry",10,"",true],["parry",11,"",false],["nimble",11,"",false]]:
		check(Board.kept({"boss":"garon","level":"normal","kind":row[0],"count":row[1],"arm":row[2]},deed)==row[3],"terms "+str(row))
	var one = {"boss":"garon","level":"night","kind":"dry","count":0,"arm":""}
	check(not Board.kept(one,deed),"a lower difficulty does not count")
	one.level = "normal"
	P.data.contracts = [one]
	had = P.amount("seal")
	var out = Board.settle(deed)
	check(P.data.contracts.is_empty() and P.amount("seal")==had+out.loot.seal and P.data.tally.contracts==1,"kept, paid and gone")

func comforts():
	P.data = P.fresh()
	check(P.unlocked("rack") and P.unlocked("door") and P.unlocked("forge") and not P.unlocked("mage") and not P.unlocked("altar"),"a new camp is small")
	check(P.advice()[1]=="dojo","the first point goes into a skill")
	P.data.mastery.katana.ranks[0] = 1
	check(P.advice()[1]=="door" and "쉬움" in P.advice()[0],"then out to fight, on easy: "+str(P.advice()))
	P.win("garon","easy",90,3,20,20)
	check(P.unlocked("anvil") and P.unlocked("board"),"and grows")
	for id in ["garon_helm","garon_armor","garon_charm","iella_helm","katana_garon","katana_iella"]: P.data.items[id] = {"level":4,"runes":[]}
	P.data.items.iella_helm.level = 15
	P.data.runes = {"counter1":2,"counter2":1}
	P.data.claimed = Board.D.quests.map(func(q): return q.id)
	check(P.advice()[1]=="rack","better gear lies about")
	var before = P.power()
	var gain = P.dress_up()
	check(gain>0 and P.power()==before+gain and P.data.equipped.weapon!="katana","dressed up")
	check(P.data.equipped.keys().all(func(s): return P.data.equipped[s] and P.info(P.data.equipped[s]).slot==s),"every place filled")
	check(P.data.runes.values().all(func(n): return n>=0) and P.data.equipped.values().all(func(id): return P.data.items[id].runes.size()<=P.slots(id)),"runes fit")
	check(P.dress_up()==0,"nothing left to improve")
	# A new piece starts close behind the old one, and the runes come along.
	P.data = P.fresh()
	P.data.items.garon_helm = {"level":10,"runes":["life2","power1"]}
	P.data.equipped.helm = "garon_helm"
	P.data.materials = {"steel":99,"shade1":9}
	check(P.begun("shade_helm")==6 and P.begun("shade_armor")==0,"starts four below")
	var hope = P.power_with("shade_helm")
	check(P.craft("shade_helm") and P.data.items.shade_helm.level==6 and P.power_with("shade_helm")==hope,"the promise holds once made")
	P.equip("shade_helm")
	check(P.power()==hope and P.data.items.shade_helm.runes==["life2","power1"] and P.data.items.garon_helm.runes.is_empty(),"runes move along")
	P.equip("garon_helm")
	check(P.data.items.garon_helm.runes==["life2","power1"] and P.data.items.shade_helm.runes.is_empty(),"and back")
	P.equip("garon_helm")
	check(P.data.equipped.helm=="" and P.data.items.garon_helm.runes.size()==2,"taking off keeps them in")
	var types = P.data.equipped.weapon.split("_")[0]
	check(types=="katana","keeps the weapon type in hand")

func saves():
	P.data = P.fresh()
	P.data.tower.best = 12
	P.data.relics = {"flask":2,"giant":1}
	P.data.charmed = ["flask","giant"]
	P.data.tally = {"wins":4}
	P.data.claimed = ["x"]
	P.data.contracts = [{"boss":"garon","level":"easy","kind":"swift","count":90,"arm":""}]
	P.path = "user://test_x1.json"
	var before = P.data.duplicate(true)
	P.store()
	P.data = P.fresh()
	check(P.restore() and P.data==before,"round trip")
	var bad = JSON.parse_string(JSON.stringify(before))
	bad.relics = {"flask":99,"nope":1}
	bad.charmed = ["nope","flask","flask",3]
	bad.tower = {"best":-4}
	bad.contracts = [3,{"boss":"x"},{"boss":"garon","level":"easy","kind":"weapon","arm":"spoon"}]
	bad.tally = {"wins":"many","evil":3}
	bad.claimed = 4
	var clean = P.checked(bad)
	check(clean.relics=={"flask":5} and clean.charmed==["flask"] and clean.tower.best==0 and clean.contracts.is_empty() and clean.tally=={"wins":0} and clean.claimed.is_empty(),"damaged saves are cleaned")
	for key in ["tower","relics","charmed","tally","claimed","contracts"]: bad.erase(key)
	check(P.checked(bad).tower.best==0,"saves from before the tower still load")
	DirAccess.remove_absolute(P.path)
	P.path = ""

# Through the camp gate, up a floor with two bosses, and home.
func climb():
	P.path = "user://test_x1.json"
	P.data = P.fresh()
	P.win("garon","normal",90,3,20,20)
	P.win("orgon","normal",90,3,20,20)
	P.data.tower.best = 9
	change_scene_to_file("res://hub.tscn")
	await scene_changed
	for i in 4: await process_frame
	current_scene.set_physics_process(false)
	check(P.data.contracts.size()==3,"contracts hang on the board")
	L.enter(10)
	L.go = true
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	for which in 2:
		for i in 3: await process_frame
		var a = current_scene
		a.set_physics_process(false)
		check(L.stage==which and L.boss_id()==["orgon","serin"][which],"opponent %d" % which)
		if which: check(a.f.hp<a.f.max_hp and a.f.potions==1 and a.f.hits==7,"wounds and potions carry over")
		a.f.boss.intro = 0
		a.f.boss.roar = 0
		a.f.hp = 20
		a.f.potions = 1
		a.f.hits = 7
		a.f.boss.hp = 0
		for i in 400:
			if a.result: break
			a.advance_frame({})
		check(a.result=="승리","down %d" % which)
		if which:
			check(a.prize.first and Tower.best()==10 and P.data.relics.has("eye"),"the floor pays once, at the end")
			break
		check(a.prize.is_empty() and Tower.best()==9,"no prize halfway")
		for i in 200:
			a._physics_process(0)
			if L.stage==1: break
		await scene_changed
	L.enter(0)
	DirAccess.remove_absolute(P.path)
	P.path = ""

func _init():
	await process_frame
	curses()
	tower()
	relics()
	board()
	comforts()
	saves()
	await climb()
	print("X1 checks = %d failures = %d" % [checks,failures])
	quit(int(failures>0))

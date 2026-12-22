extends RefCounted
# Every panel outside a fight: tabs on top, a list on the left, details on the right, the action below.
# Keyboard and mouse both end in move, side and confirm.

const P = preload("res://profile.gd")
const L = preload("res://loadout.gd")
const S = preload("res://settings.gd")
const Glyph = preload("res://glyphs.gd")
const INK = Color("1b1c2e")
const PANEL = Color("2e2c42")
const ROW = Color("4b4863")
const PALE = Color("c7dcd0")
const DIM = Color("a3a6bd")
const SKY = Color("8fc1d8")
const CARD = Rect2(208,37,260,184)
const ROWS = 8
# Settings turned with left and right; the keys come after them.
const KNOBS = ["sound","music","size","flash","shake","trace"]
# The dojo's weapons, by the short names that fit its chip.
const ARMS = ["카타나","망치","쌍검","장궁","대검","사슬낫","너클","곤봉","건틀릿"]
const DOORS = 7
const LEVEL_TONE = [Color("8fd68a"),Color("8fc1d8"),Color("f0a050"),Color("c07ae0"),Color("58d0b0")]
const FAMILY = {"steel":Color("b9c6cf"),"garon":Color("e29a68"),"iella":Color("b79ae0"),"volkar":Color("86cfdd"),"orgon":Color("e6b25e"),"karsha":Color("e8a06a"),"marionetta":Color("e58a9c"),"serin":Color("b9c8ff"),"nidgran":Color("9fe3f2"),"astra":Color("d9b6ff"),"shade":Color("c9ccd6"),"night":Color("c07ae0"),"abyss":Color("58d0b0"),"seal":Color("f0cf7a")}
const Tower = preload("res://tower.gd")
const Board = preload("res://board.gd")
const GOLD = Color("fbb954")
const UP = Color("8fd68a")
const DOWN = Color("ef7a6d")
const TITLES = {"door":"보스의 문","forge":"대장간","anvil":"강화 모루","altar":"룬 제단","rack":"장비 거치대","dojo":"수련장","mage":"떠돌이 마법사","settings":"설정","pause":"잠시 쉬기","fight":"일시정지","ground":"훈련장","weapons":"무기 거치대","moves":"기술표","bag":"소지품","tower":"심연의 탑","board":"의뢰 게시판"}
const TABS = {"forge":["무기","투구","갑옷","장신구"],"anvil":["강화","룬 장착","단련"],"altar":["하급","중급","상급","특급","전설"],"rack":["무기","투구","갑옷","장신구","룬","유물"],"board":["계약","의뢰"],"dojo":["기술","유파","특성"],"mage":["부여","장착","교환"]}
const STATS = [["attack","공격력",1.0],["defense","방어력",1.0],["health","체력",0.0],["breaks","그로기",1.0],["cooldown","스킬 대기",1.0],["speed","이동",1.0],["crit","치명타",0.0]]
const SORTS = {"rack":["전투력순","강화순","보스순"],"forge":["보스순","제작 가능순","전투력순"]}
const SLOTS = ["weapon","helm","armor","charm"]
var c
var kind := ""
var tab := 0
var row := 0
var item := ""
# How the lists are ordered, which weapon they show (empty: all), and the socket a rune goes into when all are full.
static var order := {"rack":0,"forge":0}
static var only := ""
var socket := 0
var capture := ""
var ask := ""
var note := ""
var good := true
var back_to := ""
var gift := {}
var gift_at := 0
var spots := []
var pointer := Vector2(-9,-9)
# Right edge of the longest text drawn, so a test can catch words leaving the panel.
var widest := 0.0
# How far down the school page reaches.
var lowest := 0.0
var flash_at := -99
var flash_node := -1

func _init(canvas,what):
	c = canvas
	open(what)

func open(what):
	kind = what
	tab = 0
	row = 0
	item = ""
	ask = ""
	note = ""
	if kind=="door":
		tab = L.boss
		row = L.level
	elif kind=="tower":
		row = Tower.best()
	elif kind=="dojo":
		hand = L.slot
		tab = 1 if unschooled() else 2 if P.hunter_points() and not P.learnables(arm()) else 0
		home()
	elif kind=="title":
		row = 0 if P.exists() else 1

# Runes on this piece, then the bag, then whatever other pieces wear.
func runes_for():
	var all = []
	if item: all = P.data.items[item].runes.duplicate()
	for id in P.data.runes:
		if P.data.runes[id]>0: all.append("+"+id)
	for other in P.data.items:
		if other!=item:
			for rune in P.data.items[other].runes: all.append(other+"|"+rune)
	return all

static func rune_of(id):
	return id.trim_prefix("+").get_slice("|",id.get_slice_count("|")-1)

func sorted():
	return kind=="forge" or (kind=="rack" and tab<4 and not item)

func arranged(all):
	if tab==0 and only: all = all.filter(func(id): return P.info(id).type==only)
	var keys = {}
	var by = SORTS[kind][order[kind]]
	var arms = P.G.weapons.keys()
	for id in all:
		var info = P.info(id)
		var place_ = P.G.bosses.find(info.boss)*100+(arms.find(info.type)-(50 if not "_" in id else 0) if tab==0 else 0)
		match by:
			"전투력순": place_ -= worth(id)*1000
			"강화순": place_ -= P.data.items.get(id,{"level":0}).level*1000
			"제작 가능순": place_ += 20000 if P.owned(id) else 0 if P.affordable(P.craft_cost(id)) else 10000
		keys[id] = place_
	all.sort_custom(func(a,b): return keys[a]<keys[b])
	return all

# The last page of the rack holds what the tower gave.
func relics(): return kind=="rack" and tab==5

func paths(): return kind=="dojo" and tab==2
# The weapon being trained; it opens on the one in the hand.
var hand := 0
func moves(): return kind=="dojo" and tab==0
func schools(): return kind=="dojo" and tab==1
func arm(): return P.G.weapons.keys()[hand]
func unschooled(): return P.school(arm())<0 and P.data.mastery[arm()].level>=P.School.D.open
# The page of schools starts on the one in use.
func home(): if schools(): row = maxi(0,P.school(arm()))
func tempering(): return kind=="anvil" and tab==2
func trading(): return kind=="mage" and tab==2

# Every tempering step of the worn gear that is open, and the next one of each piece: "item|step".
func steps():
	var out = []
	for id in P.data.equipped.values():
		if not id: continue
		for i in P.T.levels.size():
			out.append("%s|%d" % [id,i])
			if P.data.items[id].level<P.T.levels[i]: break
	return out

# Boss materials that can be asked for: only of bosses already beaten.
func goods():
	var out = []
	for boss in P.G.bosses:
		if P.data.records.has(boss): for n in 3: out.append(boss+str(n+1))
	return out

# While a frame is drawn the list is worked out once; keys and clicks always get a fresh one.
var kept = null
# Answers that depend on nothing but what the player owns. All are dropped as soon as anything in the save changes.
var answers := {}
var asked_of := 0

func recall(what,work):
	var now = P.data.hash()
	if now!=asked_of:
		asked_of = now
		answers.clear()
	if not answers.has(what): answers[what] = work.call()
	return answers[what]

func own(): return recall("own",func(): return P.power())
func worth(id): return recall("worth "+id,func(): return P.item_power(id))
func hope(id): return recall("hope "+id,func(): return P.power_with(id))

func rows():
	if kept!=null: return kept
	return recall([kind,tab,only,order[kind]],listed) if sorted() else listed()

func listed():
	if item or (kind=="rack" and tab==4): return runes_for()
	if relics(): return P.R.kinds.keys()
	match kind:
		"tower": return range(1,maxi(30,Tower.best()+3)+1)
		"board": return range(3) if tab==0 else Board.quests()
		"title": return ["이어하기","새 게임","설정","종료"]
		"pause": return ["계속","소지품","기술표","설정","타이틀로"]
		"fight": return ["계속","기술표","설정","처음부터 다시","포기하고 캠프로"]
		"ground": return ["계속"]+c.D.options.map(func(x): return x[1]+("   켬" if c.opts[x[0]] else "   끔"))+["기록 초기화","기술표","설정","캠프로"]
		"weapons": return L.NAMES
		"moves","bag": return [""]
		"door": return P.G.levels
		"forge": return arranged(P.catalogue().filter(func(id): return id.contains("_") and P.info(id).slot==SLOTS[tab]))
		"altar": return P.G.runes.keys().map(func(id): return id+str(tab+1))
		"rack": return arranged(P.data.items.keys().filter(func(id): return P.info(id).slot==SLOTS[tab]))
		"anvil":
			if tab==2: return steps()
			var worn = P.data.equipped.values().filter(func(x): return x!="")
			return worn+P.data.items.keys().filter(func(x): return not x in worn)
		"dojo": return range(P.H.paths.size() if paths() else 3 if schools() else 8)
		"mage": return P.E.kinds.keys() if tab<2 else goods()
		"settings": return KNOBS+S.ACTIONS.map(func(x): return x[0])+["reset"]
	return []

# Straight to one page and one row: where the next thing to do is.
func aim(page,id):
	tab = page
	only = ""
	row = maxi(0,rows().find(id))
	home()
	if kind=="rack": note = "G 한 번으로 가장 강한 장비를 갖춥니다"
	good = true

# Whether Tab may swap this panel for the one where the next thing is done.
func open_floor(): return not item and not gift and not capture and not back_to

func say(text_,fine=true):
	note = text_
	good = fine
	c.sound_requested.emit("menu_ok" if fine else "parry_miss")

func current():
	var all = rows()
	row = clampi(row,0,maxi(0,all.size()-1))
	return all[row] if all else ""

# A click goes to the last thing drawn under the pointer.
func mouse(event):
	if not event is InputEventMouseButton or not event.pressed:
		return ""
	if gift:
		return key(KEY_ENTER)
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: move(-1,rows().size())
		MOUSE_BUTTON_WHEEL_DOWN: move(1,rows().size())
		MOUSE_BUTTON_RIGHT: return key(KEY_ESCAPE)
		MOUSE_BUTTON_LEFT:
			for i in range(spots.size()-1,-1,-1):
				if spots[i][0].has_point(event.position):
					# A second click takes the row, except where that would spend something.
					if event.double_click and spots[i][1]=="row" and spots[i][2] is int and spots[i][2]==row and kind in ["door","tower","rack","board"]: return confirm()
					return press(spots[i][1],spots[i][2])
	return ""

func press(act,value):
	capture = ""
	if kind=="bag" and act=="row": return ""
	match act:
		"back": return key(KEY_ESCAPE)
		"ok": return confirm()
		"wear": wear(value)
		"way":
			temper(current(),value)
		"socket": socket = value
		"order": return key(KEY_F)
		"only": return key(KEY_Q)
		"runes": return key(KEY_R)
		"best": return key(KEY_G)
		"climb": return key(KEY_F)
		"tab": if value!=tab: side(value-tab)
		"row":
			if row!=value: move(value-row,rows().size())
			elif kind=="settings" and value>=KNOBS.size(): return confirm()
		"pick":
			if row!=value: move(value-row,rows().size())
			return confirm()
		"less","more":
			row = value
			side(1 if act=="more" else -1)
	return ""

# Returns "close" when the panel should go away, or the name of the next scene.
func key(code):
	if capture:
		if code!=KEY_ESCAPE:
			if not S.rebind(capture,code):
				say("쓸 수 없는 키입니다",false)
				return ""
			say("키를 바꿨습니다")
		capture = ""
		return ""
	var count = rows().size()
	if gift:
		if c.f.time-gift_at>50: gift = {}
		return ""
	if kind=="mage" and tab==1 and code in [S.keys.element1,S.keys.element2]:
		wear(0 if code==S.keys.element1 else 1)
		return ""
	match code:
		KEY_W,KEY_UP: move(-1,count)
		KEY_S,KEY_DOWN: move(1,count)
		KEY_A,KEY_LEFT: side(-1)
		KEY_D,KEY_RIGHT: side(1)
		KEY_F:
			if kind=="anvil" and tab==0: ascend(current())
			if moves():
				if current()<4 and P.ready_skill(arm(),current()):
					say(S.text("%s: {skill} 키에 장착했습니다" % node(current())[0]))
					c.refit()
				else: say("배운 스킬만 장착할 수 있습니다",false)
			if sorted():
				order[kind] = (order[kind]+1)%SORTS[kind].size()
				again()
		KEY_Q:
			if kind=="dojo" and not paths():
				hand = (hand+1)%ARMS.size()
				ask = ""
				again()
				home()
				return ""
			if sorted() and tab==0:
				var all = [""]+P.G.weapons.keys()
				only = all[(all.find(only)+1)%all.size()]
				again()
		KEY_G:
			if moves():
				var used = P.spread(arm())
				say(("%d점을 골고루 썼습니다. R로 언제든 되돌립니다" % used) if used else "쓸 점수가 없습니다",used>0)
				if used:
					c.sound_requested.emit("loot")
					c.refit()
			if kind=="rack" and not item:
				var before = P.data.equipped.duplicate()
				var gain = P.dress_up()
				say("가장 강한 장비로 갖췄습니다  전투력 +%d" % gain if gain>0 else "유파에 맞는 장비로 갖췄습니다" if P.data.equipped!=before else "이미 가장 강한 조합입니다",true)
				c.refit()
		KEY_R:
			if paths():
				P.forget()
				say("점수를 모두 돌려받았습니다")
				c.refit()
				return ""
			if moves() and P.data.mastery[arm()].ranks.any(func(x): return x>0):
				if ask!="unlearn":
					ask = "unlearn"
					say("한 번 더 누르면 되돌립니다")
					return ""
				ask = ""
				P.unlearn(arm())
				say("점수를 돌려받았습니다")
				c.refit()
				return ""
			if relics() and current():
				if P.raise_relic(current()):
					say("유물이 %d단계가 되었습니다" % P.data.relics[current()])
					c.refit()
				else: say("아직 얻지 못한 유물입니다" if not P.data.relics.has(current()) else "최고 단계입니다" if not P.relic_cost(current()) else "탑의 인장이 부족합니다",false)
				return ""
			if kind=="board" and tab==0:
				Board.swap(row)
				say("다른 계약으로 바꿨습니다")
				return ""
			if kind=="rack" and tab<4 and not item and current():
				if P.slots(current()): dress(current())
				else: say("+3 강화부터 룬 칸이 열립니다",false)
		KEY_E,KEY_J,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: return confirm()
		KEY_ESCAPE,KEY_K:
			if item:
				var was = item
				item = ""
				row = maxi(0,rows().find(was))
				note = ""
			elif kind=="title":
				ask = ""
				note = ""
			elif back_to:
				open(back_to)
				back_to = ""
			else:
				leave()
				return "close"
	return ""

func again():
	row = 0
	note = ""
	c.sound_requested.emit("menu_move")

# Open the sockets of one piece.
func dress(id):
	leave()
	item = id
	row = 0
	socket = 0
	note = ""
	c.sound_requested.emit("menu_ok")

# A new piece stops being new once it has been looked at.
func leave():
	if kind=="rack" and tab<4 and not item: P.seen(current())

func move(step,count):
	leave()
	if count:
		row = posmod(row+step,count)
	ask = ""
	note = ""
	c.sound_requested.emit("menu_move")

func side(step):
	if kind=="settings":
		if row>=KNOBS.size():
			return
		match current():
			"sound": S.sound = clampi(S.sound+step,0,10)
			"music": S.music = clampi(S.music+step,0,10)
			"size":
				S.size = posmod(S.size+step,4)
				S.apply_window()
			"flash": S.flash = posmod(S.flash+step,3)
			"shake": S.shake = posmod(S.shake+step,3)
			"trace": S.trace = posmod(S.trace+step,2)
		S.store()
		c.volumes()
		c.sound_requested.emit("menu_ok")
		return
	if item and P.slots(item)>1:
		socket = posmod(socket+step,P.slots(item))
		c.sound_requested.emit("menu_move")
		return
	leave()
	var count = L.BOSSES.size() if kind=="door" else TABS.get(kind,[]).size()
	if count and not item:
		tab = posmod(tab+step,count)
		ask = ""
		if kind!="door":
			row = 0
			home()
		note = ""
		c.sound_requested.emit("menu_move")

func confirm():
	var id = current()
	if item or (kind=="rack" and tab==4): return rune_deed(id)
	if relics():
		if not P.charm(id): say("탑 %d층에서 얻습니다" % P.R.kinds[id].floor,false)
		else:
			say("몸에 지녔습니다" if id in P.data.charmed else "내려놓았습니다")
			c.refit()
		return ""
	match kind:
		"tower":
			if id<=Tower.best()+1:
				L.enter(id)
				return "battle"
			say("아래층을 먼저 넘으세요",false)
		"board":
			if tab==0:
				L.climb = 0
				L.boss = P.G.bosses.find(P.data.contracts[row].boss)
				L.level = P.G.levels.find(P.data.contracts[row].level)
				return "battle"
			var sum = Board.collect()
			if sum:
				say("보상을 받았습니다:  "+",  ".join(sum.keys().map(func(x): return "%s %d" % [P.G.materials[x].name,sum[x]])))
				c.sound_requested.emit("loot")
			else: say("아직 끝낸 의뢰가 없습니다",false)
		"title":
			match row:
				0:
					if not P.exists():
						say("저장된 기록이 없습니다",false)
					elif P.restore():
						return "hub"
					else:
						say("저장 파일을 읽을 수 없어 따로 보관했습니다",false)
				1:
					if P.exists() and not ask:
						ask = "new"
						say("기존 기록이 지워집니다. 한 번 더 누르면 시작",false)
						return ""
					P.begin()
					return "hub"
				2:
					open("settings")
					back_to = "title"
				3: return "quit"
		"moves","bag": return key(KEY_ESCAPE)
		"pause":
			match row:
				0: return "close"
				1,2,3:
					open(["bag","moves","settings"][row-1])
					back_to = "pause"
				4: return "title"
		"fight":
			match row:
				0: return "close"
				1,2:
					open(["moves","settings"][row-1])
					back_to = "fight"
				3,4:
					if not ask:
						ask = "leave"
						say("한 번 더 누르면 "+("처음부터 다시 싸웁니다" if row==3 else "보상 없이 캠프로 갑니다"),false)
						return ""
					return "retry" if row==3 else "camp"
		"ground":
			var n = c.D.options.size()
			if row==0: return "close"
			if row<=n:
				c.toggle(c.D.options[row-1][0])
				c.sound_requested.emit("menu_ok")
			elif row==n+1:
				c.reset()
				return "close"
			elif row<n+4:
				open("moves" if row==n+2 else "settings")
				back_to = "ground"
			else: return "hub"
		"weapons":
			c.wield(row)
			return "close"
		"door":
			if P.open(P.G.bosses[tab],id):
				L.climb = 0
				L.boss = tab
				L.level = row
				return "battle"
			say("아직 잠겨 있습니다",false)
		"forge":
			if P.owned(id):
				if id in P.data.equipped.values(): say("이미 착용하고 있습니다",false)
				elif P.equip(id):
					P.seen(id)
					say("장착했습니다")
					c.refit()
			elif P.craft(id):
				row = maxi(0,rows().find(id))
				say("제작 완료. 한 번 더 누르면 장착합니다" if not P.data.items[id].level else "+%d까지 강화된 채로 완성. 한 번 더 누르면 장착합니다" % P.data.items[id].level)
			else:
				say("부족: "+", ".join(P.lacking(P.craft_cost(id))),false)
		"altar":
			if P.carve(id):
				say(P.rune_info(id).name+" 제작 완료")
			else:
				say("재료가 부족합니다",false)
		"rack":
			if not id:
				say("대장간에서 만들 수 있습니다",false)
			elif SLOTS[tab]=="weapon" and P.data.equipped.weapon==id:
				say("이미 들고 있습니다",false)
			elif P.equip(id):
				P.seen(id)
				say("장착했습니다" if id in P.data.equipped.values() else "벗었습니다")
				c.refit()
		"anvil": return anvil(id)
		"dojo":
			if paths():
				if P.walk(id):
					say("%s의 길  %d단계" % [P.H.paths[id].name,P.data.hunter.ranks[id]])
					c.sound_requested.emit("loot")
					c.refit()
				else: say("길의 끝에 닿았습니다" if P.data.hunter.ranks[id]>=P.H.paths[id].steps.size() else "점수가 없습니다. 어떤 무기로든 보스와 싸우면 쌓입니다",false)
				return ""
			var type = arm()
			var m = P.data.mastery[type]
			if schools():
				if P.follow(type,id):
					say(P.School.D[type][id].name+"로 싸웁니다")
					c.sound_requested.emit("loot")
					c.refit()
				else: say("이미 이 유파입니다" if P.school(type)==id else "숙련도 %d부터 고를 수 있습니다" % P.School.D.open,false)
				return ""
			if m.ranks[id]>=P.K.mastery.rank:
				say("최고 단계입니다",false)
			elif P.learn(type,id):
				say(("배웠습니다" if id>3 else S.text("배웠습니다. {skill} 키로 씁니다")) if m.ranks[id]==1 else "%d단계로 올랐습니다" % m.ranks[id])
				c.sound_requested.emit("loot")
				c.refit()
				flash_node = id
				flash_at = c.f.time
			elif not P.Build.available(m.ranks,id):
				say("%s부터 배우세요" % node(id-1)[0],false)
			else:
				say("점수가 부족합니다",false)
		"mage":
			if tab==2:
				if not id: say("보스를 먼저 쓰러뜨리세요",false)
				elif P.swap(id): say("%s 1개로 바꿨습니다" % P.G.materials[id].name)
				else: say("재료가 부족합니다",false)
			elif tab==0:
				gift = P.grant()
				if gift:
					c.sound_requested.emit("loot")
					c.refit()
					gift_at = c.f.time
				else:
					say("재료가 부족합니다" if P.pool().any(func(x): return x!=[]) else "모든 속성이 최고 레벨입니다",false)
			else:
				wear(P.data.worn.find(id) if id in P.data.worn else maxi(0,P.data.worn.find("")))
		"settings":
			if id=="reset":
				S.keys = S.defaults.duplicate()
				S.apply_keys()
				S.store()
				say("기본 키로 되돌렸습니다")
			elif row>=KNOBS.size():
				capture = id
				note = ""
	return ""

func wear(key_):
	var id = current()
	if P.wear(id,key_):
		say("%s 키에 장착했습니다" % S.name_of("element"+str(key_+1)) if P.data.worn[key_]==id else "속성을 뺐습니다")
		c.refit()
	else:
		say("아직 부여받지 못한 속성입니다",false)

# Attach, move or take off the chosen rune.
func rune_deed(id):
	if not id:
		say("가진 룬이 없습니다. 룬 제단에서 만드세요",false)
		return ""
	var from = id.get_slice("|",0) if "|" in id else ""
	var rune = rune_of(id)
	if item:
		if not from and not id.begins_with("+"):
			P.detach(item,id)
			say("룬을 뺐습니다")
		elif P.place(item,rune,from,socket):
			row = P.data.items[item].runes.find(rune)
			say(P.info(from).name+"에서 옮겨 끼웠습니다" if from else "룬을 끼웠습니다")
		else: say("이 장비에는 끼울 수 없습니다",false)
	elif from:
		P.detach(from,rune)
		say("룬을 빼서 보관했습니다")
	else:
		# From the bag into the first worn piece with room.
		var free = P.data.equipped.values().filter(func(x): return x and P.data.items[x].runes.size()<P.slots(x) and not P.data.items[x].runes.any(func(r): return r.left(-1)==rune.left(-1)))
		if free and P.place(free[0],rune): say(P.info(free[0]).name+"에 끼웠습니다")
		else: say("착용한 장비에 빈 룬 칸이 없습니다",false)
	c.refit()
	return ""

# The other of the two ways, or the first when none was taken yet.
func temper(id,pick=-1):
	if not id: return
	var item_ = id.get_slice("|",0)
	var step = int(id.get_slice("|",1))
	if pick<0: pick = 1 if P.way(item_,step)==0 else 0
	if P.temper(item_,step,pick):
		say(P.T[P.info(item_).slot][step][pick].name+" 단련을 골랐습니다")
		c.refit()
	else: say("+%d 강화부터 고를 수 있습니다" % P.T.levels[step],false)

# Several upgrades at once. The first press shows the whole cost, the second pays it.
func ascend(id):
	var goal = P.climb(id)
	if goal[0]<=P.data.items[id].level:
		say("최고 단계입니다" if P.data.items[id].level>=P.G.upgrade.max else "재료가 부족합니다",false)
		return
	if ask!="climb":
		ask = "climb"
		say("+%d까지 드는 재료입니다. 한 번 더 누르면 강화" % goal[0])
		return
	ask = ""
	while P.data.items[id].level<goal[0] and P.upgrade(id): pass
	say(reached(id))
	c.refit()

# What an upgrade just opened.
func reached(id):
	var now = int(P.data.items[id].level)
	var here = func(list): return list.any(func(n): return int(n)==now)
	return "+%d 강화 성공%s%s" % [now,", 룬 칸 열림" if here.call(P.G.upgrade.slots) else "",", 단련 탭에서 하나를 고르세요" if here.call(P.T.levels) else ""]

func anvil(id):
	ask = ""
	if tab==2:
		temper(id)
		return ""
	if tab==0:
		if P.data.items[id].level>=P.G.upgrade.max:
			say("최고 단계입니다",false)
		else:
			if P.upgrade(id):
				say(reached(id))
				c.refit()
			else:
				say("부족: "+", ".join(P.lacking(P.upgrade_cost(id))),false)
	elif P.slots(id)==0:
		say("+3 강화부터 룬 칸이 열립니다",false)
	else: dress(id)
	return ""

# --- Drawing. Every clickable place is registered while it is drawn.
static func icon(o,id,at,r=5):
	var base = {"steel":Color("a7b4bd"),"garon":Color("b7714a"),"iella":Color("9a86b8"),"volkar":Color("7fb3bf"),"orgon":Color("c9974a"),"karsha":Color("c07a4e"),"marionetta":Color("a8394f"),"serin":Color("8f9fe0"),"nidgran":Color("6fb8d4"),"astra":Color("9a78d8"),"shade":Color("7d8296"),"night":Color("9a4fc4"),"abyss":Color("2f9a86"),"seal":Color("d8a848")}[id.rstrip("123")]
	match int(P.G.materials[id].grade):
		0:
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r,r-1),at+Vector2(-1,-r),at+Vector2(r,-1),at+Vector2(2,r)]),INK)
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r+2,r-2),at+Vector2(-1,-r+2),at+Vector2(r-2,-1),at+Vector2(1,r-2)]),base)
		1:
			o.draw_rect(Rect2(at-Vector2(r,r-1),Vector2(r*2,r*2-2)),INK)
			o.draw_rect(Rect2(at-Vector2(r-1,r-2),Vector2(r*2-2,r*2-4)),base)
			o.draw_line(at+Vector2(-r+2,-1),at+Vector2(r-2,1),base.lightened(0.35),1)
		2:
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r-1),at+Vector2(r,0),at+Vector2(0,r+1),at+Vector2(-r,0)]),INK)
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r+1),at+Vector2(r-2,0),at+Vector2(0,r-1),at+Vector2(-r+2,0)]),base.lightened(0.15))
			o.draw_line(at+Vector2(0,-r+2),at+Vector2(0,r-2),base.lightened(0.5),1)
		3:
			o.draw_circle(at,r+1,INK)
			o.draw_circle(at,r-0.5,base)
			o.draw_circle(at,r*0.5,base.lightened(0.6))
		4:
			if id=="seal":
				# A round seal with a tower cut into it.
				o.draw_circle(at,r+1,INK)
				o.draw_circle(at,r,base)
				o.draw_rect(Rect2(at-Vector2(1,r-2),Vector2(3,r*2-4)),INK)
				o.draw_rect(Rect2(at-Vector2(2,r-3),Vector2(5,2)),INK)
				return
			# A jagged crystal.
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r,1),at+Vector2(-2,-r-1),at+Vector2(1,-2),at+Vector2(r-1,-r),at+Vector2(r,r-1),at+Vector2(0,r+1)]),INK)
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r+2,1),at+Vector2(-2,-r+2),at+Vector2(1,0),at+Vector2(r-2,-r+3),at+Vector2(r-2,r-2),at+Vector2(0,r-1)]),base)
			o.draw_line(at+Vector2(-2,-r+3),at+Vector2(-1,r-3),base.lightened(0.55),1)
		5:
			# An eye that never closes.
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r-2,0),at+Vector2(0,-r),at+Vector2(r+2,0),at+Vector2(0,r)]),INK)
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-r,0),at+Vector2(0,-r+1.5),at+Vector2(r,0),at+Vector2(0,r-1.5)]),base.lightened(0.55))
			o.draw_circle(at,r*0.55,base)
			o.draw_rect(Rect2(at-Vector2(0.5,2),Vector2(1,4)),INK)

# Picture and colour of anything that can stand in a list.
func picture(id):
	if kind=="altar" or item or (kind=="rack" and tab==4):
		var rune = P.rune_info(rune_of(id))
		return [Glyph.RUNE[rune.kind],FAMILY[rune.boss]]
	if relics(): return [P.R.kinds[id].glyph,Color(P.R.kinds[id].color)]
	if kind=="tower": return ["crescent" if id%10==0 else "sword",FAMILY[Tower.floor_of(id).bosses[-1]]]
	if kind=="board":
		if tab==0: return [{"weapon":Glyph.WEAPON.get(P.data.contracts[id].arm,"sword"),"careful":"shield","dry":"drop","swift":"haste","clever":"focus","parry":"counter","nimble":"dash"}[P.data.contracts[id].kind],FAMILY[P.data.contracts[id].boss]]
		return ["sun" if Board.paid(id) else "mark",GOLD if Board.done(id) and not Board.paid(id) else SKY]
	if schools(): return [P.School.D[arm()][id].glyph,Color(P.School.D[arm()][id].color)]
	if paths(): return [P.H.paths[id].glyph,Color(P.H.paths[id].color)]
	if tempering():
		var piece = P.info(id.get_slice("|",0))
		var pick = P.way(id.get_slice("|",0),int(id.get_slice("|",1)))
		return [P.T[piece.slot][int(id.get_slice("|",1))][pick].glyph if pick>=0 else "empty",FAMILY[piece.boss if "_" in id else "steel"]]
	if trading(): return ["empty",FAMILY[id.left(-1)]]
	if kind=="mage":
		return [Glyph.ELEMENT[id],Color(P.E.kinds[id].color)]
	if kind=="dojo":
		if id<4: return [Glyph.SKILL[hand][id],GOLD]
		return [Glyph.NODE[id-4] if id<7 else Glyph.STYLE[hand],SKY]
	var info = P.info(id)
	return [Glyph.WEAPON.get(info.type,info.slot),FAMILY[info.boss if "_" in id else "steel"]]

func text(x,y,word,color=PALE,size=12):
	widest = maxf(widest,x+c.TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	c.label(x,y,word,size,color)

func wide(word):
	return c.TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x

func right(x,y,word,color=PALE):
	text(x-wide(word),y,word,color)

func middle(x,y,word,color=PALE):
	text(roundf(x-wide(word)/2),y,word,color)

# Break a sentence at spaces so it fits.
func lines(word,width):
	var out = [""]
	for part in word.split(" "):
		if out.back() and wide(out.back()+part)>width: out.append("")
		out[-1] += part+" "
	return out

func para(x,y,word,width,color=PALE):
	for line in lines(word,width):
		text(x,y,line.strip_edges(),color)
		y += 15
	return y

func box(o,rect,fill,rim):
	o.draw_rect(rect,fill)
	o.draw_rect(Rect2(rect.position+Vector2(0.5,0.5),rect.size-Vector2.ONE),rim,false,1)

# Registers a clickable place; true while the pointer is over it.
func hot(rect,act,value=0):
	spots.append([rect,act,value])
	return not gift and rect.has_point(pointer)

func button(o,rect,keys,word,on,act,value=0):
	var over = hot(rect,act,value)
	var fill = (GOLD.lightened(0.25) if over else GOLD) if on else (ROW.lightened(0.1) if over else Color("3b3952"))
	o.draw_rect(Rect2(rect.position+Vector2(0,2),rect.size),INK)
	box(o,rect,fill,Color("ffe0a0") if on else ROW)
	var x = roundf(rect.get_center().x-(wide(keys)+9+wide(word))/2)
	var y = rect.get_center().y+5
	o.draw_rect(Rect2(x-3,y-11,wide(keys)+6,14),INK if on else Color("2a293c"))
	text(x,y,keys,GOLD if on else DIM)
	text(x+wide(keys)+9,y,word,INK if on else DIM)

func name_row(id):
	if kind=="altar" or item or (kind=="rack" and tab==4):
		return P.rune_info(rune_of(id)).name
	if relics(): return P.R.kinds[id].name
	if kind=="tower": return "%d층  %s" % [id,", ".join(Tower.floor_of(id).bosses.map(short_name))]
	if kind=="board": return short_name(P.data.contracts[id].boss)+"  "+L.LEVEL_NAMES[P.G.levels.find(P.data.contracts[id].level)] if tab==0 else id.name
	if paths(): return P.H.paths[id].name
	if schools(): return P.School.D[arm()][id].name
	if tempering():
		var slot = P.info(id.get_slice("|",0)).slot
		var step = int(id.get_slice("|",1))
		return "%s +%d" % [{"weapon":"무기","helm":"투구","armor":"갑옷","charm":"장신구"}[slot],P.T.levels[step]]
	if trading(): return P.G.materials[id].name
	if kind=="dojo":
		return node(id)[0]
	if kind=="mage":
		return P.E.kinds[id].name
	if kind=="settings":
		for action in S.ACTIONS:
			if action[0]==id:
				return action[1]
		return {"sound":"효과음","music":"음악","size":"창 크기","flash":"화면 번쩍임","shake":"화면 흔들림","trace":"입력 키 표시","reset":"기본 키로 되돌리기"}[id]
	return P.info(id).name

# What stands at the right end of a row, its colour, and whether a "can do" dot is shown.
func tag(id):
	if item or (kind=="rack" and tab==4):
		if id.begins_with("+"): return ["보관 x%d" % P.data.runes[id.substr(1)],PALE,false]
		if "|" in id: return [brief(id.get_slice("|",0)),SKY,false]
		return ["장착 중",UP,false]
	if relics():
		if not P.data.relics.has(id): return ["탑 %d층" % P.R.kinds[id].floor,DIM,false]
		return [("착용  " if id in P.data.charmed else "")+"%d단계" % P.data.relics[id],GOLD if id in P.data.charmed else PALE,P.relic_cost(id)!={} and P.affordable(P.relic_cost(id))]
	if schools(): return ["수련 중",UP,false] if P.school(arm())==id else ["",DIM,false]
	if paths(): return ["%d / %d" % [P.data.hunter.ranks[id],P.H.paths[id].steps.size()],GOLD if P.data.hunter.ranks[id] else DIM,P.hunter_points()>0 and P.data.hunter.ranks[id]<P.H.paths[id].steps.size()]
	if tempering():
		var item_ = id.get_slice("|",0)
		var step = int(id.get_slice("|",1))
		if P.data.items[item_].level<P.T.levels[step]: return ["잠김",DIM,false]
		var pick = P.way(item_,step)
		return [P.T[P.info(item_).slot][step][pick].name,GOLD,false] if pick>=0 else ["고르기",UP,true]
	if trading(): return [str(P.amount(id)),GOLD if P.amount(id) else DIM,P.affordable(P.swap_cost(id))]
	match kind:
		"tower": return ["완료",DIM,false] if id<=Tower.best() else ["%d" % Tower.want(id),(UP if P.power()>=Tower.want(id) else Color("f0a050")) if id==Tower.best()+1 else DIM,id==Tower.best()+1]
		"board":
			if tab==0: return ["",DIM,false]
			if Board.paid(id): return ["완료",DIM,false]
			return ["보상",GOLD,true] if Board.done(id) else ["%d/%d" % [Board.progress(id),id.count],DIM,false]
		"forge":
			if P.owned(id): return ["착용",GOLD,false] if id in P.data.equipped.values() else ["보유",DIM,false]
			return [str(worth(id)),PALE,P.affordable(P.craft_cost(id))]
		"rack":
			if id in P.data.equipped.values(): return ["착용  %d" % worth(id),GOLD,false]
			var diff = hope(id)-own()
			return ["%s  %d" % ["▲%d" % diff if diff>0 else "▼%d" % -diff if diff else "=",worth(id)],UP if diff>0 else DOWN if diff else DIM,false]
		"anvil":
			var level = P.data.items[id].level
			return ["+%d" % level,GOLD if level else DIM,tab==0 and level<P.G.upgrade.max and P.affordable(P.upgrade_cost(id))]
		"altar":
			var have = P.data.runes.get(id,0)
			return ["x%d" % have if have else "",GOLD,P.affordable(P.rune_cost(id))]
		"settings":
			if id=="reset":
				return ["",DIM,false]
			if not id in KNOBS:
				return ["새 키를 누르세요" if capture==id else S.name_of(id),GOLD if capture==id else PALE,false]
			return [{"sound":str(S.sound),"music":str(S.music),"size":S.SIZES[S.size],"flash":S.FLASHES[S.flash],"shake":S.FLASHES[S.shake],"trace":S.SHOWN[S.trace]}[id],PALE,false]
	return ["",DIM,false]

# Words on the main button, and whether pressing it will work.
func action():
	var id = current()
	if item or (kind=="rack" and tab==4):
		if not id: return ["가진 룬 없음",false]
		if not item: return ["룬 빼서 보관",true] if "|" in id else ["착용 장비에 끼우기",true]
		if "|" in id: return ["옮겨 끼우기",true]
		return ["룬 끼우기",true] if id.begins_with("+") else ["룬 빼기",true]
	if relics():
		if not P.data.relics.has(id): return ["탑에서 얻는 유물",false]
		return ["내려놓기" if id in P.data.charmed else "지니기",true]
	if paths():
		if P.data.hunter.ranks[id]>=P.H.paths[id].steps.size(): return ["길의 끝",false]
		return ["배우기  1점",P.hunter_points()>0]
	if tempering():
		if not id: return ["착용한 장비 없음",false]
		if P.data.items[id.get_slice("|",0)].level<P.T.levels[int(id.get_slice("|",1))]: return ["+%d부터" % P.T.levels[int(id.get_slice("|",1))],false]
		return ["고르기" if P.way(id.get_slice("|",0),int(id.get_slice("|",1)))<0 else "다른 쪽으로 바꾸기",true]
	if trading(): return ["1개로 바꾸기",true] if id and P.affordable(P.swap_cost(id)) else ["재료 부족",false]
	match kind:
		"tower": return ["오르기",true] if id<=Tower.best()+1 else ["잠김",false]
		"board":
			if tab==0: return ["바로 도전",true]
			return ["모두 받기  %d개" % Board.ready().size(),true] if Board.ready() else ["받을 보상 없음",false]
		"door":
			return ["입장",true] if P.open(P.G.bosses[tab],P.G.levels[row]) else ["잠김",false]
		"forge":
			if P.owned(id): return ["착용 중",false] if id in P.data.equipped.values() else ["장착",true]
			return ["제작",true] if P.affordable(P.craft_cost(id)) else ["재료 부족",false]
		"altar": return ["룬 만들기",true] if P.affordable(P.rune_cost(id)) else ["재료 부족",false]
		"rack":
			if not id: return ["대장간에서 제작",false]
			if id in P.data.equipped.values(): return ["벗기",true] if SLOTS[tab]!="weapon" else ["들고 있음",false]
			return ["장착",true]
		"anvil":
			if tab==1: return ["룬 칸 열기",true] if P.slots(id) else ["+3부터 룬 칸",false]
			if P.data.items[id].level>=P.G.upgrade.max: return ["최고 단계",false]
			return ["강화하기",true] if P.affordable(P.upgrade_cost(id)) else ["재료 부족",false]
		"dojo":
			var m = P.data.mastery[arm()]
			if schools(): return ["숙련도 %d부터" % P.School.D.open,false] if m.level<P.School.D.open else ["수련 중",false] if P.school(arm())==id else ["이 유파로 싸우기",true]
			if m.ranks[id]>=P.K.mastery.rank: return ["최고 단계",false]
			if not P.Build.available(m.ranks,id): return ["%s 먼저" % node(id-1)[0],false]
			var cost = P.K.mastery.cost[m.ranks[id]]
			return ["%s  %d점" % ["올리기" if m.ranks[id] else "배우기",cost],P.points(arm())>=cost]
		"mage": return ["속성 부여받기",P.grantable()]
	return ["확인",true]

func draw():
	kept = rows()
	paint()
	kept = null

func paint():
	var o = c.overlay
	spots.clear()
	widest = 0.0
	pointer = c.get_viewport().get_mouse_position()
	if kind=="title":
		title(o)
		return
	if kind=="moves":
		c.move_table()
		c.label(36,34,TITLES[kind],24,GOLD)
		c.label(36,255,"Esc 뒤로",12,GOLD)
		return
	if kind in ["pause","ground","weapons","fight"]:
		var top = 110-rows().size()*10
		o.draw_rect(Rect2(0,0,480,270),Color(INK,0.6))
		box(o,Rect2(156,top,168,50+rows().size()*20),PANEL,ROW)
		middle(240,top+24,TITLES[kind],GOLD)
		options(o,182,top+42)
		if kind=="fight":
			o.draw_rect(Rect2(0,238,480,32),Color(INK,0.9))
			middle(240,251,"경고 색마다 대처가 다릅니다",DIM)
			c.legend(265)
		if note: middle(240,top+64+rows().size()*20,note,UP if good else DOWN)
		return
	o.draw_rect(Rect2(0,0,480,270),Color(INK,0.82))
	box(o,Rect2(6,4,468,262),PANEL,Color("5f5c7d"))
	o.draw_rect(Rect2(7,5,466,25),Color("22213a"))
	o.draw_rect(Rect2(7,30,466,1),GOLD.darkened(0.45))
	o.draw_rect(Rect2(12,10,3,15),GOLD)
	var name_ = TITLES[kind] if not item else P.info(item).name+"  +%d   룬 장착" % P.data.items[item].level
	text(21,22,name_,GOLD)
	var x = 32+wide(name_)
	if not item:
		var all = L.BOSS_NAMES.map(func(n): return n.split(" ")[-1]) if kind=="door" else TABS.get(kind,[])
		var pad = 10 if kind=="door" else 8 if all.size()>8 else 11 if kind=="rack" else 16
		for i in (range(first_door(),first_door()+DOORS) if kind=="door" else range(all.size())):
			var w = wide(all[i])+pad
			var rect = Rect2(x,8,w,22)
			var over = hot(rect,"tab",i)
			if i==tab:
				o.draw_rect(rect,PANEL)
				o.draw_rect(Rect2(x,8,w,2),GOLD)
			text(x+pad/2,23,all[i],GOLD if i==tab else (PALE if over else DIM))
			if kind=="dojo" and [not P.learnables(arm()).is_empty(),unschooled(),P.hunter_points()>0][i]: o.draw_circle(Vector2(x+w-3,13),2,UP)
			x += w+2
	if kind in ["forge","anvil","altar","rack"]:
		# Own strength against the next boss.
		var next = P.next_goal()
		var mine = P.power()
		var word = "권장 %d" % P.goal(next[0],next[1]) if next else ""
		var edge = 440
		if next and edge-wide(word)-wide("전투력 %d" % mine)-16>x:
			right(edge,22,word,DIM)
			edge -= wide(word)+5
			var face = L.BOSS_NAMES[P.G.bosses.find(next[0])].split(" ")[-1]
			if edge-wide(face)-wide("전투력 %d" % mine)-10>x:
				right(edge,22,face,DIM)
				edge -= wide(face)+10
			else: edge -= 3
		right(edge,22,"전투력 %d" % mine,UP if not next or mine>=P.goal(next[0],next[1]) else Color("f0a050"))
	if kind=="dojo":
		# Whose points these are, and how many are left: the same place on every page.
		var left = P.hunter_points() if paths() else P.points(arm())
		if not schools(): right(440,22,"남은 점수 %d" % left,GOLD if left else DIM)
		if not paths():
			var chip = Rect2(206,9,140,17)
			box(o,chip,Color("3d3a55") if hot(chip,"only") else Color("2a2840"),ROW)
			text(211,22,"Q",GOLD)
			text(223,22,ARMS[hand],PALE)
			right(341,22,"숙련도 %d" % P.data.mastery[arm()].level,DIM)
			var m = P.data.mastery[arm()]
			o.draw_rect(Rect2(207,24,138*(1.0 if m.level>=P.K.mastery.max else float(m.xp)/P.need(m.level)),1),UP)
	var close = Rect2(448,8,20,18)
	var over_close = hot(close,"back")
	for s in [-1,1]:
		o.draw_line(Vector2(454,17-5*s),Vector2(463,17+5*s),DOWN if over_close else DIM,2)
	match "" if paths() else kind:
		"door": door(o)
		"dojo":
			if schools(): school_page(o)
			else: moves_page(o)
		"settings": settings(o)
		"bag": bag(o)
		_:
			listing(o)
			box(o,CARD,Color("252338"),Color("413e5a"))
			var id = current()
			if item or (kind=="rack" and tab==4):
				rune_detail(o,id)
			elif paths(): path_detail(o,id)
			elif relics(): relic_detail(o,id)
			elif kind=="tower": tower_detail(o,id)
			elif kind=="board": board_detail(o,id)
			elif id:
				match kind:
					"forge","rack": gear_detail(o,id)
					"anvil":
						if tab==2: temper_detail(o,id)
						else: anvil_detail(o,id)
					"altar": rune_detail(o,id)
					"mage":
						if tab==2: trade_detail(o,id)
						else: mage_detail(o,id)
			else:
				para(218,60,"아직 만든 장비가 없습니다. 대장간에서 만들 수 있습니다." if kind=="rack" else "가진 룬이 없습니다. 룬 제단에서 만들 수 있습니다.",236,DIM)
	if kind=="mage" and tab==1:
		for i in 2:
			button(o,Rect2(208+i*130,226,128,18),S.name_of("element"+str(i+1)),"키에 장착" if P.data.worn[i]!=current() else "빼기",P.data.elements.has(current()),"wear",i)
	elif not kind in ["settings","bag"]:
		var deed = action()
		var gear_page = kind=="rack" and tab<4 and not item
		button(o,Rect2(376,226,92,18) if gear_page else Rect2(376,226,92,18) if moves() and row<4 else Rect2(312,226,156,18),"E",deed[0],deed[1],"ok")
		# One press for the strongest kit there is.
		if gear_page: button(o,Rect2(292,226,80,18),"G","추천 장착",true,"best")
		if kind=="anvil" and tab==0 and current():
			var goal = P.climb(current())
			button(o,Rect2(208,226,100,18),"F","한 번 더" if ask=="climb" else "+%d까지" % maxi(goal[0],P.data.items[current()].level),goal[0]>P.data.items[current()].level,"climb")
		if relics() and P.data.relics.has(current()): button(o,Rect2(208,226,100,18),"R","강화 인장 %d" % P.relic_cost(current()).seal if P.relic_cost(current()) else "최고 단계",P.relic_cost(current())!={} and P.affordable(P.relic_cost(current())),"runes")
		if moves():
			button(o,Rect2(208,226,100,18),"G","추천 배우기",not P.learnables(arm()).is_empty(),"best")
			if row<4: button(o,Rect2(312,226,60,18),"F","장착",P.data.mastery[arm()].ranks[row]>0 and P.data.mastery[arm()].active!=row,"climb")
		if paths(): button(o,Rect2(208,226,100,18),"R","되돌리기",P.data.hunter.ranks.any(func(x): return x>0),"runes")
		if kind=="board" and tab==0: button(o,Rect2(208,226,100,18),"R","다른 계약",true,"runes")
		if kind=="rack" and tab<4 and not item and current():
			button(o,Rect2(208,226,80,18),"R","룬 바꾸기",P.slots(current())>0,"runes")
	var bill_ = {}
	if not item and current():
		if kind=="forge" and not P.owned(current()): bill_ = P.craft_cost(current())
		elif kind=="anvil" and tab==0: bill_ = P.upgrade_cost(current())
		elif kind=="altar": bill_ = P.rune_cost(current())
	var short = P.lacking(bill_)
	if not note and short:
		var y = 236 if short.size()<3 else 231
		for i in range(0,short.size(),2): if i<4: text(18,y+4+i/2*12,("부족  " if i==0 else "          ")+",  ".join(short.slice(i,i+2)),DOWN)
	elif not note and kind in ["forge","anvil","altar"] and not item and not (kind=="anvil" and tab>0):
		o.draw_circle(Vector2(21,236),2.5,UP)
		text(29,240,"재료 충분",DIM)
	if kind=="door" and not note:
		var curses = preload("res://curses.gd").of(P.G.bosses[tab],P.G.levels[row])
		if curses: curse_lines(o,curses,18,233,12,280)
	if note:
		# As wide as the buttons leave room for, on two lines when it must.
		var room = 440.0
		for spot in spots:
			if spot[0].position.y==226: room = minf(room,spot[0].position.x-24)
		var said = lines(note,room)
		for i in said.size(): text(18,(240 if said.size()==1 else 234)+i*12,said[i].strip_edges(),UP if good else DOWN)
	o.draw_rect(Rect2(7,249,466,16),Color("22213a"))
	var hint = {"tower":"W S 층 고르기    E 오르기","anvil":"A D 분류   W S 고르기   E 강화   F 연속 강화" if tab==0 else "A D 분류    W S 고르기    E 확인","board":"A D 분류    W S 고르기    E "+("도전" if tab==0 else "모두 받기"),"door":"A D 보스    W S 난이도    E 입장","bag":"보스 재료는 그 보스의 장비와 룬에 쓰입니다","settings":"W S 고르기    A D 조절    E 키 바꾸기","dojo":"A D 분류   W S 고르기   E 배우기   Q 다른 무기   R 되돌리기","mage":"A D 전환    W S 고르기","rack":"A D 분류   W S 고르기   E 장착   R 룬   F 정렬"+("   Q 무기 종류" if tab==0 else ""),"forge":"A D 분류   W S 고르기   E 제작, 장착   F 정렬"+("   Q 무기 종류" if tab==0 else "")}.get(kind,"A D 분류    W S 고르기    E 확인")
	if relics(): hint = "A D 분류    W S 고르기    E 지니기, 내려놓기    R 올리기"
	if kind=="rack" and tab==4: hint = "A D 분류    W S 고르기    E 끼우기, 빼기"
	if schools(): hint = "A D 분류   W S 고르기   E 유파 바꾸기   Q 다른 무기"
	if paths(): hint = "A D 분류   W S 고르기   E 배우기   R 되돌리기"
	if item: hint = "W S 고르기    E 끼우기, 빼기"+("    A D 바꿀 칸" if P.slots(item)>1 else "")
	text(18,261,hint+"    Esc "+("뒤로" if item or back_to else "닫기"),DIM)
	# Tab works from inside the camp's panels too.
	if open_floor() and kind in c.waits and wide(hint)<280: right(466,261,"Tab 다음 할 일",Color(GOLD,0.8))
	if gift:
		reveal(o)

func listing(o):
	var all = rows()
	var count = ROWS
	var top = 37
	if sorted():
		count = 7
		top = 57
		var chips = [["F",SORTS[kind][order[kind]],"order"]]
		if tab==0: chips.append(["Q",P.G.weapons[only] if only else "모든 무기","only"])
		for i in chips.size():
			var chip = Rect2(14+i*94,37,90,16)
			box(o,chip,Color("3d3a55") if hot(chip,chips[i][2]) else Color("2a2840"),ROW)
			text(chip.position.x+5,50,chips[i][0],GOLD)
			text(chip.position.x+17,50,chips[i][1],PALE)
	var first = clampi(row-4,0,maxi(0,all.size()-count))
	for i in range(first,mini(all.size(),first+count)):
		var rect = Rect2(14,top+(i-first)*23,184,21)
		var over = hot(rect,"row",i)
		var id = all[i]
		var mark = tag(id)
		box(o,rect,ROW if i==row else (Color("3d3a55") if over else Color("35334c")),GOLD if i==row else (Color("4f7a52") if mark[2] and kind=="forge" else Color("35334c")))
		var pic = picture(id)
		if trading(): icon(o,id,rect.position+Vector2(12,10),6)
		else: Glyph.tile(o,pic[0],rect.position+Vector2(12,10),pic[1],1,kind!="mage" or P.data.elements.has(id))
		var tone = PALE if i==row or over else Color("b9c4c4")
		if kind=="mage" and not trading():
			var grade = P.E.grades[P.E.kinds[id].grade]
			tone = Color(grade.color) if int(P.E.kinds[id].grade) else Color("eef2f0")
			text(rect.position.x+60,rect.position.y+15,grade.name,Color(tone,0.8))
			for k in int(P.E.max):
				o.draw_rect(Rect2(rect.position.x+92+k*9,rect.position.y+7,7,7),tone if k<P.data.elements.get(id,0) else INK)
			var key_ = P.data.worn.find(id)
			if key_>=0:
				o.draw_rect(Rect2(rect.position.x+160,rect.position.y+4,17,14),GOLD)
				middle(rect.position.x+168.5,rect.position.y+15,S.name_of("element"+str(key_+1)),INK)
		var name_ = name_row(id)
		text(rect.position.x+27,rect.position.y+15,name_,tone)
		if kind=="rack" and id in P.data.new:
			o.draw_rect(Rect2(rect.position.x-2,rect.position.y-1,24,9),Color("d8504a"))
			c.label(rect.position.x,rect.position.y+7,"NEW",8,Color.WHITE)
		var edge = rect.end.x-6
		if mark[2]:
			o.draw_circle(Vector2(edge-2,rect.position.y+10.5),3.5,INK)
			o.draw_circle(Vector2(edge-2,rect.position.y+10.5),2.5,UP)
			edge -= 11
		right(edge,rect.position.y+15,mark[0],mark[1])
	if all.size()>count:
		var long = count*23-2
		o.draw_rect(Rect2(201,top,3,long),INK)
		o.draw_rect(Rect2(201,top+long*first/all.size(),3,long*count/all.size()),DIM)

static func short_name(boss): return L.BOSS_NAMES[P.G.bosses.find(boss)].split(" ")[-1]

# Each curse on one line: picture, name, what it does.
func curse_lines(o,list,x,y,step,width):
	for i in list.size():
		var one = preload("res://curses.gd").K[list[i]]
		Glyph.paint(o,one.glyph,Vector2(x+4,y-4+i*step),Color(one.color))
		text(x+12,y+i*step,one.name,Color(one.color))
		var said = one.text
		if wide(said)<=width-20-wide(one.name): text(x+18+wide(one.name),y+i*step,said,DIM)

# A row of rewards, wrapping at the right edge.
func door_key(boss):
	var before = L.BOSS_NAMES[P.G.bosses.find(boss)-1].split(" ")[-1]
	if not P.G.gate.has(boss): return before+" 처치 시 열립니다"
	return "%s %s 이상 처치 시 열립니다" % [before,L.LEVEL_NAMES[P.G.levels.find(P.G.gate[boss])]]

func gains(o,loot,x,y,width,step=15):
	var at = x
	for id in loot:
		var word = P.G.materials[id].name
		var long = 24+wide(word)+wide(str(int(loot[id])))
		if at+long>x+width and at>x:
			at = x
			y += step
		icon(o,id,Vector2(at+5,y-4),4)
		text(at+12,y,word)
		text(at+15+wide(word),y,str(int(loot[id])),GOLD)
		at += long+4
	return y+15

func tower_detail(o,n):
	var floor_ = Tower.floor_of(n)
	var open_ = n<=Tower.best()+1
	for i in floor_.bosses.size():
		var place_ = P.G.bosses.find(floor_.bosses[i])
		var frame = Rect2(218+i*62,45,58,72)
		o.draw_rect(frame,FAMILY[floor_.bosses[i]].darkened(0.3))
		o.draw_rect(frame.grow(-2),Color("6b7c8c") if open_ else Color("3b3a50"))
		c.portrait(place_,Vector2(frame.get_center().x,115),not open_,54,68)
	var x = 226+floor_.bosses.size()*62
	text(x,58,"%d층" % n,GOLD)
	text(x+wide("%d층" % n)+8,58,L.LEVEL_NAMES[P.G.levels.find(floor_.level)]+" 단계",LEVEL_TONE[P.G.levels.find(floor_.level)])
	text(x,76,"권장 전투력 %d" % floor_.want,UP if P.power()>=floor_.want else Color("f0a050"))
	if floor_.bosses.size()>1: para(x,94,"둘을 잇달아 상대한다",458-x,PALE)
	elif not floor_.curses: text(x,94,"저주 없음",DIM)
	var y = 131
	for id in floor_.curses:
		var one = preload("res://curses.gd").K[id]
		Glyph.paint(o,one.glyph,Vector2(222,y-4),Color(one.color))
		text(231,y,one.name,Color(one.color))
		text(237+wide(one.name),y,one.text,DIM)
		y += 12
	y = maxf(y+3,154)
	text(218,y,"첫 돌파 보상" if n>Tower.best() else "다시 오르기 보상",DIM)
	var relic = Tower.relic(n)
	if relic and n>Tower.best(): right(458,y,"유물  "+P.R.kinds[relic].name,GOLD)
	gains(o,Tower.loot(n),218,y+14,242,13)

func relic_detail(o,id):
	var one = P.R.kinds[id]
	var level = int(P.data.relics.get(id,0))
	var tone = Color(one.color)
	Glyph.tile(o,one.glyph,Vector2(236,62),tone,3,level>0)
	text(258,60,one.name,tone if level else DIM)
	for i in int(P.R.max): o.draw_rect(Rect2(258+i*11,67,8,6),tone if i<level else INK)
	var y = para(218,98,P.relic_text(id,maxi(1,level)),240)
	if level and level<P.R.max:
		text(218,y+6,"다음 단계",DIM)
		para(218,y+22,P.relic_text(id,level+1),240,UP)
	elif not level: text(218,y+6,"심연의 탑 %d층을 넘으면 얻습니다" % one.floor,DIM)
	text(218,178,"지닌 유물",DIM)
	for i in P.R.slots.size():
		var at = Vector2(228+i*80,198)
		if i<P.relic_slots():
			if i<P.data.charmed.size():
				var worn = P.R.kinds[P.data.charmed[i]]
				Glyph.tile(o,worn.glyph,at,Color(worn.color))
			else:
				Glyph.tile(o,"empty",at,DIM)
				text(at.x+13,202,"빈 칸",DIM)
		else:
			Glyph.tile(o,"lock",at,DIM,1,false)
			text(at.x+13,202,"탑 %d층" % P.R.slots[i],DIM)

func board_detail(o,id):
	if tab==0:
		var deal_ = P.data.contracts[id]
		var place_ = P.G.bosses.find(deal_.boss)
		var frame = Rect2(218,45,62,78)
		o.draw_rect(frame,FAMILY[deal_.boss].darkened(0.3))
		o.draw_rect(frame.grow(-2),Color("6b7c8c"))
		c.portrait(place_,Vector2(249,121),false,58,74)
		var at = P.G.levels.find(deal_.level)
		text(290,58,short_name(deal_.boss),GOLD)
		text(290,76,L.LEVEL_NAMES[at]+(" 이상" if at<P.G.levels.size()-1 else ""),LEVEL_TONE[at])
		para(290,96,Board.terms(deal_),168)
		if deal_.kind=="weapon" and P.info(P.data.equipped.weapon).type!=deal_.arm: text(290,120,"지금은 다른 무기를 들고 있습니다",Color("f0a050"))
		text(218,146,"보상 (전리품에 더해 받습니다)",DIM)
		gains(o,Board.pay(deal_),218,163,242)
		return
	text(218,60,id.name,GOLD)
	para(218,80,id.text,240)
	var now = mini(Board.progress(id),id.count)
	o.draw_rect(Rect2(218,102,240,10),INK)
	o.draw_rect(Rect2(219,103,238.0*now/id.count,8),UP if Board.done(id) else SKY)
	right(458,128,"%d / %d" % [now,id.count])
	text(218,150,"보상" if not Board.paid(id) else "보상을 받았습니다",DIM)
	gains(o,id.reward,218,167,242)

# Short name of a piece: boss and kind.
func brief(id):
	var info = P.info(id)
	if info.slot!="weapon": return info.name.split(" ")[-1]
	return info.name.split(" ")[-1] if not "_" in id else info.name.split(" ")[0].left(-1)+" "+P.G.weapons[info.type].split(" ")[-1]

# Totals now, and with this item worn.
func changes(id):
	return recall("changes "+id,func():
		var worn = P.data.equipped.duplicate()
		worn[P.info(id).slot] = id
		return [P.totals(),P.totals(worn,P.suited(worn))])

func stat_lines(o,y,pair,most=7):
	var shown = 0
	for stat in STATS:
		var life = stat[0]=="health"
		var a = pair[0].get(stat[0],stat[2])*(1 if life else 100)+(100 if life else 0)
		var b = pair[1].get(stat[0],stat[2])*(1 if life else 100)+(100 if life else 0)
		# A step too small for whole numbers is shown with one decimal.
		var unit_step = 0.1 if roundi(a)==roundi(b) and absf(a-b)>=0.05 else 1.0
		var form = "%.1f" if unit_step<1 else "%.0f"
		a = snappedf(a,unit_step)
		b = snappedf(b,unit_step)
		if shown>=most or (stat[0] in ["breaks","cooldown","speed","crit"] and a==b):
			continue
		var unit = "" if life else "%"
		if shown%2==0: o.draw_rect(Rect2(212,y-11,250,14),Color("2e2c45"))
		text(218,y,stat[1],DIM)
		right(318,y,form % a+unit,PALE)
		if a!=b:
			var better = (b>a)!=(stat[0]=="cooldown")
			var tone = UP if better else DOWN
			text(328,y,"→",DIM)
			right(382,y,form % b+unit,tone)
			var at = Vector2(402,y-4)
			var s = -1 if b>a else 1
			o.draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-3*s),at+Vector2(4,-3*s),at+Vector2(0,4*s)]),tone)
			right(440,y,("+" if b>a else "-")+form % absf(b-a),tone)
		else: right(440,y,"그대로",Color(DIM,0.6))
		y += 14
		shown += 1
	return y

func price(o,need):
	var i = 0
	for id in need:
		var rect = Rect2(213+i%2*125,(185 if need.size()<5 else 169)+i/2*17,123,15)
		var enough = P.amount(id)>=need[id]
		box(o,rect,Color("1d1c2e"),Color("3d4a44") if enough else Color("6b3a40"))
		icon(o,id,rect.position+Vector2(8,7.5),4)
		text(rect.position.x+16,rect.position.y+13,P.G.materials[id].name,PALE)
		var count = "%d/%d" % [P.amount(id),need[id]]
		if wide(P.G.materials[id].name)+wide(count)>101: count = str(need[id])
		right(rect.end.x-4,rect.position.y+13,count,UP if enough else DOWN)
		i += 1

func heading(o,id,name_,under,tone=DIM):
	var pic = picture(id)
	Glyph.tile(o,pic[0],Vector2(230,57),pic[1],4)
	text(254,53,name_,GOLD)
	text(254,70,under,tone)

func gear_detail(o,id):
	var info = P.info(id)
	var level = P.data.items[id].level if P.owned(id) else P.begun(id)
	var old = P.data.equipped[info.slot]
	var versus = "지금 착용 중" if old==id else ("착용 중인 "+P.info(old).name+"와 비교" if old else "지금은 빈 자리")
	heading(o,id,info.name+("  +%d" % level if level else ""),versus,UP if old==id else DIM)
	var now = own()
	var then = hope(id)
	right(462,53,str(worth(id)),GOLD)
	var y = strength(88,now,then)
	if info.slot=="weapon":
		y = para(218,y,info.text,236)+2
	else:
		var worn = P.data.equipped.duplicate()
		worn[info.slot] = id
		var have = P.pieces(worn).get(info.type,0)
		for i in 2:
			y = para(218,y,"%d개  " % (i+2)+P.G.sets[info.type].text[i],238,UP if have>=i+2 else DIM)
	y = stat_lines(o,y+3,changes(id),7 if P.owned(id) else 4)
	if info.slot=="weapon":
		var chains = L.controls(P.G.weapons.keys().find(info.type)).slice(-4)
		var small = kind=="forge" and not P.owned(id)
		for i in 4:
			var at = Vector2(218+(i%2*124 if small else 0),y+(2+i/2*14 if small else 7+i*14))
			if small and at.y>181: continue
			if not small: text(at.x,at.y,chains[i][0],GOLD)
			text(at.x if small else at.x+maxf(92,wide(chains[i][0])+6),at.y,chains[i][1],PALE if not small else Color("ffb48f"))
	if kind=="forge" and not P.owned(id):
		price(o,P.craft_cost(id))

# Total strength now and after, with the difference in colour.
func strength(y,now,then):
	text(218,y,"전체 전투력",DIM)
	# A step too small for whole numbers is shown with one decimal.
	var form = "%.1f" if roundi(now)==roundi(then) and absf(then-now)>=0.05 else "%.0f"
	right(318,y,form % now,PALE)
	if form % now==form % then:
		right(440,y,"그대로",Color(DIM,0.6))
	else:
		var tone = UP if then>now else DOWN
		text(328,y,"→",DIM)
		right(382,y,form % then,tone)
		right(440,y,("▲" if then>now else "▼")+form % absf(snappedf(then,0.1 if form=="%.1f" else 1.0)-snappedf(now,0.1 if form=="%.1f" else 1.0)),tone)
	return y+15

# The two ways of one step side by side; a click takes one.
func temper_detail(o,id):
	var item_ = id.get_slice("|",0)
	var step = int(id.get_slice("|",1))
	var info = P.info(item_)
	var open_ = P.data.items[item_].level>=P.T.levels[step]
	var pick = P.way(item_,step)
	text(218,54,info.name+"  +%d" % P.data.items[item_].level,GOLD)
	text(218,70,"+%d 단련. 하나를 고르고, 언제든 바꿉니다" % P.T.levels[step] if open_ else "+%d까지 강화하면 열립니다" % P.T.levels[step],DIM)
	for i in 2:
		var one = P.T[info.slot][step][i]
		var rect = Rect2(214,80+i*68,248,63)
		var over = hot(rect,"way",i) if open_ else false
		box(o,rect,ROW if i==pick else (Color("3d3a55") if over else Color("2a2840")),GOLD if i==pick else Color("4b4863"))
		Glyph.tile(o,one.glyph,rect.position+Vector2(18,18),FAMILY[info.boss if "_" in item_ else "steel"],2,i==pick)
		text(rect.position.x+36,rect.position.y+16,one.name,GOLD if i==pick else PALE)
		if i==pick: right(rect.end.x-6,rect.position.y+16,"선택",UP)
		para(rect.position.x+36,rect.position.y+33,one.text,204,PALE if open_ else DIM)

func path_detail(o,id):
	var one = P.H.paths[id]
	var tone = Color(one.color)
	var h = P.data.hunter
	Glyph.tile(o,one.glyph,Vector2(230,57),tone,4,h.ranks[id]>0)
	text(254,53,one.name+"의 길",tone)
	text(254,70,one.text,DIM)
	o.draw_rect(Rect2(224,90,2,110),Color("4b4863"))
	var y = 94
	for i in one.steps.size():
		var had = i<h.ranks[id]
		var next = i==h.ranks[id]
		if had and i: o.draw_rect(Rect2(224,y-18,2,18),tone)
		o.draw_colored_polygon(diamond(Vector2(225,y),5).slice(0,4),tone if had else Color("14141f"))
		o.draw_polyline(diamond(Vector2(225,y),5),GOLD if next else tone if had else Color("6a6788"),1)
		text(236,y+5,one.steps[i].text,PALE if had else GOLD if next else DIM)
		y += 20
	var full = h.level>=P.H.max
	text(218,216,"사냥꾼 레벨 %d" % h.level,PALE)
	c.bar(312,209,148,5,1.0 if full else float(h.xp)/P.hunter_need(h.level),UP)

# Three ways to fight as three wide rows; under them, in full width, what the chosen one gives.
func school_page(o):
	var level = P.data.mastery[arm()].level
	var used = P.school(arm())
	for i in 3:
		var one = P.School.D[arm()][i]
		var tone = Color(one.color)
		var rect = Rect2(14,37+i*35,454,33)
		var over = hot(rect,"row",i)
		box(o,rect,ROW if i==row else (Color("3d3a55") if over else Color("35334c")),GOLD if i==row else Color("35334c"))
		Glyph.tile(o,one.glyph,rect.position+Vector2(15,16),tone,1,i==used or used<0)
		text(44,rect.position.y+13,one.name,tone)
		text(44,rect.position.y+28,one.tag,DIM)
		if i==used:
			o.draw_rect(Rect2(rect.position,Vector2(3,33)),UP)
			text(48+wide(one.name),rect.position.y+13,"수련 중",UP)
		var said = lines(one.text,290)
		for k in said.size(): text(168,rect.position.y+(21 if said.size()==1 else 14+k*14),said[k].strip_edges(),PALE)
	var one = P.School.D[arm()][row]
	box(o,Rect2(14,143,454,80),Color("252338"),Color("413e5a"))
	# Six lines fill the box to its edges; fewer get some air.
	var y = 155 if one.steps.reduce(func(n,x): return n+lines(x.text,378).size(),0)>5 else 160
	for i in one.steps.size():
		var had = level>=P.School.D.steps[i]
		right(72,y,"숙련 %d" % P.School.D.steps[i],Color(one.color) if had else DIM)
		for line in lines(one.steps[i].text,378):
			text(80,y,line.strip_edges(),PALE if had else DIM)
			y += 13
	lowest = y-13
	# Its two links on one line, and the runes under them.
	var x = 18
	for link in L.Links.D[arm()].schools[row]:
		var had = level>=P.School.D.steps[link.step]
		var keys = L.named([[link.keys,"",""]])[0][0]
		text(x,235,keys,GOLD if had else DIM)
		x += wide(keys)+5
		text(x,235,link.name,PALE if had else DIM)
		x += wide(link.name)+9
	if not note: text(18,247,"잘 맞는 룬  "+", ".join(one.runes.map(func(x): return P.G.runes[x].name.trim_suffix("의 룬"))),SKY)

func trade_detail(o,id):
	icon(o,id,Vector2(230,57),11)
	text(254,53,P.G.materials[id].name,GOLD)
	text(254,70,"지금 %d개" % P.amount(id),DIM)
	para(218,100,"넉넉한 같은 등급 재료 3개와 강철을 이 재료 1개로 바꿉니다. 가장 많이 가진 것부터 쓰입니다.",238,PALE)
	price(o,P.swap_cost(id))

# Rune words of a list of kinds: whole ones in gold, or what a rune takes part in.
func word_lines(o,y,runes):
	for one in P.words(runes):
		text(218,y,"룬 조합  "+one.name,GOLD)
		y = para(218,y+14,one.text,240,UP)
	return y

func sockets(o,at,id):
	var data = P.data.items[id]
	for i in P.G.upgrade.slots.size():
		var p = at+Vector2(i*20-14,0)
		if i<data.runes.size():
			var rune = P.rune_info(data.runes[i])
			Glyph.tile(o,Glyph.RUNE[rune.kind],p,FAMILY[rune.boss])
			if item and data.runes.size()>=P.slots(id) and i==socket:
				o.draw_rect(Rect2(p-Vector2(10,10),Vector2(20,20)),Color.WHITE,false,1)
			if item: hot(Rect2(p-Vector2(10,10),Vector2(20,20)),"socket",i)
		elif i<P.slots(id):
			box(o,Rect2(p-Vector2(9,9),Vector2(18,18)),Color("1d1c2e"),GOLD)
		else:
			box(o,Rect2(p-Vector2(9,9),Vector2(18,18)),Color("1d1c2e"),Color("4b4863"))
			middle(p.x,p.y+5,"+%d" % P.G.upgrade.slots[i],Color(DIM,0.75))

func anvil_detail(o,id):
	var data = P.data.items[id]
	var top = data.level>=P.G.upgrade.max
	var plan = P.climb(id) if ask=="climb" else [data.level+1,P.upgrade_cost(id)]
	heading(o,id,P.info(id).name,"+%d" % data.level+("" if top or tab==1 else "  →  +%d" % plan[0]),PALE)
	sockets(o,Vector2(404,57),id)
	if tab==1:
		var y = 94
		for rune in data.runes:
			text(218,y,P.rune_info(rune).name.trim_suffix("의 룬"),GOLD)
			text(286,y,P.rune_info(rune).text)
			y += 15
		if data.runes: word_lines(o,y+4,data.runes)
		if data.runes.is_empty():
			para(218,y,"빈 룬 칸을 열어 룬을 끼우세요. 룬은 언제든 뺄 수 있습니다." if P.slots(id) else "+3, +6, +9, +15 강화마다 룬 칸이 하나씩 열립니다.",236,DIM)
		return
	if top:
		text(218,100,"최고 단계입니다",GOLD)
		return
	var worn = P.data.equipped.duplicate()
	worn[P.info(id).slot] = id
	var items = P.data.items.duplicate(true)
	var now = P.totals(worn,items)
	items[id].level = plan[0]
	strength(92,P.strength(now),P.strength(P.totals(worn,items)))
	var y = stat_lines(o,107,[now,P.totals(worn,items)],4)
	if P.G.upgrade.slots.any(func(n): return int(n)==int(items[id].level)):
		text(218,y+4,"강화하면 룬 칸이 하나 열립니다",GOLD)
	price(o,plan[1])

func rune_detail(o,id):
	if not id:
		if item: sockets(o,Vector2(404,57),item)
		para(218,94,"가진 룬이 없습니다. 룬 제단에서 만들 수 있습니다.",236,DIM)
		return
	var name_ = rune_of(id)
	var rune = P.rune_info(name_)
	var from = id.get_slice("|",0) if "|" in id else ""
	heading(o,id,rune.name,"보관 %d개" % P.data.runes.get(name_,0) if not from else "끼운 곳: "+brief(from),SKY if from else DIM)
	var y = para(218,94,rune.text,236,PALE)+4
	if item:
		sockets(o,Vector2(404,57),item)
		# How strong the hero would be with this piece on, before and after.
		var items = P.data.items.duplicate(true)
		var bag = P.data.runes.duplicate()
		var before = P.power_with(item)
		if from or id.begins_with("+"):
			var full = items[item].runes.size()>=P.slots(item)
			var twin = items[item].runes.filter(func(r): return r.left(-1)==name_.left(-1))
			var gone = twin[0] if twin else (items[item].runes[mini(socket,items[item].runes.size()-1)] if full else "")
			P.place(item,name_,from,socket,items,bag)
			if from: y = para(218,y,P.info(from).name+"에서 빠지고 여기에 끼워집니다. 비용은 없습니다.",236,SKY)
			if gone: y = para(218,y,P.rune_info(gone).name+"은 보관함으로 갑니다.",236,GOLD)
		else:
			items[item].runes.erase(name_)
			y = para(218,y,"빼도 사라지지 않고 보관함에 남습니다.",236,DIM)
		strength(y+6,before,P.power_with(item,items))
		word_lines(o,y+24,items[item].runes)
		return
	if kind=="rack":
		para(218,y,"장비에서 빼서 보관합니다." if from else "착용한 장비의 빈 룬 칸에 끼웁니다. 장비를 고르고 R을 누르면 원하는 칸에 끼울 수 있습니다.",236,DIM)
		return
	text(218,y,"같은 장비에 함께 끼우면 룬 조합",SKY)
	for one in P.W.words.filter(func(w): return rune.kind in w.runes).slice(0,3):
		y += 15
		var others = one.runes.filter(func(x): return x!=rune.kind).map(func(x): return P.G.runes[x].name.trim_suffix("의 룬"))
		text(218,y,one.name,GOLD)
		text(286,y,"+ "+", ".join(others),PALE)
	price(o,P.rune_cost(id))

func node(id):
	if id<4: return [P.K.names[hand][id],P.K.text[hand][id]]
	if id<7: return [P.K.nodes[id-4],P.K.nodes_text[id-4]]
	return [P.K.style[hand],P.K.style_text[hand]]

# The four skills, a small gap, the four that always count.
func plate(i): return Rect2(14,37+i*22+(8 if i>3 else 0),184,20)

func diamond(p,r):
	return PackedVector2Array([p+Vector2(-r,0),p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)])

func moves_page(o):
	var m = P.data.mastery[arm()]
	var ready = P.learnables(arm())
	for i in 8:
		var rect = plate(i)
		var over = hot(rect,"row",i)
		var pic = picture(i)
		var locked = not P.Build.available(m.ranks,i)
		box(o,rect,ROW if i==row else (Color("3d3a55") if over else Color("35334c")),GOLD if i==row else Color("35334c"))
		Glyph.tile(o,pic[0],rect.position+Vector2(12,10),pic[1],1,m.ranks[i]>0)
		text(41,rect.position.y+15,node(i)[0],DIM if locked else PALE)
		for k in int(P.K.mastery.rank): o.draw_rect(Rect2(130+k*7,rect.position.y+7,5,7),pic[1] if k<m.ranks[i] else INK)
		if m.active==i:
			o.draw_rect(Rect2(168,rect.position.y+3,14,14),GOLD)
			middle(175,rect.position.y+14,S.name_of("skill"),INK)
		if locked: Glyph.paint(o,"lock",Vector2(189,rect.position.y+10),Color("6d7088"))
		elif i in ready:
			o.draw_circle(Vector2(189,rect.position.y+10.5),3.5,INK)
			o.draw_circle(Vector2(189,rect.position.y+10.5),2.5,UP)
	var age = c.f.time-flash_at
	if flash_node>=0 and age<40:
		var t = age/40.0
		for k in 3:
			var grow = age*1.1-k*7
			if grow>0: o.draw_rect(plate(flash_node).grow(grow),Color(GOLD,(1-t)*0.8),false,2)
		if age<6: o.draw_rect(plate(flash_node),Color(1,1,1,1-age/6.0))
	box(o,CARD,Color("252338"),Color("413e5a"))
	var rank = m.ranks[row]
	var most = int(P.K.mastery.rank)
	heading(o,row,node(row)[0],"무기 스킬. 하나만 장착합니다" if row<4 else "배우면 늘 적용됩니다")
	var y = para(218,98,node(row)[1]+("" if row<4 else " (단계마다)"),236,PALE)
	y = maxf(y+10,150)
	text(218,y,"단계 %d / %d" % [rank,most],PALE if rank else DIM)
	for k in most: o.draw_rect(Rect2(292+k*20,y-8,17,8),picture(row)[1] if k<rank else INK)
	var word = "최고 단계입니다"
	var tone = GOLD
	if not P.Build.available(m.ranks,row):
		word = "%s 먼저 배우면 열립니다" % node(row-1)[0]
		tone = DOWN
	elif rank<most:
		var cost = int(P.K.mastery.cost[rank])
		word = S.text("배우면 {skill} 키로 쓸 수 있습니다") if row<4 and not rank else "다음 단계  "+("스킬 피해 +15%" if row<4 else node(row)[1])
		tone = UP
		if P.points(arm())<cost:
			para(218,y+36,"점수가 %d점 모자랍니다. 이 무기로 싸우면 쌓입니다" % (cost-P.points(arm())),236,DIM)
	para(218,y+18,word,236,tone)
	if m.ranks.any(func(x): return x>0): button(o,Rect2(352,200,110,15),"R","모두 되돌리기",true,"runes")

func mage_detail(o,id):
	if tab==0:
		text(218,53,"재료를 내면 속성 하나를 부여합니다",GOLD)
		for i in 4:
			var g = P.E.grades[i]
			var y = 73+i*17
			var tone = Color(g.color) if i else Color("eef2f0")
			if i%2==0: o.draw_rect(Rect2(213,y-11,248,15),Color("2e2c45"))
			text(218,y,g.name,tone)
			right(280,y,"%d%%" % g.odds)
			o.draw_rect(Rect2(288,y-7,g.odds*1.2,5),Color(tone,0.8))
			text(370,y,"  ".join(P.E.kinds.values().filter(func(x): return int(x.grade)==i).map(func(x): return x.name)),tone)
		para(218,147,"같은 속성이 또 나오면 레벨이 오릅니다. 최고 레벨 속성은 나오지 않습니다.",238,DIM)
		for i in 2:
			var have = [P.amount("steel"),P.commons()][i]
			var need = [P.E.cost.steel,P.E.cost.common][i]
			var rect = Rect2(213,185+i*17,248,15)
			box(o,rect,Color("1d1c2e"),Color("3d4a44") if have>=need else Color("6b3a40"))
			icon(o,["steel","garon1"][i],rect.position+Vector2(8,7.5),4)
			text(rect.position.x+18,rect.position.y+13,["강철 파편","보스 일반 재료 (아무거나)"][i])
			right(rect.end.x-5,rect.position.y+13,"%d/%d" % [have,need],UP if have>=need else DOWN)
		return
	var info = P.E.kinds[id]
	var grade = P.E.grades[info.grade]
	var level = P.data.elements.get(id,0)
	heading(o,id,info.name,"위력 ×%.2f" % P.Build.strength(id,maxi(1,level)))
	text(292,53,grade.name,Color(grade.color) if int(info.grade) else Color("eef2f0"))
	text(324,53,"레벨 %d" % level if level else "미보유",PALE if level else DOWN)
	var y = 93
	for k in 2:
		text(218,y,["지속","스킬"][k],DIM)
		text(248,y,info[["passive","active"][k]],GOLD)
		if k: right(458,y,"대기 %d초" % (info.delay/60),DIM)
		y = para(218,y+15,info[["passive_text","active_text"][k]],238)+4
	for i in 2:
		var worn = P.data.worn[i]
		var rect = Rect2(213+i*125,185,123,32)
		hot(rect,"wear",i)
		box(o,rect,Color("1d1c2e"),GOLD if worn==id else ROW)
		o.draw_rect(Rect2(rect.position+Vector2(4,3),Vector2(15,14)),GOLD if worn else ROW)
		middle(rect.position.x+11.5,rect.position.y+14,S.name_of("element"+str(i+1)),INK)
		if worn:
			Glyph.paint(o,Glyph.ELEMENT[worn],rect.position+Vector2(29,10),Color(P.E.kinds[worn].color))
			text(rect.position.x+38,rect.position.y+14,P.E.kinds[worn].name,Color(P.E.kinds[worn].color))
			text(rect.position.x+6,rect.position.y+29,P.E.kinds[worn].active)
		else: text(rect.position.x+26,rect.position.y+14,"비어 있음",DIM)

func settings(o):
	var all = rows()
	var first = clampi(row-6,0,maxi(0,all.size()-12))
	for i in range(first,mini(all.size(),first+12)):
		var rect = Rect2(60,37+(i-first)*16,360,15)
		var over = hot(rect,"row",i)
		box(o,rect,ROW if i==row else (Color("3d3a55") if over else Color("35334c")),GOLD if i==row else Color("35334c"))
		text(70,rect.position.y+13,name_row(all[i]),PALE)
		var mark = tag(all[i])
		middle(350,rect.position.y+13,mark[0],mark[1])
		if i<KNOBS.size():
			for s in 2:
				var arrow = Rect2([288,396][s],rect.position.y,16,15)
				text(arrow.position.x+5,rect.position.y+13,["<",">"][s],GOLD if hot(arrow,["less","more"][s],i) else PALE)

# Everything carried: what every boss drops on top, then three materials for each boss.
func bag(o):
	var common = P.G.materials.keys().filter(func(id): return not id.right(1).is_valid_int())
	for i in common.size():
		pouch(o,common[i],Rect2(14+i*114,37,110,24))
	for i in P.G.bosses.size():
		var at = Vector2(14+i%2*229,68+i/2*30)
		box(o,Rect2(at,Vector2(225,27)),Color("252338"),Color("413e5a"))
		text(at.x+6,at.y+18,L.BOSS_NAMES[i].split(" ")[-1],FAMILY[P.G.bosses[i]])
		for k in 3: pouch(o,P.G.bosses[i]+str(k+1),Rect2(at.x+75+k*49,at.y+3,47,21),true)
	for i in spots.size():
		if spots[i][1]=="row" and spots[i][0].has_point(pointer):
			text(18,240,P.G.materials[spots[i][2]].name+"  %d개" % P.amount(spots[i][2]),GOLD)

func pouch(o,id,rect,short=false):
	var have = P.amount(id)
	hot(rect,"row",id)
	box(o,rect,Color("1d1c2e"),ROW if have else Color("35334c"))
	icon(o,id,Vector2(rect.position.x+11,rect.get_center().y),5)
	if not short: text(rect.position.x+21,rect.get_center().y+5,P.G.materials[id].name,PALE if have else DIM)
	right(rect.end.x-5,rect.get_center().y+5,str(have),GOLD if have else DIM)

# Seven doors fit side by side; the row of doors moves along with the chosen one.
func first_door():
	return clampi(tab-3,0,L.BOSSES.size()-DOORS)

func door(o):
	var wide_ = int(262.0/DOORS)
	var from = first_door()
	for n in DOORS:
		var i = from+n
		var x = 14+n*wide_
		var half = (wide_-4)/2
		var shut = not P.open(P.G.bosses[i])
		var rect = Rect2(x,37,half*2,112)
		var over = hot(rect,"tab",i)
		o.draw_rect(rect,GOLD if i==tab else (PALE if over else INK))
		o.draw_rect(rect.grow(-2),Color("6b7c8c") if not shut else Color("3b3a50"))
		c.portrait(i,Vector2(x+half,146),shut,half*2-4)
		if shut:
			Glyph.paint(o,"lock",Vector2(x+half,88),GOLD,3)
		# One notch per difficulty beaten.
		for k in P.G.levels.size():
			o.draw_rect(Rect2(x+3+k*5.6,40,5,3),INK)
			if P.record(P.G.bosses[i],P.G.levels[k]): o.draw_rect(Rect2(x+3.5+k*5.6,40.5,4,2),LEVEL_TONE[k])
	for side_ in [-1,1]:
		if (side_<0 and from>0) or (side_>0 and from+DOORS<L.BOSSES.size()):
			var tip = Vector2(11 if side_<0 else 14+DOORS*wide_-1,93)
			o.draw_colored_polygon(PackedVector2Array([tip+Vector2(side_*4,0),tip+Vector2(0,-5),tip+Vector2(0,5)]),GOLD)
	var boss = P.G.bosses[tab]
	var level = P.G.levels[row]
	var mine = P.power()
	for i in P.G.levels.size():
		var id = P.G.levels[i]
		var rect = Rect2(282,37+i*23,186,21)
		var over = hot(rect,"row",i)
		var ready = P.open(boss,id)
		box(o,rect,ROW if i==row else (Color("3d3a55") if over else Color("35334c")),GOLD if i==row else Color("35334c"))
		o.draw_rect(Rect2(rect.position+Vector2(1,1),Vector2(3,19)),LEVEL_TONE[i] if ready else ROW)
		text(290,rect.position.y+15,L.LEVEL_NAMES[i],PALE if ready else DIM)
		var want = P.goal(boss,id)
		text(328,rect.position.y+15,"권장 %d" % want,(UP if mine>=want else Color("f0a050")) if ready else DIM)
		var best = P.record(boss,id)
		if best: right(463,rect.position.y+15,"%s  %d초" % [best.grade,roundi(best.time)],GOLD)
		elif ready: right(463,rect.position.y+15,"첫 도전",UP)
		else: right(463,rect.position.y+15,"잠김",DOWN)
	# What the hero carries in.
	box(o,Rect2(14,155,246,66),Color("252338"),Color("413e5a"))
	var type = P.info(P.data.equipped.weapon).type
	var want = P.goal(boss,level)
	Glyph.tile(o,Glyph.WEAPON[type],Vector2(28,170),GOLD)
	text(42,174,P.info(P.data.equipped.weapon).name+"  +%d" % P.data.items[P.data.equipped.weapon].level)
	right(254,174,"전투력 %d" % mine,UP if mine>=want else Color("f0a050"))
	var m = P.data.mastery[type]
	var slot = P.G.weapons.keys().find(type)
	text(20,195,S.name_of("skill"),GOLD)
	if m.active>=0:
		Glyph.paint(o,Glyph.SKILL[slot][m.active],Vector2(40,191),GOLD)
		text(50,195,P.K.names[slot][m.active])
	else: text(34,195,"수련장에서 스킬을 해금할 수 있습니다",DIM)
	for i in 2:
		var id = P.data.worn[i]
		text(20+i*126,214,S.name_of("element"+str(i+1)),GOLD)
		if id:
			Glyph.paint(o,Glyph.ELEMENT[id],Vector2(40+i*126,210),Color(P.E.kinds[id].color))
			text(50+i*126,214,P.E.kinds[id].active)
		else: text(34+i*126,214,"속성 없음",DIM)
	# Rewards.
	box(o,Rect2(264,155,204,66),Color("252338"),Color("413e5a"))
	text(271,169,"전리품",DIM)
	var study = P.lore(boss)
	if study[0] and P.open(boss,level):
		var first = P.record(boss,level).is_empty()
		var said = "연구 %d단계" % study[0]+("" if first else "  피해 +%d%%" % roundi(P.lore_share(boss)*P.H.lore.damage*100))
		text(312 if first else 461-wide(said),169,said,SKY)
	if not P.open(boss,level):
		para(271,190,door_key(boss) if not P.open(boss) else L.LEVEL_NAMES[row-1]+" 난이도를 먼저 처치하세요",170,DOWN)
		return
	if P.record(boss,level).is_empty(): right(461,169,"첫 처치 2배",GOLD)
	var loot = P.loot(boss,level,"B")
	var k = 0
	for id in loot:
		# The right column ends at the edge, so long names on the left have room.
		var at = Vector2(466-13-wide(P.G.materials[id].name+str(loot[id])) if k%2 else 270,184+k/2*15)
		icon(o,id,at+Vector2(5,-4))
		var short = P.G.materials[id].name
		text(at.x+11,at.y,short,PALE)
		text(at.x+13+wide(short),at.y,str(loot[id]),GOLD)
		k += 1

func options(o,x,y):
	var all = rows()
	for i in all.size():
		var rect = Rect2(x-6,y-3+i*20,128,18)
		var over = hot(rect,"pick",i)
		if i==row or over:
			o.draw_rect(rect,ROW if i==row else Color(ROW,0.5))
			o.draw_rect(Rect2(x-6,y-3+i*20,2,18),GOLD)
		var off = kind=="title" and i==0 and not P.exists()
		text(x+4,y+11+i*20,all[i],Color(DIM,0.6) if off else (PALE if i==row or over else Color("b9c4c4")))

func title(o):
	o.draw_rect(Rect2(0,0,480,270),Color(INK,0.45))
	var width = c.TEXT.get_string_size("THE BOSS",HORIZONTAL_ALIGNMENT_LEFT,-1,60).x
	for off in [3,0]:
		c.label(240-width/2+off,88+off,"THE BOSS",60,INK if off else GOLD)
	o.draw_rect(Rect2(240-width/2,98,width,2),GOLD)
	options(o,182,140)
	if note:
		middle(240,236,note,DOWN if not good else UP)
	middle(240,262,"W S 고르기      E 또는 Enter 확인      마우스 클릭",DIM)

func reveal(o):
	var info = P.E.kinds[gift.id]
	var grade = int(info.grade)
	var rim = Color(P.E.grades[grade].color)
	var tone = Color(info.color)
	var age = c.f.time-gift_at
	var open_ = clampf((age-34)/10.0,0,1)
	o.draw_rect(Rect2(0,0,480,270),Color(INK,0.86))
	var at = Vector2(240,118)
	# Sparks of every element close in, then the granted one bursts out.
	if age<36:
		var i = 0
		for kind in P.E.kinds.values():
			var a = i*TAU/7+age*0.16
			o.draw_circle(at+Vector2.RIGHT.rotated(a)*(86-age*2.2),5,Color(kind.color))
			i += 1
		return
	for i in 8+grade*6:
		var ray = Vector2.RIGHT.rotated(i*TAU/(8+grade*6)+age*0.006)
		o.draw_line(at+ray*28,at+ray*(44+grade*16+6*sin(age*0.1+i*2))*open_,Color(rim,0.75),2)
	for r in range(5,0,-1):
		o.draw_circle(at,(16+r*6)*open_,Color(tone,0.09))
	o.draw_circle(at,20*open_,INK)
	o.draw_circle(at,17*open_,tone)
	o.draw_circle(at-Vector2(5,6),5*open_,tone.lightened(0.6))
	o.draw_arc(at,25*open_,0,TAU,40,rim,2)
	if age<44:
		o.draw_rect(Rect2(0,0,480,270),Color(1,1,1,(44-age)*0.1))
		return
	for item in [[P.E.grades[grade].name,52,rim,12],[info.name,190,tone,24],["새로운 속성" if gift.level==1 else "레벨 %d 달성" % gift.level,212,PALE,12],["아무 키나 눌러 계속",246,DIM,12]]:
		var width = c.TEXT.get_string_size(item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,item[3]).x
		text(roundf(240-width/2),item[1],item[0],item[2],item[3])

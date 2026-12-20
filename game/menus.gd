extends RefCounted
# Every panel outside a fight: a list on the left, details on the right, the action at the bottom.

const P = preload("res://profile.gd")
const L = preload("res://loadout.gd")
const S = preload("res://settings.gd")
const INK = Color("1b1c2e")
const PANEL = Color("2e2c42")
const ROW = Color("4b4863")
const PALE = Color("c7dcd0")
const DIM = Color("8a8a9e")
const GOLD = Color("fbb954")
const UP = Color("8fd68a")
const DOWN = Color("ef7a6d")
const TITLES = {"door":"보스의 문","forge":"대장간","anvil":"강화 모루","altar":"룬 제단","rack":"장비 거치대","dojo":"수련장","mage":"떠돌이 마법사","settings":"설정","pause":"잠시 쉬기"}
const TABS = {"forge":["무기","방어구"],"anvil":["강화","룬 장착"],"altar":["하급","중급","상급"],"rack":["무기","투구","갑옷","장신구"],"dojo":["카타나","망치","쌍검","장궁"],"mage":["부여","장착"]}
const STATS = [["attack","공격력",1.0],["defense","방어력",1.0],["health","체력",0.0],["breaks","그로기",1.0],["cooldown","스킬 대기",1.0],["speed","이동",1.0],["crit","치명타",0.0]]
const SLOTS = ["weapon","helm","armor","charm"]
var c
var kind := ""
var tab := 0
var row := 0
var item := ""
var capture := ""
var ask := ""
var note := ""
var good := true
var back_to := ""
var gift := {}
var gift_at := 0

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
	elif kind=="dojo":
		tab = L.slot
	elif kind=="title":
		row = 0 if P.exists() else 1

func rows():
	match kind:
		"title": return ["이어하기","새 게임","설정","종료"]
		"pause": return ["계속","설정","타이틀로"]
		"door": return P.G.levels
		"forge": return P.catalogue().filter(func(id): return id.contains("_") and (P.info(id).slot=="weapon")==(tab==0))
		"altar": return P.G.runes.keys().map(func(id): return id+str(tab+1))
		"rack": return P.data.items.keys().filter(func(id): return P.info(id).slot==SLOTS[tab])
		"anvil":
			if item:
				var all = P.data.items[item].runes.duplicate()
				for id in P.data.runes:
					if P.data.runes[id]>0:
						all.append("+"+id)
				return all
			var worn = P.data.equipped.values().filter(func(x): return x!="")
			return worn+P.data.items.keys().filter(func(x): return not x in worn)
		"dojo": return range(8)
		"mage": return P.E.kinds.keys()
		"settings": return ["sound","music","size"]+S.ACTIONS.map(func(x): return x[0])+["reset"]
	return []

func say(text_,fine=true):
	note = text_
	good = fine
	c.sound_requested.emit("menu_ok" if fine else "parry_miss")

func current():
	var all = rows()
	row = clampi(row,0,maxi(0,all.size()-1))
	return all[row] if all else ""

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
		KEY_E,KEY_J,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: return confirm()
		KEY_ESCAPE,KEY_K:
			if item:
				item = ""
				row = 0
			elif kind=="title":
				ask = ""
				note = ""
			elif back_to:
				open(back_to)
				back_to = ""
			else:
				return "close"
	return ""

func move(step,count):
	if count:
		row = posmod(row+step,count)
	ask = ""
	note = ""
	c.sound_requested.emit("menu_move")

func side(step):
	if kind=="settings":
		if row>2:
			return
		match current():
			"sound": S.sound = clampi(S.sound+step,0,10)
			"music": S.music = clampi(S.music+step,0,10)
			"size":
				S.size = posmod(S.size+step,4)
				S.apply_window()
		S.store()
		c.volumes()
		c.sound_requested.emit("menu_ok")
		return
	var count = 3 if kind=="door" else TABS.get(kind,[]).size()
	if count and not item:
		tab = posmod(tab+step,count)
		if kind!="door":
			row = 0
		note = ""
		c.sound_requested.emit("menu_move")

func confirm():
	var id = current()
	match kind:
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
		"pause":
			match row:
				0: return "close"
				1:
					open("settings")
					back_to = "pause"
				2: return "title"
		"door":
			if P.open(P.G.bosses[tab],id):
				L.boss = tab
				L.level = row
				return "battle"
			say("아직 잠겨 있습니다",false)
		"forge":
			if P.owned(id):
				say("이미 가지고 있습니다",false)
			elif P.craft(id):
				say("제작 완료. 장비 거치대에서 장착하세요")
			else:
				say("재료가 부족합니다",false)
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
				say("장착했습니다" if id in P.data.equipped.values() else "벗었습니다")
				c.refit()
		"anvil": return anvil(id)
		"dojo":
			var type = P.G.weapons.keys()[tab]
			var m = P.data.mastery[type]
			if id<4 and m.ranks[id] and m.active!=id and P.ready_skill(type,id):
				say(S.text("{skill} 키에 장착했습니다"))
				c.refit()
			elif m.ranks[id]>=P.K.mastery.rank:
				say("최고 단계입니다",false)
			elif P.learn(type,id):
				say("익혔습니다" if m.ranks[id]==1 else "%d단계로 올랐습니다" % m.ranks[id])
				c.sound_requested.emit("loot")
				c.refit()
			elif not P.Build.available(m.ranks,id):
				say("앞 단계를 먼저 익히세요",false)
			else:
				say("점수가 부족합니다. 이 무기로 보스와 싸우면 쌓입니다",false)
		"mage":
			if tab==0:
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
			elif row>2:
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

func anvil(id):
	if item:
		if not id:
			say("가진 룬이 없습니다. 룬 제단에서 만드세요",false)
		elif id.begins_with("+"):
			if P.attach(item,id.substr(1)):
				say("룬을 끼웠습니다")
				c.refit()
			else:
				say("빈 칸이 없거나 같은 룬이 있습니다",false)
		elif P.detach(item,id):
			say("룬을 뺐습니다")
			c.refit()
	elif tab==0:
		if P.data.items[id].level>=P.G.upgrade.max:
			say("최고 단계입니다",false)
		else:
			var before = P.slots(id)
			if P.upgrade(id):
				say("+%d 강화 성공%s" % [P.data.items[id].level,", 룬 칸 열림" if P.slots(id)>before else ""])
				c.refit()
			else:
				say("재료가 부족합니다",false)
	elif P.slots(id)==0:
		say("+3 강화부터 룬 칸이 열립니다",false)
	else:
		item = id
		row = 0
	return ""

# --- Drawing
static func icon(o,id,at,r=5):
	var base = {"s":Color("a7b4bd"),"g":Color("b7714a"),"i":Color("9a86b8"),"v":Color("7fb3bf")}[id[0]]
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

func text(x,y,word,color=PALE,size=12):
	c.label(x,y,word,size,color)

func wide(word):
	return c.TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x

func right(x,y,word,color=PALE):
	text(x-wide(word),y,word,color)

func name_row(id):
	if kind=="altar" or (kind=="anvil" and item):
		return P.rune_info(id.trim_prefix("+")).name
	if kind=="dojo":
		return node(id)[0]
	if kind=="mage":
		return P.E.kinds[id].name
	if kind=="settings":
		for action in S.ACTIONS:
			if action[0]==id:
				return action[1]
		return {"sound":"효과음","music":"음악","size":"창 크기","reset":"기본 키로 되돌리기"}[id]
	return P.info(id).name

func tag(id):
	match kind:
		"forge": return "보유" if P.owned(id) else ""
		"rack": return "장착 중" if id in P.data.equipped.values() else "+%d" % P.data.items[id].level
		"anvil":
			if item:
				return "x%d" % P.data.runes[id.substr(1)] if id.begins_with("+") else "장착 중"
			return "+%d" % P.data.items[id].level
		"dojo":
			var m = P.data.mastery[P.G.weapons.keys()[tab]]
			return ("["+S.name_of("skill")+"]  " if m.active==id else "")+"%d / 3" % m.ranks[id]
		"mage":
			var key_ = P.data.worn.find(id)
			return ("["+S.name_of("element"+str(key_+1))+"]  " if key_>=0 else "")+("Lv.%d" % P.data.elements[id] if P.data.elements.has(id) else "-")
		"altar": return "x%d" % P.data.runes[id] if P.data.runes.get(id,0) else ""
		"settings":
			if id=="reset":
				return ""
			if not id in ["sound","music","size"]:
				return "새 키를 누르세요" if capture==id else S.name_of(id)
			return {"sound":"< %d >" % S.sound,"music":"< %d >" % S.music,"size":"< "+S.SIZES[S.size]+" >"}[id]
	return ""

func draw():
	var o = c.overlay
	if kind=="title":
		title(o)
		return
	o.draw_rect(Rect2(0,0,480,270),Color(INK,0.5))
	if kind=="pause":
		small(o)
		return
	o.draw_rect(Rect2(14,10,452,250),INK)
	o.draw_rect(Rect2(16,12,448,246),PANEL)
	text(26,41,TITLES[kind] if not item else P.info(item).name+" 룬",GOLD,24 if not item else 12)
	var tabs = TABS.get(kind,[])
	if not item:
		for i in tabs.size():
			var x = 190+i*66
			if i==tab:
				o.draw_rect(Rect2(x-5,28,62,17),ROW)
			text(x,41,tabs[i],GOLD if i==tab else DIM)
	if kind=="door":
		door(o)
	else:
		listing(o)
	if note:
		text(26,239,note,UP if good else DOWN)
	var hint = "A D 분류    W S 고르기    E 확인    Esc 닫기"
	if kind=="door":
		hint = "A D 보스    W S 난이도    E 입장    Esc 닫기"
	elif item:
		hint = "W S 고르기    E 끼우기, 빼기    Esc 뒤로"
	elif kind=="dojo":
		hint = "A D 무기    W S 고르기    E 익히기, 장착    Esc 닫기"
	elif kind=="mage":
		hint = "A D 전환    E 속성 부여받기    Esc 닫기" if tab==0 else S.text("A D 전환    W S 고르기    {element1} {element2} 그 키에 장착    Esc 닫기")
	elif kind=="settings":
		hint = "W S 고르기    A D 조절    E 키 바꾸기    Esc 닫기"
	text(26,253,hint,DIM)
	if gift:
		reveal(o)

func listing(o):
	var all = rows()
	var id = current()
	var full = kind=="settings"
	var width = 300 if full else 172
	var lines = 12 if full else 11
	var first = clampi(row-5,0,maxi(0,all.size()-lines))
	if all.is_empty():
		text(30,66,"아직 없습니다",DIM)
	for i in range(first,mini(all.size(),first+lines)):
		var y = 50+(i-first)*15
		if i==row:
			o.draw_rect(Rect2(24,y,width,15),ROW)
			o.draw_rect(Rect2(24,y,2,15),GOLD)
		text(31,y+12,name_row(all[i]),PALE if i==row else DIM)
		right(24+width-5,y+12,tag(all[i]),GOLD if i==row else DIM)
	if all.size()>lines:
		var edge = 24+width+3
		o.draw_rect(Rect2(edge,50,2,lines*15),INK)
		o.draw_rect(Rect2(edge,50+lines*15*first/all.size(),2,lines*15*lines/all.size()),DIM)
	if full or (id is String and not id):
		return
	o.draw_rect(Rect2(205,50,1,174),ROW)
	match kind:
		"forge","rack": gear_detail(o,id)
		"anvil": anvil_detail(o,id)
		"dojo": dojo_detail(id)
		"mage": mage_detail(o,id)
		"altar":
			var rune = P.rune_info(id)
			text(214,64,rune.name,GOLD)
			text(214,84,rune.text)
			text(214,108,"강화 모루에서 장비에 끼웁니다.",DIM)
			text(214,123,"같은 룬은 장비마다 하나만 됩니다.",DIM)
			price(o,P.rune_cost(id))

func node(id):
	if id<4: return [P.K.names[tab][id],P.K.text[tab][id]]
	if id<7: return [P.K.nodes[id-4],P.K.nodes_text[id-4]]
	return [P.K.style[tab],P.K.style_text[tab]]

# Break a sentence at spaces so it fits the detail column.
func lines(word,width):
	var out = [""]
	for part in word.split(" "):
		if wide(out.back()+part)>width: out.append("")
		out[-1] += part+" "
	return out

func dojo_detail(id):
	var type = P.G.weapons.keys()[tab]
	var m = P.data.mastery[type]
	text(214,64,node(id)[0],GOLD)
	var y = 84
	for line in lines(node(id)[1],240):
		text(214,y,line)
		y += 15
	if id<4: text(214,y+4,"단계마다 스킬 피해 +15%",DIM)
	else: text(214,y+4,"단계마다 같은 효과가 더해집니다",DIM)
	if m.ranks[id]<P.K.mastery.rank:
		var cost = P.K.mastery.cost[m.ranks[id]]
		text(214,150,"필요 점수   %d" % cost,PALE if P.points(type)>=cost else DOWN)
	text(214,178,"숙련도 %d" % m.level+("   %d / %d" % [m.xp,P.need(m.level)] if m.level<P.K.mastery.max else "   최고"),DIM)
	c.bar(214,184,230,5,float(m.xp)/P.need(m.level) if m.level<P.K.mastery.max else 1.0,UP)
	text(214,208,"남은 점수   %d" % P.points(type),GOLD)

func mage_detail(o,id):
	if tab==0:
		text(214,64,"속성 부여",GOLD)
		for i in 4:
			var g = P.E.grades[i]
			text(214,86+i*17,g.name,Color(g.color))
			text(250,86+i*17,"%d%%" % g.odds)
			text(286,86+i*17,"  ".join(P.E.kinds.values().filter(func(x): return int(x.grade)==i).map(func(x): return x.name)))
		text(214,164,"같은 속성이 또 나오면 레벨이 오릅니다.",DIM)
		text(214,188,"필요 재료 (보유 / 필요)",DIM)
		icon(o,"steel",Vector2(219,201))
		text(228,205,"강철 파편   %d/%d" % [P.amount("steel"),P.E.cost.steel],PALE if P.amount("steel")>=P.E.cost.steel else DOWN)
		icon(o,"garon1",Vector2(219,216))
		text(228,220,"보스 일반 재료   %d/%d" % [P.commons(),P.E.cost.common],PALE if P.commons()>=P.E.cost.common else DOWN)
		return
	var info = P.E.kinds[id]
	var grade = P.E.grades[info.grade]
	var level = P.data.elements.get(id,0)
	text(214,64,info.name,Color(info.color))
	text(250,64,grade.name+("   Lv.%d" % level if level else "   미보유"),Color(grade.color))
	text(214,84,"위력 ×%.2f" % P.Build.strength(id,maxi(1,level)))
	for k in 2:
		text(214,110+k*50,["지속  ","스킬  "][k]+info[["passive","active"][k]],GOLD)
		for i in lines(info[["passive_text","active_text"][k]],240).size():
			text(214,126+k*50+i*15,lines(info[["passive_text","active_text"][k]],240)[i])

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

# Totals now, and with this item worn.
func changes(id):
	var worn = P.data.equipped.duplicate()
	worn[P.info(id).slot] = id
	var items = P.data.items.duplicate(true)
	if not items.has(id):
		items[id] = {"level":0,"runes":[]}
	return [P.totals(),P.totals(worn,items)]

func stat_lines(y,pair):
	for stat in STATS:
		var life = stat[0]=="health"
		var a = roundi(pair[0].get(stat[0],stat[2])*(1 if life else 100))+(100 if life else 0)
		var b = roundi(pair[1].get(stat[0],stat[2])*(1 if life else 100))+(100 if life else 0)
		if stat[0] in ["breaks","cooldown","speed","crit"] and a==b:
			continue
		var unit = "" if life else "%"
		text(214,y,stat[1],DIM)
		text(278,y,str(a)+unit)
		if a!=b:
			var better = (b>a)!=(stat[0]=="cooldown")
			text(322,y,"→  "+str(b)+unit,UP if better else DOWN)
			text(390,y,"%+d" % (b-a),UP if better else DOWN)
		y += 14

func price(o,need):
	text(214,188,"필요 재료 (보유 / 필요)",DIM)
	var i = 0
	for id in need:
		var x = 214+i%2*122
		var y = 205+i/2*15
		icon(o,id,Vector2(x+5,y-4))
		text(x+14,y,P.G.materials[id].name,DIM)
		right(x+116,y,"%d/%d" % [P.amount(id),need[id]],PALE if P.amount(id)>=need[id] else DOWN)
		i += 1

func gear_detail(o,id):
	var info = P.info(id)
	text(214,64,info.name,GOLD)
	var y = 80
	if info.slot=="weapon":
		text(214,y,info.text)
	else:
		var have = P.pieces(P.data.equipped).get(info.type,0)
		text(214,y,P.G.sets[info.type].name+" 세트  (%d / 3 착용)" % have)
		for i in 2:
			text(214,y+13+i*12,"%d개  " % (i+2)+P.G.sets[info.type].text[i],UP if have>=i+2 else DIM,10)
		y += 26
	stat_lines(y+17,changes(id))
	if kind=="forge" and not P.owned(id):
		price(o,P.craft_cost(id))

func anvil_detail(o,id):
	if item:
		var rune = P.rune_info(id.trim_prefix("+"))
		text(214,64,rune.name,GOLD)
		text(214,84,rune.text)
		text(214,108,"사용한 룬 칸   %d / %d" % [P.data.items[item].runes.size(),P.slots(item)])
		text(214,126,"룬은 빼도 사라지지 않습니다.",DIM)
		return
	var data = P.data.items[id]
	text(214,64,P.info(id).name+"   +%d" % data.level,GOLD)
	for i in 3:
		var at = Vector2(220+i*16,79)
		o.draw_circle(at,6,INK)
		if i<P.slots(id):
			o.draw_circle(at,4.5,ROW if i>=data.runes.size() else GOLD)
	text(270,83,"룬 칸   +3  +6  +9",DIM)
	if tab==1:
		for i in data.runes.size():
			text(214,104+i*15,P.rune_info(data.runes[i]).name+"   "+P.rune_info(data.runes[i]).text)
		return
	if data.level>=P.G.upgrade.max:
		text(214,106,"최고 단계입니다")
		return
	var worn = P.data.equipped.duplicate()
	worn[P.info(id).slot] = id
	var items = P.data.items.duplicate(true)
	var now = P.totals(worn,items)
	items[id].level += 1
	stat_lines(102,[now,P.totals(worn,items)])
	price(o,P.upgrade_cost(id))

func door(o):
	for i in 3:
		var x = 26+i*82
		var shut = not P.open(P.G.bosses[i])
		o.draw_rect(Rect2(x,52,76,100),GOLD if i==tab else INK)
		o.draw_rect(Rect2(x+2,54,72,96),Color("6b7c8c") if not shut else Color("3b3a50"))
		c.portrait(i,Vector2(x+38,148),shut)
		if shut:
			o.draw_rect(Rect2(x+30,96,16,13),GOLD)
			o.draw_arc(Vector2(x+38,96),5,PI,TAU,10,GOLD,2)
	var boss = P.G.bosses[tab]
	var level = P.G.levels[row]
	var mine = P.power()
	text(26,172,L.BOSS_NAMES[tab],GOLD)
	text(26,190,"내 전투력   %d" % mine)
	text(26,208,P.info(P.data.equipped.weapon).name+"   +%d" % P.data.items[P.data.equipped.weapon].level)
	for i in 3:
		var id = P.G.levels[i]
		var y = 52+i*34
		var ready = P.open(boss,id)
		o.draw_rect(Rect2(280,y,176,31),GOLD if i==row else INK)
		o.draw_rect(Rect2(281,y+1,174,29),ROW if i==row else PANEL)
		text(288,y+13,L.LEVEL_NAMES[i],PALE if ready else DIM)
		var best = P.record(boss,id)
		if best:
			right(450,y+13,"최고 %s   %d초" % [best.grade,roundi(best.time)],GOLD)
		elif not ready:
			right(450,y+13,"잠김",DIM)
		var want = P.power(P.recommended(id))
		text(288,y+26,"권장 전투력  %d" % want,DIM if mine>=want else Color("f0a050"))
	text(280,172,"전리품"+("   첫 처치 2배" if P.record(boss,level).is_empty() else ""),DIM)
	var x = 286
	var loot = P.loot(boss,level,"B")
	for id in loot:
		icon(o,id,Vector2(x,186))
		text(x+9,190,"x%d" % loot[id])
		x += 42
	if not P.open(boss):
		text(280,210,"앞 보스를 먼저 처치하세요",DOWN)
	elif not P.open(boss,level):
		text(280,210,"보통 난이도를 먼저 처치하세요",DOWN)

func small(o):
	o.draw_rect(Rect2(160,74,160,116),INK)
	o.draw_rect(Rect2(162,76,156,112),PANEL)
	text(176,102,TITLES[kind],GOLD,24)
	options(o,178,118)

func options(o,x,y):
	var all = rows()
	for i in all.size():
		if i==row:
			o.draw_rect(Rect2(x-6,y-2+i*18,128,17),ROW)
			o.draw_rect(Rect2(x-6,y-2+i*18,2,17),GOLD)
		var off = kind=="title" and i==0 and not P.exists()
		text(x+4,y+11+i*18,all[i],Color(DIM,0.6) if off else (PALE if i==row else DIM))

func title(o):
	o.draw_rect(Rect2(0,0,480,270),Color(INK,0.45))
	var width = c.TEXT.get_string_size("THE BOSS",HORIZONTAL_ALIGNMENT_LEFT,-1,60).x
	for off in [3,0]:
		c.label(240-width/2+off,88+off,"THE BOSS",60,INK if off else GOLD)
	o.draw_rect(Rect2(240-width/2,98,width,2),GOLD)
	options(o,182,140)
	if note:
		text(240-wide(note)/2,236,note,DOWN if not good else UP)
	var hint = "W S 고르기      E 또는 Enter 확인"
	text(240-wide(hint)/2,262,hint,DIM)

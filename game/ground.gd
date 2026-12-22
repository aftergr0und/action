extends "res://hub.gd"
# The training ground: three screens wide, free to fight in, nothing here is saved.

const D = preload("res://data/ground.json").data
const SPOTS = [[36,"캠프로 돌아가기","leave"],[96,"무기 거치대","weapons"],[1000,"무기 거치대","weapons"],[1044,"경고 종류","kind"],[1088,"박자","tempo"]]
const TONE = ["ef7a6d","c7dcd0","fbb954"]
var opts: Dictionary = Field.opts
var best := 0.0
var entered := false

# Every target in one boss: the closest one is the one being fought, but a blow lands on whatever it touches.
# shortcut: one swing counts on one target only, split into several bosses if cleaving should matter.
class Field extends "res://training.gd".Dummy:
	# Kept while the game runs, so leaving and coming back does not undo them.
	static var opts := {"health":true,"cooldown":false,"energy":false,"boxes":false}
	static var kind := 0
	static var tempo := 1
	var targets: Array = D.targets.duplicate(true)
	var at := 0
	var clock := 60
	# The doll's attack under way: beat, ticks of warning left, side it is aimed at.
	var lesson := {}
	var verdict := ["",0,-1000]
	var tally := [0,0,0]

	func _init():
		super()
		cfg.rooted = true
		for t in targets:
			t.pos = Vector2(t.x,0)
			t.way = 1
		take(0)

	func take(i):
		at = i
		cfg.width = targets[i].width
		cfg.height = targets[i].height
		cfg.name = targets[i].name
		pos = targets[i].pos

	func stand(f):
		for t in targets:
			t.pos.y = f.cfg.floor-t.get("up",0)
			if t.has("to"):
				t.pos.x += t.way*t.pace
				if t.pos.x>=t.to: t.way = -1
				elif t.pos.x<=t.x: t.way = 1
			if t.has("sway"): t.pos = Vector2(t.x+t.sway*2*sin(f.time*0.02),t.pos.y+t.sway*sin(f.time*0.045))
		if not f.weapon.move and not f.weapon.charging: take(closest(f))
		else: pos = targets[at].pos
		face = 1 if f.p.x>=pos.x else -1

	func closest(f):
		var out = 0
		var least = INF
		for i in targets.size():
			var t = targets[i]
			var dx = t.pos.x-f.p.x
			var away = maxf(0,absf(dx)-t.width/2.0)+maxf(0,absf(t.pos.y-f.p.y)-20)+(50 if dx*f.face<-t.width/2.0 else 0)
			if away<least:
				least = away
				out = i
		return out

	func meets(f,box):
		if box.intersects(f.body(pos,cfg)): return true
		for i in targets.size():
			if box.intersects(f.body(targets[i].pos,targets[i])):
				take(i)
				return true
		return false

	func grounded(_f): pos = targets[at].pos
	func perfect(_f,_data): pass
	func deflect(_f,_power): return false
	func scenery(canvas,f): canvas.yard(f)
	func cleared(f):
		super.cleared(f)
		if "perfect" not in f.events: lesson = {}

	func tick(f):
		stand(f)
		super.tick(f)
		reel = 0
		if not stun:
			update_zones(f)
			teach(f)
		f.potions = int(f.cfg.potions)
		if opts.health: f.hp = f.max_hp
		elif f.hp<=0:
			f.hp = f.max_hp
			verdict = ["쓰러짐 — 체력을 다시 채웁니다",0,f.time]
		if opts.cooldown:
			f.weapon.ready_at = mini(f.weapon.ready_at,f.time)
			f.cast.ready = [0,0]
		if opts.energy: f.weapon.energy = int(f.weapon.config.capacity)

	func doll(): return targets.back()

	func hush():
		lesson = {}
		shots = shots.filter(func(x): return x.get("mine",false))
		zones.clear()
		clock = 60

	func teach(f):
		var beat_ = D.beats[kind]
		if not kind or absf(f.p.x-doll().x)>D.reach:
			if lesson: hush()
			return
		clock -= 1
		if not lesson:
			if clock<=0:
				clock = int(D.tempo[tempo].period)
				var side = 1 if f.p.x>=doll().x else -1
				lesson = {"beat":beat_,"warn":int(D.tempo[tempo].warn),"life":int(beat_.life),"side":side,"near":false,"word":""}
				lesson.total = lesson.warn
				if beat_.color in ["red","purple"]:
					lesson.rect = Rect2(doll().x+(12 if side>0 else -12-beat_.width),f.cfg.floor-beat_.height,beat_.width,beat_.height)
				elif beat_.color=="green":
					var x = clampf(f.p.x,beat_.width/2.0,f.cfg.arena-beat_.width/2.0)
					zone(Rect2(x-beat_.width/2.0,f.cfg.floor-beat_.height,beat_.width,beat_.height),beat_,lesson.warn,beat_.life)
					lesson.near = true
			return
		var hot = beat_.color in ["red","purple"]
		if hot and lesson.rect.intersects(f.body(f.p,f.cfg)): lesson.near = true
		if lesson.warn:
			lesson.warn -= 1
			if not lesson.warn and beat_.color!="green":
				f.events.append("swing")
				if not hot:
					var from = hand(lesson.side)
					shoot(from,from.direction_to(f.p-Vector2(0,18))*beat_.speed,beat_,{"life":int(beat_.life),"turn":0.02})
					lesson.near = true
			return
		if hot and not lesson.word and lesson.rect.intersects(f.body(f.p,f.cfg)): f.receive(beat_)
		lesson.life -= 1
		if "hurt" in f.events or f.poisoned==f.time: judge(f,"실패",0)
		elif "perfect" in f.events: judge(f,"완벽 반사!" if beat_.color=="yellow" else "완벽 패링!",2)
		elif "evade" in f.events: judge(f,"완벽 회피!",2)
		elif "block" in f.events: judge(f,"일반 패링",1)
		var over = lesson.life<=0
		if beat_.color in ["yellow","blue"]: over = shots.all(func(x): return x.get("mine",false))
		if over:
			if not lesson.word and lesson.near: judge(f,"벗어남" if beat_.color=="green" else "일반 회피",1)
			lesson = {}

	func judge(f,word,grade):
		if lesson.word: return
		lesson.word = word
		verdict = [word,grade,f.time]
		tally[grade] += 1

	func hand(side): return Vector2(doll().x+side*26,doll().pos.y-34)

func _init():
	super()
	roomy = true
	f.p.x = 70

func fresh_fight():
	if not entered: L.sync()
	entered = true
	f = Fight.new(L.equipped())
	f.boss = Field.new()
	f.cfg.arena = int(D.width)
	f.cfg.ledges = D.ledges
	f.cfg.anchors = D.anchors
	L.suit_up(f)
	f.boss.stand(f)

func loose(): return true

func near():
	var found = []
	for place in SPOTS:
		var away = absf(f.p.x-place[0])
		if away<20 and f.grounded and (not found or away<absf(f.p.x-found[0])): found = place
	return found

func use(place):
	match place[2]:
		"leave": leave("hub")
		"kind":
			Field.kind = (Field.kind+1)%D.beats.size()
			f.boss.hush()
			sound_requested.emit("menu_move")
		"tempo":
			Field.tempo = (Field.tempo+1)%D.tempo.size()
			f.boss.hush()
			sound_requested.emit("menu_move")
		_: super(place)

# The camp keeps its own place to stand.
func leave(scene):
	L.sync()
	get_tree().change_scene_to_file("res://"+scene+".tscn")

# Another weapon in the hand, the worn equipment's strength behind it. Nothing is saved.
func wield(slot):
	L.slot = slot
	refit()

func reset():
	super()
	best = 0
	f.boss.tally = [0,0,0]

func toggle(id):
	opts[id] = not opts[id]

func advance_frame(held := {}):
	var struck_at = log_hits.size()
	super(held)
	if log_hits and log_hits.back().x==elapsed and log_hits.size()>=struck_at: best = maxf(best,log_hits.back().y)
	debug = opts.boxes
	cam = roundf(lerpf(cam,clampf(f.p.x-240+f.face*24,0,D.width-480),0.14)) if absf(cam-f.p.x+240)<300 else clampf(f.p.x-240,0,D.width-480)

# --- What it looks like.
func yard(_f):
	var t = f.time
	for i in 14: tile(cam-10,i*20,500,20,NIGHT[0].lerp(NIGHT[2],i/13.0))
	for i in 60: tile(cam+roundf(posmod(i*113-int(cam*0.03),480)),8+(i*67)%110,1,1,Color("dfe5ea",0.35+0.35*sin(t*0.03+i*1.7)))
	draw_circle(Vector2(cam*0.96+350,56),17,Color("d6d9cf"))
	draw_circle(Vector2(cam*0.96+357,52),15,NIGHT[0].lerp(NIGHT[2],0.2))
	# Far wall and towers slide slower than the ground.
	var far = cam*0.7
	for i in range(int((cam-far)/60)-1,int((cam-far)/60)+10):
		var x = roundf(far+i*60)
		var high = 40+posmod(i*29,34)
		tile(x,190-high,34,high+30,NIGHT[2])
		for j in 3: tile(x+2+j*12,184-high,6,7,NIGHT[2])
		tile(x+34,176,26,40,NIGHT[2])
	var mid = cam*0.4
	for i in range(int((cam-mid)/46)-1,int((cam-mid)/46)+13):
		var x = roundf(mid+i*46)
		tile(x,184,5,48,NIGHT[1])
		tile(x+5,192,41,4,NIGHT[1])
		tile(x+5,210,41,4,NIGHT[1])
	tile(cam-10,231,500,50,Color("26222f"))
	for i in range(int(cam/13)-1,int(cam/13)+39):
		tile(i*13,231+posmod(i,2),12,3,Color("5a5260"))
		tile(i*13+posmod(i*7,9),240+posmod(i*7,28),4+posmod(i,5),2,Color("38323f"))
	for x in [165,590,1000,1405]: lantern(Vector2(x,231),t)
	for zone in [[330,"허수아비"],[795,"움직이는 표적"],[1270,"경고 연습"]]:
		if absf(zone[0]-cam-240)<320: banner(zone[0],zone[1])
	# Timber for the double jump, rings for the chain sickle.
	for ledge in f.cfg.ledges:
		for x in [ledge[0]+6,ledge[1]-10]: tile(x,ledge[2],4,231-ledge[2],Color("443630"))
		tile(ledge[0],ledge[2],ledge[1]-ledge[0],6,INK)
		tile(ledge[0]+1,ledge[2]+1,ledge[1]-ledge[0]-2,4,Color("75604e"))
		tile(ledge[0]+1,ledge[2]+1,ledge[1]-ledge[0]-2,1,Color("a58a6c"))
	for spot_ in f.cfg.anchors:
		var at = Vector2(spot_[0],spot_[1])
		tile(at.x-1,36,2,at.y-42,Color("4b4f63"))
		draw_arc(at,7,0,TAU,20,INK,5)
		draw_arc(at,7,0,TAU,20,Color("a7b4bd"),2)
	arch(Vector2(36,231),"캠프")
	for x in [96,1000]: rack(Vector2(x,231))
	lever(Vector2(1044,231),float(Field.kind)/(D.beats.size()-1),Color("a7b4bd"))
	lever(Vector2(1088,231),Field.tempo/2.0,Color("8c6450"))
	tile(f.p.x-13,231,26,2,Color(NIGHT[0],0.7))

func banner(x,word):
	var wide = TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	tile(x-wide/2-9,40,wide+18,20,Color(NIGHT[0],0.9))
	tile(x-wide/2-9,59,wide+18,1,Color("8c6450"))
	draw_string(TEXT,Vector2(roundf(x-wide/2),54),word,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("c9b48a"))

func lantern(at,t):
	tile(at.x-1,at.y-62,3,62,Color("5b443c"))
	tile(at.x-1,at.y-62,14,2,Color("5b443c"))
	tile(at.x+8,at.y-59,8,11,INK)
	tile(at.x+10,at.y-57,4,7,Color("f6d9a0"))
	halo(at+Vector2(12,-54),Color("f48b39"),22+sin(t*0.11+at.x))

func lever(at,share,tone):
	tile(at.x-9,at.y-8,18,8,INK)
	tile(at.x-8,at.y-7,16,6,Color("5d6277"))
	var end = at+Vector2(0,-7)+Vector2.UP.rotated(lerpf(-0.8,0.8,share))*22
	draw_line(at-Vector2(0,7),end,INK,5)
	draw_line(at-Vector2(0,7),end,tone,2)
	draw_circle(end,4,INK)
	draw_circle(end,3,SILVER)

func draw_dummy():
	for i in f.boss.targets.size():
		var t = f.boss.targets[i]
		if absf(t.pos.x-cam-240)<330: straw(t,blink and i==f.boss.at,i)

# The training dummy's shape, cut to the size of each target.
func straw(t,lit_,i):
	var at = t.pos.round()
	var k = Vector2(t.width/52.0,t.height/82.0)
	var fallen = f.boss.stun and i==f.boss.at
	var wood = Color.WHITE if lit_ else Color("966c6c")
	var straw_ = Color.WHITE if lit_ else Color("b39a63")
	var part = func(x,y,w,h,c):
		var a = (at+Vector2(x,y)*k).round()
		tile(a.x-1,a.y-1,roundf(w*k.x)+2,roundf(h*k.y)+2,INK)
		tile(a.x,a.y,maxf(1,roundf(w*k.x)),maxf(1,roundf(h*k.y)),c)
	if t.has("up"):
		# A round target under a paper kite.
		var core = at-Vector2(0,t.height/2.0)
		draw_line(core,core-Vector2(0,46),INK,1)
		draw_colored_polygon(PackedVector2Array([core+Vector2(-19,-46),core+Vector2(0,-66),core+Vector2(19,-46),core+Vector2(0,-36)]),INK)
		draw_colored_polygon(PackedVector2Array([core+Vector2(-16,-46),core+Vector2(0,-63),core+Vector2(16,-46),core+Vector2(0,-38)]),Color("7a4b41"))
		for j in 4: draw_circle(core,t.width/2.0-j*4,[INK,wood,SILVER,RUST][j])
		return
	var drop = 12 if fallen else 0
	if t.has("to"):
		for x in [-14,14]:
			draw_circle(at+Vector2(x,-4),5,INK)
			draw_circle(at+Vector2(x,-4),3.5,wood)
			var spoke = Vector2.RIGHT.rotated(t.pos.x*0.2)*3
			draw_line(at+Vector2(x,-4)-spoke,at+Vector2(x,-4)+spoke,INK,1)
	else: part.call(-17,-5,34,5,wood)
	part.call(-3,-60+drop,6,56-drop,wood)
	part.call(-25,-50+drop,50,6,wood)
	part.call(-13,-54+drop,26,32,straw_)
	for j in 3: part.call(-13,-48+drop+j*10,26,1,Color("7a4b41"))
	part.call(-9,-80+drop,18,19,straw_)
	part.call(-8,-74+drop,16,3,INK)
	if i==f.boss.targets.size()-1:
		# The doll swings an iron arm: back while it warns, out when it strikes.
		var g = f.boss
		var side = g.lesson.side if g.lesson else (1 if f.p.x>=at.x else -1)
		var ready = 1-float(g.lesson.warn)/g.lesson.total if g.lesson else 0.0
		var swing = -0.5 if not g.lesson else (lerpf(-0.5,-2.2,smoothstep(0,0.8,ready)) if g.lesson.warn else 0.1)
		var shoulder = at+Vector2(side*8,-44)
		var fist = shoulder+Vector2(cos(swing)*side,sin(swing))*30
		draw_line(shoulder,fist,INK,7)
		draw_line(shoulder,fist,Color("758297"),4)
		draw_circle(fist,6,INK)
		draw_circle(fist,4.5,Color("a7b4bd"))

func foreground():
	var item = f.boss.lesson
	if item and item.warn:
		var c = item.beat.color
		var from = f.boss.hand(item.side)-Vector2(cam,0)
		var ready = 1-float(item.warn)/item.total
		if item.has("rect"):
			T.paint(overlay,c,Rect2(item.rect.position-Vector2(cam,0),item.rect.size),item.warn,from,f.time,ready,f.boss.doll().x-cam)
		elif c!="green":
			var size = Vector2.ONE*item.beat.size*maxf(0.2,ready)
			T.paint(overlay,c,Rect2(from-size/2,size),item.warn,from,f.time)
	super()
	if not menu: trace_hud(253,2)

func diagnostics():
	overlay.draw_set_transform(Vector2(-cam,0))
	overlay.draw_rect(f.body(f.p,f.cfg),SILVER if not f.dodge_grade() else JADE,false,1)
	for t in f.boss.targets: overlay.draw_rect(f.body(t.pos,t),SILVER,false,1)
	if f.weapon.box.has_area() and f.weapon.move: overlay.draw_rect(f.weapon.box,GOLD,false,2)
	for shot in f.boss.shots: overlay.draw_rect(shot.rect,GOLD,false,1)
	if f.boss.lesson.has("rect"): overlay.draw_rect(f.boss.lesson.rect,Color.WHITE,false,1)
	overlay.draw_set_transform(Vector2.ZERO)

func hud():
	if menu:
		menu.draw()
		return
	overlay.draw_rect(Rect2(0,0,480,37),Color(NIGHT[0],0.85))
	bar(6,5,108,8,f.hp/f.max_hp,Color("b33831"),drain_hp/f.max_hp)
	label(122,13,"%d/%d" % [ceili(f.hp),f.max_hp])
	resource(f.weapon)
	skill_line(0)
	label(262,14,L.NAMES[L.slot],12,GOLD)
	label(348,14,f.boss.cfg.name,12)
	label(262,31,"10초 DPS %.1f" % (recent*60/clampi(elapsed,1,600)),12,SILVER)
	label(362,31,"최대 한 방 %d" % roundi(best),12,GOLD)
	bar(262,34,208,2,f.boss.meter/f.boss.limit,GOLD)
	var there = absf(f.p.x-f.boss.doll().x)<D.reach
	if there or near() and near()[2] in ["kind","tempo"]:
		plate(150,76,"%s     박자 %s" % [D.beats[Field.kind].name,D.tempo[Field.tempo].name],SKY)
		plate(150,92,"완벽 %d    일반 %d    실패 %d" % [f.boss.tally[2],f.boss.tally[1],f.boss.tally[0]],SILVER)
	var age = f.time-f.boss.verdict[2]
	if age<54:
		var word = f.boss.verdict[0]
		var size = 24
		var wide = TEXT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var at = Vector2(240-wide/2,126-minf(6,age)).round()
		overlay.draw_string_outline(TEXT,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,INK)
		overlay.draw_string(TEXT,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(Color(TONE[f.boss.verdict[1]]),minf(1,(54-age)/12.0)))
	var place = near()
	if place:
		var word = place[1]+{"kind":": "+D.beats[Field.kind].name,"tempo":": "+D.tempo[Field.tempo].name}.get(place[2],"")
		sign_over(Vector2(place[0]-cam,150),word+"   ["+S.name_of("interact")+"]")
	label(8,266,S.text("{potion} 기록 초기화      {interact} 사용      Esc 훈련장 메뉴"),12,SKY)

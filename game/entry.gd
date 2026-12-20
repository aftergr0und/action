extends "res://arena.gd"
# A boss fight started from the camp, with its rewards.

const L = preload("res://loadout.gd")
const P = preload("res://profile.gd")
const S = preload("res://settings.gd")
const Menus = preload("res://menus.gd")
const E = preload("res://data/elements.json").data
const K = preload("res://data/skills.json").data
const RANKS = {"S":Color("fbb954"),"A":Color("8fd68a"),"B":Color("9fc3d8"),"C":Color("a9a4b5")}
var prize := {}
var shown := 0
var drops := []

func _ready():
	super()
	if L.go:
		L.sync()
		f = Fight.new(L.equipped(),L.enemy())
		L.suit_up(f)
	var music = preload("res://music.gd").new()
	add_child(music)
	music.tune(L.boss_id())

func look():
	return P.data.equipped if L.go else {}

func _physics_process(delta):
	if not paused and not result:
		for action in ["element1","element2"]:
			if Input.is_action_just_pressed(action): pending[action] = true
	super(delta)
	if dead==60:
		shown += 1
		if prize and shown in range(24,24+12*prize.loot.size(),12):
			sound_requested.emit("loot")
		if shown==8 and prize:
			sound_requested.emit("stamp")

# Rewards are paid the moment the boss falls, so closing the game afterwards loses nothing.
func concluded():
	if result!="승리":
		return
	prize = P.win(L.boss_id(),L.level_id(),elapsed/60.0,f.hits,f.parries+f.dodges,f.best_combo)
	for id in prize.loot:
		for i in mini(6,prize.loot[id]):
			drops.append({"id":id,"vx":randf_range(-2.1,2.1),"vy":randf_range(-5.2,-2.6),"wait":drops.size()%9*2})

func arts():
	var cast = f.cast
	var id = cast.visual
	var age = f.time-cast.started
	var t = age*0.32
	var p = f.p-Vector2(0,21)
	var q = cast.impact
	var floor_y = f.cfg.floor
	var end = Vector2(q.x,floor_y)
	var d = Vector2(f.face,0)
	if cast.field_end>f.time:
		for i in 7:
			var offset = Vector2((i-3)*14,-3-abs(sin(f.time*0.07+i))*9)
			T.star(self,cast.field_pos+offset,Color(E.colors[cast.field]),3)
	if cast.shield>f.time:
		for i in 6:
			draw_arc(p,34,i*PI/3+0.04,(i+1)*PI/3,2,GOLD,2)
	if cast.id==10:
		q = cast.marked.pos-Vector2(0,30)
		for j in [-1,1]: fx.cut(self,q+Vector2(-18,18*j),q+Vector2(18,-18*j),5,Color("bc91dc"))
		draw_arc(q,22+sin(t)*3,t,t+TAU,4,Color("bc91dc"),2)
	if cast.id==15:
		for arrow in cast.arrows:
			fx.cut(self,arrow.at-d*34,arrow.at,5,JADE)
			T.star(self,arrow.at,SILVER,4)
	if id<0 or (age>21 and cast.id!=id and f.time-cast.landed>9): return
	var c = Color(E.colors[(id-16)/2]) if id>=16 else [GOLD,Color("e89c66"),JADE,Color("b4d576")][id/4]
	var at = cast.at
	var fade = clampf((22-age)/6.0,0,1)
	match id:
		1:
			fx.sweep(self,at,Vector2(18,37),-1.55,3.1,1,0,10,c,1,PI if d.x<0 else 0)
			for i in 3: fx.cut(self,at-Vector2(d.x*45,i*12-12),at+Vector2(10,i*12-12),2,c)
		2:
			for i in [-1,1]: fx.cut(self,p+Vector2(16*i,-86),p+Vector2(13*i,24),6,c,fade)
		3:
			for i in 3:
				var mid = cast.source+Vector2(d.x*i*18,-6)
				var ray = Vector2(51,32-i*32)
				fx.cut(self,mid-ray,mid+ray,7,c,fade)
		5:
			for i in 2:
				fx.sweep(self,p,Vector2(51,15),t+i*PI,2.9,1,0,8,c,1,-0.22)
			var side = Vector2(cos(t),sin(t)*0.32)
			draw_line(p,p+side*48,SILVER,3)
			draw_rect(Rect2(p+side*48-Vector2(6,9),Vector2(12,18)),c)
		6:
			if f.grounded:
				for i in range(-4,5):
					if not i: continue
					var base = f.p+Vector2(i*22,0)
					fx.cut(self,base,base+Vector2(i*7,-75+abs(i)*12),17,c)
			else: fx.sweep(self,p,Vector2(32,40),t,4,1,0,8,c)
		7:
			fx.sweep(self,at,Vector2(18,18),t,4.7,1,0,5,c)
			var side = Vector2.RIGHT.rotated(t*2)
			draw_line(at-side*13,at+side*8,SILVER,3)
			draw_line(at+side*8-side.orthogonal()*10,at+side*8+side.orthogonal()*10,GOLD,9)
		9,16:
			var mid = p if id==9 else q
			for i in 5:
				var radius = 45-i*3 if id==9 else 15+i*7
				fx.sweep(self,mid+Vector2(0,19-i*12),Vector2(radius,13),t+i*1.8,5,1,0,6,c,1,0.2 if id==9 else -0.12)
				if id==16: fx.cut(self,mid+Vector2(i*9-18,10),mid+Vector2(i*13-26,-45-i%2*20),9,c,fade)
		11:
			for i in [-1,1]:
				fx.cut(self,cast.source-Vector2(25,18*i),p+Vector2(40,12*i),7,c,fade)
				fx.cut(self,p+Vector2(-16,24*i),p+Vector2(23,-18*i),5,c,fade)
		13,14:
			fx.cut(self,at-d*40,at,6,c)
			if id==13:
				for i in 10:
					var ray = Vector2.RIGHT.rotated(i*TAU/10)
					fx.cut(self,at+ray*5,at+ray*(34+i%3*7),7,Color("ff944e"))
			else:
				for i in 3: fx.sweep(self,at+Vector2(0,-16*i),Vector2(26,10),t+i,TAU,1,0,4,SKY,1,0.3)
		17:
			for i in 8:
				var base = cast.source.lerp(p,i/8.0)+Vector2(0,18)
				fx.cut(self,base,base+Vector2(-18*d.x,-22-i%3*12),14,c,fade)
		18:
			fx.cut(self,cast.source-d*10,q+d*40,16,c,fade)
			for i in [-1,1]: fx.cut(self,q+Vector2(-14*d.x,i*19),q+d*40,7,c,fade)
		19:
			for i in range(-4,5):
				var base = end+Vector2(i*14,0)
				fx.cut(self,base,base+Vector2(i*4,-27-i*i%3*19),14,c,fade)
		20,21:
			for j in [-1,1]:
				var last = q-Vector2(0,135) if id==20 else cast.source
				for i in 8:
					var next = (q-Vector2(0,135)).lerp(q,(i+1)/8.0) if id==20 else cast.source.lerp(p,(i+1)/8.0)
					var offset = j*(5+sin(i*4+t)*10)
					next += Vector2(offset,0) if id==20 else Vector2(0,offset)
					draw_line(last,next,Color("79c5e4"),4)
					draw_line(last,next,c,2)
					last = next
		22:
			for i in 14:
				var spot = q+Vector2(sin(i*4)*42,cos(i*2)*19+12-age)
				draw_circle(spot,10+i%6,Color(c.darkened(0.35),0.68*fade))
				draw_arc(spot,9,PI,TAU,10,c)
				T.star(self,spot,c.lightened(0.5),3)
		23:
			for i in [-1,0,1]:
				var point = cast.source.lerp(q,0.68+i*0.28)+Vector2(0,14*i)
				fx.cut(self,point-d*33,point+d*10,6,c,fade)
		24:
			for i in [-1,1]:
				for j in 4: fx.cut(self,p+Vector2(i*12,12-j*6),p+Vector2(i*(34+5*j),-j*14),6,c,fade)
		25:
			for i in [-1,0,1]:
				var base = end+Vector2(i*19,0)
				fx.cut(self,base-Vector2(0,190),base,23 if i==0 else 6,c,fade)
			fx.cut(self,q-Vector2(54,26),q+Vector2(54,-26),8,c,fade)
			T.star(self,q-Vector2(0,26),c,18)

func feedback():
	super()
	arts()
	var start = f.b-Vector2(0,30)
	var ground = f.cfg.floor-5
	for drop in drops:
		var age = dead-6-drop.wait
		if age<0:
			continue
		# Thrown up, falls, bounces once, rests.
		var fall = (-drop.vy+sqrt(drop.vy*drop.vy+0.64*(ground-start.y)))/0.32
		var y = start.y+drop.vy*age+0.16*age*age
		if age>=fall:
			var past = age-fall
			y = minf(ground,ground-past*(1.6-0.16*past))
		var at = Vector2(clampf(start.x+drop.vx*minf(age,fall+10),8,472),y).round()
		Menus.icon(self,drop.id,at)
		halo(at,Color("d8c27a"),7)

func results():
	var won = result=="승리"
	var panel = Rect2(50,44,380,196)
	overlay.draw_rect(panel,Color("1b1c2e"))
	overlay.draw_rect(panel.grow(-2),Color("2e2c42"))
	label(66,72,"승리" if won else "패배",24,GOLD if won else SILVER)
	label(126,70,"%s   %s" % [L.BOSS_NAMES[L.boss],L.LEVEL_NAMES[L.level]],12,SILVER)
	var lines = [["시간","%d:%02d" % [elapsed/3600,elapsed/60%60]],["피격",str(f.hits)],["완벽 패링",str(f.parries)],["완벽 회피",str(f.dodges)],["최대 콤보",str(f.best_combo)]]
	if not won:
		lines.append(["남은 보스 체력","%d%%" % ceili(100*f.boss.hp/f.boss.cfg.hp)])
	for i in lines.size():
		label(66,96+i*17,lines[i][0],12,SKY)
		label(158,96+i*17,lines[i][1],12,SILVER)
	if prize:
		if shown>=4:
			var big = 72 if shown<8 else 48
			var width = TEXT.get_string_size(prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
			var at = Vector2(398-width/2,99+(big-48)/3)
			overlay.draw_string_outline(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,8,INK)
			overlay.draw_string(TEXT,at,prize.grade,HORIZONTAL_ALIGNMENT_LEFT,-1,big,RANKS[prize.grade])
		label(222,96,"전리품"+("   첫 처치 2배" if prize.first else ""),12,GOLD)
		var row = 0
		for id in prize.loot:
			var age = shown-24-row*12
			if age>=0:
				var y = 116+row*18
				Menus.icon(overlay,id,Vector2(230,y-4))
				label(242,y,P.G.materials[id].name,12)
				label(352,y,"x%d" % prize.loot[id],12,GOLD)
			row += 1
		for i in prize.news.size():
			label(66,194+i*15,prize.news[i],12,JADE)
	label(66,230,S.text("{interact} 허브로          {potion} 다시 도전"),12,GOLD)

func foreground():
	super()
	if result or paused or not f.build:
		return
	var build = f.build
	for i in 2:
		var pair = build.equipped[i]
		if pair:
			plate(9+i*118,52,S.name_of("element"+str(i+1))+" "+E.skills[pair[0]][pair[1]],Color(E.colors[pair[0]]) if f.time>=f.cast.ready[i] else SKY)
	var left = 83 if build.slot else 39
	overlay.draw_rect(Rect2(left,17,122 if build.slot else 157,18),Color("3e3546"))
	var ready = f.time>=f.weapon.ready_at and (build.slot or build.active or f.weapon.energy)
	label(left,31,S.name_of("skill")+" "+("없음" if build.active<0 else K.names[build.slot][build.active]),12,GOLD if ready else SKY)
	if f.time<f.weapon.ready_at: label(174 if build.slot else 137,30,"%.1f" % ((f.weapon.ready_at-f.time)/60.0))
	if not build.slot: label(171,31,S.name_of("potion")+" ×%d" % f.potions,12)

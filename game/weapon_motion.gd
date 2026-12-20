extends RefCounted

const P = preload("res://poses.gd")
const E = preload("res://equipment.gd")
const FIRE = E.FIRE
const JADE = E.JADE
const LIME = E.LIME
const WHITE = Color("eff9ef")
const READY = {
	"hammer":[17,-2,10,22,-83,9,17,10,0,-9,0],
	"dual":[17,6,13,18,14,-9,21,10,0,-11,0],
	"bow":[20,0,15,24,15,0,25,7,0,-7,0]
}
const LIFT = [
	[16,4,12,30,-54,9,27,11,0,-10,0],
	[17,0,6,39,-86,5,34,10,0,-9,0],
	[18,-4,0,41,-114,2,37,8,0,-11,0],
	[19,-8,-7,42,-140,-3,38,7,0,-12,0]
]
const SHOTS = {
	"shot1":[20,3,16,32,0,-4,32,9,0,-6,0],
	"shot2":[17,6,18,26,-7,0,24,12,0,-9,0],
	"pierce":[19,-4,15,32,0,-9,21,11,0,-9,0],
	"sky":[16,13,23,23,30,10,24,0,10,-15,8],
	"rain":[18,-5,4,43,-78,-2,24,7,0,-10,0],
	"retreat":[14,5,13,19,-12,-3,16,9,5,-10,7]
}
const PAIRS = {
	"h1":[[16,-6,-11,24,-161,3,27,7,0,-11,0],[16,9,17,21,17,11,19,15,0,-10,0]],
	"h2":[[15,7,15,16,12,8,15,13,0,-11,0],[16,-4,-8,30,-187,1,27,6,0,-16,0]],
	"drop":[[15,8,13,27,-57,8,24,10,9,-7,10],[13,9,10,14,17,6,13,13,0,-14,0]],
	"quake":[[21,-2,3,42,-95,4,36,5,0,-5,0],[15,7,7,26,83,8,21,13,0,-11,0]],
	"d1":[[17,-2,-4,25,-22,11,28,6,0,-9,0],[15,9,21,24,0,-8,21,14,0,-12,0]],
	"d2":[[16,4,13,11,32,-6,31,9,0,-12,0],[17,7,-5,23,153,20,31,12,0,-8,0]],
	"d3":[[19,-2,4,40,-123,10,12,6,0,-6,0],[16,6,17,14,36,16,37,12,0,-11,0]],
	"d4":[[17,-5,-12,21,-177,13,26,7,0,-11,0],[18,4,16,31,164,-13,18,10,0,-9,0]],
	"d5":[[22,2,9,41,-100,0,40,9,9,-7,7],[13,11,18,10,28,15,14,16,0,-14,0]],
	"a1":[[16,5,9,29,-100,-9,16,10,7,-6,5],[17,9,19,16,32,-11,21,14,8,-9,3]],
	"a2":[[16,-4,-9,16,144,7,27,0,9,-8,6],[19,-3,9,37,-52,13,17,8,2,-8,10]],
	"a3":[[18,6,16,19,41,-8,21,9,11,-11,3],[15,0,-14,28,-176,18,29,13,3,-13,9]],
	"a4":[[18,-5,-6,38,-124,12,31,3,5,-7,8],[14,10,14,10,58,20,12,13,5,-6,3]],
	"spin":[[14,3,10,18,-47,1,14,11,0,-14,0],[16,0,17,23,0,-16,21,9,0,-9,0]],
	"flurry":[[14,8,-3,17,171,-6,21,10,0,-14,0],[15,11,18,26,-33,-8,16,15,0,-13,0]],
	"shadow":[[14,-2,-9,17,158,6,23,9,4,-7,6],[19,3,13,35,-49,-13,15,7,0,-11,0]]
}

static func pose(w,f,guarding,moving):
	var id = w.config.id
	var base = READY[id]
	if id=="bow" and not w.move and (f.guard>=0 or guarding or w.kick_until>f.time):
		return [19,-6,-10,24,-124,1,32,20,19,-7,0]
	if w.charging:
		if id=="hammer":
			return LIFT[w.level]
		var target = SHOTS.sky if w.airborne else SHOTS.pierce
		return P.mix_pose(base,target,0.35+0.65*(f.time-w.charge_at)/(w.config.air_charge if w.airborne else w.config.charge))
	if not w.move:
		if f.grounded and f.guard<0 and not guarding and not f.drink_until and f.time-f.roll_at>=f.cfg.roll and f.time-f.landing>=6:
			return P.walk(f.time,moving,base)
		return []
	var s = w.stats
	var age = w.age-s.wind
	var t = clampf(float(age)/s.active,0,1)
	var pair
	if id=="bow":
		var drawn = SHOTS[w.move]
		var release = drawn.duplicate()
		release[5] = -8
		release[6] -= 8
		release[1] -= 3
		release[4] -= 11
		pair = [drawn,release]
	elif w.move in PAIRS:
		pair = PAIRS[w.move]
	else:
		pair = [LIFT[w.level],[13-w.level,7+w.level,16+w.level,14,18,11,16,13+w.level,0,-12,0]]
	if age<=0:
		return P.mix_pose(base,pair[0],1 if w.move=="drop" or w.move.begins_with("smash") else 0.55+0.45*w.age/maxf(1,s.wind))
	if age>s.active:
		return P.mix_pose(pair[1],base,(age-s.active)/s.end)
	if id=="hammer" and w.move not in ["h1","h2"]:
		return pair[1]
	var p = P.mix_pose(pair[0],pair[1],0.55+0.45*t)
	if w.move in ["h1","h2"]:
		var swing = 0.82+t*0.18 if w.move=="h1" else t*t
		p = P.mix_pose(pair[0],pair[1],swing)
		p[1] = roundi(8*sin(PI*t))
		p[3] = 20+roundi(3*sin(TAU*t))
		if w.move=="h2":
			p[9] = -9-roundi(t*8)
	if w.move in ["spin","d4","flurry"]:
		var angle = TAU*t*s.hits*0.5
		p[2] = roundi(cos(angle)*17)
		p[5] = -p[2]
		p[4] = roundi(rad_to_deg(angle))
		p[1] = roundi(sin(angle)*6)
	return p

static func arc(c,o,r,start,sweep,color,width):
	var points = PackedVector2Array()
	for i in 33:
		var v = Vector2.RIGHT.rotated(start+sweep*i/32.0)
		points.append((o+v*r).round())
	c.draw_polyline(points,Color(c.INK,0.75),width+2)
	c.draw_polyline(points,color,width)
	c.draw_polyline(points,WHITE,1)
	c.lights.append([points,Color(color,0.32),width+6])

static func trail(w,c,pos,face):
	var center = pos-Vector2(0,31)
	var tip = c.hero.world(pos,face,c.hero.tip)
	var reach = w.stats.reach
	var time = w.age-w.stats.wind
	var axis = Vector2(face,0)
	match w.move:
		"h1","h2":
			var reverse = w.move=="h2"
			arc(c,center,Vector2(reach*face,22 if reverse else 14),-0.9 if reverse else -2.6,3.7,FIRE,8)
			c.particles(tip,time,9,FIRE,"ember")
		"quake":
			for d in [-1,1]:
				for i in 9:
					var at = pos+Vector2(d*minf(reach,(time+3)*18-i*12),0)
					if time*5+4>i and (time+3)*18>i*12:
						var peak = at-Vector2(d*6,9+absf(sin(i*3.6))*26)
						c.draw_colored_polygon(PackedVector2Array([at-Vector2(7,0),peak,at+Vector2(6,0)]),c.INK)
						c.draw_line(at,peak,c.STONE,4)
						c.streak(at+Vector2(d*5,0),peak,FIRE,2)
						c.particles(peak,time,3,c.STONE,"rust")
		"drop","collapse","tap","smash1","smash2","smash3":
			var hot = w.move=="collapse"
			var color = WHITE if hot else FIRE
			var power = 1 if w.move=="drop" else w.level
			arc(c,center,Vector2(48*face,45),-2.0,2.5,color,5+power)
			var ground = Vector2(tip.x,pos.y)
			arc(c,ground,Vector2(12+power*10+time*4,5+power*3),0,TAU,FIRE,3)
			c.particles(ground,time,7+power*4,c.STONE,"dust")
			if hot:
				for i in 7:
					var v = Vector2(12,(i%3)-1).rotated(i*0.5)
					c.streak(ground+Vector2(i*9,0),ground+Vector2(i*9,0)+v,FIRE,2)
		"d1": c.streak(center-axis*8,center+axis*reach,JADE,4)
		"d2": arc(c,center,Vector2(reach*face,32),-1.7,2.2,JADE,5)
		"d3","flurry":
			for sign_y in [-1,1]:
				var o = center if w.move=="d3" else c.f.b-Vector2(0,35)
				c.streak(o-Vector2(8*face,sign_y*25),o+Vector2(45*face,sign_y*24),JADE,4)
			if w.move=="flurry":
				for i in 4:
					var d = 1 if i%2 else -1
					var at = c.f.b+Vector2(d*(25+i*5),-12+sin(time+i)*16)
					c.hero.paint(c,at,-d,Color(0.3,2,2,0.48))
		"d4","spin":
			for i in 2:
				arc(c,center+Vector2(0,i*9),Vector2(reach,10+i*5),time*0.6+i*PI,4.9 if w.move=="spin" else 3.1,JADE,4)
		"d5":
			for i in 2:
				c.streak(pos+Vector2(i*11*face,-73),pos+Vector2((30+i*11)*face,-2),JADE,5)
		"shadow":
			c.streak(pos-Vector2(14*face,7),pos+Vector2(53*face,-68),JADE,6)
			for i in 3:
				c.hero.paint(c,pos+axis*(38+i*13),face,Color(0.3,2,2,0.45-i*0.12))
		"a1","a2","a3","a4":
			var i = int(w.move.right(1))
			var dir = -1 if i%2==0 else 1
			arc(c,center+Vector2(0,(i-2)*6),Vector2(reach*face,22+i*4),-i*0.9,dir*(3.0+i*0.63),JADE,3+i)
			if i==4:
				c.streak(center+Vector2(0,-41),center+Vector2(face*34,31),JADE,3)
		_:
			c.halo(tip,LIME,14)
			if w.move in ["pierce","sky"]:
				arc(c,tip,Vector2(5,15),0,TAU,LIME,3)

static func arrows(w,c,f):
	if w.rain_until>f.time:
		for i in 9:
			var x = w.target.x+sin(i*4.3)*w.config.radius
			var y = 39+posmod(f.time*9+i*23,185)
			var point = Vector2(roundf(x),y)
			c.draw_line(point-Vector2(-2,20),point,c.INK,3)
			c.draw_line(point-Vector2(-2,20),point,LIME,2)
			c.draw_line(point-Vector2(0,6),point,c.INK,1)
			c.draw_line(point-Vector2(2,3),point,WHITE,1)
		arc(c,Vector2(w.target.x,f.cfg.floor),Vector2(w.config.radius,5),0,TAU,LIME,2)
	for shot in w.arrows:
		var at = shot.pos
		var v = shot.v.normalized()
		var heavy = shot.id in ["pierce","sky"]
		var length = 52 if heavy else (27 if shot.id=="shot2" else 19)
		c.streak(at-v*length,at,LIME,5 if heavy else 2)
		c.draw_line(at-v*length,at,WHITE,1)
		c.draw_line(at-v*6,at,c.INK,3)
		c.draw_line(at-v*4,at,WHITE,1)
		if heavy:
			c.halo(at,LIME,10)
	if f.guard>=0 or w.kick_until>f.time:
		arc(c,f.p-Vector2(0,23),Vector2(f.face*34,22),-0.9,1.45,LIME,4)

static func impact(c,id,at,age):
	if age>=10:
		return
	var phase = age/10.0
	var index = ["h1","h2","tap","smash1","smash2","smash3","collapse","drop","quake"].find(id)
	if index>=0:
		c.particles(at,age,5+index,FIRE,"spark")
		if id in ["h1","h2"]:
			var dir = 1 if id=="h1" else -1
			c.streak(at-Vector2(dir*20,9),at+Vector2(dir*20,9),FIRE,2)
		elif id in ["quake","drop"]:
			c.particles(at+Vector2(0,32),age,12,c.STONE,"dust")
		c.particles(at,age,5+index,c.STONE,"rust")
		arc(c,at,Vector2.ONE*(5+index+age*2),0,TAU,WHITE if id=="collapse" else FIRE,3)
		return
	index = ["shot1","shot2","pierce","sky","rain","retreat"].find(id)
	if index>=0:
		c.particles(at,age,4+index,LIME,"spark")
		if id in ["pierce","sky"]:
			arc(c,at,Vector2(6+age,10+age*2),0,TAU,LIME,2)
		elif id=="rain":
			c.streak(at+Vector2(0,-20),at+Vector2(0,10),LIME,2)
		c.streak(at,at+Vector2.LEFT.rotated(index*0.45)*30*(1-phase),LIME,3)
		return
	index = ["d1","d2","d3","d4","d5","a1","a2","a3","a4","spin","flurry","shadow"].find(id)
	if index>=0 and age<6:
		var ray = Vector2.RIGHT.rotated(index*0.58)*(24-age*2)
		c.streak(at-ray,at+ray,JADE,3)
		if id in ["d3","a4","shadow"]:
			c.streak(at-ray.orthogonal(),at+ray.orthogonal(),JADE,2)
		elif id in ["d4","spin"]:
			arc(c,at,Vector2(16+age,6+age),phase,PI*1.6,JADE,2)
		c.particles(at,age,3+index%3,JADE,"spark")

static func hud(c,w):
	var title = ""
	match w.config.id:
		"hammer":
			title = "지진 강타"
			c.bar(6,22,66,7,float(w.energy)/w.config.capacity,FIRE)
			if w.energy==w.config.capacity:
				for i in 6:
					var height = 3+posmod(i*5+floori(c.f.time/3.0),7)
					c.overlay.draw_rect(Rect2(12+i*10,23-height,4,height),FIRE)
					c.overlay.draw_rect(Rect2(13+i*10,26-height,2,height),c.GOLD)
			if w.charging:
				c.label(178,31,preload("res://settings.gd").name_of("heavy")+" "+str(w.level),10,FIRE)
		"dual":
			title = "잔상 난무"
			var at = Vector2(13,25)
			c.overlay.draw_circle(at,8,c.INK)
			var color = c.SILVER if w.energy<w.config.threshold else (JADE if w.energy<w.config.capacity else c.GOLD)
			c.overlay.draw_arc(at,6,-PI/2,TAU*w.energy/w.config.capacity-PI/2,28,color,3)
			c.label(26,29,str(w.energy),10,color)
		"bow":
			title = "화살비"
			for i in 3:
				var at = Vector2(9+i*18,30)
				var color = LIME if i<w.energy else c.INK
				c.overlay.draw_line(at,at+Vector2(10,-10),color,2)
				c.overlay.draw_rect(Rect2(at+Vector2(7,-11),Vector2(5,5)),color)
	c.label(83,31,preload("res://settings.gd").name_of("skill")+" "+title,12,c.GOLD if w.ready_at<=c.f.time else c.SKY)
	if w.ready_at>c.f.time:
		c.label(155,30,"%.1f" % ((w.ready_at-c.f.time)/60.0))
	if not c.training:
		c.label(209,30,preload("res://settings.gd").name_of("potion")+" x%d" % c.f.potions)
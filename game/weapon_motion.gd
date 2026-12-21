extends RefCounted

const P = preload("res://poses.gd")
const E = preload("res://equipment.gd")
const FIRE = E.FIRE
const JADE = E.JADE
const LIME = E.LIME
const WHITE = Color("eff9ef")
const READY = {
	"hammer":[18,5,-3,19,-206,-9,16,11,0,-10,0],
	"dual":[17,6,13,18,14,-9,21,10,0,-11,0],
	"bow":[20,0,15,24,15,0,25,7,0,-7,0]
}
const LIFT = [
	[16,6,-9,20,-200,-12,20,14,0,-12,0],
	[17,0,-10,30,-212,-10,27,13,0,-12,0],
	[18,-5,-9,38,-222,-6,36,12,0,-11,0],
	[19,-9,-8,42,-236,-4,41,11,0,-9,0]
]
const SHOTS = {
	"shot1":[20,3,16,32,0,-4,32,9,0,-6,0],
	"shot2":[17,6,18,26,-7,0,24,12,0,-9,0],
	"pierce":[19,-4,15,32,0,-9,21,11,0,-9,0],
	"sky":[16,13,23,23,30,10,24,0,10,-15,8],
	"snap":[16,7,17,27,0,-6,26,13,0,-11,0],
	"scatter":[17,-6,16,31,-6,-9,26,13,0,-10,0],
	"strafe":[16,12,20,20,44,6,27,9,9,-9,7],
	"boom":[15,-7,17,29,0,-11,24,15,0,-12,0],
	"rain":[18,-5,4,43,-78,-2,24,7,0,-10,0],
	"retreat":[14,5,13,19,-12,-3,16,9,5,-10,7],
	"shot3":[15,-5,17,31,-4,-10,28,14,0,-12,0],
	"focus":[18,-3,17,32,0,-11,31,11,0,-9,0],
	"tap":[18,2,17,30,0,-9,28,12,0,-9,0],
	"dart":[12,12,20,23,-4,-9,22,17,0,-16,2],
	"kick":[17,-13,9,32,-58,-9,22,19,15,-7,3],
	"flip":[14,12,18,17,38,0,15,9,11,-8,12],
	"downpour":[17,14,18,18,52,2,24,9,11,-11,9],
	"brand":[15,-9,17,34,-6,-12,27,14,0,-12,0],
	"pinwheel":[14,4,20,28,0,-8,27,12,9,-12,9],
	"gust":[12,10,20,26,-2,-10,24,17,0,-15,1],
	"detonate":[18,3,16,32,0,-4,32,9,0,-6,0]
}
const PAIRS = {
	# Swung flat from behind until it drags its owner round; then a leap and the whole weight from above.
	"h1":[[15,-3,-14,18,-194,-8,18,9,0,-13,0],[15,11,16,20,12,10,18,16,0,-12,0],[14,12,-7,15,160,-9,14,15,0,-9,0]],
	"h2":[[21,-9,-8,42,-236,-4,40,8,7,-8,9],[12,12,16,13,20,11,12,15,0,-15,0]],
	"drop":[[19,-6,-8,40,-228,-4,38,10,9,-7,10],[12,12,12,12,24,8,11,14,0,-14,0]],
	"quake":[[21,-8,-8,44,-232,-4,42,6,0,-8,0],[13,11,10,15,66,8,13,15,0,-14,0]],
	"uplift":[[13,11,-11,10,164,-5,10,14,0,-14,0],[21,-4,10,40,-64,6,36,8,0,-8,2],[22,-8,-7,44,-196,-3,40,8,2,-6,8]],
	"crush":[[19,-6,-8,42,-226,-4,38,8,0,-12,0],[13,11,17,14,20,11,14,15,0,-14,0]],
	"bulwark":[[16,-6,-13,24,-206,-4,26,9,0,-12,0],[14,12,21,22,2,10,20,17,0,-15,0]],
	"soar":[[14,9,6,11,60,12,14,12,0,-13,0],[21,-4,9,41,-84,-9,37,4,6,-5,11]],
	"plunge":[[16,8,16,22,40,-12,24,9,10,-9,8],[13,11,17,10,34,15,12,15,0,-14,0]],
	"cross":[[14,9,-10,20,160,9,18,13,0,-14,0],[14,13,21,25,-12,-11,30,15,0,-16,0]],
	"flow":[[17,3,-8,26,170,13,27,10,0,-10,0],[16,9,19,25,-24,-6,21,14,0,-12,0]],
	# One blade after the other, each in its own full circle, and the body turning under them.
	"d1":[[17,-4,-13,27,-206,14,26,8,0,-11,0],[15,9,18,21,18,-9,27,14,0,-13,0],[14,11,-1,13,128,-13,31,14,0,-11,0]],
	"d2":[[15,10,-9,14,150,-14,28,12,0,-12,0],[17,4,14,31,-44,16,18,13,0,-12,0],[19,-2,-9,37,-196,4,12,12,0,-10,0]],
	"d3":[[18,-6,-11,38,-228,-12,34,8,0,-11,0],[14,12,17,18,26,15,24,15,0,-14,0],[13,14,0,11,124,2,12,15,0,-13,0]],
	"d4":[[17,-5,-12,21,-177,13,26,7,0,-11,0],[18,4,16,31,164,-13,18,10,0,-9,0]],
	"d5":[[22,-4,-8,43,-236,-10,41,9,9,-7,9],[12,13,18,12,28,15,14,16,0,-15,0],[11,16,4,8,122,0,9,16,0,-14,0]],
	"a1":[[16,-2,-12,28,-208,14,26,10,7,-6,5],[17,9,17,20,20,-10,28,14,8,-9,3],[16,10,0,12,126,-13,30,12,8,-9,5]],
	"a2":[[16,9,-9,15,152,-13,28,6,9,-8,6],[18,2,14,32,-46,15,18,8,4,-8,10],[19,-3,-8,38,-198,4,13,8,4,-8,10]],
	"a3":[[18,-5,-11,37,-226,-12,33,9,11,-11,6],[15,9,17,19,24,14,23,13,5,-13,9],[15,11,0,12,124,2,13,12,5,-13,9]],
	"a4":[[18,-7,-9,39,-234,-11,36,5,7,-7,9],[13,11,15,12,34,13,14,13,5,-8,4],[13,12,2,9,124,-1,10,12,5,-8,4]],
	"spin":[[14,3,10,18,-47,1,14,11,0,-14,0],[16,0,17,23,0,-16,21,9,0,-9,0]],
	"flurry":[[14,8,-3,17,171,-6,21,10,0,-14,0],[15,11,18,26,-33,-8,16,15,0,-13,0]],
	"shadow":[[14,9,-10,14,160,-12,24,9,4,-9,6],[17,5,15,30,-40,15,19,11,0,-12,0],[19,-3,-9,38,-200,3,13,10,0,-10,0]]
}

static func pose(w,f,guarding,moving):
	var id = w.config.id
	var base = READY[id]
	if id=="bow" and not w.move and (f.guard>=0 or guarding):
		return [19,-6,-10,24,-124,1,32,20,19,-7,0]
	if w.charging:
		if id=="hammer":
			if f.time-f.roll_at<f.cfg.roll:
				return [12,14,-7,14,152,3,15,14,1,-14,4]
			return lift_pose(w,f,LIFT)
		var target = SHOTS.sky if w.airborne else SHOTS.pierce
		return run_under(w,f,P.mix_pose(base,target,0.22+0.78*smoothstep(0,0.92,w.drawn(f))))
	if not w.move:
		if f.grounded and f.guard<0 and not guarding and not f.drink_until and f.time-f.roll_at>=f.cfg.roll and f.time-f.landing>=6:
			return P.walk(f.time,moving,base,id)
		return []
	var s = w.stats
	var age = w.age-s.wind
	var t = clampf(float(age)/s.active,0,1)
	var pair
	if id=="bow":
		var drawn = SHOTS[w.move]
		if w.move=="kick":
			return P.swing(base,[13,6,12,20,-24,3,19,4,8,-9,0],drawn,w.age,s.wind,s.active,s.end,0,false,[16,-7,7,35,-88,-6,27,7,13,-12,6])
		if age<=0:
			var load_ = (w.age+1.0)/(s.wind+1.0)
			var aim = P.chain(base,drawn,smoothstep(0,0.6,load_),smoothstep(0,0.8,load_),smoothstep(0,1,load_))
			aim[2] += 3*sin(PI*load_)
			aim[5] += 7*sin(PI*load_)
			aim[0] -= 2*sin(PI*load_)
			return run_under(w,f,aim)
		# The string hand clears the cheek before the bow arm gives.
		var cycle = s.active/float(s.get("hits",1))
		var beat = fposmod(minf(age,s.active)-1,cycle)
		var snap = 1.0-smoothstep(0,minf(4,cycle-1) if s.get("hits",1)>1 else 4,beat)
		var recoil = 1.0-smoothstep(0,minf(5,cycle-1),beat)
		var release = drawn.duplicate()
		release[1] -= 3*recoil
		release[2] -= 2*recoil
		release[4] -= 6*recoil
		release[5] -= 8*snap
		release[6] += 3*snap
		if not f.grounded:
			release[8] += 4*sin(PI*t)
			release[9] -= 5*sin(PI*t)
		var back = clampf((age-s.active)/maxf(1,s.end),0,1)
		var p = P.chain(release,base,smoothstep(0,1,back),smoothstep(0,0.85,back),smoothstep(0.12,1,back))
		p[3] -= 4*sin(PI*back)
		p[5] += 6*sin(PI*back)
		return run_under(w,f,p)
	elif w.move in PAIRS:
		pair = PAIRS[w.move]
	else:
		pair = [LIFT[w.level],[maxi(12,13-w.level),7+w.level,16+w.level,14,18,11,16,13+w.level,0,-12,0]]
	var heft = 2 if id=="hammer" else 0
	var after = pair[2] if pair.size()>2 else []
	if after: heft = mini(heft,1)
	if age<=0 and (w.move in ["drop","plunge","crush"] or w.move.begins_with("smash")):
		# It hangs for a moment, then its own weight pulls it over.
		return P.chain(pair[0],pair[1],[1.0,0.6,0.0][mini(2,-age)],[0.5,0.2,-0.08][mini(2,-age)],[0.42,0.12,-0.06][mini(2,-age)]) if s.wind>2 else pair[0]
	if w.move in ["spin","d4","flurry"] and age>0:
		return spin_pose(w,base,pair[1],s.hits*0.5)
	if age<=0 or age>s.active:
		return P.swing(base,pair[0],pair[1],w.age,s.wind,s.active,s.end,heft,false,after)
	if w.move=="crush" and t<0.5:
		var lift = smoothstep(0.05,0.35,t)*(1-smoothstep(0.35,0.5,t))
		return P.chain(pair[1],pair[0],0,lift,lift*lift)
	if id=="hammer" and w.move not in ["h2","uplift"]:
		var impact = pair[1].duplicate()
		impact[0] = maxf(11,impact[0]-sin(PI*t)*2)
		impact[1] += sin(PI*t)*2
		impact[10] += sin(PI*t)*3
		return impact
	var p = P.swing(base,pair[0],pair[1],w.age,s.wind,s.active,s.end,heft,false,after)
	if w.move=="flow":
		var beat = fposmod(t*s.hits*0.5,1)
		return P.chain(pair[0],pair[1],1,0.5-0.5*cos(TAU*beat+0.6),0.5-0.5*cos(TAU*beat))
	return p

# Move through each charge tier without changing the actual release threshold.
static func lift_pose(w,f,poses):
	var elapsed = f.time-w.charge_at
	var stage = w.level
	if stage==poses.size()-1: return poses[stage]
	var start = w.config.charge[stage-1] if stage else 0
	return P.mix_pose(poses[stage],poses[stage+1],smoothstep(start,w.config.charge[stage],elapsed))

# Standing or walking with a weapon; empty while the body does something shared by all weapons.
static func idle(f,guarding,moving,base,id):
	if f.grounded and f.guard<0 and not guarding and not f.drink_until and f.time-f.roll_at>=f.cfg.roll and f.time-f.landing>=6:
		return P.walk(f.time,moving,base,id)
	return []

# One swing; "hold" stays cocked until the blow falls.
static func act(w,base,pair,hold=false,heft=0):
	if hold and w.age<=w.stats.wind:
		# The body already turns while the blade still lags behind.
		if w.stats.wind<=2: return pair[0]
		var load_ = smoothstep(0,1,w.age/float(w.stats.wind))
		var p = P.chain(pair[0],pair[1],load_,0.52*load_-0.1,0.24*load_*load_-0.08)
		p[8] += 4*sin(PI*load_)
		return p
	return P.swing(base,pair[0],pair[1],w.age,w.stats.wind,w.stats.active,w.stats.end,heft,false,pair[2] if pair.size()>2 else [])

static func spin_pose(w,rest,base,turns):
	var age = w.age-w.stats.wind
	var angle = TAU*turns*minf(1,age/float(w.stats.active))
	var p = turning(base,angle)
	if age<=w.stats.active: return p
	var home = rest.duplicate()
	home[4] = p[4]+wrapf(rest[4]-p[4],-180,180)
	return P.settle(p,home,(age-w.stats.active)/maxf(1,w.stats.end),false)

static func turning(base,angle):
	var p = base.duplicate()
	p[0] -= 2*absf(sin(angle))
	p[1] = 7*cos(angle+0.55)
	p[2] = 18*cos(angle)
	p[3] = 24-10*sin(angle)
	p[4] = rad_to_deg(angle)
	p[5] = -16*cos(angle-0.25)
	p[6] = 23+9*sin(angle-0.25)
	p[8] += maxf(0,4*sin(angle))
	p[10] += maxf(0,-4*sin(angle))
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

# Shooting on the run: the arms keep aiming, the legs keep going, backwards too.
static func run_under(w,f,p):
	if not f.grounded or absf(w.slide)<0.4 or w.move in ["dart","gust","kick"]: return p
	var legs = P.stride(f.time*(1 if w.slide*f.face>0 else -1),READY.bow,"bow")
	p = p.duplicate()
	for i in range(7,11): p[i] = legs[i]
	return p

static func arrows(w,c,f):
	for shot in w.arrows:
		var at = shot.pos
		var v = shot.v.normalized()
		var heavy = shot.id in ["pierce","sky","snap","boom","dart","brand","gust"]
		var length = 52 if heavy else (27 if shot.id=="shot2" else 19)
		c.streak(at-v*length,at,LIME,5 if heavy else 2)
		c.draw_line(at-v*length,at,WHITE,1)
		c.draw_line(at-v*6,at,c.INK,3)
		c.draw_line(at-v*4,at,WHITE,1)
		if heavy:
			c.halo(at,LIME,10)
		if w.gale():
			# Wind wraps the shaft.
			var n = v.orthogonal()
			for k in 2:
				var coil = PackedVector2Array()
				for i in 9: coil.append(at-v*i*5+n*sin(i*1.1+f.time*0.9+k*PI)*(2+i*0.7))
				c.draw_polyline(coil,Color(WHITE if k else LIME,0.75),1)
		if shot.blank: c.halo(at,FIRE,14)
		if shot.id=="brand": c.halo(at,FIRE,18)
		if shot.id=="boom":
			for i in 3:
				c.draw_circle(at-v*i*9,6-i*1.6,[WHITE,FIRE,Color("c8452f")][i])
			c.halo(at,FIRE,26)
			c.fx.spray(at,-v,2,3,0.7,FIRE,"ember",16)
	if f.guard>=0:
		arc(c,f.p-Vector2(0,23),Vector2(f.face*34,22),-0.9,1.45,LIME,4)

# The gauge on the body: gusts round the feet, the draw on the string, the brand on the boss.
static func wind(w,c,f):
	if w.gale():
		var fade = minf(1,(w.gale_until-f.time)/40.0)
		for k in 3:
			var turn = f.time*0.22+k*TAU/3
			arc(c,f.p-Vector2(0,4+k*11),Vector2(19-k*3,5),turn,2.2,Color(LIME if k!=1 else WHITE,0.75*fade),1)
		if absf(w.slide)>0.4:
			for k in 3:
				var at = f.p-Vector2(signf(w.slide)*(14+(f.time*3+k*13)%26),8+k*11)
				c.streak(at-Vector2(signf(w.slide)*16,0),at,Color(LIME,0.6*fade),2)
	if f.time<f.hush_until:
		# Time holds its breath round the boss.
		var left = (f.hush_until-f.time)/float(w.config.boost)
		var eye = w.center(f)
		for k in 2: c.draw_arc(eye,30+k*9+left*22,k*PI+left*2,k*PI+left*2+2.4,24,Color(WHITE if k else LIME,0.8),2)
	if w.branded_until>f.time:
		var mark = w.center(f)
		var k = w.stacks/float(w.config.brand_max)
		for i in 3:
			var ray = Vector2.RIGHT.rotated(i*TAU/3-f.time*0.06)
			c.streak(mark+ray*(20-k*6),mark+ray*9,FIRE,2+2*k)
		c.draw_arc(mark,12+sin(f.time*0.3)*(1+k*2),0,TAU,20,FIRE.lerp(WHITE,k*0.5),1+k*2)
	if w.charging:
		var at = c.hero.world(f.p,f.face,c.hero.tip)
		var t = w.drawn(f)
		c.halo(at,LIME if t<1 or f.time%8<4 else WHITE,6+14*t)
		for i in 6:
			var dir = Vector2.RIGHT.rotated(i*TAU/6.0+f.time*0.05)
			var p = at+dir*(1-t)*22
			c.draw_line(p,p+dir*4,LIME,2)

static func impact(c,id,at,age):
	if age>=10:
		return
	var phase = age/10.0
	var shot = ["shot1","shot2","shot3","pierce","sky","downpour","retreat","snap","scatter","strafe","boom","focus","tap","dart","flip","brand","pinwheel","gust","kick"].find(id)
	if c.f.weapon.config.id=="bow" and shot>=0:
		c.particles(at,age,4+shot%8,LIME,"spark")
		if id=="boom":
			for i in 10:
				var ray = Vector2.RIGHT.rotated(i*TAU/10+0.2)
				var far = (34+i%3*14)*(1-pow(1-phase,3))
				c.streak(at+ray*far*0.3,at+ray*far,[WHITE,E.LIGHT,FIRE][i%3],6*(1-phase)+1)
			c.draw_circle(at,26*(1-phase),Color(FIRE,0.8*(1-phase)))
			c.draw_circle(at,16*(1-phase),WHITE)
			c.halo(at,FIRE,70*(1-phase))
		elif id in ["pierce","sky","snap","dart","kick","brand","gust"]:
			arc(c,at,Vector2(6+age,10+age*2),0,TAU,LIME,2)
		elif id=="downpour":
			c.streak(at+Vector2(0,-20),at+Vector2(0,10),LIME,2)
		c.streak(at,at+Vector2.LEFT.rotated(shot*0.45)*30*(1-phase),LIME,3)
		return
	if c.f.weapon.config.has("skills"):
		c.particles(at,age,10,c.f.weapon.tint,"spark")
		return
	var index = ["h1","h2","tap","smash1","smash2","smash3","collapse","drop","quake","uplift","crush","bulwark"].find(id)
	if index>=0:
		c.particles(at,age,5+index,FIRE,"spark")
		if id in ["h1","h2"]:
			var dir = 1 if id=="h1" else -1
			c.streak(at-Vector2(dir*20,9),at+Vector2(dir*20,9),FIRE,2)
		elif id in ["quake","drop","crush","bulwark"]:
			c.particles(at+Vector2(0,32),age,12,c.STONE,"dust")
		c.particles(at,age,5+index,c.STONE,"rust")
		return
	index = ["d1","d2","d3","d4","d5","a1","a2","a3","a4","spin","flurry","shadow","soar","plunge","cross","flow"].find(id)
	if index>=0 and age<6:
		var ray = Vector2.RIGHT.rotated(index*0.58)*(24-age*2)
		c.streak(at-ray,at+ray,JADE,3)
		if id in ["d3","a4","shadow","cross","flow"]:
			c.streak(at-ray.orthogonal(),at+ray.orthogonal(),JADE,2)
		elif id in ["d4","spin"]:
			arc(c,at,Vector2(16+age,6+age),phase,PI*1.6,JADE,2)
		c.particles(at,age,3+index%3,JADE,"spark")

static func hud(c,w):
	if w.config.has("skills"):
		w.hud(c)
		return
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
	c.label(83,31,preload("res://settings.gd").name_of("skill")+" "+title,12,c.GOLD if w.ready_at<=c.f.time else c.SKY)
	if w.ready_at>c.f.time:
		c.label(155,30,"%.1f" % ((w.ready_at-c.f.time)/60.0))
	if not c.training:
		c.label(209,30,preload("res://settings.gd").name_of("potion")+" x%d" % c.f.potions)
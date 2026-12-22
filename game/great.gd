extends "res://action_weapon.gd"
# Greatsword: nearly all of its damage sits in charged slashes, each one feeding the next.

const FX = preload("res://great_fx.gd")
const READY = [19,3,-1,31,142,9,22,11,0,-10,0]
const LIFT = [
	[18,-1,-8,28,-212,6,27,11,0,-10,0],
	[17,-4,-9,36,-222,2,32,12,0,-11,0],
	[16,-7,-9,39,-230,-1,34,13,0,-13,0],
	[15,-10,-10,41,-240,-4,36,14,0,-15,0]
]
const RAM = [13,14,5,20,-158,12,22,16,0,-13,0]
const PAIRS = {
	"g1":[[15,-4,-14,19,-196,-8,18,9,0,-13,0],[14,12,16,19,12,10,18,16,0,-13,0],[13,13,-7,14,160,-9,13,16,0,-9,0]],
	"g2":[[13,12,-11,12,164,-6,12,14,0,-14,0],[18,-1,14,32,-40,8,30,11,0,-12,0],[20,-7,-8,41,-206,-4,38,10,0,-10,0]],
	"tap":[[18,-5,-9,38,-222,-4,35,10,0,-11,0],[13,11,17,15,20,10,14,15,0,-14,0]],
	"quick":[[14,9,-12,17,-190,-6,18,13,0,-14,0],[13,12,18,20,4,11,18,17,0,-15,0],[12,14,-6,14,156,-9,13,17,0,-12,0]],
	"backcut":[[13,12,-9,12,160,-6,12,14,0,-14,0],[16,4,16,26,-20,9,24,14,0,-13,0],[18,-5,-9,38,-206,-4,35,11,0,-12,0]],
	"rise":[[13,11,-11,11,162,-5,12,14,0,-14,0],[21,-4,11,41,-64,6,36,7,3,-7,9],[22,-8,-7,45,-200,-3,40,7,5,-6,10]],
	"cleave":[[18,-6,-8,41,-228,-1,36,10,9,-7,11],[12,12,17,12,48,11,12,15,0,-14,0]],
	"rift":[[16,-10,-9,42,-238,-4,36,14,0,-15,0],[12,14,20,9,24,13,11,18,0,-16,0]],
	"whirl":[[15,6,-11,20,-178,-2,20,14,0,-14,0],[15,4,18,23,0,10,21,14,0,-14,0]],
	"skyfall":[[18,-6,-5,42,-156,-3,36,9,10,-8,12],[11,13,16,9,64,11,9,16,0,-15,0]],
	"unleash":[[15,-10,-10,41,-238,-4,36,14,0,-15,0],[12,13,20,11,18,12,12,18,0,-16,0]]
}
const SLASHES = ["slash1","slash2","slash3","apex","awake"]
const JOINS = ["slash1","slash2","slash3","apex","awake","quick"]
const GREAT = ["slash3","apex","awake"]

# Slashes joined so far, and until when the next charge still counts as joined.
var link := 0
var link_until := 0
# Stage the last slash reached; a joined charge starts there.
var last := 0
var begun := 0
var queued := false
var primed_until := 0
var ram_until := 0
var ram_dir := 1
var ram_hit := []
var now := 0
var drag_x := 0.0

func _init():
	super("great")

func cancel():
	super.cancel()
	queued = false
	link = 0

func hurt():
	if brace()>=1: cancel()

# Share of the damage that still gets through; below one the blow does not stagger either.
func brace():
	return config.ram_armor if now<ram_until else config.whirl_armor if move=="whirl" else super.brace()

func movement():
	return config.walk if charging and now>=ram_until else super.movement()

func answering(f,keys): return keys.has("heavy") and (f.time<boost_until or f.time<primed_until)

func evaded(f):
	boost_until = f.time+int(config.boost)

func guarded(f,perfect,_automatic):
	if perfect:
		primed_until = f.time+int(config.primed)

func roll_input(f,keys):
	if keys.has("heavy") and f.time<boost_until: queued = true

# Shift while charging is a shoulder charge, not a dodge: no safety, but the charge is kept.
func sidestep(f):
	if not charging: return false
	if f.time>=ram_until+config.ram_rest:
		ram_until = f.time+int(config.ram)
		ram_dir = f.face
		ram_hit = []
		f.announce("몸통 박치기")
	return true

func charge(f,stage,joined=false):
	move = ""
	queued = false
	charging = true
	begun = stage if joined else 0
	level = stage
	charge_at = f.time-int(config.charge[stage-1] if stage else 0)

func release(f):
	# Letting go without charging further is only a tap, and breaks the line.
	if level<=begun and level<3: level = 0
	link = link+1 if level else 0
	last = mini(level,2)
	var id = ["tap","slash1","slash2","slash3"][level]
	if level==3:
		if energy>=config.capacity:
			id = "awake"
			energy = 0
			link = 0
		elif link>=3:
			id = "apex"
			link = 0
			last = 0
	start(f,id)
	link_until = f.time+int(stats.wind+stats.active+stats.end+config.link)

func input(f,keys):
	now = f.time
	if f.time>=chain_until: chain = 0
	if f.time>=link_until and not charging: link = 0
	if move:
		queued = queued or (keys.has("heavy") and move in JOINS)
		if age>=stats.wind+stats.active+config.flow:
			if keys.has("light") and move in GREAT:
				link = 0
				level = 2
				start(f,"backcut")
			elif queued and move in JOINS:
				charge(f,last,true)
		return
	if charging:
		# No charge in the air: a jump drops it.
		if not f.grounded:
			cancel()
			return
		if keys.has("heavy") and f.time>=ram_until and f.time<ram_until+config.follow:
			f.announce("밀어붙이기")
			charge_at = mini(charge_at,f.time-int(config.charge[1]))
			begun = mini(begun,1)
			ram_until = 0
		level = 0
		for threshold in config.charge: level += int(f.time-charge_at>=threshold)
		# A key let go during the shoulder charge may be pressed again before the blade falls.
		if not keys.has("held") and f.time>=ram_until+(config.follow if ram_until and ram_until>charge_at else 0):
			ram_until = 0
			release(f)
		return
	if keys.has("skill"):
		skill(f,0)
	elif keys.has("heavy") or queued:
		queued = false
		if not f.grounded:
			level = 1
			start(f,"cleave")
			f.vy = config.fall_speed
		elif f.time<boost_until:
			level = 1
			boost_until = 0
			start(f,"quick")
			link = 1
			last = 1
			link_until = f.time+int(stats.wind+stats.active+stats.end+config.link)
		elif chain==2:
			level = 1
			chain = 0
			start(f,"rise")
		elif f.time<primed_until:
			primed_until = 0
			charge(f,2)
		else:
			charge(f,last if link else 0,link>0)
	elif keys.has("light"):
		level = 0
		chain = chain%2+1
		start(f,"g"+str(chain))

func skill(f,i):
	var id = config.skills[i]
	if f.time<ready_at or (id=="unleash" and energy<config.least): return
	var held = 0
	if charging:
		for threshold in config.charge: held += int(f.time-charge_at>=threshold)
	cancel()
	start(f,id)
	ready_at = f.time+int(config.cooldowns[i])
	stats.damage *= 1+held*config.charged_skill
	match id:
		"skyfall":
			f.vy = -config.leap
			f.grounded = false
		"unleash":
			stats.damage *= 0.5+energy/float(config.capacity)
			energy = 0

func tick(f):
	now = f.time
	if charging and f.time<ram_until:
		f.p.x = f.bound(f.p.x+ram_dir*config.ram_step,f.cfg.width)
		var s = config.moves.ram
		box = Rect2(f.p.x-(s.reach if ram_dir<0 else 0),f.p.y-f.cfg.height,s.reach,f.cfg.height)
		hit_kind = "ram"
		f.strike_box(box,s.damage,s.breaks,ram_hit)
		return
	if move in ["cleave","skyfall"] and not f.grounded:
		if move=="skyfall":
			if f.vy<0: f.p.x = f.bound(move_toward(f.p.x,f.b.x-f.face*18,config.chase),f.cfg.width)
			else: f.vy = maxf(f.vy,config.fall_speed)
		return
	if move=="rise" and age==stats.wind:
		f.grounded = false
		f.vy = -sqrt(2*f.cfg.gravity*config.rise)
	if move=="unleash" and age>=stats.wind and age<stats.wind+stats.active:
		f.p.x = f.bound(move_toward(f.p.x,f.b.x-facing*34,1.4),f.cfg.width)
	super.tick(f)

func pose(f,guarding,moving):
	if f.time<ram_until and charging:
		var push = 1.0-(ram_until-f.time)/float(config.ram)
		var p = RAM.duplicate()
		p[0] -= 2*sin(PI*push)
		p[1] += 3*sin(PI*push)
		p[10] = 5*absf(sin(TAU*push))
		return p
	if charging: return Motion.P.walk(f.time,moving,Motion.lift_pose(self,f,LIFT))
	if not move: return Motion.idle(f,guarding,moving,READY,"great")
	var pair = PAIRS.get(move,[LIFT[level],[13-mini(level,2),9+level,17+level,13,20,11,13,16+level,0,-14,0]])
	if move=="whirl" and age>stats.wind:
		return Motion.spin_pose(self,READY,pair[1],3)
	if move=="unleash" and age>stats.wind and age<stats.wind+stats.active:
		var beat = fposmod((age-stats.wind)*3.0/stats.active,1.0)
		var lift = smoothstep(0.12,0.72,beat)*(1-smoothstep(0.72,1,beat))
		return Motion.P.chain(pair[1],pair[0],0,lift,lift*lift)
	return Motion.act(self,READY,pair,move in ["cleave","skyfall"] or move in SLASHES,1)

func spin_angle(f):
	if move=="skyfall" and not f.grounded and f.vy<0: return -f.face*TAU*(f.time%16)/16.0
	return 0.0

func paint_extra(c,f):
	if charging and f.time<ram_until:
		for i in 6:
			var y = -8-i*7
			c.fx.cut(c,f.p+Vector2(-ram_dir*(66+i%3*18),y),f.p+Vector2(ram_dir*24,y),5-i%3,tint if i%2 else Color.WHITE,0.8)
		c.fx.sweep(c,f.p+Vector2(ram_dir*8,-24),Vector2(26*ram_dir,34),-1.3,2.6,1,0,9,tint)
	elif charging:
		var at = c.hero.world(f.p,f.face,c.hero.tip)
		var part = f.time-charge_at
		var full = level==3
		for i in 4+level*4:
			var dir = Vector2.RIGHT.rotated(i*2.4)
			var far = (20+level*14)*(1-fposmod(f.time*0.045+i*0.17,1.0))
			c.fx.cut(c,at+dir*(far+14+level*6),at+dir*far,1.5+level*0.4,tint if i%3 else Color.WHITE,0.85)
		c.halo(at,tint,12+level*9)
		if part in [int(config.charge[0]),int(config.charge[1]),int(config.charge[2])]:
			c.fx.ring(at,34+level*16,Color.WHITE,11)
			c.fx.flare(at,40+level*18,tint,8)
			c.sound_requested.emit("combo_milestone")
		if level>1:
			var ground = Vector2(f.p.x,f.cfg.floor if f.grounded else f.p.y)
			for i in level*2:
				var x = sin(i*3.7+floor(f.time/5.0))*(26+level*7)
				c.draw_rect(Rect2((ground+Vector2(x,-fposmod(f.time*1.3+i*11,34))).round(),Vector2(2,2)),tint)
		if full: c.halo(f.p-Vector2(0,20),tint,38+4*sin(f.time*0.4))
	elif not move and f.grounded and absf(f.p.x-drag_x)>0.5 and f.time%4==0:
		# The end of the slab scrapes along the ground.
		c.fx.spray(Vector2(c.hero.world(f.p,f.face,c.hero.tip).x,f.cfg.floor),Vector2(-f.face*0.6,-1),2,3,0.6,tint,"spark",12)
	drag_x = f.p.x
	if f.time<primed_until and not move and not charging:
		c.halo(c.hero.world(f.p,f.face,c.hero.tip),tint,20+4*sin(f.time*0.5))
	if energy>=config.capacity and not move:
		for i in 5:
			var x = sin(i*2.4+f.time*0.05)*13
			c.draw_rect(Rect2((f.p+Vector2(x,-fposmod(f.time*0.8+i*13,52))).round(),Vector2(1,3)),tint)

func hud(c):
	c.bar(6,22,48,7,float(energy)/config.capacity,tint if energy<config.capacity or c.f.time%16<11 else Color.WHITE)
	for i in 3:
		c.overlay.draw_rect(Rect2(58+i*8,21,6,8),c.INK)
		if (charging and level>i) or (not charging and c.f.time<link_until and link>i):
			c.overlay.draw_rect(Rect2(59+i*8,22,4,6),tint if i<2 else Color.WHITE)

extends "res://rig.gd"
# A shadow of the hero. It has no body of its own: every weapon's rig is borrowed and painted over in black,
# with a pale rim and two cold eyes. A pose names the arm and carries the hero's own pose for it.

const RIM = Color("d9d3ff")
const DARK = Color(0.17,0.15,0.27)
const EYES = Color("ff5f7a")
# The two swings with which it uses a stolen weapon.
const STOLEN = {"katana":["j3","upper"],"hammer":["h1","h2"],"dual":["d3","d5"],"bow":["kick","kick"],"great":["g1","g2"],"sickle":["s1","s2"],"knuckle":["blow","finish"],"staff":["t3","t4"],"charge":["e4","bodyblow"]}
static var dolls := {}
var rigs := {}
var now
var hidden := 0.0
var glow := 0.6

func _init():
	super(false)

# A fight that nobody plays: it only holds a weapon still so that the hero's poses can be read off it.
static func doll(arm):
	if not dolls.has(arm):
		var L = load("res://loadout.gd")
		for type in L.TYPES:
			var w = type.new()
			if w.config.get("id","katana")==arm: dolls[arm] = load("res://fight.gd").new(w,load("res://patterns.gd").new())
	return dolls[arm]

static func pose(g,f,moving,death):
	var arm = g.beat.get("arm","katana") if g.id else "katana"
	var move = g.beat.get("move","") if g.id else ""
	if arm=="mirror":
		arm = g.stolen
		move = STOLEN[arm][int(move)-1]
	var d = doll(arm)
	var w = d.weapon
	d.time = f.time+2000
	d.b.x = d.p.x+60
	d.face = 1
	d.grounded = f.b.y>f.cfg.floor-3
	d.vy = 60.0
	w.move = ""
	w.age = 0
	var p = {"arm":arm,"spin":0.0,"glow":0.6,"hide":clampf(g.vanish/14.0,0,1),"cut":false,"loose":false,"sheathed":false,"walk":false,"kneel":0.0}
	if death or g.stun or g.reel or g.roar or g.id=="":
		p.arm = "katana" if not g.id else arm
		p.pose = Pose().hero(d,moving,death,14 if g.reel else 0,false).duplicate()
		if g.stun: p.pose = [8,9,13,13,46,-9,8,13,0,-12,0]
		if g.roar: p.pose = [19,-5,13,33,-62,-14,32,10,0,-11,0]
		p.glow = 0.1 if g.stun else 2.0 if g.roar else 0.6
		p.walk = moving
		p.hide = maxf(p.hide,maxf(0,death/8.0-0.6)*1.8)
		return p
	var on = g.warn==0
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	p.glow = 0.5+ready
	if g.kind() in ["echo","memory"] or g.beat.has("who"):
		# It lifts its blade and lets the dead do the work.
		p.pose = [19,-3,13,34*smoothstep(0,0.4,ready)+4,-80,-12,24,8,0,-9,0]
		p.glow = 1.8
		return p
	w.move = move
	w.stats = w.config.moves[move].duplicate()
	w.stats.end = w.stats.get("end",12)
	var rest = maxi(8,int(g.beat.get("active",4)))
	if on: w.age = mini(w.stats.wind+w.stats.active+w.stats.end-3,w.stats.wind+1+roundi(g.active*(1.0 if g.active<rest else 0.7)))
	else: w.age = roundi(w.stats.wind*smoothstep(0,0.55,ready))
	if g.kind()=="volley" and on: w.age = w.stats.wind+1+int(g.active%int(g.beat.every))/3
	if g.kind()=="leap": d.grounded = on
	p.pose = Pose().hero(d,false,0,0,false).duplicate()
	p.spin = wrapf(w.spin_angle(d),-PI,PI) if on or g.kind()=="leap" else 0.0
	p.sheathed = w.sheathed()
	p.cut = on and g.active<=10
	p.loose = on
	w.move = ""
	return p

static func Pose(): return load("res://poses.gd")

func rig_of(arm):
	if not rigs.has(arm): rigs[arm] = doll(arm).weapon.create_rig()
	return rigs[arm]

func bake(p,t,_angle,_drink,_short,_sheathed=false,_reach=0):
	now = rig_of(p.arm)
	now.sway = sway
	now.walking = p.walk
	now.project_cut = p.cut
	now.released = p.loose
	hidden = p.hide
	glow = p.glow
	now.bake(p.pose,t,p.spin,false,false,p.sheathed,0)
	page = now.page
	texture = now.texture
	tip = now.tip
	grip = now.grip
	off = now.off
	crown = now.crown

func paint(canvas,pos,face,tint,outline := false):
	if hidden>0.85: return
	var seen = tint.a*(1-hidden)
	canvas.draw_set_transform(pos.round(),0,Vector2(face,1))
	# Overbright tints are the arena's own signals: a white blink or a coloured trail keeps its colour.
	var signal_ = tint.r>1.5 or tint.a<1
	if not signal_:
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			canvas.draw_texture(texture,d-ORIGIN,Color(8,7.6,8.6,seen))
	canvas.draw_texture(texture,-ORIGIN,Color(tint,seen) if signal_ else Color(tint.r*DARK.r*2.1,tint.g*DARK.g*2.1,tint.b*DARK.b*2.1,seen))
	if not signal_:
		var at = (crown-ORIGIN).round()
		canvas.draw_rect(Rect2(at+Vector2(1,-1),Vector2(2,2)),Color(EYES,seen))
		canvas.draw_rect(Rect2(at+Vector2(4,-1),Vector2(2,2)),Color(EYES,seen))
	canvas.draw_set_transform(Vector2.ZERO)
	if not signal_:
		var eye = world(pos,face,crown+Vector2(3,0))
		canvas.halo(eye,EYES,4+5*glow)
		# Black smoke leaves it all the time.
		for i in 7:
			var age = fposmod(canvas.f.time*0.02+i*0.143,1.0)
			var from = pos+Vector2(sin(i*2.4)*9-face*age*16,-8-i*5-age*14)
			canvas.draw_rect(Rect2(from.round(),Vector2.ONE*(3 if age<0.5 else 2)),Color("120f22",0.8*(1-age)*seen))

extends "res://tactics.gd"
# Astra, who counts the stars. She draws a constellation over the arena; cut its golden star and the lines never burn.

const P = preload("res://astra_rig.gd")
const FX = preload("res://astra_fx.gd")
var stars := []
var golden := -1
var broken := -999

func data_file():
	return "res://data/astra.json"

func muzzle(f):
	return f.b+Vector2(face*20,-72)

func charting():
	return kind()=="chart"

func prepare(f):
	super(f)
	if not charting(): return
	# The lines cross where the player stands, and the golden star hangs within reach of a jump.
	stars.clear()
	broken = -999
	golden = -1
	var low = f.cfg.floor
	var side = 1 if f.p.x<f.cfg.arena/2 else -1
	var count = int(beat.nodes)
	stars.append(Vector2.ZERO)
	golden = 1
	stars.append(Vector2(clampf(f.p.x+side*randf_range(rule.near[0],rule.near[1]),30,f.cfg.arena-30),low-randf_range(4,26)-20))
	stars[0] = f.p-Vector2(0,20)+(f.p-Vector2(0,20)-stars[1]).normalized()*randf_range(58,86)
	stars[0] = stars[0].clamp(Vector2(20,56),Vector2(f.cfg.arena-20,low-10))
	for i in range(2,count):
		stars.append(Vector2(clampf(stars[-1].x+side*randf_range(56,92),24,f.cfg.arena-24),low-[randf_range(96,150),randf_range(16,60)][i%2]))
		if stars[-1].x<40 or stars[-1].x>f.cfg.arena-40: side = -side

func severed(): return broken>=0

func crossing(f,grow=2.0):
	var body = f.body(f.p,f.cfg).grow(grow)
	for i in stars.size()-1:
		var steps = ceili(stars[i].distance_to(stars[i+1])/7)
		for k in steps+1:
			if body.has_point(stars[i].lerp(stars[i+1],float(k)/steps)): return true
	return false

# The golden star can be struck while the lines are still being drawn.
func contact(f,box):
	if not charting() or not warn or severed() or golden<0 or not box.intersects(Rect2(stars[golden]-Vector2(13,13),Vector2(26,26))): return false
	broken = f.time
	reward(f,"chart","별자리 절단  ·  아스트라가 흔들린다")
	f.events.append("step")
	f.events.append("clang")
	warn = 1
	buildup(f,limit*rule.share)
	return not box.intersects(f.body(f.b,cfg))

func windup(f,t):
	super(f,t)
	if charting(): f.b.x = f.bound(move_toward(f.b.x,clampf(f.p.x-face*150,40,f.cfg.arena-40),0.8),cfg.width)
	if id=="well" and warn<beat.lock and f.grounded and absf(target-f.p.x)>4:
		f.shove += signf(target-f.p.x)*rule.pull

func act(f):
	if charting() and not severed() and not landed and crossing(f):
		landed = true
		f.receive(beat)
	return super(f)

func cleared(f):
	super(f)
	stars.clear()

func mirrored(f):
	reward(f,"comet","혜성 되받아치기")
	buildup(f,limit*rule.comet)

func omens(f):
	return [{"key":"chart%d" % serial,"eta":warn,"color":"purple","id":"chart"}] if charting() and warn and not severed() and crossing(f,5) else []

# What a player who knows her jumps for.
func prize(_f):
	return stars[golden] if charting() and warn>12 and not severed() and golden>=0 and stars else null

func create_rig(): return P.new()
func pose(f,moving,death): return P.pose(self,f,moving,death)
func scenery(canvas,f): preload("res://heights.gd").observatory(canvas,f)
func omen(canvas,f):
	if charting() and stars: FX.chart(canvas,f)
	if id=="well" and warn: FX.well(canvas,Vector2(target,f.cfg.floor-48),1-float(warn)/duration,f.time)
	if id in ["meteor","meteor2"] and warn: FX.falling(canvas,Vector2(target,f.cfg.floor),1-float(warn)/duration,f.time)

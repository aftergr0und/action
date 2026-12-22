extends "res://tactics.gd"
# The last one wears no name: it fights with the hero's own weapons and with what is left of everyone they beat.

const P = preload("res://shade_rig.gd")
const FX = preload("res://shade_fx.gd")
# Where the player has just been, newest first.
var trail := []
# A slash the echo has begun: where, and since when.
var cuts := []
var crashes := 0
# The weapon it takes from the player for the last act.
var stolen := "katana"
# Where a memory stands, and which way it looks.
var ghost := Vector2.ZERO
var ghost_face := 1

func data_file():
	return "res://data/shade.json"

func echoing(): return id=="echo" and not warn

func muzzle(f):
	return ghost-Vector2(0,54) if beat.has("who") else f.b+Vector2(face*20,-26)

func phantom():
	return trail[mini(trail.size()-1,int(rule.late))] if trail else Vector2.ZERO

func always(f):
	super(f)
	trail.push_front(f.p)
	if trail.size()>int(rule.late)+2: trail.pop_back()
	cuts = cuts.filter(func(x): return f.time-x.at<54)

func prepare(f):
	super(f)
	stolen = f.weapon.config.get("id","katana")
	if not beat.has("who"): return
	var side = 1 if f.p.x<f.cfg.arena/2 else -1
	ghost = Vector2(clampf(f.p.x+side*beat.get("away",96),40,f.cfg.arena-40),f.cfg.floor)
	ghost_face = 1 if f.p.x>=ghost.x else -1
	if kind()=="memory":
		if beat.get("away",0): area = Rect2(minf(ghost.x,ghost.x+ghost_face*beat.width),ghost.y-beat.height,beat.width,beat.height)
		else: area = box_at(f,ghost.x)

func act(f):
	if kind()=="memory": hitbox = area if active<=8 else Rect2()
	if id=="echo": follow(f)
	return super(f)

# The echo walks the player's own path and cuts where they were. Lead it past the shadow and the cut lands there.
func follow(f):
	if active%int(rule.every)==6 and active+34<beat.active:
		var at = phantom()
		var x = clampf(at.x,20,f.cfg.arena-20)
		cuts.append({"x":x,"at":f.time,"face":1 if f.p.x>=x else -1,"done":false})
		zone(Rect2(x-rule.reach/2,f.cfg.floor-beat.height,rule.reach,beat.height),beat,34,3,{"cue":"slash"})
	for c in cuts:
		if c.done or f.time-c.at<34: continue
		c.done = true
		if absf(f.b.x-c.x)<rule.reach/2+cfg.width/2:
			reward(f,"echo","제 칼에 베인 그림자")
			f.events.append("clang")
			buildup(f,limit*rule.share)

func perfect(f,data):
	if data==beat and id=="draw":
		reward(f,"draw","발도 되받아치기")
		crashes += 1
		if crashes<=rule.crashes: gimmick_stun(f,rule.crash)

# Stand on the far side of it, so that the echo has to cut through.
func lure(f):
	return f.bound(f.b.x+(24 if f.p.x>f.b.x else -24)*(1 if active%int(rule.every)<8 else 3.4),20) if echoing() else null

func create_rig(): return P.new()
func pose(f,moving,death): return P.pose(self,f,moving,death)
func scenery(canvas,f): preload("res://heights.gd").mirror(canvas,f)
# Drawn on the stage itself, between the shadow and the player.
func decoration(canvas,f):
	if beat.has("who") and id: FX.memory(canvas,f)
	if id=="echo" or cuts: FX.phantom(canvas,f)

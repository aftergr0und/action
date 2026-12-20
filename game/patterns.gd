extends "res://boss.gd"
# Garon, the Rusted Knight.

const poses = preload("res://poses.gd").BEATS

func prepare(f):
	target = f.bound(origin+face*beat.get("step",0),cfg.width)
	var ground = f.cfg.floor
	var edge = target+face*beat.width
	area = Rect2(minf(origin,edge),ground-beat.height,absf(edge-origin),beat.height)
	match id:
		"rush":
			target = f.bound(f.cfg.arena if face>0 else 0,cfg.width)
			area = Rect2(minf(origin,target)-beat.width/2,ground-beat.height,absf(target-origin)+beat.width,beat.height)
		"slam":
			target = f.bound(f.p.x,cfg.width)
			area = Rect2(target-beat.width/2,ground-beat.height,beat.width,beat.height)
			wave = Rect2(0,ground-beat.wave,f.cfg.arena,beat.wave)
		"fan":
			area = Rect2(origin-beat.width/2,ground-beat.origin-beat.height/2,beat.width,beat.height)

func approach(f):
	if absf(f.p.x-f.b.x)>cfg.engage and pattern.beats[0] in ["cut","fast","duel","oath"]:
		face = 1 if f.p.x>f.b.x else -1
		f.b.x = move_toward(f.b.x,f.p.x,cfg.speed/60.0)
		return true
	return false

func windup(f,t):
	if id!="rush":
		f.b.x = lerpf(origin,target,t)
		if id=="slam":
			f.b.y = f.cfg.floor-4*beat.jump*t*(1-t)

func fire(_f):
	if id=="fan":
		for angle in beat.angles:
			shoot(area.get_center(),Vector2(face,0).rotated(deg_to_rad(angle)*face)*beat.speed,beat)

func act(f):
	if id=="rush":
		var old = f.b.x
		f.b.x = move_toward(old,target,beat.speed)
		hitbox = Rect2(minf(old,f.b.x)-beat.width/2,area.position.y,absf(old-f.b.x)+beat.width,beat.height)
		return f.b.x==target
	if id!="fan":
		hitbox = area
	return active>=beat.get("active",1)

func trail(canvas,pos):
	var pose_table = preload("res://poses.gd")
	var key = pose_table.attack(id,index) if active else pose_table.attack(last,index-1)
	canvas.smear(pos,face,key,beat.width if beat else cfg.beats[last].width)

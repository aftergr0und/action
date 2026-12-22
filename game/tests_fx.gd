extends SceneTree
# Screen feedback: hit-stop, shake, flashes and the finishing blow stay inside what the eye can take.

const Arena = preload("res://arena.gd")
const S = preload("res://settings.gd")
# A boss that can report a broken guard, whether or not the fight rules know about it yet.
func guarded():
	var g = preload("res://patterns.gd").new()
	if "bared" in g: return g
	var script = GDScript.new()
	script.source_code = "extends \"res://patterns.gd\"\nvar bared := 0\n"
	script.reload()
	return script.new()

var count := 0
var failures := 0

func check(ok,name):
	count += 1
	if not ok:
		failures += 1
		push_error("FAIL "+name)

func _init():
	var a = Arena.new()
	a.f.boss.intro = 0
	# Shake: starts at full strength, dies away, never blocks a stronger remainder, obeys the setting.
	a.jolt("strong",Vector2.RIGHT)
	check(a.shake_offset()==Vector2(5,0),"kick along the blow")
	var far = 0.0
	while a.shake>5:
		a.age_effects()
		far = a.shake_offset().length()
	check(far<=1,"shake dies away")
	a.jolt("medium",Vector2.RIGHT)
	check(a.shake_power==3,"a spent shake gives way")
	a.jolt("weak",Vector2.RIGHT)
	check(a.shake_power==3,"a fresh shake holds against a weaker one")
	S.shake = 2
	check(a.shake_offset()==Vector2.ZERO,"shake can be turned off")
	S.shake = 0
	# Flashes: a heavy blow only dims the backdrop; the negative needs a long rest.
	a.accent()
	check(a.invert==0 and a.dim>0,"heavy blow dims")
	a.accent(true)
	check(a.invert==2,"climax goes negative")
	a.invert = 0
	a.elapsed += int(a.feel.invert_rest)-1
	a.accent(true)
	check(a.invert==0,"not again so soon")
	a.elapsed += 1
	a.accent(true)
	check(a.invert==2,"rested")
	# A flurry's stops shrink, then recover.
	check(a.brief(3)==3,"first stop is whole")
	a.stall = a.feel.stall.limit
	check(a.brief(3)==1,"many stops shrink")
	for i in 40: a.advance_frame()
	check(a.brief(3)==3,"and recover")
	# Slow motion costs the same number of ticks as before, but eases back.
	for length in [15,30]:
		a.slow = 0
		a.fraction = 0
		a.freeze = 0
		a.slow = length
		var from = a.f.time
		var half = 0
		for i in length:
			a.advance_frame()
			if i==length/2-1: half = a.f.time-from
		check(absf(a.f.time-from-length*0.4)<=1 and half<=ceili((a.f.time-from)/3.0),"slow motion eases %d" % length)
	# A broken guard bursts once and is followed until it closes.
	var g = guarded()
	g.intro = 0
	a.f.boss = g
	g.bared = 48
	a.fx.rings.clear()
	a.turning_points()
	g.bared = 47
	a.turning_points()
	check(a.bared==47 and a.fx.rings.size()==1,"one burst per broken guard")
	g.bared = 0
	a.turning_points()
	check(a.bared==0,"guard closed")
	# The finishing blow holds, then the fall runs to its end.
	a.f.boss.hp = 0
	a.f.p.x = 40
	a.f.immune_until = a.f.time+999
	a.advance_frame()
	check(a.result=="승리" and a.finale==int(a.feel.finale.hold),"finale begins")
	for i in int(a.feel.finale.hold):
		check(a.dead==0,"held")
		a._physics_process(0)
	for i in 60: a._physics_process(0)
	check(a.dead==60 and a.close<0.05 and a.fx.bits.size()<=a.fx.MOST,"fall ends")
	a.free()
	print("FX checks = %d failures = %d" % [count,failures])
	quit(1 if failures else 0)

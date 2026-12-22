extends "res://pilot_human.gd"
# The same ordinary person, but leaning on the moves their school asks for.

const HOLD = {"katana draw":0.8,"hammer crush":0.7,"hammer wall":0.8,"bow snipe":0.8,"knuckle iron":0.7,"bow acrobat":0.0}
const LIGHT = ["katana flow","hammer quick","dual heat","bow rapid","knuckle barrage","staff spear"]
const AIR = ["dual sky","sickle flight"]
var habit := ""
var until := 0
var goal := 0

func drive(a,slot):
	var held = super(a,slot)
	var f = a.f
	var w = f.weapon
	var asked_ = a.pending.has("light") or a.pending.has("heavy")
	var free = not (a.pending.has("parry") or a.pending.has("dodge") or a.pending.has("jump") or a.pending.has("skill"))
	if w.charging and f.time<until:
		held.held = true
		return held
	if habit=="great swift" and w.charging and f.time-w.charge_at>=w.config.charge[1]:
		held.erase("held")
		return held
	if slot==7 and habit=="staff spear" and w.stance!=2 and f.boss.gap and not w.move:
		held.down = true
		return held
	if not asked_ or not free or w.move or f.time<f.perfect_at+50 or f.time-f.roll_at<40: return held
	if habit in AIR:
		if f.grounded: a.pending.jump = true
		elif slot==2 and f.p.y>f.cfg.floor-30 and w.chain>=2:
			a.pending.erase("light")
			a.pending.heavy = true
		else:
			a.pending.erase("heavy")
			a.pending.light = true
	elif habit in LIGHT and not (slot==1 and w.energy==w.config.capacity):
		a.pending.erase("heavy")
		a.pending.light = true
	elif HOLD.has(habit) and rng.randf()<HOLD[habit] and f.grounded and not w.charging:
		a.pending.erase("light")
		a.pending.heavy = true
		held.held = true
		var length = w.config.charge
		until = f.time+int(length.back() if length is Array else length)+2
	elif habit=="staff kick" and w.stance==1:
		a.pending.erase("light")
		a.pending.heavy = true
	return held

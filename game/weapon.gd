extends RefCounted

var config: Dictionary
var energy := 0
var move := ""
var age := 0
var box := Rect2()
var charging := false
var stance_until := 0
var ready_at := 0
var hit_kind := ""
var tint := Color("89cdf8")
# Moves that open after other moves; see links.gd.
var links = preload("res://links.gd").new()

func input(_fight, _keys: Dictionary):
	pass

func tick(_fight):
	pass

func cancel():
	move = ""
	charging = false
	stance_until = 0
	box = Rect2()
	links.clear()

# An answer to a perfect dodge or parry, or a full gauge, goes before any link.
func answering(f,_keys):
	return config.has("after_parry") and f.time-f.perfect_at<config.after_parry

func can_cancel():
	return move.is_empty()

func guarded(_fight, _perfect: bool, _automatic: bool):
	pass

func evaded(_fight):
	pass

# True once for each dodge, shortly after it ends. Dodges often pass the boss, so the follow-up turns back to it.
var used_roll := -1
func after_roll(f):
	if f.time-f.roll_at>=f.cfg.roll+config.after_roll or used_roll==f.roll_at:
		return false
	used_roll = f.roll_at
	f.face = 1 if f.b.x>=f.p.x else -1
	return true

# True once for each perfect parry.
func after_parry(f):
	if f.time-f.perfect_at>=config.after_parry:
		return false
	f.perfect_at = -1000
	f.face = 1 if f.b.x>=f.p.x else -1
	return true

# Whether a jump may cut the current move short.
func nimble(): return false

# A dodge drops whatever the weapon was doing.
func roll(_f):
	cancel()

# Lets a weapon turn a jump into its own move.
func leap(_f):
	return false

# A weapon may answer Shift itself.
func sidestep(_f):
	return false

# A weapon may take a parried yellow shot in instead of sending it back.
func absorb(_f):
	return false

# Share of damage let through while attacking on; below one it does not stagger.
func brace():
	return config.armor if charging and config.has("armor") else 1.0

# Weapons with a "skills" list run all four skills as moves of their own.
func skill(_f,_i):
	pass

func sheathed():
	return false

func create_rig():
	return preload("res://rig.gd").new()

func movement():
	return 1.0 if not move and not charging else 0.0

func gravity(_f):
	return 1.0

func roll_input(_f,_keys):
	pass

func hurt():
	if brace()>=1: cancel()

# Fills the weapon's own gauge from outside.
func fill(_f,amount):
	energy = mini(int(config.capacity),energy+int(amount))

# The gauge at its best: full, or burning down after having been full.
func brimming():
	return energy>=int(config.capacity)

func invulnerable():
	return false

func pose(_f,_guarding,_moving):
	return []

func spin_angle(_f):
	return 0.0

func paint_extra(_canvas,_f):
	pass

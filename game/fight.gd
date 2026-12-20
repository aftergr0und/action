extends RefCounted

var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
var boss
# Equipment totals; gear.gd fills these from the saved loadout.
var gear := {"attack":1.0,"defense":1.0,"health":0,"breaks":1.0,"reflect":1.0,"cooldown":1.0,"speed":1.0}
var weapon
var p := Vector2(cfg.spawn, cfg.floor)
var b := Vector2.ZERO
var hp := float(cfg.hp)
var max_hp := float(cfg.hp)
var potions := int(cfg.potions)
var face := 1
var vy := 0.0
var grounded := true
var flip_at := -100
var landing := -100
var extra := true
var time := 0
var drink_until := 0
var immune_until := 0
var locked := 0
var miss_until := 0
var guard := -1
var rolls := []
var roll_at := -1000
var roll_face := 1
var inv_end := 0.0
var aim := Vector2.ZERO
var events := []
var hits := 0
var parries := 0
var dodges := 0
var poisoned := -100
var shove := 0.0
var combo := 0
var combo_until := 0
var best_combo := 0
var call_name := ""
var call_at := -1000
var last_hurt := 0.0
# Damage taken per attack, for balancing.
var taken := {}
var buffered := ""
var buffered_at := 0

func _init(equipped = preload("res://katana.gd").new(), enemy = preload("res://patterns.gd").new()):
	weapon = equipped
	boss = enemy
	b = Vector2(boss.cfg.spawn, cfg.floor)
	aim = b
	if boss.cfg.has("ledges"):
		cfg.ledges = boss.cfg.ledges

# Adds equipment totals; every bonus reaches the fight through this dictionary.
func outfit(totals):
	gear.merge(totals, true)
	max_hp = cfg.hp + gear.health
	hp = max_hp

func bound(x: float, width: float):
	return clampf(x, width / 2, cfg.arena - width / 2)

func body(pos: Vector2, data: Dictionary):
	return Rect2(pos.x - data.width / 2, pos.y - data.height, data.width, data.height)

func parry_grade():
	if guard < 0:
		return 0
	var elapsed := (time - guard) / 60.0
	if elapsed < cfg.perfect + weapon.config.get("bonus", 0):
		return 2
	return 1 if elapsed < cfg.parry else 0

func dodge_grade():
	var elapsed := (time - roll_at) / 60.0
	if elapsed < cfg.inv_start or elapsed >= inv_end:
		return 0
	return 2 if elapsed < cfg.inv_start + cfg.perfect_roll else 1

func dodge():
	while rolls and time - rolls.front() >= cfg.chain_window:
		rolls.pop_front()
	rolls.append(time)
	roll_at = time
	roll_face = face
	inv_end = cfg.inv_end
	if rolls.size() >= cfg.fatigue_at:
		inv_end = cfg.inv_start + (inv_end - cfg.inv_start) * cfg.fatigue_scale
	weapon.cancel()

func miss(duration):
	guard = -1
	weapon.cancel()
	miss_until = time + int(duration)
	locked = miss_until
	events.append("miss")

func combo_tier():
	var tier = 0
	for count in cfg.combo_at:
		tier += int(combo >= count)
	return tier

func announce(title):
	call_name = title
	call_at = time

func strike(amount, buildup):
	if boss.intro or boss.roar or boss.hp <= 0:
		return
	var tier = combo_tier()
	combo += 1
	combo_until = time + int(cfg.combo_time)
	best_combo = maxi(best_combo, combo)
	if combo_tier() > tier:
		events.append("milestone")
	amount *= gear.attack
	if combo_tier():
		amount *= 1 + cfg.combo_bonus[combo_tier() - 1]
	boss.hp = maxf(0, boss.hp - amount * (boss.cfg.vulnerable * weapon.config.get("stun_bonus",1) if boss.stun else 1.0))
	events.append("strike")
	boss.buildup(self, buildup)

func poison(amount):
	if hp > 0:
		hp = maxf(0, hp - amount)
		poisoned = time
		taken["poison"] = taken.get("poison", 0.0) + amount

func receive(data):
	if time < immune_until or hp <= 0 or weapon.invulnerable():
		return
	if dodge_grade() and data.color != "green":
		if dodge_grade() == 2:
			dodges += 1
			events.append("evade")
			weapon.evaded(self)
		return
	var automatic = weapon.stance_until > time
	var grade = 2 if automatic and data.color == "red" else parry_grade()
	var damage = data.damage * boss.mod.damage / gear.defense
	var direction = 1 if p.x >= b.x else -1
	if grade and data.parry:
		guard = -1
		weapon.stance_until = 0
		weapon.guarded(self, grade == 2, automatic)
		if grade == 2:
			parries += 1
			events.append("perfect")
			if data.color == "red":
				boss.reel = int(cfg.reel)
			boss.buildup(self, (data.fraction * boss.limit if data.has("fraction") else data.get("breaks", cfg.perfect_break)) * weapon.config.get("guard_scale",1))
			if data.color == "yellow":
				boss.reflect(self, data)
		else:
			events.append("block")
			boss.buildup(self, cfg.block_break * weapon.config.get("guard_scale",1))
			if data.color == "red":
				hp = maxf(0, hp - damage * cfg.block_scale)
				p.x = bound(p.x + direction * cfg.block_push, cfg.width)
		return
	var armored = weapon.charging and weapon.config.has("armor")
	if armored:
		damage *= weapon.config.armor
	if time < miss_until:
		damage *= cfg.penalty
	if automatic or grade:
		miss(weapon.config.failure if automatic else cfg.miss)
	hits += 1
	combo = 0
	last_hurt = damage
	for key in boss.cfg.beats:
		if boss.cfg.beats[key] == data:
			taken[key] = taken.get(key, 0.0) + damage
	hp = maxf(0, hp - damage)
	drink_until = 0
	roll_at = -1000
	weapon.hurt()
	immune_until = time + int(cfg.immune)
	if not armored:
		locked = maxi(locked, time + int(cfg.hurt))
		p.x = bound(p.x + direction * cfg.knock, cfg.width)
	events.append("hurt")

func motion(axis, jump, down):
	if jump:
		if down and grounded and p.y < cfg.floor:
			p.y += 1
			grounded = false
		elif grounded or extra:
			var height = cfg.jump * (1 if grounded else cfg.double)
			if not grounded:
				flip_at = time
			extra = grounded
			grounded = false
			vy = -sqrt(2 * cfg.gravity * height)
	if time - roll_at < cfg.roll:
		p.x += roll_face * cfg.distance / cfg.roll
	elif weapon.stance_until <= time:
		p.x += axis * weapon.movement() * gear.speed * cfg.speed / 60.0 * (cfg.drink_speed if drink_until else 1.0)
	p.x += shove
	shove = 0.0
	p.x = bound(p.x, cfg.width)
	var floor_y = cfg.floor
	for ledge in cfg.ledges:
		if p.x >= ledge[0] and p.x <= ledge[1] and p.y <= ledge[2]:
			floor_y = ledge[2]
	var gravity = cfg.gravity * weapon.gravity(self)
	p.y += (vy + gravity / 120.0) / 60.0
	vy += gravity / 60.0
	if not grounded and p.y >= floor_y:
		landing = time
	grounded = p.y >= floor_y
	if grounded:
		p.y = floor_y
		vy = 0
		extra = true

# An attack pressed just before the last one ends still comes out. Parry and dodge stay exact.
func buffer(keys):
	var busy = weapon.move != "" or time < locked or time - roll_at < cfg.roll or guard >= 0
	for action in ["light","heavy","skill"]:
		if keys.has(action):
			buffered = action if busy else ""
			buffered_at = time
	if busy or not buffered:
		return keys
	if time - buffered_at <= cfg.buffer:
		keys = keys.duplicate()
		keys[buffered] = true
	buffered = ""
	return keys

func step(keys := {}):
	events.clear()
	if boss.intro:
		boss.tick(self)
		return
	time += 1
	if combo and time >= combo_until:
		combo = 0
	if guard >= 0 and not parry_grade():
		miss(cfg.miss)
	if weapon.stance_until and time >= weapon.stance_until:
		miss(weapon.config.failure)
	if drink_until and time >= drink_until:
		hp = minf(max_hp, hp + cfg.heal)
		drink_until = 0
	keys = buffer(keys)
	if time - roll_at < cfg.roll and (keys.has("light") or keys.has("heavy")):
		weapon.roll_input(self,keys)
	var before = weapon.move
	var recovery = weapon.config.get("recovery",cfg.recovery)
	var free = time >= locked and guard < 0 and time >= weapon.stance_until and time - roll_at >= cfg.roll
	var axis = int(keys.has("right")) - int(keys.has("left")) if free else 0
	if axis and weapon.move == "":
		face = axis
	var jump = free and keys.has("jump") and not drink_until and weapon.move == ""
	if free and not drink_until:
		if keys.has("parry") and weapon.can_cancel() and time - roll_at >= cfg.roll + recovery:
			weapon.cancel()
			if keys.has("held") and weapon.config.has("stance") and time >= weapon.ready_at:
				weapon.stance_until = time + int(weapon.config.stance)
				weapon.ready_at = time + int(weapon.config.cooldown)
			else:
				guard = time
		elif keys.has("dodge") and weapon.can_cancel() and time - roll_at >= cfg.roll + recovery:
			dodge()
		elif keys.has("potion") and potions and hp < max_hp and weapon.move == "" and not weapon.charging:
			potions -= 1
			drink_until = time + int(cfg.drink)
		else:
			weapon.input(self, keys)
	if weapon.move != before or (weapon.move and weapon.age == 0):
		buffered = ""
	motion(axis, jump, keys.has("down"))
	weapon.tick(self)
	if boss.hp > 0:
		boss.tick(self)

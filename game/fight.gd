extends RefCounted

var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player.json"))
var boss:
	set(value):
		if boss and value.pos==Vector2.ZERO: value.pos = boss.pos
		boss = value
var build
# The way of fighting chosen for the weapon; none in plain tests.
var school
var cast = preload("res://cast.gd").new()
# Equipment totals; profile.gd fills these from the saved loadout.
var gear := {"attack":1.0,"defense":1.0,"health":0,"breaks":1.0,"reflect":1.0,"cooldown":1.0,"speed":1.0,
	"crit":0.0,"counter":0.0,"double":0.0,"air":0.0,"vow":0.0,"guard":0.0,"heal":0,"ember":0,"lantern":0,
	"storm":0,"guard_energy":0,"skill_lanterns":0,"crush":0.0,"plate":0.0,"echo":0,"moon":0.0,"spike":0,"thread":0,
	"chill":0,"shatter":0.0,"leech":0,"meteor":0,"arcane":0.0,"twin":0.0,"critical":0.0,
	"phoenix":0.0,"thorns":0,"flask":0,"salve":0.0,"candle":0.0,"crown":0.0,
	"execute":0.0,"tempo":0.0,"surge":0.0,"streak":0.0,"aegis":0,"grit":0.0,"breather":0,"rush":0,"feast":0.0,"research":0.0}
const LORE = preload("res://data/hunter.json").data.lore
const SKILLS = ["flash","quake","flurry"]
var riposte_until := 0
var leap_until := 0
var vow_until := 0
var ward := false
var storm_at := 0
var plate_until := 0
var moon_until := 0
var echo_at := -1
var echo_ready := 0
const OWN = ["thorns","reflect","rune","storm","echo","spike","thread","meteor","twin"]
var spike_at := 0
var chill_at := 0
# Damage given since the last sip of life, and hits since the shadow last repeated one.
var drawn := 0.0
var landed_hits := 0
var reborn := false
var last_hit := 0
# After a skill, after a potion, perfect answers in a row, the next free guard, and whether the boss sat down already.
var surge_until := 0
var feast_until := 0
var flawless := 0
var aegis_at := 0
var seated := false
var weapon
var p := Vector2(cfg.spawn, cfg.floor)
var b: Vector2:
	get: return boss.pos
	set(value): boss.pos = value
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
var perfect_at := -1000
var focus_until := 0
var inv_end := 0.0
var aim := Vector2.ZERO
var events := []
var impacts = []
var hits := 0
var parries := 0
var dodges := 0
var poisoned := -100
var shove := 0.0
var bound_until := 0
# The boss and its shots crawl until then.
var hush_until := 0
var combo := 0
var combo_until := 0
var best_combo := 0
var call_name := ""
var call_at := -1000
var charged_damage := 0.0
var last_hurt := 0.0
# Damage taken per attack, for balancing.
var taken := {}
var buffered := ""
var buffered_at := 0
var escape_at := -1000
var guard_at := -1000
var jump_at := -1000
var left_at := -1000
# Health lost to the last blow that hitting back still returns, and until when.
var rally := 0.0
var rally_until := 0

func _init(equipped = preload("res://katana.gd").new(), enemy = preload("res://patterns.gd").new()):
	weapon = equipped
	boss = enemy
	b = Vector2(boss.cfg.spawn, cfg.floor)
	aim = b
	if boss.cfg.has("ledges"):
		cfg.ledges = boss.cfg.ledges
	cfg.anchors = boss.cfg.get("anchors",[])

# Adds equipment totals; every bonus reaches the fight through this dictionary.
func outfit(totals):
	gear.merge(totals, true)
	max_hp = cfg.hp + gear.health
	hp = max_hp
	potions = int(cfg.potions) + int(gear.flask)

func bound(x: float, width: float):
	return clampf(x, width / 2, cfg.arena - width / 2)

func body(pos: Vector2, data: Dictionary):
	return Rect2(pos.x - data.width / 2, pos.y - data.height, data.width, data.height)

func parry_grade():
	if guard < 0:
		return 0
	var elapsed := (time - guard) / 60.0
	if elapsed < cfg.perfect + cast.parry + weapon.config.get("bonus", 0):
		return 2
	return 1 if elapsed < cfg.parry else 0

func dodge_grade():
	var elapsed := (time - roll_at) / 60.0
	if elapsed < cfg.inv_start or elapsed >= inv_end:
		return 0
	return 2 if elapsed < cfg.inv_start + cfg.perfect_roll else 1

func dodge():
	bound_until = 0
	while rolls and time - rolls.front() >= cfg.chain_window:
		rolls.pop_front()
	rolls.append(time)
	roll_at = time
	roll_face = face
	inv_end = cfg.inv_end
	if rolls.size() >= cfg.fatigue_at:
		inv_end = cfg.inv_start + (inv_end - cfg.inv_start) * cfg.fatigue_scale
	weapon.roll(self)

# The sheathed pause makes the next attack stronger, once.
func sharpen():
	if time>=focus_until: return 1.0
	focus_until = 0
	return weapon.config.focus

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

func is_skill(id):
	return id in SKILLS or id in weapon.config.get("skills",[])

func strike_box(box,amount,power,already=[],ground=false):
	if boss.hp<=0 or boss in already or boss.roar or boss.intro or (ground and b.y<cfg.floor):
		return false
	if not boss.contact(self,box):
		if not boss.meets(self,box): return false
		strike(amount,power)
	already.append(boss)
	return true

func strike(amount, buildup):
	if boss.intro or boss.roar or boss.hp <= 0:
		return
	if weapon.hit_kind not in OWN and boss.deflect(self, buildup):
		return
	var raw = amount
	var tier = combo_tier()
	combo += 1
	combo_until = time + int(cfg.combo_time)
	best_combo = maxi(best_combo, combo)
	if combo_tier() > tier:
		events.append("milestone")
	if build:
		amount *= cast.factor(self)
	if school and weapon.hit_kind not in OWN:
		amount *= school.factor(self,weapon.hit_kind)
	var heavy = buildup >= 4 and weapon.hit_kind not in OWN
	amount *= (1 + gear.research*LORE.damage) * gear.attack * weapon.config.get("might", 1) * (1 + conditional())
	if time < boss.slow_until:
		amount *= 1 + gear.shatter
	if gear.crit and randf() < gear.crit:
		amount *= 1.5 + gear.critical
		events.append("critical")
	if boss.exposed(self):
		amount *= 1 + gear.crush
	if gear.plate and heavy:
		if time >= plate_until: events.append("plated")
		plate_until = time + 240
	var place = boss.worth(self)
	if place[0] > 1:
		events.append("core")
	amount *= place[0]*boss.armor(self,amount)*boss.Curses.armor(boss,self)
	var give = 1.0 if weapon.hit_kind in OWN and not boss.winded else boss.give()
	buildup *= place[1]*minf(1,give)
	if combo_tier():
		amount *= 1 + cfg.combo_bonus[combo_tier() - 1]
	var previous_hp = boss.hp
	boss.hp = maxf(0, boss.hp - amount * (boss.cfg.vulnerable * weapon.config.get("stun_bonus",1) if boss.stun else give))
	if rally and hp > 0 and weapon.hit_kind not in OWN:
		regain(raw * cfg.rally_hit)
	if gear.leech:
		drawn += previous_hp - boss.hp
		while drawn >= 800:
			drawn -= 800
			hp = minf(max_hp, hp + gear.leech)
	if weapon.hit_kind in ["piston","cannon","nova","crater","reactor_blast","pressure_echo"]:
		charged_damage += previous_hp-boss.hp
	events.append("strike")
	impacts.append([weapon.hit_kind,weapon.box])
	if build and build.has("ice") and time<boss.slow_until: buildup *= 1+build.E.breaks
	boss.buildup(self, buildup)
	if gear.storm and not grounded and time >= storm_at:
		storm_at = time + 120
		var kind = weapon.hit_kind
		weapon.hit_kind = "storm"
		strike(gear.storm, 2)
		weapon.hit_kind = kind
		events.append("thunder")
	if gear.spike and heavy and time >= spike_at:
		spike_at = time + 90
		var kind = weapon.hit_kind
		weapon.hit_kind = "spike"
		strike(gear.spike, 2)
		weapon.hit_kind = kind
		events.append("spike")
	if gear.meteor and combo%15==0 and weapon.hit_kind not in OWN:
		var kind = weapon.hit_kind
		weapon.hit_kind = "meteor"
		strike(gear.meteor, 3)
		weapon.hit_kind = kind
		events.append("meteor")
	if gear.twin and weapon.hit_kind not in OWN:
		landed_hits += 1
		if landed_hits%5==0:
			var kind = weapon.hit_kind
			weapon.hit_kind = "twin"
			strike(raw*gear.twin, 0)
			weapon.hit_kind = kind
			events.append("twin")
	if school and weapon.hit_kind not in OWN:
		var kind = weapon.hit_kind
		var share = school.again(self,kind)
		if share:
			weapon.hit_kind = "twin"
			strike(raw*share, 0)
			weapon.hit_kind = kind
			events.append("twin")
		school.event(self,"hit")
		if not grounded: school.event(self,"air")
		school.event(self,kind)
	if gear.thread and combo%8==0 and weapon.hit_kind not in OWN:
		var kind = weapon.hit_kind
		weapon.hit_kind = "thread"
		strike(gear.thread, 2)
		weapon.hit_kind = kind
		events.append("thread")

# Hitting back soon after a blow wins part of the lost health back.
func regain(amount):
	amount = minf(amount, rally)
	rally -= amount
	hp = minf(max_hp, hp + amount)
	if not rally: events.append("rally")

# Situational damage bonuses, together never above +80%. Shots of one's own do not use them up.
func conditional():
	if weapon.hit_kind in OWN:
		return 0.0
	var bonus = 0.0 if grounded else gear.air
	if time < riposte_until:
		bonus += gear.counter
		riposte_until = 0
	if time < leap_until:
		bonus += gear.double
		leap_until = 0
	if time < vow_until:
		bonus += gear.vow
	if time < moon_until:
		bonus += gear.moon
	if hp < max_hp*0.4:
		bonus += gear.candle
	if time - last_hit >= 600:
		bonus += gear.crown
	if boss.hp < boss.cfg.hp*0.3:
		bonus += gear.execute
	if time < surge_until:
		bonus += gear.surge
	if time < feast_until:
		bonus += gear.feast
	bonus += gear.streak*flawless + gear.tempo*mini(4, combo/20)
	return minf(bonus, 0.8)

# A perfect dodge or parry leaves a moonlit double that cuts a moment later.
func shine():
	moon_until = time + 180
	flawless = mini(5, flawless+1)
	if gear.rush and weapon.ready_at > time:
		weapon.ready_at = maxi(time, weapon.ready_at - int(gear.rush))
	if gear.chill and time >= chill_at:
		chill_at = time + 360
		boss.slow_until = maxi(boss.slow_until, time + int(gear.chill))
		events.append("chill")
	if gear.echo and time >= echo_ready and absf(b.x-p.x) < boss.cfg.width/2+110:
		echo_at = time + 12
		echo_ready = time + 45

# Small homing lanterns fired by sets, runes and weapons.
func lanterns(count, damage):
	for i in int(count):
		var dir = Vector2(face * 0.6, -1).rotated((i - (count - 1) / 2.0) * 0.5)
		boss.shoot(p - Vector2(0, 30), dir * 4, {"size":8,"damage":damage,"color":"white"}, {"mine":true,"own":true,"wait":8 + i * 5})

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
			if school:
				school.event(self,"perfect")
				school.event(self,"dodge")
			events.append("evade")
			shine()
			boss.answered()
			weapon.evaded(self)
			lanterns(gear.ember + gear.lantern, 9)
		return
	if boss.sheltered(self,data) or boss.swallow(self,data): return
	var automatic = weapon.stance_until > time
	var grade = 2 if automatic and data.color == "red" else parry_grade()
	var damage = data.damage * boss.mod.damage * boss.Curses.force(boss) / gear.defense * weapon.config.get("frail",1.0)
	var direction = 1 if p.x >= b.x else -1
	if grade and data.parry:
		guard = -1
		weapon.stance_until = 0
		weapon.guarded(self, grade == 2, automatic)
		riposte_until = time + 90
		if grade == 2:
			hp = minf(max_hp, hp + gear.heal)
			weapon.energy = mini(int(weapon.config.capacity), weapon.energy + int(gear.guard_energy))
			if gear.vow:
				vow_until = time + 180
				ward = true
			parries += 1
			if school:
				school.event(self,"perfect")
				school.event(self,"parry")
			perfect_at = time
			events.append("perfect")
			shine()
			if data.color == "red":
				boss.reel = int(cfg.reel)
			boss.answered()
			boss.perfect(self,data)
			boss.buildup(self, (data.fraction * boss.limit if data.has("fraction") else data.get("breaks", cfg.perfect_break)) * weapon.config.get("guard_scale",1))
			if data.color == "yellow" and not data.has("returns") and weapon.absorb(self):
				pass
			elif data.color == "yellow" or data.has("returns"):
				boss.reflect(self, data)
		else:
			if data.color=="yellow" and weapon.config.get("id")=="charge": weapon.absorb(self)
			events.append("block")
			boss.buildup(self, cfg.block_break * weapon.config.get("guard_scale",1))
			if data.color == "red":
				hp = maxf(0, hp - damage * minf(weapon.config.get("block",cfg.block_scale), 1 - gear.guard))
				p.x = bound(p.x + direction * cfg.block_push, cfg.width)
		return
	var brace = weapon.config.armor if cast.armor>time else weapon.brace()
	var armored = brace<1
	damage *= brace
	if time < miss_until:
		damage *= cfg.penalty
	# Caught planted in a swing while the assault is still on; shooting on the run is no such risk.
	if weapon.move and not armored and not weapon.nimble() and (boss.run or boss.id): damage *= boss.FLOW.caught
	if ward:
		damage *= 0.5
		ward = false
	damage *= 1 - gear.research*LORE.guard
	if hp < max_hp*0.4:
		damage *= 1 - gear.grit
	if gear.aegis and time >= aegis_at:
		damage *= 0.5
		aegis_at = time + int(1200/gear.aegis)
		events.append("aegis")
	if time < plate_until:
		damage *= 1 - gear.plate
		plate_until = 0
	if automatic or grade:
		miss(weapon.config.failure if automatic else cfg.miss)
	hits += 1
	last_hit = time
	combo = 0
	flawless = 0
	if school:
		school.hurt()
		if armored: school.event(self,"endure")
	last_hurt = damage
	for key in boss.cfg.beats:
		if boss.cfg.beats[key] == data:
			taken[key] = taken.get(key, 0.0) + damage
	hp = maxf(0, hp - damage)
	rally = damage * cfg.rally
	rally_until = time + int(cfg.rally_time)
	if boss.curses: boss.Curses.wound(boss, self)
	drink_until = 0
	roll_at = -1000
	weapon.hurt()
	immune_until = time + int(cfg.immune)
	if gear.thorns:
		var kind = weapon.hit_kind
		weapon.hit_kind = "thorns"
		strike(gear.thorns, 4)
		weapon.hit_kind = kind
		combo = 0
		events.append("thorns")
	if not armored:
		locked = maxi(locked, time + int(cfg.hurt))
		p.x = bound(p.x + direction * cfg.knock, cfg.width)
	events.append("hurt")

func motion(axis, jump, down):
	if jump:
		if down and grounded and p.y < cfg.floor:
			p.y += 1
			grounded = false
			jump_at = -1000
		elif grounded or extra:
			# A step off a ledge still counts as standing for a moment.
			var solid = grounded or time - left_at <= cfg.coyote
			var height = cfg.jump * (1 if solid else cfg.double)
			if not solid:
				flip_at = time
				leap_until = time + 90
			extra = solid
			grounded = false
			jump_at = -1000
			left_at = -1000
			vy = -sqrt(2 * cfg.gravity * height)
	var stood = grounded
	if time - roll_at < cfg.roll:
		p.x += roll_face * cfg.distance * weapon.config.get("weave",1.0) / cfg.roll
	elif weapon.stance_until <= time:
		p.x += axis * weapon.movement() * gear.speed * cfg.speed / 60.0 * (cfg.drink_speed if drink_until else 1.0) * (0.4 if time < bound_until else 1.0)
	p.x += shove
	shove = 0.0
	p.x = bound(p.x, cfg.width)
	var floor_y = cfg.floor
	for ledge in cfg.ledges:
		if p.x >= ledge[0] and p.x <= ledge[1] and p.y <= ledge[2]:
			floor_y = ledge[2]
	for ledge in boss.terrain(self):
		if p.x>=ledge[0] and p.x<=ledge[1] and p.y<=ledge[2]: floor_y = minf(floor_y,ledge[2])
	var gravity = cfg.gravity * weapon.gravity(self)
	p.y += (vy + gravity / 120.0) / 60.0
	vy += gravity / 60.0
	if not grounded and p.y >= floor_y:
		landing = time
	grounded = p.y >= floor_y
	if stood and not grounded:
		left_at = time
	if grounded:
		p.y = floor_y
		vy = 0
		extra = true

# A key pressed a moment too early waits for the body to let go: attacks and the potion, jumps until the landing,
# dodges and, for a shorter moment, parries. The later of a dodge and a parry counts.
func buffer(keys):
	if keys.has("jump"): jump_at = time
	elif time - jump_at <= cfg.buffer:
		keys = keys.duplicate()
		keys.jump = true
	var bound_ = time < locked or guard >= 0 or time < weapon.stance_until or time - roll_at < cfg.roll + weapon.config.get("recovery",cfg.recovery) or not weapon.can_cancel()
	if keys.has("parry"):
		escape_at = -1000
		guard_at = time if bound_ else -1000
	elif keys.has("dodge"):
		guard_at = -1000
		escape_at = time if bound_ else -1000
	elif not bound_:
		var late = "parry" if time - guard_at <= cfg.parry_buffer else "dodge" if time - escape_at <= cfg.buffer else ""
		if late:
			keys = keys.duplicate()
			keys[late] = true
		guard_at = -1000
		escape_at = -1000
	if weapon.config.get("id")=="charge":
		if weapon.charging and not keys.has("held"): weapon.released = true
		if buffered=="heavy" and keys.has("held"): buffered_at = time
	var busy = weapon.move != "" or time < locked or time - roll_at < cfg.roll or guard >= 0
	for action in ["light","heavy","skill","potion"]:
		if keys.has(action):
			buffered = action if busy else ""
			if busy and action!="skill" and keys.has("down") and weapon.config.get("id")=="staff":
				buffered = "reverse_staff" if action=="heavy" else "switch_staff"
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
	impacts.clear()
	cast.log.clear()
	if boss.intro:
		# Any action cuts the entrance short.
		if ["light","heavy","skill","jump","dodge","parry"].any(func(key): return keys.has(key)): boss.intro = mini(boss.intro,int(cfg.entrance))
		boss.tick(self)
		return
	time += 1
	if boss.struggle(self,keys): return
	var ready = weapon.ready_at
	if time == echo_at:
		var kind = weapon.hit_kind
		var box = weapon.box
		weapon.hit_kind = "echo"
		weapon.box = Rect2(b-Vector2(12,60),Vector2(24,40))
		strike(gear.echo,2)
		weapon.hit_kind = kind
		weapon.box = box
		events.append("echo")
	if combo and time >= combo_until:
		combo = 0
	if time >= rally_until: rally = 0
	if guard >= 0 and not parry_grade():
		miss(cfg.miss)
	if weapon.stance_until and time >= weapon.stance_until:
		miss(weapon.config.failure)
	if drink_until and time >= drink_until:
		hp = minf(max_hp, hp + cfg.heal * (1 + gear.salve))
		if gear.feast: feast_until = time + 600
		drink_until = 0
	keys = buffer(keys)
	var before = weapon.move
	var arts = weapon.config.has("skills")
	if keys.has("skill") and (arts or build and build.active!=0):
		keys = keys.duplicate()
		var pick = build.active if build else 0
		if pick>=0 and time>=locked and guard<0 and not drink_until and not weapon.move and time-roll_at>=cfg.roll:
			if arts: weapon.skill(self,pick)
			elif not weapon.charging: cast.start(self)
		keys.erase("skill")
	if time - roll_at < cfg.roll and (keys.has("light") or keys.has("heavy")):
		weapon.roll_input(self,keys)
	var recovery = weapon.config.get("recovery",cfg.recovery)
	var free = time >= locked and guard < 0 and time >= weapon.stance_until and time - roll_at >= cfg.roll
	var axis = int(keys.has("right")) - int(keys.has("left")) if free else 0
	if axis and weapon.move == "":
		face = axis
	var jump = free and keys.has("jump") and not drink_until and (weapon.move == "" or weapon.nimble())
	if jump and weapon.move: weapon.cancel()
	if free and not drink_until:
		if keys.has("parry") and weapon.can_cancel() and time - roll_at >= cfg.roll + recovery:
			weapon.cancel()
			if keys.has("held") and weapon.config.has("stance") and time >= weapon.ready_at:
				weapon.stance_until = time + int(weapon.config.stance)
				weapon.ready_at = time + int(weapon.config.cooldown)
			else:
				guard = time
				cast.parry_until = time + int(cfg.parry*60)
		elif keys.has("dodge") and weapon.can_cancel() and time - roll_at >= cfg.roll + recovery:
			# Away from the swing means where the key points, not where the swing looked.
			if axis: face = axis
			if not weapon.sidestep(self): dodge()
		elif keys.has("potion") and potions and hp < max_hp and weapon.move == "" and not weapon.charging:
			potions -= 1
			drink_until = time + int(cfg.drink)
		else:
			weapon.input(self, keys)
			if keys.has("jump") and not keys.has("down") and weapon.leap(self):
				jump = false
				jump_at = -1000
	if weapon.move != before or (weapon.move and weapon.age == 0):
		buffered = ""
	if school: school.tick(self)
	motion(axis, jump, keys.has("down"))
	weapon.tick(self)
	if weapon.ready_at > ready and gear.cooldown < 1:
		weapon.ready_at = time + roundi((weapon.ready_at - time) * gear.cooldown)
	if gear.skill_lanterns and weapon.move != before and is_skill(weapon.move):
		lanterns(gear.skill_lanterns, 10)
	if build: cast.tick(self,keys)
	if gear.surge and (weapon.ready_at > ready or weapon.move != before and is_skill(weapon.move)):
		surge_until = time + 300
	# Once each time the boss sits down.
	var sits = boss.winded or boss.stun>0
	if sits and not seated and gear.breather and hp>0:
		hp = minf(max_hp, hp + gear.breather)
		events.append("breather")
	seated = sits
	if boss.hp>0 and (time>=hush_until or time%5<2) and (time>=boss.slow_until or boss.warn or time%3):
		boss.tick(self)
	if hp<=0 and gear.phoenix and not reborn:
		reborn = true
		hp = roundf(max_hp*gear.phoenix)
		immune_until = time + 90
		poisoned = -100
		events.append("phoenix")
	if build and hp<=0 and build.has("holy") and not build.saved:
		hp = 1
		build.saved = true

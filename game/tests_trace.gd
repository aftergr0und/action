extends SceneTree
# The pressed keys and the attacks named beside them.

const L = preload("res://loadout.gd")
const S = preload("res://settings.gd")
const Fight = preload("res://fight.gd")
const Trace = preload("res://trace.gd")
var checks := 0
var failures := 0
var f
var trace

func check(ok,msg):
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ",msg)

func fresh(slot,near=40):
	L.slot = slot
	f = Fight.new(L.equipped())
	trace = Trace.new()
	f.boss.intro = 0
	f.p.x = f.b.x-near

func tick(keys={},n=1):
	for i in n:
		f.boss.gap = 9999
		f.boss.warn = 0
		f.boss.hp = f.boss.cfg.hp
		f.boss.meter = 0
		f.b.x = 300
		var was = Trace.state(f)
		f.step(keys)
		trace.note(f,keys,was)

# Presses one key after another, each once the move before it lets go.
func play(list,held={}):
	for key in list:
		tick({key:true}.merged(held))
		var left = 90
		while f.weapon.move and left:
			left -= 1
			tick(held)

# Lines as text: J J=3연격
func told():
	return trace.rows.map(func(r): return " ".join(r.caps.map(func(c): return ("S+" if c.down else "")+(c.side+"+" if c.side else "")+c.action+("~" if c.long else "")+("*" if c.mouse else "")))+"="+r.name)

func same(want,msg): check(told()==want,"%s: %s" % [msg,told()])

func start():
	fresh(0)
	play(["light","light","light"])
	same(["light light light=3연격"],"three blows on one line")
	play(["light","light"])
	same(["light light light=3연격","light light=3연격"],"the string begins again on a new line")
	fresh(0)
	play(["light","light","heavy"])
	same(["light light=3연격","heavy=올려 베기"],"the link has its own line")
	fresh(0)
	tick({"heavy":true,"held":true})
	tick({"held":true},50)
	tick({},4)
	same(["heavy~=차지 발도"],"a held key")
	fresh(0)
	tick({"dodge":true})
	tick({},int(f.cfg.roll)+2)
	tick({"light":true},1)
	tick({},4)
	same(["dodge light=섬보"],"the dodge belongs to the blow after it")
	fresh(0)
	tick({"parry":true})
	tick({},80)
	same(["parry="],"a key without an attack stands alone")
	fresh(0)
	tick({"light":true})
	tick({"light":true})
	tick({"light":true})
	tick({},60)
	check(told()==["light=3연격"],"mashing does not fill the line %s" % [told()])
	fresh(7)
	play(["light"],{"down":true})
	same(["S+light=지 자세로"],"the stance key shows")
	fresh(8)
	f.face = 1
	play(["light"],{"right":true})
	same(["right+light=피스톤 대시"],"and the direction where it matters")
	fresh(3,200)
	tick({"light":true,"repeat_light":true})
	tick({"repeat_light":true},120)
	same(["light~=달리며 연사"],"holding fire stays one line")
	fresh(0)
	trace.clicked = {"light":true}
	play(["light"])
	same(["light*=3연격"],"mouse")
	# Skills of all weapons and the elements, by the name the game calls out.
	var K = preload("res://data/skills.json").data
	for slot in 9:
		for i in 4:
			fresh(slot)
			f.build = preload("res://build.gd").new()
			f.build.slot = slot
			f.build.active = i
			f.build.ranks[i] = 1
			f.weapon.energy = int(f.weapon.config.capacity)
			if slot==0 and i==2: tick({"jump":true},1)
			if slot==7:
				for s in 3:
					f.weapon.set_stance(s)
					if f.weapon.accepts(i): break
			tick({"skill":true})
			tick({},3)
			check(told() and told()[-1].ends_with("skill="+K.names[slot][i]) or slot==0 and i==0 and told()[-1]=="skill=발도 일섬","%s: %s" % [K.names[slot][i],told()])
	fresh(0)
	f.build = preload("res://build.gd").new()
	f.build.elements = ["fire",""]
	f.build.levels = {"fire":1}
	tick({"element1":true})
	same(["element1="+f.build.E.kinds.fire.active],"element")
	# Every move has a short name.
	for slot in 9:
		L.slot = slot
		var w = L.TYPES[slot].new()
		for id in w.config.moves:
			if id in w.config.get("skills",[]) or id in ["detonate","t2"]: continue
			var word = Trace.title(w,id)
			check(word!="" and Trace.FONT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x<=100,"%s %s '%s'" % [L.NAMES[slot],id,word])
	# The rows never pile up, and a new fight starts clean.
	fresh(1)
	for i in 6: play(["light","heavy"])
	check(trace.rows.size()<=3,"three lines at most")
	var old = trace
	fresh(1)
	trace = old
	play(["light"])
	check(trace.rows.size()==1,"a new fight starts clean")
	print("trace checks = ",checks," failures = ",failures)
	quit(1 if failures else 0)

func _init():
	call_deferred("start")

extends RefCounted
# The keys just pressed and the attacks that came of them, small in the corner. It only watches the fight.

const D = preload("res://data/trace.json").data
const S = preload("res://settings.gd")
const L = preload("res://loadout.gd")
const FONT = preload("res://assets/fonts/Galmuri9.ttf")
const INK = Color("1b1c2e")
const CAP = Color("4b4863")
const PALE = Color("e6eef0")
const GOLD = Color("fbb954")
const STEPS = ["jump","dodge","parry"]
const BLOWS = ["light","heavy","skill","element1","element2"]
# Finished lines, oldest first: caps, name, when.
var rows := []
# Caps still waiting for their attack.
var waiting := []
# Actions of this tick that came from the mouse.
var clicked := {}

# What the weapon was doing before a tick, to tell a new move from a running one.
static func state(f):
	return [f.weapon.move,f.weapon.age]

func note(f,keys,was):
	var w = f.weapon
	var now = f.time
	if rows and now<rows[-1].at or waiting and now<waiting[-1].at:
		# A new fight on the same stage.
		rows = []
		waiting = []
	for action in STEPS+BLOWS:
		if not keys.has(action): continue
		if action in BLOWS:
			# Of hasty presses only the last can still turn into an attack.
			if not w.charging: waiting = waiting.filter(func(x): return x.action in STEPS)
		waiting.append({"action":action,"mouse":clicked.has(action),"down":action in BLOWS and keys.has("down"),"side":"","long":false,"at":now,"lost":was[0]!="" and action in BLOWS})
	clicked = {}
	for cap in waiting:
		if cap.action=="heavy" and keys.has("held") and now-cap.at>=D.long: cap.long = true
	if w.move and (w.move!=was[0] or w.age<was[1]): answer(f,w.move,keys)
	elif f.cast.log.any(func(x): return x[0]=="begin"): enter(f.call_name,now)
	# Nothing came of them: they stand alone.
	if waiting and now-waiting[-1].at>D.wait and not w.charging:
		# A blow pressed too early, in the middle of another, is not worth a line.
		waiting = waiting.filter(func(x): return not x.lost)
		if waiting: enter("",now)

func answer(f,id,keys):
	var row = listed(id)
	var held = keys.has("repeat_light")
	if waiting:
		if "{left}" in row[0]: waiting[-1].side = "right" if f.face>0 else "left"
	elif held and (not rows or rows[-1].name!=title(f.weapon,id)):
		# The key is simply still down, and the attack has become another one.
		waiting.append({"action":"light","mouse":false,"down":false,"side":"","long":true,"at":f.time,"lost":false})
	# Pressing on into the first blow again begins a new line.
	var again = waiting and " " in row[2] and row[2].get_slice(" ",0)==id
	enter(title(f.weapon,id),f.time,again)
	if held and rows[-1].caps and rows[-1].caps[-1].action=="light": rows[-1].caps[-1].long = true

func enter(name_,now,fresh=false):
	var last = rows[-1] if rows else {}
	var same = last and last.name==name_ and now-last.at<=D.join and not fresh
	if name_ and waiting.any(func(x): return x.action in STEPS): same = false
	if same:
		last.caps += waiting
		last.at = now
	else: rows.append({"caps":waiting,"name":name_,"at":now})
	waiting = []
	while rows.size()>D.rows: rows.pop_front()

# The line of the move table that holds this move.
static func listed(id):
	for part in L.CONTROLS[L.slot]:
		for row in part:
			if id in row[2].split(" "): return row
	return ["","",""]

static func title(w,id):
	var type = w.config.get("id","katana")
	var own = D.names.get(type,{})
	if own.has(id): return own[id]
	if w.config.calls.has(id): return w.config.calls[id]
	return listed(id)[1].get_slice(",",0).get_slice(" (",0)

# --- Drawing. The newest line stands at the bottom, always in the same place.
func paint(o,x,y,now,count):
	var lines = rows.duplicate()
	if waiting: lines.append({"caps":waiting,"name":"","at":now})
	for i in mini(count,lines.size()):
		var line = lines[-1-i]
		var fade = clampf((D.keep+D.fade-(now-line.at))/float(D.fade),0,1)*(1.0 if i==0 else D.old)
		if fade>0: draw_line_(o,x,y-i*12,line,fade)

func draw_line_(o,x,y,line,fade):
	var caps = line.caps
	var extra = caps.size()-int(D.caps)
	for cap in caps.slice(maxi(0,extra)):
		if cap.side: x = plus(o,x,y,key(o,x,y,S.name_of(cap.side),fade),fade)
		if cap.down: x = plus(o,x,y,key(o,x,y,S.name_of("down"),fade),fade)
		x = (mouse(o,x,y,cap.action=="parry",fade) if cap.mouse else key(o,x,y,S.name_of(cap.action),fade,cap.long))+2
	if extra>0: x = word(o,x,y,"+%d" % extra,PALE,fade)+2
	if line.name: word(o,x+2,y,line.name,GOLD,fade)

func plus(o,_x,y,end,fade): return word(o,end+1,y,"+",PALE,fade)+1

func word(o,x,y,text,c,fade):
	o.draw_string_outline(FONT,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,3,Color(INK,fade))
	o.draw_string(FONT,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(c,fade))
	return x+FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x

# A key cap; one that was held down is longer, with a bar beside the letter.
func key(o,x,y,text,fade,long=false):
	var wide = maxf(11,FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+5)
	var full = wide+(12 if long else 0)
	o.draw_rect(Rect2(x,y-9,full,11),Color(INK,fade))
	o.draw_rect(Rect2(x+1,y-8,full-2,8),Color(CAP,fade))
	o.draw_string(FONT,Vector2(x+roundf((wide-FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)/2),y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(PALE,fade))
	if long: o.draw_rect(Rect2(x+wide-1,y-5,10,2),Color(GOLD,fade))
	return x+full

# A little mouse with the pressed button lit.
func mouse(o,x,y,second,fade):
	o.draw_rect(Rect2(x,y-9,11,11),Color(INK,fade))
	o.draw_rect(Rect2(x+1,y-8,9,9),Color(CAP,fade))
	o.draw_rect(Rect2(x+1,y-4,9,1),Color(INK,fade))
	o.draw_rect(Rect2(x+5,y-8,1,4),Color(INK,fade))
	o.draw_rect(Rect2(x+(6 if second else 1),y-8,4,4),Color(PALE,fade))
	return x+11

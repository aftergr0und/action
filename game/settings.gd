extends RefCounted
# Keys, volume and window size. Saved apart from progress so a new game keeps them.

const ACTIONS = [["left","왼쪽 이동"],["right","오른쪽 이동"],["down","아래"],["jump","점프"],["dodge","회피"],["parry","패링"],["light","약공격"],["heavy","강공격"],["skill","무기 스킬"],["element1","속성 1"],["element2","속성 2"],["potion","물약 / 다시 도전"],["interact","시설 사용 / 캠프로"]]
const RESERVED = [KEY_ESCAPE,KEY_F1]
# The page played in a browser (itch.io). The browser owns the window there, and Esc leaves its full screen.
static var web := OS.has_feature("web")
const SIZES = ["960 x 540","1440 x 810","1920 x 1080","전체 화면"]
const FLASHES = ["켬","약하게","끔"]
static var path := ""
static var defaults: Dictionary = read_keys()
static var keys: Dictionary = read_keys()
static var sound := 8
static var music := 5
static var size := 1
static var flash := 0	# index into FLASHES
static var shake := 0	# screen shake, index into FLASHES too

static func read_keys():
	var out = {}
	for item in ACTIONS:
		for event in InputMap.action_get_events(item[0]):
			if event is InputEventKey:
				out[item[0]] = int(event.physical_keycode)
	return out

static func name_of(action):
	var code = keys[action]
	return {KEY_SPACE:"Space",KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_UP:"↑",KEY_DOWN:"↓"}.get(code,OS.get_keycode_string(code))

# Control hints use {light}-style names so they follow rebinding.
static func text(hint):
	var names = {}
	for item in ACTIONS:
		names[item[0]] = name_of(item[0])
	return hint.format(names)

# A key already in use swaps places, so no action is ever left without one.
static func rebind(action,code):
	if reserved(code) or code==0:
		return false
	for other in keys:
		if keys[other]==code and other!=action and not shared(action,other):
			if keys.values().count(keys[action])>1 or keys.values().count(code)>1:
				return false
			keys[other] = keys[action]
	keys[action] = code
	apply_keys()
	store()
	return true

static func reserved(code):
	return code in RESERVED or (web and code==KEY_P)

# In a browser P does what Esc does, because the browser takes Esc in full screen.
static func adapt():
	if not web: return
	var event = InputEventKey.new()
	event.physical_keycode = KEY_P
	InputMap.action_add_event("pause",event)

static func full():
	return DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN

static func shared(a,b):
	return a!=b and a in ["element2","interact"] and b in ["element2","interact"]

static func apply_keys():
	for action in keys:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action,event)
		var event = InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action,event)

static func apply_window():
	if DisplayServer.get_name()=="headless":
		return
	if web:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if size==3:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var want = Vector2i(480,270)*(size+2)
	var screen = DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_size(want)
	DisplayServer.window_set_position(screen.position+(screen.size-want).max(Vector2i.ZERO)/2)

static func store():
	if path:
		var file = FileAccess.open(path,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify({"keys":keys,"sound":sound,"music":music,"size":size,"flash":flash,"shake":shake},"\t"))

static func number(raw,id,limit,fallback):
	return clampi(int(raw[id]),0,limit) if raw.get(id) is float else fallback

static func restore():
	if not path or not FileAccess.file_exists(path):
		return
	var raw = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		return
	sound = number(raw,"sound",10,8)
	music = number(raw,"music",10,5)
	size = number(raw,"size",3,1)
	flash = number(raw,"flash",2,0)
	shake = number(raw,"shake",2,0)
	var saved = raw.get("keys")
	keys = defaults.duplicate()
	apply_keys()
	if saved is Dictionary and saved.has("element1"):
		var fixed = keys.duplicate()
		var unique = {}
		for action in fixed:
			if saved.get(action) is float and saved[action]>0:
				fixed[action] = int(saved[action])
			if unique.has(fixed[action]) and not shared(action,unique[fixed[action]]):
				return
			unique[fixed[action]] = action
		if not unique.keys().any(reserved):
			keys = fixed
			apply_keys()

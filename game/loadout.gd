extends RefCounted

const TYPES = [preload("res://katana.gd"),preload("res://hammer.gd"),preload("res://dual.gd"),preload("res://bow.gd"),preload("res://great.gd"),preload("res://sickle.gd"),preload("res://knuckle.gd"),preload("res://staff.gd"),preload("res://charge.gd")]
const NAMES = ["카타나","대형 망치","쌍검","장궁","대검","사슬낫","너클","곤봉","차지 건틀릿"]
const INFO = ["완벽 패링으로 기를 모아 일섬","차지 중 피해 감소와 강한 그로기","회피와 공중 연격으로 열기 축적","뛰고 돌며 쏘는 바람 사수, 맞으면 아프다","차지를 이어 갈수록 강해지는 한 방","사슬로 날아다니고 묶어 두는 기동전","맞붙어 받아치는 가장 센 주먹","천·지·인을 전환해 흐름을 모으는 봉술","압력을 연료로 모아 충전 한 방에 터뜨린다"]
const COMMON = "{left} {right} 이동    {jump} 점프 (두 번)    {dodge} 회피    {parry} 패링    {potion} 물약"
const COMMON_MORE = "{down}+{jump} 발판 내려가기    {skill} 무기 스킬    {element1} {element2} 속성 스킬"
# Keys, name and the moves they start: first the basics, then the links. tests_t1.gd holds this against the real moves.
const CONTROLS = [
	[[
		["{light} {light} {light}","3연격","j1 j2 j3"],
		["{heavy} 탭","발도","draw"],
		["{heavy} 길게","차지 발도","charged"],
		["공중 {heavy}","추락참","fall"],
		["회피 후 {light}","섬보","step"],
		["완벽 패링 후 {light}","반격 베기","counter"],
		["완벽 패링 후 {heavy}","역린","scale"],
		["{heavy} 누른 채 {parry}","자동 반격 자세","counter"]],[
		["{light} {light} {heavy}","올려 베기","upper"],
		["{light} {light} {light} {heavy}","잔심, 다음 공격 강화","still"],
		["기가 있을 때 {skill}","발도 일섬 (장착 시)","flash"],
		["차지 발도 중 {skill}","일섬으로 잇기","flash"]]],
	[[
		["{light} {light}","2연격","h1 h2"],
		["{heavy} 탭","내려치기","tap"],
		["{heavy} 길게","3단계 차지","smash1 smash2 smash3"],
		["공중 {heavy}","낙하 강타","drop"],
		["회피 후 {light}","올려치기","uplift"],
		["완벽 회피 후 {heavy}","강한 차지로 시작",""],
		["완벽 패링 후 {light}","방벽 강타","bulwark"],
		["열기 가득 {heavy}","대지 붕괴","collapse"]],[
		["{light} {light} {heavy}","빠른 차지",""],
		["{light} {heavy} {heavy}","연속 분쇄","crush"],
		["차지 중 {dodge}","차지 구르기",""],
		["차지 중 피격","끊기지 않는다",""],
		["{skill}","지진 강타 (장착 시)","quake"]]],
	[[
		["{light} 다섯 번","5연격","d1 d2 d3 d4 d5"],
		["공중 {light} 네 번","공중 난무","a1 a2 a3 a4"],
		["{heavy}","회전 베기","spin"],
		["공중 {heavy}","돌며 떠오르기","spin"],
		["회피 중 {light}","회피 끊고 공격",""],
		["회피 두 번 {light}","교차 베기","cross"],
		["완벽 회피 후 {light}","그림자 베기","shadow"],
		["완벽 패링 후 {light}","역수 연격","flow"]],[
		["{light} {light} {light} {heavy}","긴 회전 베기","spin"],
		["{light} 도중 {jump}","공중 연계","soar"],
		["공중 {light} {heavy}","회전 급강하","plunge"],
		["{skill}","잔상 난무 (장착 시)","flurry"]]],
	[[
		["{light} 누르기","달리며 연사","shot1 shot2 shot3"],
		["{heavy} 탭","빠른 화살","tap"],
		["{heavy} 길게","걸으며 관통 화살","pierce"],
		["공중 {light}","공중 연사","strafe"],
		["공중 {heavy} 길게","반동 사격","sky"],
		["가까이서 {heavy}","활대 차기 (공중 1회)","kick"],
		["회피 중 {light}","백플립 사격","retreat"],
		["회피 후 {heavy}","공중제비 사격","flip"],
		["완벽 회피 후 {light}","느린 시간 연사","focus"],
		["완벽 회피·패링 후 {heavy}","바람 저격","pierce sky"],
		["완벽 패링","자동 반격 화살","snap"],
		["완벽 패링 후 {light}","폭발 화살","boom"]],[
		["{light} 세 번 {heavy}","확산 사격","scatter"],
		["백플립 뒤 {heavy}","착지 강사","snap"],
		["질풍 중 {heavy} 짧게","질주 사격","dart"],
		["질풍 중 공중 {jump}","한 번 더 점프",""],
		["가까이서 쏘기","화살이 더 강하다",""]]],
	[[
		["{light} {light}","2연격","g1 g2"],
		["{heavy} 탭","짧은 베기","tap"],
		["{heavy} 길게","3단계 차지, 끝은 진 베기","slash1 slash2 slash3"],
		["공중 {heavy}","낙하 베기","cleave"],
		["차지 중 {dodge}","몸통 박치기","ram"],
		["완벽 회피 후 {heavy}","즉발 베기","quick"],
		["완벽 패링 후 {heavy}","2단계 차지로 시작",""]],[
		["베기 직후 {heavy}","차지 이어가기",""],
		["이어서 세 번째 진 베기","진 베기·극","apex"],
		["투지 가득 진 베기","각성 진 베기","awake"],
		["진 베기 후 {light}","되베기","backcut"],
		["박치기 후 {heavy}","밀어붙이기",""],
		["{light} {light} {heavy}","올려 베기","rise"]]],
	[[
		["{light} {light} {light}","사슬 채찍","w1 w2 w3"],
		["가까이서 {light} {light}","낫 베기","s1 s2"],
		["공중 {light} {light} {light}","공중 사슬","a1 a2 a3"],
		["{heavy}","사슬 걸기","throw"],
		["건 뒤 {heavy} 탭","날아가 베기","reap"],
		["건 뒤 {heavy} 길게","휘감아 묶고 끌기","yank"],
		["완벽 패링","자동 휘감기","yank"],
		["공중 {heavy}","고정점에 매달리기","throw"],
		["{down}+공중 {heavy}","적에게 사슬 걸기","throw"],
		["회피 후 {light}","물러나며 채찍","recoil"]],[
		["매달려 {light}","놓으며 공중 사슬","a1"],
		["매달려 {jump} / {heavy}","높이 뛰어내리기",""],
		["날아간 뒤 {light}","회전 낫 베기","wheel"],
		["휘감기 중 {light}","사슬 연타","lash"],
		["공중 {light} 세 번 {heavy}","하강 사슬","plumb"]]],
	[[
		["{light} 네 번","4연 펀치","p1 p2 p3 p4"],
		["{heavy} 탭","강펀치","blow"],
		["{heavy} 길게","철권","iron"],
		["공중 {heavy}","내려찍기","dunk"],
		["{dodge}","짧게 파고드는 위빙",""],
		["완벽 회피 후 {light}","위빙 카운터 잽","cjab"],
		["완벽 회피 후 {heavy}","위빙 카운터 강타","cblow"],
		["완벽 패링 후 {light}","카운터 러시","rush"],
		["완벽 패링 후 {heavy}","카운터 승천","ascend"]],[
		["카운터 후 {light}","연속 위빙 러시","flow"],
		["{light} 네 번 {heavy}","마무리 철권","finish"],
		["승천 뒤 공중 {light}","공중 연타","barrage"]]],
	[[
		["{down}+{light}","자세 전환 천 → 지 → 인","plant pole_whirl pole_rise"],
		["{down}+{heavy}","역순 전환 천 → 인 → 지","shield vault slide"],
		["천 {light} 세 번","내려치기 연타","t1 t3 t4"],
		["천 {heavy}","도약 찍기","pole_plunge"],
		["지 {light} 세 번","쓸기 연타","low1 low2 low3"],
		["지 {heavy} 연타","지탱 발차기","v1 v2 v3"],
		["인 {light} 다섯 번","연속 찌르기","jab1 jab2 jab3 jab4 jab5"],
		["인 {heavy} 누르기","회전 방어, 탄 튕기기","ward"],
		["공중 {light}","공중 회전","halo"],
		["공중 {heavy}, 봉 끝 {light}","발뒤꿈치 찍기","heel"],
		["완벽 패링 후 {light} / {heavy}","다리 걸기","trip"]],[
		["두 번 맞힌 뒤 전환","전환기 강화",""],
		["지 → 천","장대 도약, 뒤로 넘기","vault alight"],
		["인 {heavy} 놓기","회전 찌르기","pole_pierce"],
		["발차기 중 {jump}","봉 끝 서기","perch"],
		["봉 끝 {heavy}, 찍기 뒤 {light}","반동 도약","spring"],
		["걸기 뒤 {light} / {heavy}","봉 내려치기","fell"]]],
	[[
		["{light} 네 번","잽 스트레이트 훅 어퍼","e1 e2 e3 e4"],
		["{left}/{right} + {light}","피스톤 대시","jet"],
		["공중 {light}","해머 내려찍기","hammerfall"],
		["회피 후 {light}","슬라이딩 바디블로","bodyblow"],
		["{heavy} 탭","숄더 태클","tackle"],
		["공중 {heavy} 탭","반동 점프, 한 번","rebound"],
		["{heavy} 1단에 놓기","피스톤 펀치, 공짜","piston"],
		["{heavy} 2단에 놓기","충격포, 1칸","cannon"],
		["{heavy} 3단에 놓기","과부하 일격, 2칸","nova"],
		["공중 {heavy} 3단에 놓기","과부하 낙하","crater"],
		["{heavy} 임계에 놓기","임계 방출, 3칸","reactor_blast"]],[
		["임계 직후 놓기","완벽 방출, 더 강하다",""],
		["임계 오래 쥐기","과열, 압력 소실",""],
		["충전 중 {light} → {heavy}","잽 뒤 충전 이어가기",""],
		["충전 중 피격","한 단계 내려간다",""]]]
]
# What fills each weapon's own gauge and what it gives.
const GAUGE = [
	"기: 완벽 패링으로 한 칸씩 쌓이고, 두면 줄어든다. 일섬이 모두 쓴다",
	"열기: 맞힐 때마다 오르고, 가득 차면 강공격이 대지 붕괴가 된다",
	"열기: 맞히거나 완벽 회피로 오르고 맞으면 준다. 찰수록 빨라진다",
	"바람: 움직이며 맞히면 잘 찬다. 가득 차면 질풍, 화살이 탄을 지운다",
	"투지: 맞히면 오른다. 가득 차면 다음 진 베기가 각성한다",
	"회전: 쉬지 않고 맞히면 오르고 멈추면 준다. 찰수록 길고 세다",
	"투기: 맞히기·완벽 회피·완벽 패링으로 오른다. 가득 차면 폭주",
	"흐름: 맞히거나 자세를 바꾸면 찬다. 가득 차면 전환기가 빠르고 세진다",
	"압력: 기본 공격·완벽 회피·완벽 패링으로 찬다. 충전 단계의 연료"
]
const BOSSES = [preload("res://patterns.gd"),preload("res://iella.gd"),preload("res://volkar.gd"),preload("res://orgon.gd"),preload("res://karsha.gd"),preload("res://marionetta.gd"),preload("res://serin.gd"),preload("res://nidgran.gd"),preload("res://astra.gd"),preload("res://shade.gd")]
const BOSS_NAMES = ["녹슨 기사 가론","등불 마녀 이엘라","천둥 짐승 볼카르","태엽 거신 오르곤","사구의 포식자 카르샤","실의 인형사 마리오네타","달그림자 검무희 세린","서리 날개 니드그란","별을 세는 자 아스트라","이름 없는 그림자"]
const LEVEL_NAMES = ["쉬움","보통","어려움","악몽","심연"]
# Set by the camp: the arena then builds its fight from the saved equipment.
static var go := false
static var slot := 0
static var boss := 0
static var level := 1
# Floor of the tower being climbed (0: an ordinary hunt), which of its bosses, and what is carried over from the first.
static var climb := 0
static var stage := 0
static var carry := {}

static func equipped():
	return TYPES[slot].new()

static func enemy():
	if climb: return Tower().enemy(climb,stage)
	return BOSSES[boss].new(BOSSES[boss].LEVELS[level])

static func Tower(): return load("res://tower.gd")

# Points boss and level at the floor's present opponent, so that names, music and mastery follow.
# A place in the camp to open on arrival, picked on the results screen.
static var visit := false

static func enter(n,which=0):
	climb = n
	stage = which
	if not which: carry = {}
	if n:
		var data = Tower().floor_of(n)
		boss = Profile.G.bosses.find(data.bosses[which])
		level = Profile.G.levels.find(data.level)

const Profile = preload("res://profile.gd")
const Links = preload("res://links.gd")

# Read the saved equipment into the next fight.
static func suit_up(f):
	f.outfit(Profile.totals())
	f.gear.research = Profile.lore_share(boss_id())
	build().apply(f)

# The saved tree of this weapon and the worn elements.
static func build():
	var out = preload("res://build.gd").new()
	var m = Profile.data.mastery[Profile.G.weapons.keys()[slot]]
	out.slot = slot
	out.ranks = m.ranks
	out.active = m.active
	out.elements = Profile.data.worn
	if Profile.school(Profile.G.weapons.keys()[slot])>=0: out.school = preload("res://schools.gd").new(Profile.G.weapons.keys()[slot],int(m.school),m.level)
	out.levels = Profile.data.elements
	return out

# The growth each difficulty is balanced around.
static func trained():
	var kit = Profile.G.recommended[level_id()]
	var out = preload("res://build.gd").new()
	out.slot = slot
	out.active = 0
	out.ranks = kit.ranks.map(func(x): return int(x))
	out.elements = kit.elements
	for id in kit.elements: out.levels[id] = int(kit.element_level)
	return out

static func sync():
	slot = Profile.G.weapons.keys().find(Profile.info(Profile.data.equipped.weapon).type)

static func boss_id():
	return Profile.G.bosses[boss]

static func level_id():
	return Profile.G.levels[level]

static func controls(index):
	return named(CONTROLS[index][0])+links(index)

# The links written here, then the plain ones of data/links.json.
static func links(index):
	return named(CONTROLS[index][1]+told(Links.basics(Profile.G.weapons.keys()[index])))

# The school in use and the links it has opened; empty without one.
static func school_links(index):
	var type = Profile.G.weapons.keys()[index]
	var which = Profile.school(type)
	if which<0: return []
	var open = Links.taught(type,which,Profile.data.mastery[type].level)
	return [[Profile.School.D[type][which].name,""]]+named(told(open)) if open else []

static func told(list): return list.map(func(x): return [x.keys,x.say,x.id])

static func named(list):
	return list.map(func(x): return [preload("res://settings.gd").text(x[0]),x[1]])

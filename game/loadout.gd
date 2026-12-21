extends RefCounted

const TYPES = [preload("res://katana.gd"),preload("res://hammer.gd"),preload("res://dual.gd"),preload("res://bow.gd"),preload("res://great.gd"),preload("res://sickle.gd"),preload("res://knuckle.gd"),preload("res://staff.gd"),preload("res://charge.gd")]
const NAMES = ["카타나","대형 망치","쌍검","장궁","대검","사슬낫","너클","곤봉","차지 건틀릿"]
const INFO = ["완벽 패링으로 기를 모아 일섬","차지 중 피해 감소와 강한 그로기","회피와 공중 연격으로 열기 축적","뛰고 돌며 쏘는 바람 사수, 맞으면 아프다","차지를 이어 갈수록 강해지는 한 방","사슬로 날아다니고 묶어 두는 기동전","맞붙어 받아치는 가장 센 주먹","천·지·인을 전환해 흐름을 모으는 봉술","압력으로 K 충전을 단축해 임계에 방출"]
const COMMON = "{left} {right} 이동    {jump} 점프 (두 번)    {dodge} 회피    {parry} 패링    {potion} 물약"
# Keys and name; the last four of each weapon are its chains.
const CONTROLS = [
	[["{light} {light} {light}","3연격"],["{light} {light} {heavy}","올려 베기"],["{heavy} 길게","차지 발도"],["패링 후 {light}","반격 베기"],["{heavy}+{parry}","자동 반격"],
		["회피 후 {light}","섬보"],["공중 {heavy}","추락참"],["{light} {light} {light} {heavy}","잔심 (다음 +30%)"],["완벽 패링 후 {heavy}","역린"]],
	[["{light} {light}","2연격"],["{heavy} 길게","3단계 차지"],["{light} {light} {heavy}","빠른 차지"],["완벽 회피 후 {heavy}","강한 차지"],["열기 가득 {heavy}","대지 붕괴"],["공중 {heavy}","낙하 강타"],
		["회피 후 {light}","올려치기"],["{light} {heavy} {heavy}","연속 분쇄"],["차지 중 {dodge}","차지 구르기"],["완벽 패링 후 {light}","방벽 강타"]],
	[["{light} 다섯 번","5연격"],["{light} {light} {light} {heavy}","긴 회전 베기"],["공중 {light}","4연격"],["공중 {heavy}","떠오르기"],["완벽 회피 후 {light}","그림자 베기"],["회피 중 {light}","회피 끊기"],
		["{light} 도중 {jump}","공중 연계"],["공중 {light} {heavy}","회전 급강하"],["회피 두 번 {light}","교차 베기"],["완벽 패링 후 {light}","역수 연격"]],
	[["{light} 누르기","달리며 연사"],["{heavy} 길게","걸으며 관통 화살"],["공중 {heavy} 길게","반동 사격"],["공중 {light}","공중 연사"],["{light} 세 번 {heavy}","확산 사격"],["질풍 중 {heavy}","질주 사격"],
		["가까이서 {heavy}","활대 차기"],["회피 중 {light} {heavy}","백플립, 착지 강사"],["회피 후 {heavy}","공중제비 사격"],["완벽 회피 후 {light}","느린 시간 연사"],["완벽 패링 후 {light}","폭발 화살"]],
	[["{light} {light}","2연격"],["{heavy} 길게","3단계 차지"],["베기 직후 {heavy}","차지 이어가기"],["차지 중 {dodge}","몸통 박치기"],["공중 {heavy}","낙하 베기"],["완벽 패링 후 {heavy}","2단계 차지"],
		["진 베기 후 {light}","되베기"],["박치기 후 {heavy}","밀어붙이기"],["완벽 회피 후 {heavy}","즉발 베기"],["{light} {light} {heavy}","올려 베기"]],
	[["{light} {light} {light}","사슬 채찍"],["{heavy}","사슬 걸기"],["건 뒤 {heavy}","날아가기"],["건 뒤 {heavy} 길게","휘감기"],["공중 {heavy}","고정점에 매달리기"],["완벽 패링","자동 휘감기"],
		["날아간 뒤 {light}","회전 낫 베기"],["휘감기 중 {light}","사슬 연타"],["공중 {light} 세 번 {heavy}","하강 사슬"],["회피 후 {light}","물러나며 채찍"]],
	[["{light} 네 번","4연 펀치"],["{heavy}","강펀치"],["{heavy} 길게","철권"],["완벽 회피 후 {light} {heavy}","카운터"],["완벽 패링 후 {light}","카운터 러시"],["완벽 패링 후 {heavy}","카운터 승천"],
		["카운터 후 {light}","위빙 러시"],["{light} 네 번 {heavy}","마무리 철권"],["공중 {heavy}","내려찍기"],["승천 후 {light}","공중 연타"]],
	[["{down}+{light}","천 → 지 → 인 → 천"],["{down}+{heavy}","역순 전환"],["천 {light} / {heavy}","내려치기 / 도약 찍기"],["지 {light} / {heavy}","쓸기 / 지탱 3연각"],["인 {light} / {heavy}","5연찌르기 / 회전 방어"],["흐름 가득 {skill}","삼재 연무"],
		["2타 뒤 전환","전환기 피해 1.3배"],["지 → 천","장대 도약"],["발차기 중 {jump}","봉 끝 서기"],["인 {heavy} 놓기","회전 찌르기"]],
	[["{light} 네 번","잽→스트레이트→훅→어퍼"],["{left}/{right} + {light}","피스톤 대시"],["공중 {light}","해머 내려찍기"],["공중 {heavy} 탭","반동 점프 1회"],["회피 후 {light}","슬라이딩 바디블로"],["{heavy} 탭","숄더 태클"],
		["{heavy} 길게","1·2·3단 → 임계"],["{light} 명중·완벽 방어","압력당 −25%"],["충전 중 {light} → {heavy}","0.5초 내 충전 재개"],["임계 0.3초","+20% / 0.6초 후 과열"]]
]
const BOSSES = [preload("res://patterns.gd"),preload("res://iella.gd"),preload("res://volkar.gd"),preload("res://orgon.gd"),preload("res://karsha.gd"),preload("res://marionetta.gd"),preload("res://serin.gd")]
const BOSS_NAMES = ["녹슨 기사 가론","등불 마녀 이엘라","천둥 짐승 볼카르","태엽 거신 오르곤","사구의 포식자 카르샤","실의 인형사 마리오네타","달그림자 검무희 세린"]
const LEVEL_NAMES = ["쉬움","보통","어려움"]
# Set by the camp: the arena then builds its fight from the saved equipment.
static var go := false
static var slot := 0
static var boss := 0
static var level := 1

static func equipped():
	return TYPES[slot].new()

static func enemy():
	return BOSSES[boss].new(BOSSES[boss].LEVELS[level])

const Profile = preload("res://profile.gd")

# Read the saved equipment into the next fight.
static func suit_up(f):
	f.outfit(Profile.totals())
	build().apply(f)

# The saved tree of this weapon and the worn elements.
static func build():
	var out = preload("res://build.gd").new()
	var m = Profile.data.mastery[Profile.G.weapons.keys()[slot]]
	out.slot = slot
	out.ranks = m.ranks
	out.active = m.active
	out.elements = Profile.data.worn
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
	return CONTROLS[index].map(func(x): return [preload("res://settings.gd").text(x[0]),x[1]])

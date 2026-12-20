extends RefCounted

const TYPES = [preload("res://katana.gd"),preload("res://hammer.gd"),preload("res://dual.gd"),preload("res://bow.gd")]
const NAMES = ["카타나","대형 망치","쌍검","장궁"]
const INFO = ["완벽 패링으로 기를 모아 일섬","차지 중 피해 감소와 강한 그로기","회피와 공중 연격으로 열기 축적","이동 연사와 관통 화살, Q 차기"]
const COMMON = "A D 이동    Space 점프 (두 번)    Shift 회피    Q 패링    R 물약"
const CONTROLS = [
	["J J J   3연격","J J K   올려 베기","K 길게   차지 발도, 차지 뒤 L 발도 일섬","L   일섬 (기 1~3 소모)","패링 직후 J   반격 베기      K+Q   자동 반격 자세"],
	["J J   2연격","K 길게   3단계 차지, 피해 감소","J J K / 회피 직후 K   빠른 차지","L   지진 강타      열기 가득 K   대지 붕괴","공중 K   낙하 강타"],
	["J 다섯 번   5연격      공중 J   4연격","J J J K   긴 회전 베기      공중 K   떠오르기","L   잔상 난무 (무적)","회피 직후 J   그림자 베기","회피 중 J   회피를 끊고 공격"],
	["J 누르기   이동 연사","K 길게   관통 화살, 공중은 조준 사격","L   화살비 (마우스 위치)","회피 중 J   후퇴 사격","Q   차며 물러나기, 직후 K 즉시 발사"]
]
const BOSSES = [preload("res://patterns.gd"),preload("res://iella.gd"),preload("res://volkar.gd")]
const BOSS_NAMES = ["녹슨 기사 가론","등불 마녀 이엘라","천둥 짐승 볼카르"]
const LEVEL_NAMES = ["쉬움","보통","어려움"]
static var slot := 0
static var boss := 0
static var level := 1

static func equipped():
	return TYPES[slot].new()

static func enemy():
	return BOSSES[boss].new(BOSSES[boss].LEVELS[level])

# Totals of the gear each difficulty is balanced around: +0, +3, +6 with runes.
static func recommended(difficulty):
	return [{},{"attack":1.18,"defense":1.15,"health":8},{"attack":1.42,"defense":1.34,"health":20}][difficulty]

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
static var slot := 0

static func equipped():
	return TYPES[slot].new()

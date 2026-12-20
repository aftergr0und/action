extends RefCounted

const TYPES = [preload("res://katana.gd"),preload("res://hammer.gd"),preload("res://dual.gd"),preload("res://bow.gd")]
const NAMES = ["카타나","대형 망치","쌍검","장궁"]
const INFO = ["완벽 패링으로 기를 모아 일섬","차지 중 피해 감소와 강한 그로기","회피와 공중 연격으로 열기 축적","이동 연사와 관통 화살, Q 차기"]
static var slot := 0

static func equipped():
	return TYPES[slot].new()

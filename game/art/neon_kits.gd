## Rules §8д.12: which rules a room's walls are dressed by - the ducts' places, the technical floor, the
## vents' path elsewhere, the house (PosterLook's holograms go by it). The neon of §8д.10-14 is gone, §8е
## in its place.
class_name NeonKits
extends RefCounted

const RULE_HOUSE := &"house"
const RULE_DUCTS := &"ducts"
const RULE_TECH := &"tech"
const RULE_VENT_PATH := &"vent_path"


## Which of the rules of §8д.12 a room goes by: the ducts' places, the technical
## floor, the vents' path elsewhere, the house (the flats, the stairs, a rest).
static func rule_of(layout: RoomLayout) -> StringName:
	if layout.themes.has(&"vent"):
		return RULE_DUCTS
	if layout.themes.has(&"tech"):
		return RULE_TECH
	if layout.path == Tiers.VENT:
		return RULE_VENT_PATH
	return RULE_HOUSE

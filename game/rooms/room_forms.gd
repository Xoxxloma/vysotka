## The registry of the forms a room is made of (§8а, §8с.4): each family of forms one row - its ids, its maker, its
## own look - and its fight forms in FIGHT_IDS or OWN_FIGHT_IDS. make() gives the layout of a form before its passport
## and dress; RoomTemplates dresses it as its tier's place. No family names another or this registry.
class_name RoomForms
extends RefCounted

## Tier 1's own forms, the crowding's small rooms (§8ям.7) and the wide straight corridors of tiers 1 and 2.
const HOUSE := preload("res://rooms/house_forms.gd")
const SMALL_ROOMS := preload("res://rooms/small_rooms.gd")
const WIDE_CORRIDORS := preload("res://rooms/wide_corridors.gd")
## The Conductor's stage with its theatre round it.
const BOSS_STAGE := preload("res://rooms/boss_stage_rooms.gd")
## The long corridor's form (CorridorTemplate lays its own walls, ways in and hazards).
const CORRIDOR: Array[StringName] = [CorridorTemplate.ID]
## The house's rooms with a lift shaft, the ones fights are held in: every tier's dress takes them.
const FIGHT_IDS: Array[StringName] = HOUSE.FIGHT_IDS + CORRIDOR + PlaceRooms.IDS + SMALL_ROOMS.IDS + WIDE_CORRIDORS.IDS
## The tiers' own forms fights are held in (their places only: t2_/t3_/t4_ and the form).
const OWN_FIGHT_IDS: Array[StringName] = WorkshopRooms.IDS + OfficeRooms.IDS + PalaceRooms.IDS
## The auditorium's own look (RoomLayout.look: its stage, curtain and hall).
const AUDITORIUM_LOOK := "res://art/auditorium_look.gd"
## The Conductor's stage's own look (its curtain, boxes, podium, footlights and hall).
const BOSS_STAGE_LOOK := "res://art/boss_stage_look.gd"

## Families added at run time (add(): a test's own form), taken out by remove() - each a row of _families(), and
## whether its forms are fight forms.
static var _registered: Array[Array] = []


## The families: [their forms' ids, the maker (form, mirrored) -> RoomLayout, their look ("" none)].
static func _families() -> Array[Array]:
	var out: Array[Array] = [
		[HOUSE.IDS, HOUSE.make, ""],
		[CORRIDOR, func(_form: StringName, mirrored: bool) -> RoomLayout: return CorridorTemplate.make(mirrored), ""],
		[PlaceRooms.IDS + [PlaceRooms.BOSS], PlaceRooms.make, ""],
		[SMALL_ROOMS.IDS, SMALL_ROOMS.make, ""],
		[WIDE_CORRIDORS.IDS, WIDE_CORRIDORS.make, ""],
		[CapitalRooms.IDS, CapitalRooms.make, ""],
		[WorkshopRooms.IDS, WorkshopRooms.make, ""],
		[OfficeRooms.IDS + [OfficeRooms.BOSS_HALL], OfficeRooms.make, ""],
		[PalaceRooms.IDS, PalaceRooms.make, AUDITORIUM_LOOK],
		[[PalaceRooms.BOSS_STAGE], BOSS_STAGE.make, BOSS_STAGE_LOOK],
	]
	out.append_array(_registered)
	return out


## The family row of form `form`; [] for an unknown one.
static func _family_of(form: StringName) -> Array:
	for family: Array in _families():
		if (family[0] as Array).has(form):
			return family
	return []


## A room fights are held in (FIGHT_IDS, OWN_FIGHT_IDS; a tier's place by its form).
static func is_fight_id(id: StringName) -> bool:
	var form := PlaceKit.form_of(id)
	if FIGHT_IDS.has(form) or OWN_FIGHT_IDS.has(form):
		return true
	for family: Array in _registered:
		if family[3] and (family[0] as Array).has(form):
			return true
	return false


## Adds the family of `forms` for this run of the game: `maker` (form, mirrored) -> RoomLayout, its own `look` ("" none),
## `fight` - fights are held in them. Forms no row has yet.
static func add(forms: Array[StringName], maker: Callable, look: String, fight: bool) -> void:
	_registered.append([forms, maker, look, fight])


## Takes out the family add() gave `forms`.
static func remove(forms: Array[StringName]) -> void:
	for index in range(_registered.size() - 1, -1, -1):
		if _registered[index][0] == forms:
			_registered.remove_at(index)


## The layout of form `form` before its passport and dress, `mirrored` flipped; an unknown form: the open room's.
static func make(form: StringName, mirrored: bool) -> RoomLayout:
	var family := _family_of(form)
	if family.is_empty():
		push_error("unknown room template `%s`" % form)
		return make(&"open", mirrored)
	return (family[1] as Callable).call(form, mirrored)


## The path of the own look of form `form`'s rooms (RoomLayout.look); "" - the place's own look alone.
static func look_of(form: StringName) -> String:
	var family := _family_of(form)
	if family.is_empty():
		return ""
	var look: String = family[2]
	return look

## The dress of a tier's places (docs/engineering.md §14 П4): what its rooms wear in place of the house's own - the
## floor, the doors, the hazards, the light, the background (a classic hall's walls, the flats' cut, the lifts, the
## fences). A tier's own script extends it, TierDef.dress names it by path (as Decree's scripts are named); this base
## is the house's own, tier 1's. The look and the room's pieces ask of(layout) and never the tier by its id.
class_name TierDress
extends RefCounted

## A classic hall's wall by its parts: the wall itself, its dado, its frieze's face, its rail.
enum HallPart { WALL, DADO, FRIEZE, RAIL }


## A tier's own door on the wall, frame and all.
class WayDoor:
	extends RefCounted

	var model: String
	var size: Vector3
	## So much of its height is under the floor.
	var sunk: float

	func _init(p_model: String, p_size: Vector3, p_sunk: float = 0.0) -> void:
		model = p_model
		size = p_size
		sunk = p_sunk


## The dresses made, by script path ("" the base): one each.
static var _made: Dictionary[String, TierDress] = {}


## The dress of `layout`'s place (RoomLayout.dress: its tier's, set by the rooms' registry; the base without one).
static func of(layout: RoomLayout) -> TierDress:
	var path := layout.dress if layout != null else ""
	if not _made.has(path):
		_made[path] = TierDress.new() if path.is_empty() else (load(path) as GDScript).new() as TierDress
	return _made[path]


# --- the floor ---------------------------------------------------------------

## Rules §8ял.9: `layout`'s floor kept in order - no mess, rubble as containers, kits' spills swapped, holes as clean
## openings (WorkshopFloor).
func floor_in_order(_layout: RoomLayout) -> bool:
	return false


# --- the background ----------------------------------------------------------

## The paint of `part` of a classic hall's wall (ClassicHall); null - the house's own.
func hall_paint(_part: HallPart) -> StandardMaterial3D:
	return null


## The flats' cut (FlatsLook, §8я): tier 2's store bays in place of the flats' themes.
func cut_store() -> bool:
	return false


## The one theme of every flat of its cut (its name, the flat's mark); &"" - the flats' own themes.
func cut_theme() -> StringName:
	return &""


## The one theme's kits: [the main ones, the side ones]; its floor (a PlaceLook surface); its lamp over `own`.
func cut_kits() -> Array:
	return []


func cut_floor() -> String:
	return ""


func cut_lamp(own: Color) -> Color:
	return own


## Its freight lifts carry the workshops' loads (FreightLift: parts, a meat proxy), not the flats'.
func lift_works() -> bool:
	return false


## Its own lift in the shaft's place - the edge, the landing, the cabin (LiftLook); null - the house's freight lift.
## A shaft with no railings (the ways behind the walls: no lift runs there) has its edge alone, else a torn hole.
func lift_look() -> LiftLook:
	return null


## A collapse's edge gets the fence and its rebar (CollapseFence); not where the edge is a trench.
func fences_collapse() -> bool:
	return true


## Its kits take the «modernising» overlays (Overlays, tier2.md §5).
func takes_overlays() -> bool:
	return false


# --- the place itself --------------------------------------------------------

## The paint of its walls where the room is no classic hall (RoomLook.wall_material_of); null - the house's.
func wall() -> StandardMaterial3D:
	return null


## The floor of `layout` (RoomLook.floor_material, in its floor_tint); null - its surface's.
func floor_of(_layout: RoomLayout) -> StandardMaterial3D:
	return null


## Its own look of obstacle `index` of `layout` (a column, a duct, the mains) under `holder`, in the room's
## coordinates; the grey block hidden, its body as ever. False, nothing added - the house's.
func build_obstacle(_holder: Node3D, _layout: RoomLayout, _index: int) -> bool:
	return false


## Its things of the walls and the floor with no body, under `look` once the room is dressed.
func furnish(_look: Node3D, _layout: RoomLayout) -> void:
	pass


# --- its sound ---------------------------------------------------------------

## The loop heard in its rooms (MoreSfx's ambience, an id); &"" - the house's by the room's path (HeroWorldSounds).
func ambience() -> StringName:
	return &""


# --- the light ---------------------------------------------------------------

## Its light in `look` after the house's lamps are up (RoomLook.dress).
func light(_look: Node3D, _geometry: Node3D, _layout: RoomLayout) -> void:
	pass


# --- the doors ---------------------------------------------------------------

## A door of its own on `door` (an exit door, RoomLayout.EXIT_DOOR); false, nothing added - the house's.
func dress_exit_door(_door: Door) -> bool:
	return false


## A door of its own on `door` where the way out is a duct's grate (RoomLayout.EXIT_GRATE); false - the grate.
func dress_exit_grate(_door: Door) -> bool:
	return false


## Its own opening of a way in of `kind` (RoomLayout.ENTRY_*) of `size`: its foot at 0, its back on the wall, +Z
## into the room, under EntryPoint.GLOW_OUT deep; null - the house's (a door: way_door).
func way_look(_kind: StringName, _size: Vector2) -> Node3D:
	return null


## Its ways in from the world are clean (EntryPoint.shop: no worn iron).
func clean_ways_in() -> bool:
	return false


## A way in from the world may be a refuse chute's hatch in the wall (RoomLayout.ENTRY_CHUTE); false - a door in
## its place (EntryPoints.chutes_to_doors).
func takes_chutes() -> bool:
	return true


## The door its enemies come in by (RoomLayout.ENTRY_DOOR); null - the house's or the workshops'.
func way_door() -> WayDoor:
	return null


# --- the hazards -------------------------------------------------------------

## The model a hazard of `kind` (RoomLayout.HAZARD_*) wears here; "" - its kind's own.
func hazard_model(_kind: StringName) -> String:
	return ""


## [size, lift] of a hazard's `model` of its own (hazard_model's); [] - none of its own.
func hazard_look(_model: String) -> Array:
	return []


## The body of its own `model` with no file of its own (Godot's boxes) at `size`; null - none (a file, or not its own).
func hazard_stand_in(_model: String, _size: Vector3) -> Node3D:
	return null


## Its own on a hazard just made (`hazard`: the EnvTarget, its model_override set).
func dress_hazard(_hazard: Node3D) -> void:
	pass


## The surroundings laid in its rooms may be chute hatches (EnvSpots); false - each gives way to a thing on the wall.
func takes_hatches() -> bool:
	return true


## Its drops are clean openings where the edge has not fallen (§8ял.9 as the workshops' floor).
func clean_drops() -> bool:
	return false

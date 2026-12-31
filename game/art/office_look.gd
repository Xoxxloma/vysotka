## The dress of tier 3's places, the Institution (TierDress; docs/levels/tier3.md §2): the flats' cut its offices -
## desks, cabinets, servers on parquet under an even cold white; its hazards in the office's models (office_hazards.gd).
## No class_name: TierDef.OFFICE_DRESS.
extends TierDress

const HAZARDS := preload("res://rooms/office_hazards.gd")
## Its lift for people: stone, dull brass, dark wood.
const LIFT := preload("res://art/office_lift.gd")
## tier3.md §2 «кабинеты за стеклом»: the cut's offices (Offices' kits), no kitchen.
const CUT_THEME := &"office"
const CUT_KITS: Array = [["office_desk_triple", "office_servers", "office_cabinets"], ["office_cabinets", "office_bench"]]
const CUT_FLOOR := "parquet"

var _lift: LiftLook = LIFT.new()


## An empty institution at night.
func ambience() -> StringName:
	return &"amb_office_loop"


func cut_theme() -> StringName:
	return CUT_THEME


func cut_kits() -> Array:
	return CUT_KITS


func cut_floor() -> String:
	return CUT_FLOOR


## The offices' cold white (Offices.LAMP_COLOR).
func cut_lamp(_own: Color) -> Color:
	return PlaceLook.LAMP_COLORS[Offices.LAMP_COLOR]


func lift_look() -> LiftLook:
	return _lift


## A chute hatch in the corridor's floor is foreign to it (tier3.md).
func takes_hatches() -> bool:
	return false


func takes_chutes() -> bool:
	return false


func hazard_model(kind: StringName) -> String:
	return HAZARDS.model_of(kind)

func hazard_look(model: String) -> Array:
	return HAZARDS.look_of(model)


func hazard_stand_in(model: String, size: Vector3) -> Node3D:
	return HAZARDS.stand_in(model, size)

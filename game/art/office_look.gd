## The dress of tier 3's places, the Institution (TierDress; docs/levels/tier3.md §2): the flats' cut its offices -
## desks, cabinets, servers on parquet under an even cold white; its hazards in the office's models (office_hazards.gd).
## No class_name: TierDef.OFFICE_DRESS.
extends TierDress

const HAZARDS := preload("res://rooms/office_hazards.gd")
## tier3.md §2 «кабинеты за стеклом»: the cut's offices (Offices' kits), no kitchen.
const CUT_THEME := &"office"
const CUT_KITS: Array = [["office_desk_triple", "office_servers", "office_cabinets"], ["office_cabinets", "office_bench"]]
const CUT_FLOOR := "parquet"


func cut_theme() -> StringName:
	return CUT_THEME


func cut_kits() -> Array:
	return CUT_KITS


func cut_floor() -> String:
	return CUT_FLOOR


## The offices' cold white (Offices.LAMP_COLOR).
func cut_lamp(_own: Color) -> Color:
	return PlaceLook.LAMP_COLORS[Offices.LAMP_COLOR]


func hazard_model(kind: StringName) -> String:
	return HAZARDS.model_of(kind)

func hazard_look(model: String) -> Array:
	return HAZARDS.look_of(model)


func hazard_stand_in(model: String, size: Vector3) -> Node3D:
	return HAZARDS.stand_in(model, size)

## A decree's signs as the room and the interface show them (rules §8ям.2-3): its name on the strings' table, its
## sign's picture and the Housekeeper's amber. Below the run: the doors paint them, Decree (run/decree.gd) and the
## HUD read them too. No class_name: preload("res://rooms/decree_look.gd").
extends RefCounted

## §8ям.2-3: the Housekeeper's amber - the signs, the plate, the mark; never red.
const AMBER := NeonLook.AMBER
## §8ям.3: the strings' key of the plate's name.
const NAME_KEY := "DECREE_%s_NAME"
## §8ям.2: the signs (tools/art/decree_icons.py: white lines, tinted AMBER) -
## <id>.png for the door, <id>_small.png (a thicker line) for the HUD.
const ICON_PATH := "res://art/ui/decrees/%s%s.png"


## The part of the strings' keys: CAPITAL, CROWDING and so on.
static func key_part(decree: StringName) -> String:
	return String(decree).to_upper()


static func name_key(decree: StringName) -> StringName:
	return StringName(NAME_KEY % key_part(decree))


## The plate's name of `decree` (§8ям.3).
static func name_of(decree: StringName) -> String:
	return Strings.of(name_key(decree))


## §8ям.2: the sign of `decree` (white, to be tinted AMBER); `small` the HUD's.
## Null with none.
static func icon(decree: StringName, small: bool = false) -> Texture2D:
	var path := ICON_PATH % [String(decree), "_small" if small else ""]
	return load(path) as Texture2D if decree != &"" and ResourceLoader.exists(path) else null

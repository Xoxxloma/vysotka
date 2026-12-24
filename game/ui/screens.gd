## The interface's registry of screens (docs/engineering.md §14 П11): an Offer's kind -> the script of the screen that
## shows it (an OfferScreen), one row a screen; a new kind's row given at run time (give, as ModuleDb.give). RunOverlay
## makes them (kinds, path_of) as it is made and opens each by its offer. No class_name: preload("res://ui/screens.gd").
extends RefCounted

const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const CLIMB_OFFER := preload("res://run/director/climb_offer.gd")
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")

const TABLE: Dictionary[StringName, String] = {
	CARD_OFFER.KIND: "res://ui/card_choice_screen.gd",
	CHAMBER_OFFER.KIND: "res://ui/chamber_choice_screen.gd",
	REORDER_OFFER.KIND: "res://ui/chamber_reorder_screen.gd",
	EVENT_OFFER.KIND: "res://ui/event_choice_screen.gd",
	ALLY_OFFER.KIND: "res://ui/perk_shop_screen.gd",
	NOTE_OFFER.KIND: "res://ui/note_reader.gd",
	CLIMB_OFFER.KIND: "res://ui/before_climb_screen.gd",
	INSTALL_OFFER.KIND: "res://ui/module_choice_screen.gd",
	SWAP_OFFER.KIND: "res://ui/upgrade_swap_screen.gd",
	REST_OFFER.KIND: "res://ui/rest_choice_screen.gd",
}

## The rows given at run time (give): kind -> its screen's script.
static var _given_registry: Dictionary[StringName, String] = {}


## Every row's kind: TABLE's, then the given ones.
static func kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(TABLE.keys() + _given_registry.keys())
	return out


## The script of the screen of `kind`'s offers; "" for a kind with no row.
static func path_of(kind: StringName) -> String:
	return TABLE.get(kind, _given_registry.get(kind, ""))


## The extension point of a new screen (docs/engineering.md §14 П11): offers of `kind` shown from now on by the screen
## of the script at `path` (an OfferScreen's), in the overlays made after it; take gives it back. False (an error
## said, nothing given) for a kind known already, or a path that is no OfferScreen's script.
static func give(kind: StringName, path: String) -> bool:
	var script := load(path) as GDScript if ResourceLoader.exists(path) else null
	var known := path_of(kind) != ""
	if kind == &"" or known or script == null or not _is_screen(script):
		push_error("screens.give %s: %s" % [kind, "known" if known else "no OfferScreen at %s" % path])
		return false
	_given_registry[kind] = path
	return true


static func take(kind: StringName) -> void:
	_given_registry.erase(kind)


static func _is_screen(script: GDScript) -> bool:
	var base: Script = script
	while base != null:
		if base == OfferScreen:
			return true
		base = base.get_base_script()
	return false

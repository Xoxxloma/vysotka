## The kinds of a card on offer (§8щ): an upgrade, an active chamber, a passive one, an elite's
## trophy. The run's offers name them, the cards' screens draw each its own frame (CardFrame).
class_name CardKind
extends RefCounted

const UPGRADE := &"upgrade"
const ACTIVE := &"active"
const PASSIVE := &"passive"
const ELITE := &"elite"
const KINDS: Array[StringName] = [UPGRADE, ACTIVE, PASSIVE, ELITE]
## The cards' pictures: an upgrade's poster, a chamber's icon (its small file for a small place) - the
## screens draw them, a find's hologram shows them.
const POSTER_DIR := "res://art/ui/posters/"
const ICON_DIR := "res://art/ui/chambers/"
const ICON_SMALL_SUFFIX := "_small"


static func poster_path(id: StringName) -> String:
	return POSTER_DIR + String(id) + ".jpg"


static func icon_path(id: StringName, small: bool = false) -> String:
	return ICON_DIR + String(id) + (ICON_SMALL_SUFFIX if small else "") + ".png"


## True when module `id` has its icon's file (a module of the old drum, a trophy have none).
static func has_icon(id: StringName) -> bool:
	return id != &"" and ResourceLoader.exists(icon_path(id))

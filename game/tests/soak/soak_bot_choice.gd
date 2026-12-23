## Soak bot, its choices: the door it takes, the cards of an upgrade and an augmentation (by the run's
## style), the answer to a module's install.
extends "res://tests/soak/soak_bot_audit.gd"

const SOAK_STYLES := preload("res://tests/soak/soak_styles.gd")
const CHAMBERS := 6
## Rules §8б.13: the upgrades the bot took (the first card each time).
var _upgrades_taken: int = 0
var _style: StringName = &""
## Rules §8б.7: the containers of augmentations it opened.
var _augments_taken: int = 0
## Rules §8б.13: the choice of an upgrade - the first card; §8б.7-9: an augmentation - the first card into its
## first chamber (§8яф.2: a trophy into its slot, no chamber). Both by the run's style, if any.
func _take_cards(director: RunDirector) -> void:
	var offered := SOAK_STYLES.by_style(director.services.rewards.offered_upgrades(), _style)
	if not offered.is_empty():
		director.services.rewards.take_upgrade(offered[0])
		_upgrades_taken += 1
	var augments := SOAK_STYLES.by_style(director.services.rewards.offered_augments(), _style)
	if not augments.is_empty():
		var chambers := director.services.rewards.augment_chambers(augments[0])
		if (chambers.is_empty() and not ModuleDb.is_trophy(augments[0])) or not director.services.rewards.take_augment(augments[0], chambers[0] if not chambers.is_empty() else -1):
			# The storekeeper's exchange has no «В ЛОМ» (task 30.1): declined.
			if not director.services.rewards.scrap_augments():
				director.services.rewards.leave_augments()
		_augments_taken += 1


## The rest on even seeds, the fight on odd ones; otherwise the door there is.
func _pick_door(arena: Arena, run_seed: int) -> Door:
	var wanted := Door.KIND_REST if run_seed % 2 == 0 else Door.KIND_FIGHT
	var any: Door = null
	for door in arena.get_doors():
		if not door.is_open():
			continue
		if door.kind == wanted:
			return door
		if any == null:
			any = door
	return any


## The install screen, answered through the director: the first empty chamber,
## and when there is none the module goes to scrap.
func _answer_install(director: RunDirector, drum: DrumController) -> void:
	var id := director.offered_module()
	if drum != null:
		for chamber in CHAMBERS:
			if drum.drum.module_at(chamber) == ModuleDb.NONE and drum.can_install(chamber, id):
				if director.install(chamber):
					return
	director.scrap()

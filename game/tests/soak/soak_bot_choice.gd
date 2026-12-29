## Soak bot, its choices: the door it takes, the cards of an upgrade and an augmentation (by the run's
## style), the answer to a module's install.
extends "res://tests/soak/soak_bot_audit.gd"

const SOAK_STYLES := preload("res://tests/soak/soak_styles.gd")
## The offers it answers by (П11): a module's install, an augmentation's circle, a resident's deals.
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")
const CHAMBERS := 6
## Rules §8б.13: the upgrades the bot took (the first card each time).
var _upgrades_taken: int = 0
var _style: StringName = &""
## Rules §8б.7: the containers of augmentations it opened.
var _augments_taken: int = 0
## The run's offers as they came (the run's one signal, offer_due), the latest of each kind.
var _offers: Dictionary[StringName, Offer] = {}


## A run's offers heard from its start (its one signal), none kept from the run before.
func _listen_to_offers(director: RunDirector) -> void:
	_offers.clear()
	director.offer_due.connect(_on_offer_due)


## An offer of the run: kept to be answered in the bot's next tick, as a player answers its screen.
func _on_offer_due(offer: Offer) -> void:
	_offers[offer.kind] = offer


## The latest offer of `kind` not answered yet; null with none.
func _open_offer(kind: StringName) -> Offer:
	var offer: Offer = _offers.get(kind)
	return offer if offer != null and not offer.answered() else null
## Rules §8б.13: the choice of an upgrade - the first card; §8б.7-9: an augmentation - the first card into its
## first chamber (§8яф.2: a trophy into its slot, a held one's level: no chamber). Both by the run's style, if any.
func _take_cards(director: RunDirector) -> void:
	var offered := SOAK_STYLES.by_style(director.services.rewards.offered_upgrades(), _style)
	if not offered.is_empty():
		director.services.rewards.take_upgrade(offered[0])
		_upgrades_taken += 1
	var augments := SOAK_STYLES.by_style(director.services.rewards.offered_augments(), _style)
	if not augments.is_empty():
		var chambers := director.services.rewards.augment_chambers(augments[0])
		if not director.services.rewards.take_augment(augments[0], chambers[0] if not chambers.is_empty() else -1):
			# The storekeeper's exchange has no «В ЛОМ» (task 30.1): declined.
			if not director.services.rewards.scrap_augments():
				director.services.rewards.leave_augments()
		_augments_taken += 1


## The rest on even seeds, the fight on odd ones; otherwise the door there is, one held by a reward too (§8б.13а: a
## reward out of reach lets the bot out as it comes up).
func _pick_door(arena: Arena, run_seed: int) -> Door:
	var wanted := Door.KIND_REST if run_seed % 2 == 0 else Door.KIND_FIGHT
	var any: Door = null
	for door in arena.get_doors():
		if not door.is_open() and not door.is_held():
			continue
		if door.kind == wanted:
			return door
		if any == null:
			any = door
	return any


## A module's install answered by its offer: the first empty chamber, and when there is none the module goes to scrap;
## the run's chamber (rules §8яяг) - by its seed. The circle of a carried module has no scrap (§8б.17): that one by the
## install's service, past the screen.
func _answer_install(director: RunDirector, drum: DrumController) -> void:
	var install := _open_offer(INSTALL_OFFER.KIND) as INSTALL_OFFER
	var circle := _open_offer(CHAMBER_OFFER.KIND) as CHAMBER_OFFER
	var id := ModuleDb.NONE
	if director.services.talks.start_pick_open:
		var chambers := ModuleDb.start_chambers()
		director.install_carried(chambers[director.run.run_seed % chambers.size()], 0)
		return
	if install != null and not install.modules.is_empty():
		id = install.modules[0]
	elif circle != null:
		id = circle.module
	if drum != null and id != ModuleDb.NONE:
		for chamber in CHAMBERS:
			if drum.drum.module_at(chamber) == ModuleDb.NONE and drum.can_install(chamber, id):
				if (install != null and install.install(id, chamber)) or (install == null and circle.put_in(chamber)):
					return
	if install != null:
		install.scrap()
	else:
		director.install_carried(&"", 0)


## A resident's deals open (§8ш.2): «Уйти» on their offer - the bot takes no deal. True when it answered one.
func _leave_deals() -> bool:
	var deals := _open_offer(EVENT_OFFER.KIND) as EVENT_OFFER
	return deals != null and deals.choose(ResidentEvents.LEAVE)

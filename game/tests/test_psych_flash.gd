## A card of the psychosis' style, new to the run, flashes one clean place of the drum: the run's chamber first, then the
## passives in the hammer's order; with none clean nothing. Its card says which one before, a caption after; a level up,
## a crossing of the style and a card of another flash nothing.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const RUN_SEED := 1384

var _scene: MAIN
var _captions: Array[String] = []


func cleanup() -> void:
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	if is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Upgrades.clear()
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


## The game's scene in a run's first room, `passives` of its chamber's own in the drum, a gap before the second.
func _start(passives: int) -> Array[StringName]:
	MAIN.pending_seed = RUN_SEED
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(4)
	var ids: Array[StringName] = []
	for index in passives:
		var id := AugmentDraw.fresh(_drum())[0]
		_scene.drum.install(index * 2, id)
		ids.append(id)
	Events.caption_requested.connect(_on_caption)
	return ids


func _drum() -> Drum:
	return _scene.drum.drum


## Card `id` taken out of a choice of the run.
func _take(id: StringName) -> void:
	var rewards := _scene.director.services.rewards
	rewards.open_upgrade_choice([id] as Array[StringName])
	check(rewards.take_upgrade(id), "control: «%s» taken" % id)


## How many flashed takings the chamber and each of `ids` have.
func _flashed(ids: Array[StringName]) -> Array:
	return [_drum().flashed_of(_drum().own_chamber())] + ids.map(_drum().flashed_of)


## The note card `id` of a choice of the run has now.
func _note(id: StringName) -> String:
	var ids: Array[StringName] = [id]
	return str(REWARD_CARDS.upgrades(_scene.director.run, _drum(), ids, 0).cards[0].get("note", ""))


func _flashes(id: StringName) -> String:
	return Strings.of(&"CARD_NOTE_FLASH") % ModuleDb.get_def(id).title


func test_each_card_flashes_the_next_clean_place() -> bool:
	var ids := await _start(2)
	var own := _drum().own_chamber()
	var changed: Array[int] = []
	var heard := func() -> void: changed.append(_drum().flashed_total())
	Events.drum_changed.connect(heard)
	check_eq(_note(&"n7"), _flashes(own), "the card says the run's chamber")
	check_eq(_flashed(ids), [0, 0, 0], "saying flashes nothing")
	_take(&"n7")
	check_eq(_flashed(ids), [1, 0, 0], "the first card - the chamber")
	check_eq(_note(&"nobrakes"), _flashes(ids[0]), "the next one says the first passive")
	_take(&"nobrakes")
	check_eq(_flashed(ids), [1, 1, 0], "the second - the first passive")
	_take(&"sweep")
	check_eq(_flashed(ids), [1, 1, 1], "the third - the next one, over the empty place")
	check_eq(changed, [1, 2, 3] as Array[int], "each told to those who show the drum")
	check_eq(_note(&"numb"), "", "none clean: no note")
	_take(&"numb")
	check_eq(_flashed(ids), [1, 1, 1], "nor anything flashed")
	Events.drum_changed.disconnect(heard)
	check(_scene.drum.flash_price() > 0.0 and not _drum().has_overclocked(), "the drum's own flashing: a price a shot, nothing overclocked")
	return true


## A place taken flashed out of the drum's own choice is not clean: the card goes past it.
func test_a_flashed_place_is_passed_over() -> bool:
	var ids := await _start(1)
	_drum().flash(_drum().own_chamber())
	check_eq(_note(&"n7"), _flashes(ids[0]), "the card says the clean one")
	_take(&"n7")
	check_eq(_flashed(ids), [1, 1], "and flashes it")
	return true


func test_what_flashes_nothing() -> bool:
	var ids := await _start(1)
	var run := _scene.director.run
	run.level = 2  # On the first tier a card taken comes no more.
	_take(&"n7")
	check_eq(_flashed(ids), [1, 0], "control: the card new to the run")
	check_eq(_note(&"n7"), "", "a level up says nothing")
	_take(&"n7")
	check_eq(run.card_level(&"n7"), 2, "control: a level up")
	_scene.director.grant_upgrade(&"n7")
	for id: StringName in [&"karepin", &"overheat"]:
		check_eq(_note(id), "", "«%s» says nothing" % id)
		_take(id)
	var trophy := ModuleDb.trophies_of_tier(1)[0]
	check(_drum().take_trophy(trophy) >= 0, "control: a trophy in the drum")
	check_eq(_flashed(ids), [1, 0], "a level up, a card of another style, a crossing: nothing")
	_scene.director.grant_upgrade(&"nobrakes")
	check_eq(_flashed(ids), [1, 1], "a card given with no choice flashes as one taken")
	check_eq(_note(&"sweep"), "", "a trophy is no place to flash")
	return true


func test_the_caption_after() -> bool:
	await _start(0)
	_take(&"n7")
	await seconds(Events.CAPTION_SEC + 0.2)
	var said := Strings.of(&"RUN_CAPTION_FLASHED") % ModuleDb.get_def(_drum().own_chamber()).title
	check(_captions.find(said) > 0, "after the card's own caption: %s" % [_captions])
	return true

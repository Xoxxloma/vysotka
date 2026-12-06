## Rules §8т.8 (task 21, the author, 6 December): the fixer's zone jams the drum.
## While the hero stands in its field (after its warning): no recharge - neither
## by the time nor by the fists; a shot a misfire (the strike uncharged, the
## charge spent, «ОСЕЧКА · помехи»; the cursed chamber too, no psychosis); out of
## the field the recharge goes on where it stood; the warning jams nothing; only
## the fixer touches the drum. Seen: the drum's circle grey, «ПОМЕХИ» in it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_fixer_jam"
const COOLDOWN := 6.0

var _player: Player
var _controller: DrumController
var _captions: Array[String] = []
var _modules: Array[StringName] = []


func cleanup() -> void:
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	FixerZone.reset()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0], [&"drum/cooldown", COOLDOWN]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, &"chain")
	_captions.clear()
	_modules.clear()
	Events.caption_requested.connect(_on_caption)
	_controller.module_cast.connect(func(id: StringName) -> void: _modules.append(id))


func _zone() -> FixerZone:
	var zone := FixerZone.make(_player.global_position)
	add_node(zone)
	return zone


func test_the_field_jams_the_drum_the_warning_does_not() -> bool:
	_stage()
	check(_controller.is_ready(), "control: the drum ready")
	check(not _controller.is_jammed(), "control: no zone, no jam")
	var zone := _zone()
	await physics_frames(2)
	check(zone.is_warning() and not _controller.is_jammed(), "§8т.8 the warning jams nothing")
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.2)
	check(zone.is_field() and _controller.is_jammed(), "§8т.8 the field jams it")
	# A shot: a misfire, the charge spent.
	var out := _controller.strike_shot()
	check_eq(out["outcome"], DrumController.STRIKE_MISFIRE, "§8т.8 a shot in the field: a misfire")
	check(_modules.is_empty(), "no module fired")
	check(_captions.has(Strings.of(DrumController.CAPTION_MISFIRE) % Strings.of(DrumController.CAPTION_JAMMED)), "«ОСЕЧКА · помехи»: %s" % [_captions])
	var left := _controller.cooldown_left()
	check(left > 0.0, "§8т.8 the charge spent: the cooldown begun")
	# No recharge: neither the time nor the fists.
	_controller.advance(1.0)
	check_near(_controller.cooldown_left(), left, "§8т.8 the time recharges nothing", 0.001)
	check_eq(_controller.charge_by_fists(3), 0.0, "§8т.8 nor the fists")
	check_near(_controller.cooldown_left(), left, "the cooldown where it stood", 0.001)
	# Out of the field: on where it stood.
	zone.cancel()
	await physics_frames(2)
	check(not _controller.is_jammed(), "control: out of it")
	# The drum's own frames went on as it waited: from where it stood, not from the full.
	var resumed := _controller.cooldown_left()
	check(resumed <= left and resumed > left - 0.2, "§8т.8 out of the field: on from where it stood: %.3f of %.3f" % [resumed, left])
	_controller.advance(1.0)
	check_near(_controller.cooldown_left(), resumed - 1.0, "and the recharge goes on", 0.001)
	return true


func test_the_cursed_chamber_misfires_too_no_psychosis() -> bool:
	_stage()
	var zone := _zone()
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.2)
	check(_controller.is_jammed(), "control: jammed")
	var drum := _controller.drum
	drum.sealed = false
	drum.glitch_loaded = true
	drum.hammer = drum.black_chamber()
	var psychosis := _controller.psychosis_total()
	var out := _controller.strike_shot()
	check_eq(out["outcome"], DrumController.STRIKE_MISFIRE, "§8т.8 the cursed chamber misfires too")
	check_near(_controller.psychosis_total(), psychosis, "no psychosis from it", 0.001)
	check(drum.glitch_loaded, "its glitch still loaded")
	zone.cancel()
	return true


func test_only_the_fixer_touches_the_drum() -> bool:
	_stage()
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = _player.global_position + Vector3(1.0, 0.0, 0.0)
	add_node(creep)
	_controller.strike_shot()
	var left := _controller.cooldown_left()
	await physics_frames(2)
	check(not _controller.is_jammed(), "§8т.8 another enemy by him jams nothing")
	_controller.advance(1.0)
	check_near(_controller.cooldown_left(), maxf(left - 1.0, 0.0), "the recharge as ever", 0.05)
	return true


func test_the_drum_grey_with_its_word_in_the_field() -> bool:
	_stage()
	var widget := DrumWidget.new()
	add_node(widget)
	widget.bind(_controller)
	await physics_frames(2)
	check(widget.misfire_text() != Strings.of(DrumWidget.JAMMED_TEXT), "control: no «ПОМЕХИ» out of a field")
	var zone := _zone()
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.2)
	await frames(2)
	check_eq(widget.misfire_text(), Strings.of(DrumWidget.JAMMED_TEXT), "§8т.8 «ПОМЕХИ» in the drum's middle")
	for chamber in 2:
		check_eq(widget.chamber_color(chamber), DrumWidget.COLOR_JAMMED, "§8т.8 the circle grey: chamber %d" % chamber)
	var grey := DrumWidget.COLOR_JAMMED
	check(absf(grey.r - grey.b) < 0.08 and absf(grey.r - grey.g) < 0.08, "grey, not violet")
	zone.cancel()
	await frames(3)
	check(widget.misfire_text() != Strings.of(DrumWidget.JAMMED_TEXT), "out of it: its own text again")
	return true

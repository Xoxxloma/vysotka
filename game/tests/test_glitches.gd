extends TestCase
## The three tiers of a drum glitch against docs/features/drum-brawl/design.md,
## section 6, on the real player and real enemies.

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

const TAKEN_KEY := &"player/damage_taken_scale"
const SOURCE := &"test_glitches"
const BLACK := 6
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 10.0,
	&"drum/mode": 0.0,
	&"drum/peek": 0.0,
	&"drum/enabled": 1.0,
	&"drum/start_modules": 3.0,
	&"drum/misfire_per_strong": 0.1,
	&"psychosis/start_accumulated": 0.0,
}

var _player: Player
var _controller: DrumController
var _glitches: Glitches
var _blinds: Array[float] = []
var _player_hits: Array[HitInfo] = []
var _stuns: Array[float] = []


## Rules §8д.21 (task 13): the bonus of psychosis is 0 by default with the loop;
## these tests are about the bonus (0.5, the old presets) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): about the old model of psychosis (the base of the modules).
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return {&"psychosis/bonus_max": 0.5}.merged(OLD_PSYCHOSIS).merged(OLD_HERO)

## The player, a drum controller and the glitches. `started` false keeps the
## controller idle, so no psychosis stands between a hit and the player.
func _stage(started: bool = false) -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.remove_modifiers(SOURCE)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_controller = DrumController.new()
	add_node(_controller)
	_glitches = Glitches.new()
	add_node(_glitches)
	_glitches.setup(_controller, _player)
	if started:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		_controller.setup(rng)
		_controller.combat_active = true
	_blinds = []
	_player_hits = []
	_stuns = []
	Events.blind_requested.connect(_on_blind)
	Events.player_hit.connect(_on_player_hit)
	Events.player_stunned.connect(_on_stunned)


func _finish() -> void:
	Events.blind_requested.disconnect(_on_blind)
	Events.player_hit.disconnect(_on_player_hit)
	Events.player_stunned.disconnect(_on_stunned)
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])


func _on_blind(seconds: float) -> void:
	_blinds.append(seconds)


func _on_player_hit(hit: HitInfo) -> void:
	_player_hits.append(hit)


func _on_stunned(seconds: float) -> void:
	_stuns.append(seconds)


func _dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	return dummy


func test_knobs_are_the_numbers_of_the_rules() -> bool:
	_stage()
	var rules: Dictionary[StringName, float] = {
		&"glitch/blind_sec": 1.0,
		&"glitch/shock_damage": 10.0,
		&"glitch/shock_stun": 0.5,
		&"glitch/enrage_sec": 5.0,
	}
	for key: StringName in rules:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), rules[key], "`%s` default" % key)
	_finish()
	return true


func test_low_tier_is_blindness_for_a_second() -> bool:
	_stage()
	var enemy := _dummy(Vector3(0.0, 0.0, -3.0))
	_glitches.cast(0)
	var one_second: Array[float] = [1.0]
	check_eq(_blinds, one_second, "the screen is asked to go dark for 1 s")
	check_near(_player.health.hp, 100.0, "blindness does not hurt")
	check(not _player.is_stunned(), "nor stun")
	check_eq(_player_hits.size(), 0, "the player was not hit")
	check(not enemy.is_enraged(), "enemies stay calm")
	_finish()
	return true


func test_middle_tier_is_a_shock_of_10_and_a_stun() -> bool:
	_stage()
	var enemy := _dummy(Vector3(0.0, 0.0, -3.0))
	_glitches.cast(1)
	check_near(_player.health.hp, 90.0, "exactly 10 damage")
	check(_player.is_stunned(), "the player is stunned")
	var half_second: Array[float] = [0.5]
	check_eq(_stuns, half_second, "for 0.5 s")
	check_eq(_blinds.size(), 0, "no blindness on this tier")
	check_eq(_player_hits.size(), 1, "one hit on the player")
	if _player_hits.size() == 1:
		check_eq(_player_hits[0].kind, HitInfo.KIND_GLITCH, "of the glitch kind")
		check(_player_hits[0].true_damage, "past every defence")
		check(_player_hits[0].non_lethal, "and never lethal")
	check(not enemy.is_enraged(), "enemies stay calm on this tier")
	await physics_frames(24)
	check(_player.is_stunned(), "still stunned at 0.4 s")
	await physics_frames(12)
	check(not _player.is_stunned(), "free after 0.5 s")
	_finish()
	return true


func test_shock_goes_past_the_casing() -> bool:
	_stage()
	_player.set_casing(2)
	_glitches.cast(1)
	check_near(_player.health.hp, 90.0, "10 damage through the casing")
	check_eq(_player.get_casing(), 2, "and the casing keeps both charges")
	check(not _player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA)), "which still absorbs an enemy's hit")
	_finish()
	return true


func test_shock_goes_past_the_psychosis_defence() -> bool:
	_stage(true)
	_controller.add_psychosis(91.0)
	check_near(Tuning.f(TAKEN_KEY, 1.0), 1.0 / 1.5, "psychosis 100 cuts incoming damage by a third")
	_glitches.cast(1)
	check_near(_player.health.hp, 90.0, "the shock is still exactly 10")
	_finish()
	_stage()
	Tuning.add_modifier(SOURCE, TAKEN_KEY, Tuning.Op.MUL, 0.0)
	_glitches.cast(1)
	check_near(_player.health.hp, 90.0, "even when nothing else can hurt the player")
	_finish()
	return true


func test_shock_goes_past_invulnerability_frames() -> bool:
	_stage()
	# As in a dash or right after an enemy's hit.
	_player.health.invulnerable = true
	_glitches.cast(1)
	check_near(_player.health.hp, 90.0, "10 damage through the i-frames")
	check(_player.health.invulnerable, "which go on as before")
	check(not _player.health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_AREA)), "an enemy's hit is still ignored")
	_finish()
	return true


func test_shock_never_kills() -> bool:
	_stage()
	# The hurt i-frames are off by default (D-039): on here, to see the shock leave them be.
	Tuning.add_modifier(&"test_glitches_hurt", &"player/hurt_invuln", Tuning.Op.SET, 0.6)
	_player.health.apply_hit(HitInfo.make(95.0, HitInfo.KIND_AREA))
	check_near(_player.health.hp, 5.0, "the player is at 5")
	_glitches.cast(1)
	check_near(_player.health.hp, 1.0, "the shock leaves 1")
	check(not _player.health.is_dead(), "alive")
	check(_player.health.invulnerable, "in the i-frames of the hit")
	_glitches.cast(1)
	_glitches.cast(2)
	check_near(_player.health.hp, 1.0, "more shocks change nothing at 1")
	check(_player.health.invulnerable, "and a shock that did nothing leaves the i-frames on")
	check(not _player.health.is_dead(), "still alive")
	Tuning.remove_modifiers(&"test_glitches_hurt")
	_finish()
	return true


func test_high_tier_adds_enraged_enemies() -> bool:
	_stage()
	var near := _dummy(Vector3(0.0, 0.0, -3.0))
	var far := _dummy(Vector3(12.0, 0.0, 9.0))
	var dead := _dummy(Vector3(-4.0, 0.0, 0.0))
	dead.respawn = true
	dead.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_MELEE))
	_glitches.cast(2)
	check_near(_player.health.hp, 90.0, "the shock: 10 damage")
	check(_player.is_stunned(), "and the stun")
	check_eq(_blinds.size(), 0, "no blindness on this tier")
	check(near.is_enraged(), "the enemy nearby is enraged")
	check(far.is_enraged(), "and the one across the room")
	check(not dead.is_enraged(), "a dead one is not")
	check_near(near.pace(), 1.5, "an enraged enemy walks 1.5 times faster")
	check_near(near.rest_scale(), 0.6, "and rests 0.6 of the usual time")
	await physics_frames(294)
	check(near.is_enraged(), "still enraged at 4.9 s")
	await physics_frames(12)
	check(not near.is_enraged(), "calm after 5 s")
	check_near(near.pace(), 1.0, "back to the usual pace")
	_finish()
	return true


func test_a_dead_player_is_not_shocked() -> bool:
	_stage()
	var enemy := _dummy(Vector3(0.0, 0.0, -3.0))
	_player.health.apply_hit(HitInfo.make(500.0, HitInfo.KIND_AREA))
	_player_hits.clear()
	_glitches.cast(1)
	_glitches.cast(2)
	check_eq(_player_hits.size(), 0, "no hit on a dead player")
	check_eq(_stuns.size(), 0, "no stun either")
	check(enemy.is_enraged(), "the enemies are enraged all the same")
	_finish()
	return true


func test_glitch_from_the_drum_at_low_psychosis_blinds() -> bool:
	_stage(true)
	var overlay := BlindOverlay.new()
	add_node(overlay)
	Tuning.set_value(&"drum/mode", 1.0)
	_controller.advance(40.0)
	check(_controller.drum.glitch_loaded, "a glitch is in the black chamber")
	_controller.drum.hammer = BLACK
	check(_controller.fire(), "the black chamber fires")
	var one_second: Array[float] = [1.0]
	check_eq(_blinds, one_second, "psychosis 9: blindness")
	check(overlay.visible, "the screen is dark")
	check_near(_player.health.hp, 100.0, "no damage")
	check_near(_controller.psychosis_total(), 21.0, "+12 psychosis")
	overlay.advance(1.1)
	check(not overlay.visible, "the dark is gone after 1 s")
	_finish()
	return true


func test_glitch_from_the_drum_follows_psychosis() -> bool:
	_stage(true)
	var enemy := _dummy(Vector3(0.0, 0.0, -3.0))
	Tuning.set_value(&"drum/mode", 1.0)
	# 9 + 36 = 45: the middle tier.
	_controller.add_psychosis(36.0)
	_controller.advance(40.0)
	_controller.drum.hammer = BLACK
	_controller.fire()
	check_near(_player.health.hp, 90.0, "psychosis 45: the shock")
	check(_player.is_stunned(), "and the stun")
	check(not enemy.is_enraged(), "enemies stay calm")
	check_eq(_blinds.size(), 0, "no blindness")
	check_near(_controller.psychosis_total(), 57.0, "+12 psychosis")
	# 57 + 13 = 70: the high tier.
	_controller.add_psychosis(13.0)
	_controller.advance(40.0)
	_controller.drum.hammer = BLACK
	_controller.fire()
	check_near(_player.health.hp, 80.0, "psychosis 70: the shock again")
	check(enemy.is_enraged(), "and the enemies are enraged")
	check_near(_controller.psychosis_total(), 82.0, "+12 psychosis")
	_finish()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)

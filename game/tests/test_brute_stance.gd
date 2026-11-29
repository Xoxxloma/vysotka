extends TestCase
## The brute's stance (rules, section 7, D-038): what fills it, what a full
## one does, how it melts, the bar over the brute.

const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_brute_stance"


## A brute that stands still (no target) and its stance.
func _brute(at: Vector3 = Vector3.ZERO) -> Brute:
	Tuning.remove_modifiers(SOURCE)
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(null, null)
	brute.position = at
	add_node(brute)
	return brute


func _stance(brute: Brute) -> BruteStance:
	return brute.get_node(^"Stance") as BruteStance


func _hit(brute: Brute, amount: float, kind: StringName, tag: StringName = &"") -> void:
	brute.hurtbox.take_hit(HitInfo.make(amount, kind, null, Vector3.FORWARD, 0.0, tag))


func test_numbers_come_from_the_rules() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var expected: Dictionary[StringName, float] = {
		&"brute/stance_max": 100.0, &"brute/stance_finisher": 50.0, &"brute/stance_thrown": 50.0,
		&"brute/stance_dash": 30.0, &"brute/stance_wall": 30.0, &"brute/stance_module": 40.0,
		&"brute/stance_stun": 2.0, &"brute/stance_damage_scale": 1.5,
		&"brute/stance_decay_delay": 3.0, &"brute/stance_decay": 20.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	check(_stance(brute) != null, "every brute has its stance")
	return true


func test_what_fills_the_stance() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var stance := _stance(brute)
	_hit(brute, 10.0, HitInfo.KIND_MELEE)
	_hit(brute, 10.0, HitInfo.KIND_MELEE)
	check_near(stance.stance, 0.0, "ordinary punches add nothing")
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	check_near(stance.stance, 50.0, "the finisher of a series: +50")
	check_eq(stance.last_reason, BruteStance.REASON_FINISHER, "and says so")
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.DASH_STRIKE_TAG)
	check_near(stance.stance, 80.0, "the strike out of a dash: +30")
	stance.stance = 0.0
	var thrown := Node3D.new()
	add_node(thrown)
	Events.throw_hit.emit(brute, thrown)
	check_near(stance.stance, 50.0, "an enemy thrown into him: +50")
	Events.throw_hit.emit(thrown, brute)
	check_near(stance.stance, 50.0, "a throw that hits somebody else does not count")
	stance.stance = 0.0
	Events.wall_slammed.emit(brute, HitInfo.make(15.0, HitInfo.KIND_AREA))
	check_near(stance.stance, 30.0, "a slam into a wall: +30")
	Events.wall_slammed.emit(thrown, HitInfo.make(15.0, HitInfo.KIND_AREA))
	check_near(stance.stance, 30.0, "somebody else's slam does not count")
	# The damage of a slam carries the kind of the push: it does not count again.
	Events.drum_fired.emit({})
	_hit(brute, 15.0, HitInfo.KIND_DRUM, Enemy.WALL_TAG)
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Enemy.WALL_TAG)
	check_near(stance.stance, 30.0, "the slam's own damage adds nothing more")
	stance.stance = 0.0
	Events.drum_fired.emit({})
	_hit(brute, 20.0, HitInfo.KIND_DRUM, &"wave")
	check_near(stance.stance, 40.0, "a module: +40")
	_hit(brute, 3.0, HitInfo.KIND_DRUM, &"arson")
	_hit(brute, 3.0, HitInfo.KIND_DRUM, &"arson")
	check_near(stance.stance, 40.0, "once per shot of the drum, not per tick")
	Events.drum_fired.emit({})
	_hit(brute, 3.0, HitInfo.KIND_DRUM, &"arson")
	check_near(stance.stance, 80.0, "the next shot counts again")
	_hit(brute, 10.0, HitInfo.KIND_GLITCH)
	_hit(brute, 25.0, HitInfo.KIND_THROW)
	check_near(stance.stance, 80.0, "a glitch or the damage of a throw add nothing by themselves")
	return true


func test_a_full_stance_breaks() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var stance := _stance(brute)
	var shakes: Array[float] = []
	var on_shake := func(trauma: float) -> void: shakes.append(trauma)
	Events.camera_shake_requested.connect(on_shake)
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	check(not brute.is_stunned(), "half full: nothing yet")
	var hp := brute.health.hp
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	Events.camera_shake_requested.disconnect(on_shake)
	check(brute.is_stunned(), "full: the brute is stunned")
	check(stance.is_broken(), "and open")
	check_near(stance.stance, 0.0, "the stance starts over at 0")
	check(not shakes.is_empty(), "the break is felt")
	check_near(brute.health.hp, hp - 15.0, "the blow that broke it is not scaled yet")
	hp = brute.health.hp
	_hit(brute, 10.0, HitInfo.KIND_MELEE)
	check_near(brute.health.hp, hp - 15.0, "open: a punch of 10 takes 15 (x1.5)")
	# No chain of breaks: nothing fills the stance while the break stuns him.
	_hit(brute, 1.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	_hit(brute, 1.0, HitInfo.KIND_MELEE, Fists.DASH_STRIKE_TAG)
	Events.throw_hit.emit(brute, brute)
	Events.wall_slammed.emit(brute, HitInfo.make(1.0, HitInfo.KIND_AREA))
	Events.drum_fired.emit({})
	_hit(brute, 1.0, HitInfo.KIND_DRUM, &"wave")
	check_near(stance.stance, 0.0, "while broken the stance does not fill")
	await seconds(1.8)
	check(brute.is_stunned(), "stunned for brute/stance_stun: still at 1.8 s")
	await seconds(0.3)
	check(not brute.is_stunned(), "over at 2.1 s")
	check(not stance.is_broken(), "and no longer open")
	hp = brute.health.hp
	_hit(brute, 10.0, HitInfo.KIND_MELEE)
	check_near(brute.health.hp, hp - 10.0, "damage is plain again")
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	check_near(stance.stance, 50.0, "and the stance fills again")
	return true


func test_the_stance_melts_after_three_seconds() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var stance := _stance(brute)
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.FINISHER_TAG)
	await seconds(2.8)
	check_near(stance.stance, 50.0, "nothing melts before brute/stance_decay_delay", 0.01)
	await seconds(1.2)
	check_near(stance.stance, 50.0 - 20.0 * 1.0, "then 20 a second", 2.0)
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.DASH_STRIKE_TAG)
	var after_gain := stance.stance
	await seconds(1.0)
	check_near(stance.stance, after_gain, "a new gain stops the melting for three seconds again", 0.01)
	# About 60 left: three seconds more of waiting, then three of melting.
	await seconds(2.0 + after_gain / 20.0 + 0.5)
	check_near(stance.stance, 0.0, "it melts down to nothing, never below")
	return true


func test_the_bar_over_the_brute() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var stance := _stance(brute)
	var back := stance.get_node(^"StanceBack") as MeshInstance3D
	var fill := stance.get_node(^"StanceFill") as MeshInstance3D
	check(not back.visible and not fill.visible, "an empty stance shows no bar")
	_hit(brute, 15.0, HitInfo.KIND_MELEE, Fists.DASH_STRIKE_TAG)
	await physics_frames(1)
	check(back.visible and fill.visible, "a stance shows its bar")
	check_near((fill.mesh as QuadMesh).size.x, BruteStance.BAR_SIZE.x * 0.3, "filled to 30 %")
	check(fill.global_position.y > 2.4, "over the brute's head")
	var colour := ((fill.mesh as QuadMesh).material as StandardMaterial3D).albedo_color
	check(colour.r > colour.g * 4.0 and colour.r < 0.8, "filled with the brute's dark red, not the bright red of a telegraph: %s" % colour)
	var back_colour := ((back.mesh as QuadMesh).material as StandardMaterial3D).albedo_color
	check(Palette.luminance(back_colour) < 0.1, "on a dark bar")
	return true


func test_a_dead_brute_gains_nothing() -> bool:
	var brute := _brute()
	await physics_frames(2)
	var stance := _stance(brute)
	brute.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	stance.add(50.0, BruteStance.REASON_FINISHER)
	check_near(stance.stance, 0.0, "the dead have no stance")
	return true

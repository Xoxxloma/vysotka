## The violinist, tier 4's shooter: a phrase - a red warning, then arcs (an elite's more), then a pause; an arc
## a red band going out in a sector round his aim, touching the hero once, hurting no enemy; a blow of the
## hero's breaks the phrase. Numbers before tier 4's ×t4/*; his keep band, flight, turn and first phrase the typist's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const VIOLINIST_SCENE := preload("res://enemies/violinist.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const ARC := preload("res://enemies/arc_wave.gd")
const SOURCE := &"test_violinist105"
## The violinist's numbers (and the typist's band, flight, turn, first phrase).
const RULES: Dictionary[StringName, float] = {
	&"violin/hp": 40.0, &"violin/speed": 4.5, &"violin/aim": 0.6, &"violin/arcs": 3.0,
	&"violin/arc_gap": 0.4, &"violin/reload": 3.0, &"violin/arc_damage": 11.0,
	&"violin/arc_width": 0.8, &"violin/arc_deg": 70.0, &"violin/arc_speed": 9.0,
	&"violin/arc_range": 8.0, &"violin/elite_arcs": 5.0,
	&"violin/keep_min": 5.0, &"violin/keep_max": 7.0, &"violin/flee": 4.0,
	&"violin/first": 2.0, &"violin/turn": 40.0,
}
const HERO := Vector3(0.0, 0.0, 6.0)
const STEP := 1.0 / 60.0

var _arena: Arena
var _player: Player
var _arc_hits: Array[HitInfo] = []
var _arcs_made: int = 0


func cleanup() -> void:
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	Tuning.remove_modifiers(SOURCE)
	# Every arc counts: no i-frames after a hit; he lives through them all.
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"violin_room"
	layout.size = Vector2(30.0, 30.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_arc_hits = []
	_arcs_made = 0
	Events.player_hit.connect(_on_player_hit)
	tree.node_added.connect(_on_node_added)


func _on_player_hit(hit: HitInfo) -> void:
	if hit.tag == ARC.TAG:
		_arc_hits.append(hit)


func _on_node_added(node: Node) -> void:
	if node.get_script() == ARC:
		_arcs_made += 1


func _violinist(at: Vector3, with_target: bool = true, elite: bool = false) -> Violinist:
	var violinist := VIOLINIST_SCENE.instantiate() as Violinist
	violinist.setup(_player if with_target else null, _arena.nav)
	violinist.position = at
	if elite:
		violinist.make_elite()
	add_node(violinist)
	return violinist


func _arcs() -> Array[Node]:
	return tree.get_nodes_in_group(ARC.GROUP)


## One arc of 11 from `from` along `way`, at the hero.
func _arc(from: Vector3, way: Vector3) -> Node3D:
	var arc := ARC.new()
	arc.setup(null, from, way, RULES[&"violin/arc_deg"], RULES[&"violin/arc_speed"], RULES[&"violin/arc_range"], RULES[&"violin/arc_width"], RULES[&"violin/arc_damage"], _player)
	add_node(arc)
	return arc


## True once `arc` is gone (a weak hold: a lambda's capture of a freed node is an ERROR).
func _gone(arc: Node3D) -> Callable:
	var ref: WeakRef = weakref(arc)
	return func() -> bool: return ref.get_ref() == null


func _hold_player(at: Vector3 = HERO) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO


## Waits (holding the hero at `at`) till `condition`, `limit` s at most.
func _until(condition: Callable, limit: float, at: Vector3 = HERO) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		_hold_player(at)
		waited += STEP
	return condition.call()


## A wall (the world's body) `size` at `at` (its foot): a cover.
func _cover(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at + Vector3(0.0, size.y * 0.5, 0.0)
	add_node(body)
	return body


func test_the_numbers_are_the_plan() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -8.0), false)
	await physics_frames(1)
	for key: StringName in RULES:
		check_near(Violinist.TUNING_OWN[key], RULES[key], "plan §2.2 %s" % key)
		check_near(violinist.tune(key), RULES[key], "read as %s" % key)
	check_near(violinist.health.max_hp, 40.0, "plan §2.2 40 hp before tier 4's ×1.8")
	check_eq(violinist.role, &"violinist", "his role (PalaceForce's VIOLIN)")
	var look := violinist.get_node_or_null(^"Visual/Look")
	check(look != null and look.get_script() == load("res://art/violinist_look.gd"), "his look: 105.2's violinist on its model")
	return true


func test_a_phrase_is_3_arcs_after_a_red_warning_of_0_6_s() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -8.0))
	check(await _until(func() -> bool: return violinist.state == Shooter.State.AIM, 3.0), "control: he raises his bow")
	check(violinist.telegraph.visible, "the red warning on the floor")
	check_eq(_arcs_made, 0, "no arc in the warning")
	var aimed := 0.0
	while violinist.state == Shooter.State.AIM and aimed < 1.0:
		await physics_frames(1)
		_hold_player()
		aimed += STEP
	check_near(aimed, 0.6, "plan §2.2 the warning 0.6 s", 0.04)
	var phrase := 0.0
	while violinist.state == Shooter.State.BURST and phrase < 2.0:
		await physics_frames(1)
		_hold_player()
		phrase += STEP
	check_eq(_arcs_made, 3, "plan §2.2 a phrase of 3 arcs")
	check_near(phrase, 2.0 * 0.4, "0.4 s apart: 0.8 s from the first to the last", 0.04)
	check_eq(violinist.phrases, 1, "one phrase")
	check(violinist.state == Shooter.State.RELOAD, "then his pause")
	return true


func test_the_last_one_out_of_reach_walks_in_and_plays() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -14.0))
	check(violinist.is_last_in_room(), "control: alone in the room")
	check(await _until(func() -> bool: return violinist.state == Shooter.State.AIM, 5.0), "he comes and raises his bow")
	check(violinist.distance_to_target() <= RULES[&"violin/arc_range"], "his arcs reach the hero")
	return true


func test_an_arc_touches_the_hero_once_for_11() -> bool:
	_begin()
	await physics_frames(2)
	var arc := _arc(HERO + Vector3(0.0, 0.0, -7.0), Vector3.BACK)
	# 7 m at 9 m/s: under a second; its band over him for several ticks.
	check(await _until(_gone(arc), 2.0), "control: it went out to its end and was gone")
	check_eq(_arc_hits.size(), 1, "one touch, not one a tick of the band over him")
	if not _arc_hits.is_empty():
		check_near(_arc_hits[0].amount, 11.0, "plan §2.2 11 an arc", 0.001)
		check(_arc_hits[0].kind == HitInfo.KIND_CONTACT, "a touch")
	check_near(1000.0 - _player.health.hp, 11.0, "11 in all", 0.01)
	return true


func test_a_whole_phrase_on_a_hero_who_stands_is_3_touches() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -7.0))
	check(await _until(func() -> bool: return violinist.state == Shooter.State.RELOAD, 4.5), "control: a phrase played")
	check(await _until(func() -> bool: return _arcs().is_empty(), 2.0), "every arc gone")
	check_eq(_arc_hits.size(), 3, "each of the 3 arcs touched him once")
	check_near(1000.0 - _player.health.hp, 33.0, "33 for the phrase", 0.01)
	return true


func test_the_arc_goes_out_at_9_and_is_gone_past_its_reach() -> bool:
	_begin()
	await physics_frames(2)
	# The hero far aside: nothing to touch.
	_hold_player(Vector3(-12.0, 0.0, 12.0))
	var arc := _arc(Vector3(0.0, 0.0, -10.0), Vector3.BACK)
	await physics_frames(1)
	var start: float = arc.reach()
	await seconds(0.5)
	check_near(arc.reach() - start, 4.5, "plan §2.2 9 m/s", 0.35)
	check(await _until(_gone(arc), 1.2, Vector3(-12.0, 0.0, 12.0)), "gone past its reach")
	return true


func test_out_of_its_sector_the_hero_is_untouched() -> bool:
	_begin()
	await physics_frames(2)
	# 45° off its middle (its half is 35°), 5 m out.
	var from := Vector3(0.0, 0.0, -6.0)
	var aside := from + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(45.0)) * 5.0
	var arc := _arc(from, Vector3.BACK)
	check(await _until(_gone(arc), 2.0, aside), "control: gone")
	check(_arc_hits.is_empty(), "plan §2.2 a sector: 45° off its middle untouched")
	var inside := from + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(25.0)) * 5.0
	var again := _arc(from, Vector3.BACK)
	check(await _until(_gone(again), 2.0, inside), "control: gone")
	check_eq(_arc_hits.size(), 1, "control: 25° off it touched")
	return true


func test_it_hurts_no_enemy() -> bool:
	_knob(&"creep/hp", 500.0)
	_begin()
	await physics_frames(2)
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = HERO + Vector3(0.0, 0.0, -3.0)
	add_node(creep)
	await physics_frames(2)
	var creep_hp := creep.health.hp
	var arc := _arc(HERO + Vector3(0.0, 0.0, -7.0), Vector3.BACK)
	var gone := _gone(arc)
	while not gone.call():
		await physics_frames(1)
		_hold_player()
		creep.global_position = HERO + Vector3(0.0, 0.0, -3.0)
	check_near(creep.health.hp, creep_hp, "the plan: «своих не бьёт» - the enemy in its band unhurt", 0.01)
	check_eq(_arc_hits.size(), 1, "and on through him to the hero")
	return true


func test_a_cover_stops_it() -> bool:
	_begin()
	_cover(HERO + Vector3(0.0, 0.0, -2.0), Vector3(4.0, 3.0, 0.5))
	await physics_frames(3)
	var arc := _arc(HERO + Vector3(0.0, 0.0, -7.0), Vector3.BACK)
	check(await _until(_gone(arc), 2.0), "control: gone")
	check(_arc_hits.is_empty(), "the hero behind a column unhurt")
	return true


func test_the_dash_goes_through_it() -> bool:
	_begin()
	await physics_frames(2)
	var arc := _arc(HERO + Vector3(0.0, 0.0, -7.0), Vector3.BACK)
	var box := _player.get_node(^"Hurtbox") as Hurtbox
	box.health.invulnerable = true
	check(await _until(func() -> bool: return float(arc.reach()) > 8.1, 2.0), "control: past him")
	box.health.invulnerable = false
	check(_arc_hits.is_empty(), "in a dash: through it")
	check_eq(int(arc.dodged), 1, "dodged once")
	await _until(_gone(arc), 1.0)
	check(_arc_hits.is_empty(), "nothing once past him")
	return true


func test_a_blow_in_the_phrase_breaks_it() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -7.0))
	check(await _until(func() -> bool: return violinist.arcs_sent == 1, 4.0), "control: the phrase's first arc")
	violinist.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check(not violinist.is_playing() and violinist.phrases_broken == 1, "plan §2.2 a blow breaks the phrase")
	await seconds(1.0)
	check_eq(violinist.arcs_sent, 1, "the arcs not yet sent are not sent")
	check_eq(_arcs_made, 1, "one arc in all")
	return true


func test_a_blow_in_the_warning_breaks_it_too() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -7.0))
	check(await _until(func() -> bool: return violinist.state == Shooter.State.AIM, 3.0), "control: the warning")
	violinist.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_THROW, _player))
	await physics_frames(1)
	check(violinist.phrases_broken == 1 and not violinist.is_playing(), "broken in the warning")
	await seconds(0.8)
	check_eq(_arcs_made, 0, "no arc")
	return true


func test_an_elite_s_phrase_is_5_arcs() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -8.0), true, true)
	check(await _until(func() -> bool: return violinist.state == Shooter.State.RELOAD, 5.0), "control: a phrase played")
	check_eq(_arcs_made, 5, "plan §2.2 an elite's phrase 5")
	var scale := Tuning.f(&"elite/damage_scale", 1.3)
	check_near(violinist.tune(&"violin/arc_damage"), 11.0 * scale, "an elite hits elite/damage_scale times as hard (rules §7)", 0.001)
	return true


func test_his_look_plays_and_strokes() -> bool:
	_begin()
	var violinist := _violinist(HERO + Vector3(0.0, 0.0, -8.0))
	var look := violinist.get_node(^"Visual/Look") as Tier4Look
	await physics_frames(2)
	check(look.has_model(), "control: his model")
	check(look.get(&"violin") != null and look.get(&"bow") != null, "the violin and the bow-blade in his hands")
	check(not look.is_attacking(), "moving: no stroke")
	check(await _until(func() -> bool: return violinist.state == Shooter.State.AIM, 3.0), "control: the warning")
	await physics_frames(2)
	check(look.is_attacking() and look.animation_player.current_animation == look.attack_name(), "the warning raises the bow (the slash's windup)")
	check(await _until(func() -> bool: return violinist.state == Shooter.State.BURST, 1.0), "control: the phrase")
	await physics_frames(2)
	check(look.is_attacking(), "each arc a stroke")
	violinist.stun(1.0)
	await physics_frames(2)
	check(violinist.state == Shooter.State.MOVE and not look.is_attacking(), "stunned: the phrase dropped, no stroke")
	return true


## On tier 4: his health ×t4/enemy_hp 1.8 = 72, an arc
## ×t4/enemy_dmg 1.5 = 16.5; PalaceForce brings him (its line role), the run builds his scene.
func test_on_tier_4_72_hp_and_16_5_an_arc() -> bool:
	check(Tiers.enemy_keys().has(&"violin/hp"), "a tier's numbers reach him")
	check(Roles.scene_of(Roles.VIOLIN) == "res://enemies/violinist.tscn", "his scene by default")
	check(PalaceForce.new().line == Roles.VIOLIN, "PalaceForce sends him, no stand-in")
	_knob(&"run/tiers", 4.0)
	Tiers.apply_numbers(4)
	check_near(Tuning.f(&"violin/hp", 40.0), 72.0, "×t4/enemy_hp: 72 on tier 4", 0.001)
	check_near(Tuning.f(&"violin/arc_damage", 11.0), 16.5, "×t4/enemy_dmg: 16.5", 0.001)
	check_near(Tuning.f(&"violin/arc_speed", 9.0), 9.0, "its speeds not scaled", 0.001)
	return true

## The Conductor's trophies by their rules (§8яф.24): «Лишние руки» - a crit of the fists answered by an arm; its share
## of that blow with the hero's gains laid once, on a dead one's neighbour, on nobody past `near`; no crit of its own
## and nothing set off by it; on any tier, given by whatever.
extends TestCase

const SOURCE := &"test_trophies_conductor"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const ARMS := &"extra_arms"
const TOUGH := 100000.0

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _shooter: ShooterEffects
var _run := RunState.new()
## Every blow landed [enemy, the hit].
var _hits: Array[Array] = []
var _crits: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
		Events.player_crit.disconnect(_on_crit)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit])


func _on_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	_crits += 1


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming -Z, his drum as the game rigs it in a fight, the wave in its first chamber, `ids` in
## their slots.
func _stage(ids: Array[StringName]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player, func() -> RunState: return _run)
	_controller = rig.drum
	_effects = rig.effects
	_shooter = rig.shooter
	LoopDrum.start(_controller, 1, [&"wave"])
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_crit.connect(_on_crit)
	_hits.clear()
	_crits = 0
	await physics_frames(2)


func _dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = hp
	dummy.health.reset()
	return dummy


## A punch of `amount` on `enemy`, a crit when `sure`.
func _punch(enemy: Dummy, amount: float, sure: bool = true) -> void:
	_knob(&"crit/chance", 1.0 if sure else 0.0)
	_knob(&"crit/chance_max", 1.0)
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_MELEE, _player, AHEAD, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	enemy.hurtbox.take_hit(hit)


func _of(tag: StringName) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if hit.tag == tag:
			out.append(hit)
	return out


func _struck_by(tag: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if hit.tag == tag:
			out.append(pair[0])
	return out


# --- «Лишние руки» ---------------------------------------------------------------------

func test_an_arm_answers_a_crit() -> bool:
	await _stage([ARMS])
	_knob(&"player/damage_scale", 1.5)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_punch(foe, 20.0, false)
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a plain punch: no arm")
	_hits.clear()
	_punch(foe, 20.0)
	check_eq(_of(ARMS).size(), 0, "never from inside the enemy's own hit")
	await seconds(0.6)
	var crit: HitInfo = _hits[0][1]
	check_near(crit.amount, 20.0 * 1.5 * Crit.tuned(&"crit/mult"), "control: the crit with the hero's gain")
	check_eq(_of(ARMS).size(), 1, "§8яф.24 one arm a crit, once: its own blow calls none")
	for hit in _of(ARMS):
		check_near(hit.amount, crit.amount * Knob.default_of(&"trophy/arms/share"), "its share of the crit, the gain laid once")
		check(not hit.crit and hit.shot_crit == 1.0, "its blow no crit")
	check_eq(_crits, 1, "and says none: «Искра», «Термоконтур» hear the punch alone")
	return true


func test_a_crit_that_kills_leaves_it_to_a_neighbour() -> bool:
	await _stage([ARMS])
	var near := Knob.default_of(&"trophy/arms/near")
	var first := _dummy(Vector3(0.0, 0.0, -1.5), 5.0)
	var by := _dummy(Vector3(near - 0.4, 0.0, -1.5))
	_dummy(Vector3(-near + 0.2, 0.0, -1.5))
	_punch(first, 20.0)
	await seconds(0.6)
	check_eq(_struck_by(ARMS), [by] as Array[Node3D], "§8яф.24 the nearest to the fallen, one alone")
	_hits.clear()
	var alone := _dummy(Vector3(0.0, 0.0, 9.0), 5.0)
	_punch(alone, 20.0)
	await seconds(0.6)
	check(_of(ARMS).is_empty(), "nobody within %.0f m of the fallen: no blow" % near)
	return true


## Only the fists' crit: the shot's, sure or not, calls no arm; nor does the arm of a new run, of a trophy not held.
func test_no_arm_for_a_shot_s_crit_nor_past_a_door() -> bool:
	await _stage([ARMS])
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_knob(&"shot_crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)
	_effects.cast(&"wave")
	await seconds(0.4)
	check(_of(&"wave").size() == 1 and _of(&"wave")[0].shot_crit > 1.0, "control: the shot a crit")
	check(_of(ARMS).is_empty(), "§8яф.24 the fists' crit alone calls it")
	_punch(foe, 20.0)
	Events.door_taken.emit(&"stairs")
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a door: an arm on its way is gone with the room")
	LoopDrum.start(_controller, 1, [&"wave"])
	_punch(foe, 20.0)
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a new run: its slot empty")
	return true

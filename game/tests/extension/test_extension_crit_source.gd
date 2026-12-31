## Extension probe «a source of crits» (docs/engineering.md §14 П4): a thing of the run adds to the crits' chance
## with no file of the game edited - a card by a Tuning modifier on `shot_crit/chance` (the shots') or `crit/chance`
## (the fists'), a thing that knows its enemies by Crit.give/take, against those it names and both
## crits alike.
extends TestCase

const SOURCE := &"probe_crit_source"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const SHOTS := 60

var _effects: ModuleEffects
var _named: Enemy
var _other: Enemy


func cleanup() -> void:
	Crit.take(SOURCE)
	Tuning.remove_modifiers(SOURCE)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _stage() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	var holder := Node.new()
	add_node(holder)
	_effects = Stage.add_drum(holder, player).effects
	_named = _dummy(Vector3(0.0, 0.0, -2.0))
	_other = _dummy(Vector3(0.0, 0.0, 2.0))
	await physics_frames(2)


func _dummy(at: Vector3) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = 100000.0
	dummy.health.reset()
	return dummy


## The crits of SHOTS shots: on the named one, on the other, and shots where only the other's was.
func _count() -> Vector3i:
	var out := Vector3i.ZERO
	var by: Dictionary[Node3D, float] = {}
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void: by[enemy] = hit.shot_crit
	Events.enemy_hit.connect(on_hit)
	for index in SHOTS:
		by.clear()
		_effects.cast(&"wave")
		var named := by.get(_named, 1.0) as float > 1.0
		var other := by.get(_other, 1.0) as float > 1.0
		out += Vector3i(int(named), int(other), int(other and not named))
	Events.enemy_hit.disconnect(on_hit)
	return out


func test_a_source_by_its_enemy() -> bool:
	await _stage()
	check_eq(_count(), Vector3i.ZERO, "control: no source, no crit")
	Crit.give(SOURCE, func(target: Actor) -> float: return 0.4 if target == _named else 0.0)
	var given := _count()
	check(given.x > 0 and given.x < SHOTS, "the source's chance on the enemy it names: %d of %d" % [given.x, SHOTS])
	check_eq(given.y, 0, "none on the one it does not")
	check_near(Crit.chance(_named) - Crit.chance(_other), 0.4, "the fists' chance on him by the same source")
	Crit.take(SOURCE)
	check_eq(_count(), Vector3i.ZERO, "the source taken out: no crit")
	return true


## A card's chance and a source's lie together, on one draw: a crit on the plain one is a crit on the named too.
func test_a_card_and_a_source_on_one_draw() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"shot_crit/chance", Tuning.Op.ADD, 0.25)
	Crit.give(SOURCE, func(target: Actor) -> float: return 0.3 if target == _named else 0.0)
	var given := _count()
	check(given.y > 0, "the card's chance on everyone: %d" % given.y)
	check(given.x > given.y, "more on the named one: %d and %d" % [given.x, given.y])
	check_eq(given.z, 0, "one draw a shot: never a crit on the plain one alone")
	return true

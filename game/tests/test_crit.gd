## The hero's crit (Crit): its chance is the run's - one seed, one row of crits in a
## room (ARCHITECTURE: chance in play only from the run's seed), a trophy's crit
## (Trophies.crit_roll) on the same draws.
extends TestCase

const SOURCE := &"test_crit"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const ROW := 24


## Stand-in for the hero: a body with Health and the control switch.
class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		add_to_group(&"player")
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


var _director: RunDirector
var _rooms: int = 0


func cleanup() -> void:
	if is_instance_valid(_director) and _director.room_started.is_connected(_on_room):
		_director.room_started.disconnect(_on_room)
	Tuning.remove_modifiers(SOURCE)
	# The run's first rooms lay their soft fall (§8ят) as they start.
	Tuning.remove_modifiers(TierPlan.SOFT_START.SOURCE)
	super()


func _on_room(_info: Dictionary) -> void:
	_rooms += 1


func _build() -> void:
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	# The run straight into its first fight: no shelter, no screen before it (crits are a fight's).
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	add_node(arena)
	var player := PlayerStub.new()
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
	}
	_director.setup(arena, player, waves, scenes)
	_director.room_started.connect(_on_room)


## The crits of `ROW` hits of the fists and as many of a trophy's thing, drawn now.
func _row() -> Array:
	var out: Array = []
	for i in ROW:
		var hit := HitInfo.make(10.0, HitInfo.KIND_MELEE)
		Crit.apply(hit, null)
		out.append(hit.crit)
		out.append(Trophies.crit_roll() > 1.0)
	return out


## The row of the first room of a run of `run_seed`.
func _first_room_row(run_seed: int) -> Array:
	var rooms := _rooms
	_director.begin(run_seed)
	check(_rooms > rooms and _director.state == RunDirector.State.FIGHT, "control: the run of seed %d began in a fight" % run_seed)
	return _row()


func test_one_seed_one_row_of_crits() -> bool:
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.SET, 0.5)
	_build()
	var first := _first_room_row(4101)
	check(first.has(true) and first.has(false), "control: a crit at 0.5 both lands and misses: %s" % [first])
	_director.begin(9)
	_row()
	check_eq(_first_room_row(4101), first, "the same seed, the same crits in its first room, whatever came between")
	check(_first_room_row(4102) != first, "another seed, other crits")
	return true

## Acceptance helper, rules §8л: the meta shop of the three - its rows, prices and buys, the armour bar
## and the run's helpers for them; test_qa_meta18*.
extends "res://tests/qa/qa_base.gd"

const PERKS_PATH := "res://run/meta_perks.gd"
const ARMOR := "§8м-armor"
var META_PATH: String = qa_meta_path("meta18")

## §8м.1: the rows by when they are sold, within that the task's tables.
const DOCTOR_ROWS: Array[StringName] = [&"health", &"rest", &"guard", &"stabilizer", &"purge", &"threshold", &"profit", &"feed", &"second_wind", &"revive_hp"]
## §8яу.21: the psych's three - «Усилитель» (booster), «Тактовая частота» (clock) at once, «Развёртка» (unfold)
## at tier 2 - and «Модуль «Белый шум»» at once, in the catalog's order; §8яу.28: the teacher's «Допуск» (blat), tier 2.
const ENGINEER_ROWS: Array[StringName] = [
	&"fists", &"aim", &"calibration", &"drive", &"cock", &"mod_arson", &"mod_decoy", &"mod_chain", &"reorder", &"long_dash", &"armor",
	&"servo", &"pneumo", &"mod_white_noise", &"booster", &"clock", &"mod_casing", &"ratchet", &"dash_charge", &"series", &"sight_bar",
	&"trail", &"unfold", &"start_pick", &"second_module",
]
## The seven: id -> [title, kind, prices, whose, tier it opens on].
const SEVEN := {
	&"armor": ["Броня", &"power", [100, 140, 270, 540], &"engineer", 1],
	&"servo": ["Сервопривод", &"power", [65, 95, 215], &"engineer", 1],
	&"pneumo": ["Пневмоудар", &"power", [115, 170], &"engineer", 1],
	&"reorder": ["Перестановка", &"option", [140], &"engineer", 1],
	&"series": ["Серия", &"power", [270], &"engineer", 2],
	&"trail": ["Шлейф", &"power", [310], &"engineer", 2],
	&"feed": ["Подпитка", &"power", [150, 230], &"doctor", 2],
}
## 2: the armour's points a step and «Броня» 1 (§8яц.5).
const ARMOR_STEPS := [8.0, 4.0, 4.0, 4.0]
const ARMOR_1 := 8.0
## «Сервопривод» a step; «Рефлекс Палова» a take; the fists' interval and the finisher's
## recovery (rules 2.4).
const SERVO := 0.06
## «Рефлекс Палова» ур. 2 at power 1 (+55 % at 1.5).
const PALOV_2 := 1.0 + 0.55 / 1.5
const WINDUP := 0.25
## «Шлейф».
const TRAIL_SEC := 1.5
## No harm and no bonus: the numbers are the purchases' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"meta/perks": 1.0,
}
## The drum's loop (preset 7), as test_qa_loop10.
const LOOP := {
	&"run/rewards": 1.0,
	&"meta/perks": 1.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## A tier walked room by room: nobody harms the hero but the test.
const WALK := {
	&"run/rewards": 1.0, &"meta/perks": 1.0,
	&"creep/damage": 0.0, &"brute/damage": 0.0, &"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0,
	&"kamikaze/blast_damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}
var _centre := Vector3.ZERO


# --- the code ------------------------------------------------------------------------------

func _perks() -> Script:
	return load(PERKS_PATH) as Script


func _buy(id: StringName) -> bool:
	return bool(_perks().call(&"buy", id))


static func _cost(id: StringName, count: int) -> int:
	var sum := 0
	for i in count:
		sum += int(SEVEN[id][2][i])
	return sum


## This test's own meta, empty, with `scrap` and the steps `steps` set (no scrap spent).
func _fresh(scrap: int = 0, steps: Dictionary = {}) -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))


func _gone() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


## The meta laid again by the steps now, as the shelter's door lays it.
func _lay() -> void:
	_perks().call(&"apply")
	await physics_frames(2)


## A step of `id` bought and laid.
func _bought(id: StringName) -> void:
	check(_buy(id), "control: «%s» step %d bought" % [id, MetaStore.steps(id)])
	await _lay()


func _setup(run_seed: int, knobs: Dictionary = {}, base: Dictionary = CALM) -> void:
	await start_main(run_seed, base.merged(knobs, true))
	no_hit_stop()
	await stage()
	_centre = Vector3.INF
	for clear: float in [4.5, 3.5, 2.5, 2.0]:
		_centre = _open_spot(clear)
		if _centre.is_finite():
			break
	check(_centre.is_finite(), "control: open floor in the room")
	if not _centre.is_finite():
		_centre = arena.to_global(Vector3.ZERO)
	place_player(_centre)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The point nearest the room's centre with `clear` m of floor round it (test_qa_loop10).
func _open_spot(clear: float) -> Vector3:
	var shape := CylinderShape3D.new()
	shape.radius = clear
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.INF
	var best_length := INF
	var half := arena.layout.size * 0.5
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var local := Vector2(x, z)
			if local.length() < best_length and arena.layout.is_free(local, clear):
				var at := arena.to_global(Vector3(x, 0.0, z))
				query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
				if space.intersect_shape(query, 1).is_empty():
					best = Vector3(at.x, 0.0, at.z)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _ahead(distance: float, degrees: float = 0.0) -> Vector3:
	return _centre + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## A real enemy of `role` standing at `at`, active.
func _enemy(role: StringName, at: Vector3, elite: bool = false) -> Enemy:
	var enemy := spawn(role, at, false, elite)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	enemy.global_position = Vector3(at.x, 0.0, at.z)
	enemy.clear_knockback()
	await physics_frames(1)
	return enemy


## A scene of an enemy put in the room as spawn() puts one.
func _placed(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.setup(null, arena.nav)
	enemy.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(enemy)
	waves.track(enemy)
	return enemy


# --- the armour ----------------------------------------------------------------------------

func _armor() -> float:
	return float(player.call(&"armor"))


func _max_armor() -> float:
	return float(player.call(&"max_armor"))


func _refill() -> void:
	player.call(&"refill_armor")
	await physics_frames(1)


## A blow of `amount` on the hero from `source`, as an enemy's blow lands.
func _blow(amount: float, source: Node3D = null, direction: Vector3 = Vector3.FORWARD, push: float = 0.0) -> void:
	player.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, source, direction, push))
	await physics_frames(1)


static func _armor_total(steps: int) -> float:
	var sum := 0.0
	for i in steps:
		sum += float(ARMOR_STEPS[i])
	return sum


func _strike_node() -> Node:
	for node in player.find_children("*", "", true, false):
		if node.has_method(&"is_winding_up"):
			return node
	return null

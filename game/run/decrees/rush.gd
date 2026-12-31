## «Аврал» (rules §8яэ.3), tiers 3-4, never on a horde (twice a horde runs into the floor's count of the
## living): the waves twice as large (the copies never elite) and every ordinary enemy with `decree/rush_hp` of its
## health; the room's elite whole. The room's scrap as its type pays (§8б).
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 10).
const ORDER := 10
## §8яэ: never on a horde - its count runs into the floor's limit of the living.
const NOT_ON: Array[StringName] = [Tiers.HORDE]

const KNOBS := {
	## §8яэ.3: the waves this many times larger (whole copies of a wave).
	&"decree/rush_count": 2.0,
	## §8яэ.3: an enemy's health this share of its own.
	&"decree/rush_hp": 0.5,
}
## The mark of an enemy halved already.
const HALVED := &"rush_halved"


## Each wave and its copies (decree/rush_count, rounded), the copies' elites ordinary.
func compose(rows: Array, _tier: int) -> Array:
	var times := maxi(roundi(knob(&"decree/rush_count")), 1)
	var out: Array = []
	var total := 0
	for wave: Array in rows:
		var doubled: Array = wave.duplicate(true)
		for copy in times - 1:
			for enemy: Dictionary in wave:
				doubled.append({"role": enemy["role"], "elite": false})
		out.append(doubled)
		total += doubled.size()
	counters["enemies"] = float(total)
	return out


func begin() -> void:
	counters["halved"] = 0.0
	if is_instance_valid(waves):
		waves.enemy_spawned.connect(_halve)
		for enemy in waves.get_enemies():
			_halve(enemy)


func end() -> void:
	if is_instance_valid(waves) and waves.enemy_spawned.is_connected(_halve):
		waves.enemy_spawned.disconnect(_halve)
	super()


## `enemy`'s health decree/rush_hp of its own, once; an elite's its own: he comes once, not twice.
func _halve(enemy: Node3D) -> void:
	if not is_begun() or not is_instance_valid(enemy) or enemy.has_meta(HALVED) or (enemy as Actor).is_elite:
		return
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.is_dead():
		return
	enemy.set_meta(HALVED, true)
	health.set_max_hp(health.max_hp * clampf(knob(&"decree/rush_hp"), 0.05, 1.0))
	count("halved")

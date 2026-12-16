## Rules §8яэ.3 (task 71, the author 17.12: «аврал»): «Аврал», tier 3 only. The
## room's waves twice as large - each wave's enemies once more (the copies never
## elite: the elite as it was) - and every enemy of the room comes with
## `decree/rush_hp` 0.5 of its health (an elite's too, after its own scale; the
## ones sent in later too). Never on a horde (NOT_ON: twice a horde runs into the
## floor's count of the living). The room's scrap as its type pays (§8б: by the
## room, not by the kill). Its record: the enemies of the room's table, halved.
extends Decree

const KNOBS := {
	## §8яэ.3: the waves this many times larger (whole copies of a wave).
	&"decree/rush_count": 2.0,
	## §8яэ.3: an enemy's health this share of its own.
	&"decree/rush_hp": 0.5,
}
## The mark of an enemy halved already.
const HALVED := &"rush_halved"


## Each wave and its copies (decree/rush_count, rounded; 1 as it was), the
## copies' elites ordinary.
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


## `enemy`'s health decree/rush_hp of its own, once.
func _halve(enemy: Node3D) -> void:
	if not is_begun() or not is_instance_valid(enemy) or enemy.has_meta(HALVED):
		return
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.is_dead():
		return
	enemy.set_meta(HALVED, true)
	health.set_max_hp(health.max_hp * clampf(knob(&"decree/rush_hp"), 0.05, 1.0))
	count("halved")

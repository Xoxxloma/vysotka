## Rules §8ям.12а (the author, 9 Dec: «добавить ещё одну комнату — тяжёлое
## решение, все враги громилы, на оба уровня»): «Тяжёлое решение», tier 1 on.
## Every enemy of the room is its tier's heavy - tier 1's brute, tier 2's loader
## (§8яв.2: the brute's place). By weight: a wave of N enemies as the table made
## it (all of them - the specials, the workshops' roles, the fixers, its elite)
## comes as max(HEAVIES_LEAST, round(N / `decree/heavy_weight`)) heavies, as
## many of them elite as the wave had (the elite as it was). No fused on tier 2
## (they stand at their spots, no wave's). The heavies' front armour by the
## brutes' common rule (§8ям.12б: the waves' draw, WaveDirector). Its record: the
## heavies of the room's table.
extends Decree

const KNOBS := {
	## §8ям.12а: one heavy in place of this many of a wave's enemies.
	&"decree/heavy_weight": 3.0,
}
## §8ям.12а: never fewer heavies in a wave.
const HEAVIES_LEAST := 2


## The heavy of `tier`: tier 1's brute, tier 2's loader, tier 4's its own (TierForce.heavy,
## by the room's floor `room`).
static func heavy_of(tier: int, room: RoomLayout = null) -> StringName:
	return TierForce.heavy(tier, room)


## How many heavies a wave of `count` enemies comes as at `weight`.
static func heavies_for(count: int, weight: float) -> int:
	return maxi(HEAVIES_LEAST, roundi(float(count) / maxf(weight, 0.01)))


## The room's waves, each as its heavies (the last ones elite, as many as the
## wave's elite); on tier 2 the run has met the loader.
func compose(rows: Array, tier: int) -> Array:
	var role := heavy_of(tier, layout)
	var weight := knob(&"decree/heavy_weight")
	var out: Array = []
	var total := 0
	for wave: Array in rows:
		if wave.is_empty():
			out.append([])
			continue
		var heavies := heavies_for(wave.size(), weight)
		var elites := mini(wave.filter(func(enemy: Dictionary) -> bool: return bool(enemy.get("elite", false))).size(), heavies)
		var heavy: Array = []
		for index in heavies:
			heavy.append({"role": role, "elite": index >= heavies - elites})
		out.append(heavy)
		total += heavies
	counters["heavies"] = float(total)
	if role == Tiers.LOADER and is_instance_valid(director) and director.run != null:
		director.run.met_roles[Tiers.LOADER] = true
	return out


## No fused in the room: tier 2's stand at their spots, outside the waves.
func shape(target: RoomLayout) -> void:
	target.fused_spots.clear()

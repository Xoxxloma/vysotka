## «Тяжёлое решение» (rules §8ям.12а), tier 1 on: every enemy of the room is its tier's heavy, a wave of N (as
## §8ян.9's cut left it) coming as max(HEAVIES_LEAST, round(N / `decree/heavy_weight`)) of them, as many elite as it had.
## No fused on tier 2 (they stand at their spots); the heavies' front armour by the brutes' rule (§8ям.12б).
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 6).
const ORDER := 6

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
	if role == Roles.LOADER and is_instance_valid(director) and director.run != null:
		director.run.met_roles[Roles.LOADER] = true
	return out


## No fused in the room: tier 2's stand at their spots, outside the waves.
func shape(target: RoomLayout) -> void:
	target.fused_spots.clear()

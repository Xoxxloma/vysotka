## Rules §8ям.12б (task 31.17b, the author: «немного доработать самих громил -
## чаще их спавнить»): in tier 1's waves roles/brute_share times as many brutes,
## each more in a creep's place - the wave's count as it was (TierPlan.waves_of).
class_name BruteShare
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"roles/brute_share": 2.0,
}


## `rows` (TierPlan.waves_of's: lists of {role, elite}) of tier `tier` with their
## brutes by roles/brute_share; tier 2's as they are.
static func apply(rows: Array, tier: int) -> Array:
	if tier > 1:
		return rows
	var share := maxf(Tuning.f(&"roles/brute_share", TUNING[&"roles/brute_share"]), 0.0)
	for wave: Array in rows:
		var brutes: Array = wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == LevelTable.BRUTE and not enemy.get("elite", false))
		if brutes.is_empty():
			continue
		var more := roundi(float(brutes.size()) * share) - brutes.size()
		for index in range(wave.size() - 1, -1, -1):
			var enemy: Dictionary = wave[index]
			if more > 0 and enemy["role"] == LevelTable.CREEP and not enemy.get("elite", false):
				wave[index] = {"role": LevelTable.BRUTE, "elite": false}
				more -= 1
			elif more < 0 and enemy["role"] == LevelTable.BRUTE and not enemy.get("elite", false):
				wave[index] = {"role": LevelTable.CREEP, "elite": false}
				more += 1
	return rows

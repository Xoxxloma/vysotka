## Rules §8ян.9, task 33.13 (the author on tier 1 with no upgrades, dead in room 8:
## «с количеством врагов всё же немного переборщили — снизь процентов на 15»):
## each wave of a fighting room of either tier `wave/count_scale` (0.85) of its
## enemies. The share off is the wave's whole - (1 - scale) of all of them - taken
## off its mass only (the creeps, tier 2's shock-workers): never an elite, never
## another role (the guarantees of the roles, the shooters, the brutes, the healers
## stay as they were), never a wave's last of its role. Rounded by the room's own
## draw (6 x 0.15 = 0.9 is 1 nine times in ten, 0 once): the rounding up of a
## wave's single entries (WaveDirector.scaled_count, each enemy an entry of one)
## would keep every one of them.
extends RefCounted

const MASS: Array[StringName] = [LevelTable.CREEP, Tiers.SHOCK]


## `rows` (the room's waves, lists of {role, elite}) with `scale` of each wave
## (in place; also returned); `rng` the room's own draw.
static func apply(rows: Array, scale: float, rng: RandomNumberGenerator) -> Array:
	if scale >= 1.0 - 0.0001:
		return rows
	for wave: Array in rows:
		var cut := rounded(wave.size() * (1.0 - clampf(scale, 0.0, 1.0)), rng)
		for index in range(wave.size() - 1, -1, -1):
			if cut <= 0:
				break
			var enemy: Dictionary = wave[index]
			var role: StringName = enemy.get("role", &"")
			if not MASS.has(role) or enemy.get("elite", false) or _count(wave, role) <= 1:
				continue
			wave.remove_at(index)
			cut -= 1
	return rows


## `value` rounded down or up by `rng`: up as often as its fraction.
static func rounded(value: float, rng: RandomNumberGenerator) -> int:
	var whole := floori(value)
	return whole + (1 if rng.randf() < value - whole else 0)


static func _count(wave: Array, role: StringName) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy.get("role", &"") == role and not enemy.get("elite", false):
			count += 1
	return count

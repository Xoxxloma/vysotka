## Rules §8ян.9: each wave of a fighting room of either tier has `wave/count_scale` of its enemies,
## the cut taken off its mass only (apply()).
extends RefCounted

const MASS: Array[StringName] = [Roles.CREEP, Roles.SHOCK]


## `rows` (the room's waves, lists of {role, elite}) with `scale` of each wave
## (in place; also returned); `rng` the room's own draw. The share off - (1 - scale) of the
## wave's whole - comes off its mass only (the creeps, tier 2's shock-workers): never an elite,
## another role, a wave's last of its role. Rounded by the draw, as rounding each single entry
## up (WaveDirector.scaled_count) would keep every one of them.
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

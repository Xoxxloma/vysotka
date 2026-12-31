## Rules §8ян.9: wave/count_scale 0.85 the code's (TestCase pins it to 1 for the tables' counts).
## The same runs on tiers 1 and 2 by the same seeds, the knob at 1 and at 0.85 (the
## real rooms as the director builds them, no fight): the fighting rooms' enemies
## 0.85 of them ± 0.03 on each tier, the elites as many, every other role than the
## mass (creeps, shock-workers) as many in each room, no wave empty, the mass's
## every role kept in each wave it was in.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_count_scale33"
const SEEDS := 4
const MASS: Array[StringName] = [&"creep", &"shock"]

var _scene: Node
var _director: RunDirector
## [tier, seed, the fighting room's index] -> its decree (&"" none), as _rooms() met them.
var _decrees: Dictionary = {}


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_code_s_scale_is_0_85() -> bool:
	check_near(WaveDirector.TUNING_DEFAULTS[&"wave/count_scale"], 0.85, "§8ян.9 wave/count_scale 0.85 the code's")
	return true


func test_the_waves_fifteen_percent_fewer_the_roles_kept() -> bool:
	for tier: int in [1, 2]:
		var totals := {"before": 0, "after": 0, "elites_before": 0, "elites_after": 0}
		for seed: int in range(1, SEEDS + 1):
			var before := await _rooms(tier, seed, 1.0)
			var after := await _rooms(tier, seed, 0.85)
			check_eq(after.size(), before.size(), "control: tier %d seed %d the same fighting rooms" % [tier, seed])
			for index in mini(before.size(), after.size()):
				var was: Array = before[index]
				var now: Array = after[index]
				var label := "tier %d seed %d room %d" % [tier, seed, index + 1]
				check_eq(now.size(), was.size(), "%s: as many waves" % label)
				# §8ям.12а: «Тяжёлое решение»'s heavies are counted by the wave as the cut left it - its own rule.
				if _decrees[[tier, seed, index]] != &"heavy":
					check_eq(_others(now), _others(was), "§8ян.9 %s: every role but the mass as it was" % label)
				for wave_index in mini(was.size(), now.size()):
					var old_wave: Array = was[wave_index]
					var new_wave: Array = now[wave_index]
					check(not new_wave.is_empty(), "%s wave %d: not empty" % [label, wave_index + 1])
					for role: StringName in MASS:
						if _count(old_wave, role) > 0:
							check(_count(new_wave, role) > 0, "%s wave %d: its %s kept" % [label, wave_index + 1, role])
					totals["before"] += old_wave.size()
					totals["after"] += new_wave.size()
					totals["elites_before"] += _elites(old_wave)
					totals["elites_after"] += _elites(new_wave)
		var share := float(totals["after"]) / maxf(float(totals["before"]), 1.0)
		print("COUNT33 tier=%d seeds=%d before=%d after=%d share=%.3f elites=%d/%d" % [tier, SEEDS, totals["before"], totals["after"], share, totals["elites_after"], totals["elites_before"]])
		check(totals["before"] > 100, "control: tier %d enemies counted: %d" % [tier, totals["before"]])
		check_near(share, 0.85, "§8ян.9 tier %d: the fighting rooms' enemies x0.85 (%d -> %d)" % [tier, totals["before"], totals["after"]], 0.03)
		check_eq(totals["elites_after"], totals["elites_before"], "§8ян.9 tier %d: the elites as many" % tier)
	return true


## The fighting rooms of tier `tier` by `seed` with the knob at `scale`, in their
## order (the run's met roles as a run has them): each room's waves.
func _rooms(tier: int, seed: int, scale: float) -> Array:
	Tuning.remove_modifiers(SOURCE)
	_knob(&"wave/count_scale", scale)
	# The cut alone: a tier's base adds its rungs to the same scale (§8яю.2, test_alarm's rule).
	_knob(&"alarm/count_step", 0.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var out: Array = []
	var plan := _director.plan()
	for room in range(1, plan.size() + 1):
		if not Tiers.FIGHTING.has(plan.type_of(room)):
			continue
		_director.run.room = room
		_director.start_room()
		await physics_frames(2)
		_decrees[[tier, seed, out.size()]] = _director.decree_id()
		out.append((_director.services.rooms.room_waves as Array).duplicate(true))
		(_director.ctx.waves as WaveDirector).stop()
	_close()
	return out


## The room's roles but the mass, counted (elites apart).
func _others(waves: Array) -> Dictionary:
	var out := {}
	for wave: Array in waves:
		for enemy: Dictionary in wave:
			var role: StringName = enemy.get("role", &"")
			if MASS.has(role) and not enemy.get("elite", false):
				continue
			var key := "%s%s" % [role, " elite" if enemy.get("elite", false) else ""]
			out[key] = int(out.get(key, 0)) + 1
	return out


func _count(wave: Array, role: StringName) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy.get("role", &"") == role and not enemy.get("elite", false):
			count += 1
	return count


func _elites(wave: Array) -> int:
	var count := 0
	for enemy: Dictionary in wave:
		if enemy.get("elite", false):
			count += 1
	return count

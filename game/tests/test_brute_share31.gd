## Rules §8ям.12б (task 31.17b, the author: «немного доработать самих громил -
## чаще их спавнить, но броню только на 30 % врагов»): in tier 1's waves
## roles/brute_share 2 times as many brutes, in creeps' places, the waves' counts
## as they were (tier 2's as they were); in the drum's loop only
## brute/armored_share 0.3 of the waves' brutes and loaders armoured - drawn as
## each comes (WaveDirector, the room's seed), an elite always, one put by no
## wave as before; an unarmoured one takes from the front what from behind.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const SOURCE := &"test_brute_share31"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _count(rows: Array, role: StringName) -> int:
	var count := 0
	for wave: Array in rows:
		count += wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == role and not enemy.get("elite", false)).size()
	return count


func _total(rows: Array) -> int:
	var count := 0
	for wave: Array in rows:
		count += wave.size()
	return count


func test_the_numbers() -> bool:
	check_near(BruteShare.TUNING[&"roles/brute_share"], 2.0, "§8ям.12б roles/brute_share 2")
	check_near(Brute.TUNING[&"brute/armored_share"], 0.3, "§8ям.12б brute/armored_share 0.3")
	return true


## Every room type with a brute, both halves, both paths: tier 1 twice the brutes,
## a creep less each, the waves' counts kept; tier 2 as it was.
func test_tier_1_has_twice_the_brutes_the_waves_as_many() -> bool:
	var rooms := 0
	for type: StringName in [TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE]:
		for second_half: bool in [false, true]:
			for path: StringName in [TierPlan.FLATS, TierPlan.STAIRS]:
				for tier: int in [1, 2]:
					Tuning.remove_modifiers(SOURCE)
					var now := TierPlan.waves_of(type, second_half, true, path, LevelTable.CREEP, [], tier)
					_knob(&"roles/brute_share", 1.0)
					var before := TierPlan.waves_of(type, second_half, true, path, LevelTable.CREEP, [], tier)
					var label := "%s %s %s tier %d" % [type, "2nd half" if second_half else "1st half", path, tier]
					var brutes := _count(before, LevelTable.BRUTE)
					if brutes == 0:
						continue
					rooms += 1
					check_eq(_count(now, LevelTable.BRUTE), brutes * 2 if tier == 1 else brutes, "§8ям.12б %s: the brutes" % label)
					check_eq(_total(now), _total(before), "%s: as many enemies" % label)
					check_eq(now.size(), before.size(), "%s: as many waves" % label)
	check(rooms >= 8, "control: rooms with brutes %d" % rooms)
	return true


## Brutes and loaders through a wave of the loop's room: about brute/armored_share
## armoured, the same by the same seed; at 0 none, at 1 all; an elite always.
func test_the_waves_armour_a_share_drawn_by_the_room() -> bool:
	_knob(Guards.PRESET_KEY, float(Guards.LOOP_PRESET))
	Guards.new_run()
	var layout := RoomLayout.new()
	layout.size = Vector2(30.0, 30.0)
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 12.0)
	add_node(player)
	await physics_frames(2)
	var armoured := 0
	var spawned := 0
	var first: Array[bool] = []
	for seed in 12:
		for scene: PackedScene in [BRUTE_SCENE, LOADER_SCENE]:
			var pattern := await _spawned_armour(arena, player, scene, 1000 + seed, 5)
			if seed == 0 and scene == BRUTE_SCENE:
				first = pattern
			armoured += pattern.count(true)
			spawned += pattern.size()
	check_near(float(armoured) / float(spawned), 0.3, "§8ям.12б about 30 %% armoured: %d of %d" % [armoured, spawned], 0.12)
	check_eq(await _spawned_armour(arena, player, BRUTE_SCENE, 1000, 5), first, "the same seed, the same armour")
	_knob(&"brute/armored_share", 0.0)
	check(not (await _spawned_armour(arena, player, BRUTE_SCENE, 2000, 6)).has(true), "at 0: none")
	_knob(&"brute/armored_share", 1.0)
	check(not (await _spawned_armour(arena, player, LOADER_SCENE, 2001, 6)).has(false), "at 1: all")
	_knob(&"brute/armored_share", 0.0)
	var elites := await _spawned_armour(arena, player, BRUTE_SCENE, 2002, 3, true)
	check(elites.size() == 3 and not elites.has(false), "§8ям.12б an elite as it was: armoured")
	return true


## `count` of `scene` out of a WaveDirector started with seed `seed`: which wear armour.
func _spawned_armour(arena: Arena, player: Player, scene: PackedScene, seed: int, count: int, elite: bool = false) -> Array[bool]:
	var waves := WaveDirector.new()
	add_node(waves)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	waves.start([] as Array[WaveDef], arena, player, rng)
	var out: Array[bool] = []
	var made: Array[Node3D] = []
	for i in count:
		made.append(waves.call(&"_spawn_enemy", scene, Vector3(float(i) * 2.0 - 4.0, 0.0, -6.0), elite))
	await physics_frames(1)
	for enemy in made:
		out.append(enemy != null and (enemy as Brute).armor() != null)
	waves.stop()
	waves.queue_free()
	await physics_frames(1)
	return out


## An unarmoured brute (its draw past the share) takes from the front what from
## behind; an armoured one (the control) less from the front than it.
func test_one_without_armour_is_hit_from_the_front_as_from_behind() -> bool:
	_knob(Guards.PRESET_KEY, float(Guards.LOOP_PRESET))
	_knob(Strike.GRAB_KEY, 0.0)
	Guards.new_run()
	var bare_front := -1.0
	for roll: float in [0.9, 0.1]:
		var brute := BRUTE_SCENE.instantiate() as Brute
		brute.setup(null, null)
		brute.armored_roll = roll
		add_node(brute)
		await physics_frames(2)
		brute.face(Vector3.FORWARD)
		var front := Node3D.new()
		add_node(front)
		front.global_position = Vector3(0.3, 0.0, -1.5)
		var behind := Node3D.new()
		add_node(behind)
		behind.global_position = Vector3(-0.3, 0.0, 1.5)
		await physics_frames(1)
		var from_front := _blow(brute, 8.0, front)
		var from_behind := _blow(brute, 8.0, behind)
		if roll > 0.3:
			check(brute.armor() == null, "§8ям.12б its draw past 0.3: no armour")
			check_near(from_front, from_behind, "§8ям.12б unarmoured: from the front as from behind", 0.001)
			bare_front = from_front
		else:
			check(brute.armor() != null, "control: its draw under 0.3, armoured")
			check(from_front < bare_front, "control: armoured, less from the front than the unarmoured one (%.1f against %.1f)" % [from_front, bare_front])
		brute.queue_free()
		await physics_frames(1)
	return true


func _blow(enemy: Enemy, amount: float, from: Node) -> float:
	var before := enemy.health.hp
	enemy.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, from, Vector3.ZERO, 0.0, &""))
	return before - enemy.health.hp

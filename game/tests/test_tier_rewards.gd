## Task 6 (rules §8а.9), the rewards of the tier: after a skirmish scrap or
## nothing (a choice on the flats), after a fight and the horde a choice of two
## (three on the stairs), an elite room none; in a choice never scrap, never two
## alike, -psychosis only from 30, nothing past the run's caps (the drum's
## recharge not under 4 s, the fists not over +30 %); taken one, the others are
## gone; the lasting ones on the knobs till a new run; the paths' numbers.
extends TestCase

const SOURCE := &"test_tier_rewards"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _taken: Array = []


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in TierRewards.TUNING:
		Tuning.set_value(key, TierRewards.TUNING[key])
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	if Events.reward_taken.is_connected(_on_taken):
		Events.reward_taken.disconnect(_on_taken)


func _on_taken(reward: StringName, amount: float) -> void:
	_taken.append([reward, amount])


func _build() -> void:
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	for key: StringName in TierRewards.TUNING:
		Tuning.set_value(key, TierRewards.TUNING[key])
	# §8а: these rewards are `run/rewards` 0's - at 1 (the game's) §8б takes their place.
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 0.0)
	# No screen before the climb (§8а.14а): the run starts in room 1.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_taken = []
	Events.reward_taken.connect(_on_taken)
	_director.begin(5150)
	await physics_frames(3)


## Enters a room of `type` on `path` and clears it.
func _room(type: StringName, path: StringName) -> void:
	var plan := _director.run.tier
	for room in range(1, plan.size() + 1):
		if plan.type_of(room) == type:
			_director.run.room = room
			break
	_director.run.path = path
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			break
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	await physics_frames(2)


func _kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for pickup in _director.get_rewards():
		out.append(pickup.reward)
	return out


func test_a_choice_of_two_after_a_fight_three_on_the_stairs() -> bool:
	await _build()
	await _room(TierPlan.FIGHT, TierPlan.FLATS)
	var kinds := _kinds()
	check_eq(kinds.size(), 2, "§8а.9 after a fight: a choice of two")
	check(kinds.size() < 2 or kinds[0] != kinds[1], "two different things")
	check(not kinds.has(TierRewards.SCRAP), "never scrap in a choice")
	check(not kinds.has(TierRewards.PSYCHOSIS), "no -psychosis under 30")
	await _room(TierPlan.HORDE, TierPlan.STAIRS)
	check_eq(_kinds().size(), 3, "§8а.9 the horde on the stairs: a choice of three")
	await _room(TierPlan.ELITE, TierPlan.FLATS)
	check(_kinds().is_empty(), "§8а.9 an elite room: no reward but its module")
	return true


func test_taking_one_takes_the_others_away_and_gives_it() -> bool:
	await _build()
	await _room(TierPlan.FIGHT, TierPlan.FLATS)
	var rewards := _director.get_rewards()
	check_eq(rewards.size(), 2, "control: a choice")
	if rewards.size() < 2:
		return true
	var first := rewards[0]
	var other := rewards[1]
	var kind := first.reward
	first.taken.emit(first)
	check(other.is_queued_for_deletion(), "§8а.9 taken one, the other is gone")
	check(_director.get_rewards().is_empty(), "nothing left to take")
	check(not _taken.is_empty() and _taken[0][0] == kind, "Events.reward_taken %s" % [_taken])
	await physics_frames(2)
	return true


func test_a_skirmish_pays_scrap_or_nothing_and_on_the_flats_a_choice() -> bool:
	await _build()
	var paid := 0
	var nothing := 0
	for seed_value in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		if TierRewards.skirmish_pays(rng):
			paid += 1
		else:
			nothing += 1
	check(paid > 10 and nothing > 10, "§8а.9 scrap or nothing, as often: %d / %d" % [paid, nothing])
	var scrap_before := _director.run.scrap
	await _room(TierPlan.SKIRMISH, TierPlan.STAIRS)
	check(_kinds().is_empty(), "a skirmish off the flats: no choice")
	var gained := _director.run.scrap - scrap_before
	check(gained == 0 or gained == 15, "scrap 10 x 1.5 on the stairs, or nothing: %d" % gained)
	await _room(TierPlan.SKIRMISH, TierPlan.FLATS)
	check_eq(_kinds().size(), 2, "§8а.9 on the flats a choice after a skirmish too")
	return true


func test_the_lasting_rewards_sit_on_the_knobs_with_their_caps() -> bool:
	await _build()
	var punch := Tuning.f(&"fists/damage_scale", 1.0)
	_director.call(&"_give", TierRewards.PUNCH, 0.1)
	check_near(Tuning.f(&"fists/damage_scale", 1.0), punch * 1.1, "§8а.9 +10 % to the fists", 0.001)
	for i in 5:
		_director.call(&"_give", TierRewards.PUNCH, 0.1)
	check_near(Tuning.f(&"fists/damage_scale", 1.0), punch * 1.3, "never over +30 %", 0.001)
	var base_cooldown := Tuning.base(&"drum/cooldown", 10.0)
	for i in 10:
		_director.call(&"_give", TierRewards.DRUM, 0.1)
	check_near(Tuning.f(&"drum/cooldown", 10.0), maxf(4.0, base_cooldown * 0.0), "§8а.9 the drum's recharge never under 4 s", 0.001)
	var max_hp := Tuning.f(&"player/max_hp", 100.0)
	_director.call(&"_give", TierRewards.MAX_HP, 15.0)
	check_near(Tuning.f(&"player/max_hp", 100.0), max_hp + 15.0, "+15 to the hero's health, on player/max_hp", 0.001)
	var candidates := TierRewards.candidates(0.0, _director.run.punch, _director.run.drum_cut, base_cooldown)
	check(not candidates.has(TierRewards.PUNCH) and not candidates.has(TierRewards.DRUM), "at their caps they are offered no more: %s" % [candidates])
	_director.begin(5151)
	await physics_frames(2)
	check_near(Tuning.f(&"fists/damage_scale", 1.0), punch, "a new run: the fists as they were", 0.001)
	check_near(Tuning.f(&"player/max_hp", 100.0), max_hp, "and the health", 0.001)
	return true


## Rules §8а.8 (R-36): a room whose place the vents borrowed from the stairs
## rewards as the vents do.
func test_a_borrowed_place_rewards_by_the_path_chosen() -> bool:
	await _build()
	for template in TierPlan.pool(TierPlan.VENT):
		for mirrored: bool in [false, true]:
			_director.run.tier_used[TierPlan.room_key(template, mirrored)] = true
	await _room(TierPlan.FIGHT, TierPlan.VENT)
	var info := _director.room_info()
	check(info["place_path"] != TierPlan.VENT, "control: the vents spent, the place borrowed from %s" % info["place_path"])
	check_eq(info["path"], TierPlan.VENT, "R-36 the room is the vents'")
	var rewards := _director.get_rewards()
	check_eq(rewards.size(), 2, "the vents' choice of two, not the stairs' three")
	for pickup in rewards:
		check_near(pickup.amount, TierRewards.amount(pickup.reward, TierPlan.VENT), "%s by the vents' numbers" % pickup.reward, 0.001)
	return true


func test_psychosis_from_30_and_the_paths_numbers() -> bool:
	check(not TierRewards.candidates(29.0, 0.0, 0.0, 10.0).has(TierRewards.PSYCHOSIS), "§8а.9 -psychosis not under 30")
	check(TierRewards.candidates(30.0, 0.0, 0.0, 10.0).has(TierRewards.PSYCHOSIS), "from 30 on")
	check_near(TierRewards.amount(TierRewards.HEAL, TierPlan.FLATS), 30.0, "healing 30", 0.001)
	check_near(TierRewards.amount(TierRewards.HEAL, TierPlan.VENT), 21.0, "§8а.6 the vents: the numbers x0.7", 0.001)
	check_near(TierRewards.amount(TierRewards.SCRAP, TierPlan.STAIRS), 15.0, "§8а.6 the stairs: scrap x1.5", 0.001)
	check_near(TierRewards.amount(TierRewards.MAX_HP, TierPlan.STAIRS), 15.0, "the stairs: the rest as they are", 0.001)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 50:
		var drawn := TierRewards.draw(TierRewards.CHOICES, 3, rng)
		check(drawn.size() == 3 and drawn[0] != drawn[1] and drawn[1] != drawn[2] and drawn[0] != drawn[2], "three different things")
	return true

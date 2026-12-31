## Rules §8ях.3: a run through tier 3 - its fighting rooms with tier 3's roles («Пневмопочта»: tier 2's
## workers), «Отдел» no more than `t3/dept_max` a wave as singles; «Начальник отдела» alone in the elite
## room right before the middle rest.
extends TestCase

const SOURCE := &"test_tier3_waves71"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _build() -> void:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"run/start_at_boss", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new(100000.0)
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	var roles: Array[StringName] = [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER,
		Roles.KAMIKAZE, Roles.SHOCK, Roles.LOADER, Roles.WELDER, Roles.INSPECTOR, Roles.FIXER, Roles.FUSED, Roles.CHIEF]
	roles.append_array(Roles.of_tier(OfficeForce.TIER))
	for role: StringName in roles:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, stub, _waves, scenes)


func _clear_room() -> void:
	for step in 1200:
		if _director.state != RunDirector.State.FIGHT:
			return
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	failures.append("room %d.%d was never cleared" % [_director.run.level, _director.run.room])


func _take_door() -> bool:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open():
			door.entered.emit(door.kind)
			await RunSteps.room_built(_director)
			return true
	return false


func test_tier_3_s_rooms_tier_3_s_roles_the_chief_before_the_rest() -> bool:
	_build()
	_director.begin(7120)
	await physics_frames(3)
	if _director.on_stairs():
		RunSteps.answer_finds(_director)
		_director.basement_talk().exit_asked.emit()
		await RunSteps.room_built(_director)
	check_eq(_director.run.level, 3, "control: tier 3")
	var chief_met := false
	var fights := 0
	for step in 14:
		var run := _director.run
		var type := _director.plan().type_of(run.room)
		if Tiers.FIGHTING.has(type):
			var rows: Array = _director.services.rooms.room_waves
			var roles: Array[StringName] = OfficeForce.roles_of(rows)
			if ChiefRoom.is_chief(_director.plan().rooms[run.room - 1]):
				chief_met = true
				check_eq(roles, [Roles.CHIEF] as Array[StringName], "room %d: the chief alone" % run.room)
				check_eq(_director.plan().type_of(run.room + 1), Tiers.REST, "the rest after him")
			elif run.path != Tiers.VENT:
				fights += 1
				for role in roles:
					check(Roles.of_tier(OfficeForce.TIER).has(role), "room %d (%s): a tier 3 role - %s" % [run.room, run.path, role])
				for wave: Array in rows:
					var clerks := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == Roles.DEPARTMENT).size()
					# The dense room thickens a wave x1.5 after the cap, its clerks too.
					var most := 14 if _director.ctx.waves.crowded else 9
					check(clerks <= most, "room %d: «Отдел» no more than t3/dept_max 9 a wave, x1.5 in a dense room (%d)" % [run.room, clerks])
			await _clear_room()
		if type == Tiers.BOSS or chief_met and fights >= 2:
			break
		if not await _take_door():
			break
	check(chief_met, "the chief's room on the way")
	check(fights >= 1, "control: tier 3's fights seen")
	return true


## Tier 3's real scenes in a room of the run: they come in, fight a while, go down
## - no script error on the way (the roles' scenes from RunDirector's defaults).
func test_tier_3_s_real_enemies_in_a_room() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"run/start_at_boss", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new(100000.0)
	add_node(stub)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var none: Dictionary[StringName, PackedScene] = {}
	_director.setup(_arena, stub, _waves, none)
	_director.begin(7121)
	await physics_frames(3)
	if _director.on_stairs():
		RunSteps.answer_finds(_director)
		_director.basement_talk().exit_asked.emit()
		await RunSteps.room_built(_director)
	check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight")
	await seconds(4.0)
	var seen: Array[StringName] = []
	for enemy in _waves.get_enemies():
		var role: Variant = enemy.get(&"role")
		if role is StringName and not seen.has(role):
			seen.append(role)
	check(not seen.is_empty(), "they came in: %s" % [seen])
	for role in seen:
		check(Roles.of_tier(OfficeForce.TIER).has(role) or _director.run.path == Tiers.VENT, "a tier 3 role: %s" % role)
	await _clear_room()
	return true

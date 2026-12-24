## Golden prints of the run (engineering §8): plans, layouts, waves, roles, damage keys, tiers' numbers,
## enemy scenes and the run log's shape, each a sorted file in tests/golden/ on the game's defaults.
## A changed line fails with the first DIFF_LINES of the difference; GOLDEN111_WRITE=1 writes anew.
extends TestCase

const DIR := "res://tests/golden/"
const WRITE_ENV := "GOLDEN111_WRITE"
const DIFF_LINES := 20
## The plans' seeds (1..PLAN_SEEDS) on each tier.
const PLAN_SEEDS := 30
## The waves' seeds (1..WAVE_SEEDS) on each tier and path.
const WAVE_SEEDS := 10
const TIERS: Array[int] = [1, 2, 3, 4]
## The dress seeds of the layouts; the second one spreads a fork's doors too.
const DRESS_SEEDS: Array[int] = [1, 7]
## Draws sampled for the roles an elite may be.
const ELITE_DRAWS := 64
const ENEMIES_DIR := "res://enemies/"
const POSTAL := preload("res://rooms/postal_rooms.gd")

## The room _compose() made last is a crowded one (TierComposer.crowded).
var _crowd: bool = false
const ENEMY_SCRIPT := preload("res://enemies/enemy.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
## The log's run: its seed, its rooms, its log's folder, its knobs' source.
const LOG_SEED := 11103
const LOG_ROOMS := 3
const LOG_DIR := "user://test_golden111_logs"
const LOG_SOURCE := &"test_golden111"
## The log's run off the defaults only where the harness needs it, not the rules: no basement's
## talk and no hall (the run begins in the tier's room 1), the waves at once, no door's dark.
const LOG_PINS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0, &"room/fade": 0.0,
}
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

## The bases off their defaults when the test began (another file's leak): put back after it.
var _changed: Array[Dictionary] = []
var _layouts: Dictionary[StringName, RoomLayout] = {}


## The run as the game ships it (a new test file has no shared pins): a base another file left off
## its default put back to it for the test.
func pin() -> void:
	super()
	_changed = Tuning.changed_values()
	Tuning.reset_all()


func cleanup() -> void:
	Tuning.remove_modifiers(LOG_SOURCE)
	# The log's run lays the soft start's fall on its first rooms; the run is over with the test.
	TierPlan.SOFT_START.clear()
	if tree != null:
		tree.paused = false
	var logs := ProjectSettings.globalize_path(LOG_DIR)
	if DirAccess.dir_exists_absolute(logs):
		for file in DirAccess.get_files_at(logs):
			DirAccess.remove_absolute(logs.path_join(file))
	for row: Dictionary in _changed:
		var key: StringName = row["key"]
		var value: float = row["value"]
		Tuning.set_value(key, value)
	_changed = []
	_layouts.clear()
	super()


# --- the goldens ----------------------------------------------------------------------------

## TierPlan.build of seeds 1..PLAN_SEEDS on tiers 1-4 (and the roof): each room's type, half,
## fork, ordinal, decree; every way through it (TierPlan.paths_of) with its doors and decrees.
func test_plan() -> bool:
	var lines := PackedStringArray()
	var tiers: Array[int] = []
	tiers.assign(TIERS)
	if Tiers.roof_level() > 0:
		tiers.append(Tiers.roof_level())
	lines.append("levels=%d roof=%d start=%d" % [Tiers.levels(), Tiers.roof_level(), Tiers.start_tier()])
	for tier in tiers:
		for run_seed in range(1, PLAN_SEEDS + 1):
			var plan := TierPlan.build(run_seed, tier)
			var head := "t%d s%02d" % [tier, run_seed]
			lines.append("%s size=%d forks=%s skirmishes_out=%d first=%s mean=%s" % [head, plan.size(), _val(plan.forks()), plan.removed_skirmishes, TierPlan.first_path(run_seed, tier), _num(plan.estimate_sec())])
			for index in plan.rooms.size():
				lines.append("%s r%02d %s" % [head, index + 1, _val(plan.rooms[index])])
			for walk: Dictionary in TierPlan.paths_of(run_seed, tier):
				var rooms := PackedStringArray()
				var walked: Array = walk["rooms"]
				for room: Dictionary in walked:
					rooms.append("%s/%s/%s" % [room["type"], room["decree"], room["path"]])
				lines.append("%s walk %s : %s" % [head, _val(walk["doors"]), " ".join(rooms)])
	_golden("plan", lines)
	return true


## RoomTemplates.make of every place of the tiers' pools (plain and mirrored) and of the tiers'
## own rooms: size, doors, spawns, obstacles, kits, hazards, ways in; the tier 3 post's things
## (PostalRooms.lay) and tier 2's machines (Workshops.lay) on the rooms that take them.
func test_layout() -> bool:
	var lines := PackedStringArray()
	for id in _layout_ids():
		for mirrored: bool in [false, true]:
			if mirrored and not RoomTemplates.can_mirror(id):
				continue
			for dress in DRESS_SEEDS:
				var key := "%s/%s/s%d" % [id, "m" if mirrored else "n", dress]
				var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), dress, dress == DRESS_SEEDS[-1])
				_layout_lines(key, layout, lines)
				if POSTAL.ROOMS.has(id):
					var post := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), dress)
					lines.append("%s post laid=%d" % [key, POSTAL.lay(post)])
					_kit_lines(key + " post", post, lines)
				if String(id).begins_with(PlaceKit.T2_PREFIX):
					var shop := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), dress)
					lines.append("%s machines %s" % [key, _val(Workshops.lay(shop, 3, hash([dress, id, &"machines"]), true))])
					_hazard_lines(key + " machines", shop, lines)
	_golden("layout", lines)
	return true


## The waves of every fighting room of seeds 1..WAVE_SEEDS on tiers 1-4 on each path, composed
## by the public steps the director takes: TierPlan.waves_of, role_shares, the soft start,
## Workforce (tier 2's workers), TierForce (tiers 3-4: OfficeForce, PalaceForce).
func test_waves() -> bool:
	var lines := PackedStringArray()
	for tier in TIERS:
		for run_seed in range(1, WAVE_SEEDS + 1):
			var plan := TierPlan.build(run_seed, tier)
			for path in Tiers.PATHS:
				var met := {}
				var ordinal := 0
				for index in plan.rooms.size():
					var room: Dictionary = plan.rooms[index]
					if not Tiers.FIGHTING.has(room["type"]):
						continue
					ordinal += 1
					var layout := _layout_for(path, tier, index)
					var rows := _compose(plan, index, ordinal, path, run_seed, met, layout)
					var head := "t%d s%02d %s r%02d %s o%d %s" % [tier, run_seed, path, index + 1, room["type"], ordinal, layout.id]
					lines.append("%s crowd=%d" % [head, 1 if _crowd else 0])
					for wave in rows.size():
						var enemies: Array = rows[wave]
						lines.append("%s w%d %s" % [head, wave + 1, _wave_text(enemies)])
	_golden("waves", lines)
	return true


## Each role: its scene, the tiers whose forces bring it, whether it may come elite, the keys a
## tier scales on it (Tiers.enemy_keys).
func test_roles() -> bool:
	var lines := PackedStringArray()
	var tiers_of := _role_tiers()
	var elites := _elite_roles()
	var scaled := Tiers.enemy_keys()
	var roles: Array[StringName] = []
	roles.assign(Roles.TABLE.keys())
	for role: StringName in tiers_of:
		if not roles.has(role):
			roles.append(role)
	for role in roles:
		var scene: String = Roles.scene_of(role) if Roles.TABLE.has(role) else "-"
		var keys := PackedStringArray()
		var script_path := "-"
		if scene != "-":
			var node := (load(scene) as PackedScene).instantiate()
			var own_script := node.get_script() as Script
			script_path = own_script.resource_path if own_script != null else "-"
			for key in _own_keys(own_script):
				if scaled.has(key):
					keys.append(String(key))
			node.free()
		keys.sort()
		lines.append("%s scene=%s script=%s tiers=%s elite=%d" % [role, scene, script_path, _val(tiers_of.get(role, [])), 1 if elites.has(role) else 0])
		lines.append("%s scaled=%s" % [role, ",".join(keys)])
	_golden("roles", lines)
	return true


## Per enemy scene: the keys of its tables (its scripts' and the helpers' its own script keeps)
## that are blows it deals (Enemy.deals: its elite and «Злые» scale them), with whether its role's
## name is their prefix and whether a tier scales them; the keys a copy's share scales besides
## (Enemy.COPY_SCALED). The Brigade is no Enemy: its blows are scaled where they strike.
func test_damage_keys() -> bool:
	var lines := PackedStringArray()
	var scaled := Tiers.enemy_keys()
	for key in ENEMY_SCRIPT.COPY_SCALED:
		lines.append("(copy) %s tier=%d" % [key, 1 if scaled.has(key) else 0])
	for file in _enemy_scenes():
		var node := (load(ENEMIES_DIR + file) as PackedScene).instantiate()
		var enemy := node as Enemy
		if enemy != null:
			var role := String(enemy.role)
			for key in _blow_keys(node.get_script() as Script):
				if enemy.deals(key):
					var own := not role.is_empty() and String(key).begins_with(role + "/")
					lines.append("%s role=%s %s own=%d tier=%d" % [file, role, key, 1 if own else 0, 1 if scaled.has(key) else 0])
		node.free()
	_golden("damage_keys", lines)
	return true


## Tiers' numbers: every knob of Tiers by tier (Tiers.knob), what each tier multiplies each
## enemy key by (Tiers.scale_of), the paths' keys (TierDef.routes), the run's levels.
func test_tier_numbers() -> bool:
	var lines := PackedStringArray()
	var levels: Array[int] = [1, 2, 3, 4]
	if Tiers.roof_level() > 0:
		levels.append(Tiers.roof_level())
	lines.append("count=%d levels=%d roof=%d start=%d" % [Tiers.count(), Tiers.levels(), Tiers.roof_level(), Tiers.start_tier()])
	var names := {}
	for key: StringName in Tiers.TUNING:
		lines.append("tuned %s %s" % [key, _num(Tiers.tuned(key))])
		var text := String(key)
		if text.length() > 3 and text[0] == "t" and text[1].is_valid_int() and text[2] == "/":
			names[text.substr(3)] = true
	for tier in levels:
		var def := Tiers.def(tier)
		var named := def.name_key if def.name_key != &"" and not def.roof else &"-"  # the tiers' names only, as the golden was made
		lines.append("t%d routes=%s name_key=%s roof=%d" % [tier, _val(def.routes), named, 1 if Tiers.is_roof(tier) else 0])
		if tier == 1:
			continue
		for name: String in names:
			if _tier_has(name, tier):
				lines.append("t%d knob %s %s" % [tier, name, _num(Tiers.knob(name, tier))])
		for key in Tiers.enemy_keys():
			lines.append("t%d scale %s %s" % [tier, key, _num(Tiers.scale_of(key, tier))])
	_golden("tier_numbers", lines)
	return true


## Every scene of enemies/: its own nodes (path, class, script), the bodies' and areas' layers
## and masks, the rays' masks, the shapes' kind and size.
func test_enemy_scenes() -> bool:
	var lines := PackedStringArray()
	for file in _enemy_scenes():
		var node := (load(ENEMIES_DIR + file) as PackedScene).instantiate()
		_node_lines(file, ".", node, node, lines)
		node.free()
	_golden("enemy_scenes", lines)
	return true


## True when Tiers.knob(`name`, `tier`) has a key to read: t2..t<tier> (the roof t2) holds it.
static func _tier_has(name: String, tier: int) -> bool:
	var top := 2 if Tiers.is_roof(tier) else mini(tier, Tiers.MOST)
	for at in range(2, top + 1):
		if Tiers.TUNING.has(StringName("t%d/%s" % [at, name])):
			return true
	return false


## The director's room info as each of the run's first LOG_ROOMS rooms begins and the run log's
## record after them: keys and their types (not the values: times and counts of a fight vary).
## A director, an arena, stub enemies and a stub hero - no main scene.
func test_log_snapshot() -> bool:
	for key: StringName in LOG_PINS:
		Tuning.add_modifier(LOG_SOURCE, key, Tuning.Op.SET, LOG_PINS[key])
	var arena := add_node(Arena.new()) as Arena
	var player := add_node(HeroStub.new()) as Node3D
	var waves := add_node(WaveDirector.new()) as WaveDirector
	var director := add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in Roles.TABLE:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	var run_log := RunLog.new()
	run_log.directory = LOG_DIR
	add_node(run_log)
	run_log.setup(director, null, player, waves)
	var infos: Array[RoomInfo] = []
	director.room_started.connect(func(info: RoomInfo) -> void: infos.append(info))
	director.begin(LOG_SEED)
	await physics_frames(3)
	for room in LOG_ROOMS:
		if not await _clear_room(director, waves):
			return true
		if room + 1 < LOG_ROOMS and not await _through_door(arena):
			return true
	check_eq(infos.size(), LOG_ROOMS, "control: %d rooms began" % LOG_ROOMS)
	var lines := PackedStringArray()
	for index in infos.size():
		_shape_lines("room%d info" % (index + 1), _fields(infos[index]), lines)
	var record := run_log.snapshot()
	for part: String in ["header", "result", "tier"]:
		if record.has(part):
			_shape_lines("log " + part, record[part], lines)
	var rooms: Array = record.get("rooms", [])
	lines.append("log rooms=%d" % rooms.size())
	for index in rooms.size():
		_shape_lines("log room%d" % (index + 1), rooms[index], lines)
	var events: Array = record.get("events", [])
	var kinds := {}
	for event: Variant in events:
		var keys := PackedStringArray()
		if event is Dictionary:
			for key: Variant in event:
				keys.append(str(key))
		keys.sort()
		kinds["log event %s keys=%s" % [str((event as Dictionary).get("type", "?")) if event is Dictionary else type_string(typeof(event)), ",".join(keys)]] = true
	for line: String in kinds:
		lines.append(line)
	_golden("log_snapshot", lines)
	return true


## Kills every enemy of the room until the director leaves its fight; false when it never does.
func _clear_room(director: RunDirector, waves: WaveDirector) -> bool:
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			return true
		for enemy in waves.get_enemies():
			var health := enemy.get_node_or_null(^"Health") as Health
			if health != null:
				health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	check(false, "room %d.%d was never cleared" % [director.run.level, director.run.room])
	return false


## Through the room's first open door; false with none.
func _through_door(arena: Arena) -> bool:
	for step in 120:
		for door in arena.get_doors():
			if door.is_open():
				door.entered.emit(door.kind)
				await physics_frames(3)
				return true
		await physics_frames(1)
	check(false, "no open door")
	return false


## The keys of `value` (a dictionary) with their types, one a line; a nested dictionary's keys
## under its key.
## A contract's fields by name (RoomInfo), as a dictionary for its shape.
static func _fields(contract: Object) -> Dictionary:
	var out := {}
	for property: Dictionary in contract.get_property_list():
		var usage: int = property["usage"]
		var field: StringName = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[field] = contract.get(field)
	return out


static func _shape_lines(head: String, value: Variant, lines: PackedStringArray) -> void:
	if value is not Dictionary:
		lines.append("%s %s" % [head, type_string(typeof(value))])
		return
	var dict: Dictionary = value
	for key: Variant in dict:
		var item: Variant = dict[key]
		lines.append("%s %s %s" % [head, key, type_string(typeof(item))])
		if item is Dictionary:
			_shape_lines("%s %s." % [head, key], item, lines)


# --- composing --------------------------------------------------------------------------------

## The waves of fighting room `index` (from 0) of `plan` on `path` (its `ordinal` among the
## fighting rooms), as the director composes them; `met`: tier 2's roles met so far (grows).
func _compose(plan: TierPlan, index: int, ordinal: int, path: StringName, run_seed: int, met: Dictionary, layout: RoomLayout) -> Array:
	_crowd = false
	var room: Dictionary = plan.rooms[index]
	if ChiefRoom.is_chief(room):
		return ChiefRoom.waves()
	var tier := plan.number
	var type: StringName = room["type"]
	var second: bool = room["second_half"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, tier, path, index, &"golden"])
	var workers := tier != 1 and (path != Tiers.VENT or tier != 2)
	var assigned: Array[StringName] = []
	if workers:
		assigned = Workforce.assign(met, ordinal, Workforce.rooms_left(plan, index + 1, path, false), false)
	var elite := Workforce.elite_role(second, met, rng, type == Tiers.ELITE) if workers else TierPlan.elite_role(second, rng, 1)
	var specials := TierPlan.late_specials(type, second, rng)
	var rows := TierPlan.waves_of(type, second, true, path, elite, specials, tier, 1.0)
	if not workers:
		var shares := RandomNumberGenerator.new()
		shares.seed = hash([run_seed, tier, path, index, &"shares"])
		rows = TierPlan.role_shares(rows, ordinal, second, shares, workers)
	if TierPlan.SOFT_START.covers(tier, ordinal):
		rows = TierPlan.SOFT_START.creeps_only(rows)
	if workers:
		rows = Workforce.compose_mix(rows, ordinal, met, assigned, 0, 0)
		var composer := TierForce.compose_room(rows, tier, path, ordinal, second, layout, false, hash([run_seed, tier, path, index, &"force"]))
		_crowd = composer != null and composer.crowded
		for role: StringName in Workforce.roles_of(rows):
			if Roles.of_tier(2).has(role):
				met[role] = true
	return rows


## The place a fighting room stands in: its path's pool on `tier` in turn by the room's index.
func _layout_for(path: StringName, tier: int, index: int) -> RoomLayout:
	var pool := RoomTemplates.tier_pool(path, tier)
	var id: StringName = pool[index % pool.size()]
	if not _layouts.has(id):
		_layouts[id] = RoomTemplates.make(id, false, AssemblyPicks.new(), 1)
	return _layouts[id]


static func _wave_text(wave: Array) -> String:
	var out := PackedStringArray()
	for enemy: Dictionary in wave:
		var elite: bool = enemy.get("elite", false)
		var text := str(enemy.get("role", "?")) + ("*" if elite else "")
		var rest := {}
		for key: Variant in enemy:
			if str(key) != "role" and str(key) != "elite":
				rest[key] = enemy[key]
		if not rest.is_empty():
			text += _val(rest)
		out.append(text)
	return " ".join(out)


# --- roles ---------------------------------------------------------------------------------------

## role -> the tiers whose forces bring it (tier 1's tables, tier 2's workers, OfficeForce with
## the chief, PalaceForce).
static func _role_tiers() -> Dictionary:
	var by_tier: Dictionary[int, Array] = {
		1: [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE],
		2: Roles.of_tier(2),
		3: Roles.of_tier(OfficeForce.TIER) + [Roles.CHIEF],
		4: Roles.of_tier(PalaceForce.TIER),
	}
	var out := {}
	for tier: int in by_tier:
		for role: StringName in by_tier[tier]:
			if not out.has(role):
				out[role] = []
			(out[role] as Array).append(tier)
	return out


## The roles an elite may be: drawn from tier 1's and tier 2's elite rolls (every role met,
## either half, an elite room or not) and the institution's and the palace's lists.
static func _elite_roles() -> Dictionary:
	var out := {}
	var met := {}
	for role: StringName in Workforce.ALL:
		met[role] = true
	for draw in ELITE_DRAWS:
		for second: bool in [false, true]:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([draw, second, &"elite"])
			out[TierPlan.elite_role(second, rng, 1)] = true
			out[Workforce.elite_role(second, met, rng, false)] = true
			out[Workforce.elite_role(second, met, rng, true)] = true
	for role: StringName in Roles.elites(OfficeForce.TIER) + Roles.elites(PalaceForce.TIER):
		out[role] = true
	return out


## The keys of the tuning tables of `script` and of its bases down to Enemy (not Enemy's own).
static func _own_keys(top: Script) -> Array[StringName]:
	var out: Array[StringName] = []
	var at := top
	while at != null and at != ENEMY_SCRIPT:
		for key in _table_keys(at):
			if not out.has(key):
				out.append(key)
		at = at.get_base_script()
	return out


## _own_keys of `top` and the keys of the *TUNING* tables of the helper scripts `top` keeps as
## constants, another enemy's script not (the boss's moves, the brute's leap: its _tuning merges them).
static func _blow_keys(top: Script) -> Array[StringName]:
	var out := _own_keys(top)
	var constants := top.get_script_constant_map()
	for name: String in constants:
		if constants[name] is not Script:
			continue
		var helper: Script = constants[name]
		if helper == ENEMY_SCRIPT or helper.get_base_script() != null:
			continue
		for key in _table_keys(helper):
			if not out.has(key):
				out.append(key)
	return out


## The keys of the dictionaries of `script`'s own constants named *TUNING*.
static func _table_keys(of: Script) -> Array[StringName]:
	var out: Array[StringName] = []
	var constants := of.get_script_constant_map()
	for name: String in constants:
		if not name.contains("TUNING") or constants[name] is not Dictionary:
			continue
		for key: Variant in constants[name]:
			out.append(StringName(str(key)))
	return out


static func _enemy_scenes() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		if file.get_extension() == "tscn":
			out.append(file)
	out.sort()
	return out


# --- layouts and scenes as text -------------------------------------------------------------------

## The places of the tiers' pools and the tiers' own rooms (rest, bosses, the chief's, the stairs,
## the basement, the hall, the roof).
static func _layout_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier in TIERS:
		for path in Tiers.PATHS:
			for id in RoomTemplates.tier_pool(path, tier):
				if not out.has(id):
					out.append(id)
	for id: StringName in [PlaceKit.TIER_REST, RoomTemplates.TIER_BOSS, TierDef.boss_def(TierDef.CONDUCTOR).arena, RoomTemplates.T3_CHIEF_ROOM, RoomTemplates.BASEMENT, RoomTemplates.LOBBY, RoomTemplates.STAIRWAY, RoomTemplates.ROOF]:
		if not out.has(id):
			out.append(id)
	return out


static func _layout_lines(key: String, layout: RoomLayout, lines: PackedStringArray) -> void:
	lines.append("%s id=%s size=%s surface=%s exit=%s railings=%d neon=%d themes=%s ways_at_once=%d" % [key, layout.id, _val(layout.size), layout.surface, layout.exit_look, 1 if layout.railings else 0, 1 if layout.neon else 0, _val(layout.themes), layout.ways_at_once])
	lines.append("%s spawn=%s enemy_spawns=%s" % [key, _val(layout.player_spawn), _val(layout.enemy_spawns)])
	lines.append("%s doors=%s side_doors=%s" % [key, _val(layout.doors), _val(layout.side_doors)])
	lines.append("%s entries=%s kinds=%s" % [key, _val(layout.entry_points), _val(layout.entry_kinds)])
	for index in layout.obstacles.size():
		lines.append("%s obstacle %02d %s %s break=%s" % [key, index, _val(layout.obstacles[index]), layout.obstacle_kind(index), layout.obstacle_break(index)])
	_kit_lines(key, layout, lines)
	_hazard_lines(key, layout, lines)


## The kits set into the room's places (Assemblies.dress), the spare junk and the taken tube.
static func _kit_lines(key: String, layout: RoomLayout, lines: PackedStringArray) -> void:
	for index in layout.assemblies.size():
		var kit: Dictionary = layout.assemblies[index]
		lines.append("%s kit %02d %s" % [key, index, _val(kit)])
	lines.append("%s spare_junk=%s taken_tube=%d" % [key, _val(layout.spare_junk), layout.taken_tube])


## What hurts or blocks in the room: the shaft, hatches, panels, pipes, barrels, gas, drops,
## belts, presses.
static func _hazard_lines(key: String, layout: RoomLayout, lines: PackedStringArray) -> void:
	lines.append("%s shaft=%s pit=%s hatches=%s drops=%s" % [key, _val(layout.shaft), layout.pit_look, _val(layout.hatches), _val(layout.drops)])
	lines.append("%s panels=%s pipes=%s barrels=%s gas=%s" % [key, _val(layout.panels), _val(layout.pipes), _val(layout.barrels), _val(layout.gas)])
	lines.append("%s belts=%s presses=%s" % [key, _val(layout.belts), _val(layout.presses)])


## `node` and its children of `root`'s own (not the inside of an instanced model).
static func _node_lines(file: String, path: String, node: Node, root: Node, lines: PackedStringArray) -> void:
	var own_script := node.get_script() as Script
	var text := "%s %s %s" % [file, path, node.get_class()]
	if own_script != null:
		text += " script=" + own_script.resource_path.get_file()
	var body := node as CollisionObject3D
	if body != null:
		text += " layer=%d mask=%d" % [body.collision_layer, body.collision_mask]
	var area := node as Area3D
	if area != null:
		text += " monitoring=%d monitorable=%d" % [1 if area.monitoring else 0, 1 if area.monitorable else 0]
	var ray := node as RayCast3D
	if ray != null:
		text += " ray_mask=%d target=%s" % [ray.collision_mask, _val(ray.target_position)]
	var holder := node as CollisionShape3D
	if holder != null:
		text += " disabled=%d %s" % [1 if holder.disabled else 0, _shape(holder.shape)]
	lines.append(text)
	for child in node.get_children():
		if child.owner == root or child.owner == null:
			_node_lines(file, path + "/" + String(child.name), child, root, lines)


static func _shape(shape: Shape3D) -> String:
	var capsule := shape as CapsuleShape3D
	if capsule != null:
		return "capsule r=%s h=%s" % [_num(capsule.radius), _num(capsule.height)]
	var cylinder := shape as CylinderShape3D
	if cylinder != null:
		return "cylinder r=%s h=%s" % [_num(cylinder.radius), _num(cylinder.height)]
	var sphere := shape as SphereShape3D
	if sphere != null:
		return "sphere r=%s" % _num(sphere.radius)
	var box := shape as BoxShape3D
	if box != null:
		return "box %s" % _val(box.size)
	return shape.get_class() if shape != null else "no_shape"


# --- text --------------------------------------------------------------------------------------

static func _num(value: float) -> String:
	var text := "%.3f" % value
	return "0.000" if text == "-0.000" else text


## Any value as one line: floats to 3 places, dictionaries by their keys sorted.
static func _val(value: Variant) -> String:
	match typeof(value):
		TYPE_FLOAT:
			var x: float = value
			return _num(x)
		TYPE_BOOL:
			return "1" if value else "0"
		TYPE_VECTOR2:
			var v: Vector2 = value
			return "(%s,%s)" % [_num(v.x), _num(v.y)]
		TYPE_VECTOR3:
			var v: Vector3 = value
			return "(%s,%s,%s)" % [_num(v.x), _num(v.y), _num(v.z)]
		TYPE_RECT2:
			var r: Rect2 = value
			return "[%s %s]" % [_val(r.position), _val(r.size)]
		TYPE_COLOR:
			var c: Color = value
			return "#(%s,%s,%s,%s)" % [_num(c.r), _num(c.g), _num(c.b), _num(c.a)]
		TYPE_DICTIONARY:
			var dict: Dictionary = value
			var keys := PackedStringArray()
			var by_text := {}
			for key: Variant in dict:
				keys.append(str(key))
				by_text[str(key)] = dict[key]
			keys.sort()
			var parts := PackedStringArray()
			for key in keys:
				parts.append("%s=%s" % [key, _val(by_text[key])])
			return "{" + " ".join(parts) + "}"
		TYPE_OBJECT:
			var resource := value as Resource
			if resource != null and not resource.resource_path.is_empty():
				return resource.resource_path
			return (value as Object).get_class() if value != null else "null"
	if value is Array or value is PackedVector2Array or value is PackedStringArray or value is PackedInt32Array or value is PackedFloat32Array or value is PackedVector3Array:
		var parts := PackedStringArray()
		for item: Variant in value:
			parts.append(_val(item))
		return "[" + " ".join(parts) + "]"
	return str(value)


# --- the golden files ------------------------------------------------------------------------------

## `lines` sorted against tests/golden/<name>.txt; with WRITE_ENV 1 written there instead.
func _golden(name: String, lines: PackedStringArray) -> void:
	lines.sort()
	var path := DIR + name + ".txt"
	if OS.get_environment(WRITE_ENV) == "1":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
		var out := FileAccess.open(path, FileAccess.WRITE)
		check(out != null, "%s: written" % path)
		if out != null:
			out.store_string("\n".join(lines) + "\n")
			out.close()
		print("golden %s: %d lines written" % [name, lines.size()])
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		check(false, "%s: no golden file (write it with %s=1)" % [path, WRITE_ENV])
		return
	var want := PackedStringArray()
	for line in file.get_as_text().split("\n", false):
		want.append(line.trim_suffix("\r"))
	var diff := _diff(want, lines)
	if not diff.is_empty():
		print("golden %s: %d lines differ, the first %d:" % [name, diff.size(), mini(diff.size(), DIFF_LINES)])
		for line in diff.slice(0, DIFF_LINES):
			print("  " + line)
	var leaked := _off_defaults()
	check(diff.is_empty(), "%s: %d of %d lines differ from the golden (%d now)%s; first:\n%s" % [name, diff.size(), want.size(), lines.size(), leaked, "\n".join(diff.slice(0, DIFF_LINES))])


## The lines only in `want` («-») and only in `got` («+»), both sorted, in the order of the text.
static func _diff(want: PackedStringArray, got: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	var j := 0
	while i < want.size() or j < got.size():
		if i < want.size() and j < got.size() and want[i] == got[j]:
			i += 1
			j += 1
		elif j >= got.size() or (i < want.size() and want[i] < got[j]):
			out.append("- " + want[i])
			i += 1
		else:
			out.append("+ " + got[j])
			j += 1
	return out


## A note when the run was not on the game's defaults (a base changed at the start, keys with
## modifiers): a difference may be another test's leak, not the code's.
func _off_defaults() -> String:
	var notes := PackedStringArray()
	for row: Dictionary in _changed:
		notes.append(str(row["key"]))
	var modified := PackedStringArray()
	for key in Tuning.keys():
		if Tuning.has_modifiers(key):
			modified.append(String(key))
	if notes.is_empty() and modified.is_empty():
		return ""
	return " [bases reset at the start: %s; modifiers on: %s]" % [", ".join(notes.slice(0, 8)), ", ".join(modified.slice(0, 8))]

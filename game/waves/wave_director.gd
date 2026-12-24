## Runs the waves of one room (RoomWaves, typed): spawns them at its spawn points or through its ways in, brings
## the next when the current one is dead, thinned or timed out, and reports the room cleared after a beat.
## All randomness comes from the RNG passed to start(): one seed, the same spawn points and order.
class_name WaveDirector
extends RoomWaves

signal wave_started(index: int, total: int)
## Last wave is dead and the clear beat has passed. Emitted once per start().
signal cleared
## An enemy of a wave (an extra too) is in the room, coming in (the run log's first brute, rules §8ж.6).
signal enemy_spawned(enemy: Node3D)


enum State { IDLE, FIGHTING, CLEAR_BEAT, CLEARED, TARGET_DEAD }

const SHUFFLE := preload("res://core/shuffle.gd")
## The one place where the defaults of the wave Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"wave/spawn_telegraph": SPAWN_MARK_SEC,
	&"wave/timeout": 45.0,
	&"wave/clear_beat": 0.8,
	&"wave/min_spawn_distance": 5.0,
	&"wave/spawn_spread": 1.2,
	## Enemies of every entry of a wave times this, rounded up; the elites stay as they were (§8ян.9). The tiers'
	## rooms read it too (WaveThinning); the rounding up keeps a tier's entries of one.
	&"wave/count_scale": 0.85,
	## 0: off. Above 0: the next wave comes once no more than this share of the
	## current wave is alive (0.5: half of it is dead), not sooner than `wave/spawn_telegraph`; the last waits for all.
	&"wave/next_at_alive_share": 0.0,
	## Rules §8: the third wave of the stream comes at no more than 3 of the
	## second alive; with a shooter among them it waits no longer than this.
	&"wave/shooter_grace": 3.0,
	## Rules §8: an enemy coming in from the world is announced at its way
	## in this long before it steps out, never at a way in nearer to the target than
	## wave/entry_min_distance.
	&"wave/entry_warning": 1.0,
	&"wave/entry_min_distance": 4.0,
}
## Why a wave began (last_start_reason): the first wave of the room, the wave
## before it died, or the wave before it ran out of `wave/timeout`.
const REASON_START := &"start"
const REASON_CLEARED := &"cleared"
const REASON_TIMEOUT := &"timeout"
## The wave before it was thinned to `wave/next_at_alive_share`.
const REASON_SHARE := &"share"
## Free space an enemy needs around its spawn position.
const ENEMY_RADIUS := 0.5
const SPREAD_TRIES := 8
## Enemies sent through one way in come this far apart.
const ENTRY_STAGGER := 0.4
const WAY_MOUTH := preload("res://waves/way_mouth.gd")
## Tier 3's typists alive at once (TYPIST_GATE.most).
const TYPIST_GATE := preload("res://waves/typist_gate.gd")
const OPPOSITE_WALLS: Dictionary[StringName, StringName] = {
	&"north": &"south", &"south": &"north", &"east": &"west", &"west": &"east",
}

## Where enemies are added. Empty: they become children of the director.
@export var spawn_parent: Node

## Rules §8в.12: the psychosis' phantoms of a wave, as it
## begins - scenes that come with it, counted in its size and share.
var extras: Callable

## Index of the current wave, -1 before start().
var wave_index: int = -1
var wave_count: int = 0
## Why the current wave began: REASON_START, REASON_CLEARED or REASON_TIMEOUT.
## Set before wave_started goes out; empty before the first wave and after stop().
var last_start_reason: StringName = &""

var _state: State = State.IDLE
var _waves: Array[WaveDef] = []
var _arena: Arena
## §8яи: the ways' clear reaches of `_reach_layout` (by index, radius and its
## floor's pits and cracks: «Капремонт»'s falls - m), the scenes' body widths (path -> m).
var _reach_layout: RoomLayout
var _reaches: Dictionary[String, float] = {}
var _widths: Dictionary[String, float] = {}
## The most of the queue (_spawn_pending) built in one physics tick: a body's build
## is ~9 ms in a window (its look, its toon, its clips).
const SPAWNS_PER_TICK := 1
var _target: Node3D
var _target_health: Health
var _rng: RandomNumberGenerator
var _alive: Array[Node3D] = []
## The enemies the current wave brought, and how many it brought.
var _wave_members: Array[Node3D] = []
var _wave_size: int = 0
var _wave_time: float = 0.0
var _beat_left: float = 0.0
## Enemies of a wave that come later (WaveEntry.delay): {wave, time, scene, elite, apart};
## the ones sent through a way in also {way, due}: they step in at `due` on the room clock.
var _pending: Array[Dictionary] = []
## §8ян.2: the room's enemies out of its count but still in it - the switched-off
## fused (§8т.7): children of this director, they outlived their room (the fused in
## the rest) - stop() frees them.
var _out_of_count: Array[Node3D] = []
## Seconds since start(): the clock of the ways in, which a new wave does not reset.
var _room_time: float = 0.0
## Rules §8ям.7: a decree's say over the room's
## clear - `clear_gate.call() -> bool`, false keeps the room fighting with its
## last wave down (the crowding's tenants still to come: sent after the clear
## they never came in). Those sent come out of the ways meanwhile, as any;
## stop() forgets it.
var clear_gate: Callable = Callable()
## Rules §8ям.9: a decree's own spawn points (the flood's by its
## islands) for the waves that do not come in by the ways (from_world false);
## empty - the room's. stop() forgets them.
var spawn_points: Array[Vector3] = []
## The wave time its alive count first fell to next_alive_max; -1: not yet.
var _low_since: float = -1.0


func _ready() -> void:
	add_to_group(Groups.WAVE_DIRECTORS)
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	advance(delta)


## Starts the room. Stops and removes whatever was running before.
func start(
	waves: Array[WaveDef], arena: Arena, target: Node3D, rng: RandomNumberGenerator
) -> void:
	_forget()
	_waves = waves.duplicate()
	_arena = arena
	_target = target
	_rng = rng
	# §8ц.3: the guard's and the armour's own draws by the room's seed, so its other draws do not shift.
	_guard_rng.seed = hash([rng.seed, &"house_guard"])
	_armor_rng.seed = hash([rng.seed, &"brute_armor"])
	wave_count = _waves.size()
	_target_health = target.get_node_or_null(^"Health") as Health
	if _target_health != null:
		if _target_health.is_dead():
			_state = State.TARGET_DEAD
			return
		_target_health.died.connect(_on_target_died)
	_state = State.FIGHTING
	_wave_time = 0.0
	_room_time = 0.0
	if wave_count > 0:
		_begin_wave(0, REASON_START)
	else:
		_begin_clear_beat()


## Its room and hero without a start: the ways in reckoned (ways_in, ways_clear_for) with no wave sent.
func set_room(arena: Arena, target: Node3D = null) -> void:
	_arena = arena
	if target != null:
		_target = target


## Removes living enemies and forgets the room (restart, next room), its crowded mark too. Emits nothing.
func stop() -> void:
	_forget()
	crowded = false


## The room's table over with its elites left (§8яэ.6, «Приём по записи»): the waves not begun never come, nor those on
## their way but an elite; the ordinary ones still standing are gone. The room fights on till the elites are down, then
## clears as ever. False with no elite standing or on his way: nothing to fight on for.
func leave_the_elites() -> bool:
	if _state != State.FIGHTING:
		return false
	var coming: Array[Dictionary] = []
	for entry in _pending:
		var elite: bool = entry["elite"]
		if elite:
			coming.append(entry)
	_pending.assign(coming)
	var staying: Array[Node3D] = []
	for body in _alive:
		var enemy := body as Actor
		if enemy != null and enemy.is_elite:
			staying.append(body)
		else:
			body.queue_free()
	_alive.assign(staying)
	wave_count = wave_index + 1
	return not (_alive.is_empty() and _pending.is_empty())


## stop() but the marks the director set for the room (start() takes them).
func _forget() -> void:
	_drop_freed_enemies()
	for enemy in _alive.duplicate():
		if is_instance_valid(enemy):
			enemy.queue_free()
	# §8ян.2: the ones out of the count, still standing, go with their room too (else a fused one stands in the rest).
	for enemy in _out_of_count:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			enemy.queue_free()
	_out_of_count.clear()
	_alive.clear()
	_wave_members.clear()
	_pending.clear()
	_wave_size = 0
	if _target_health != null and _target_health.died.is_connected(_on_target_died):
		_target_health.died.disconnect(_on_target_died)
	_target_health = null
	_state = State.IDLE
	wave_index = -1
	wave_count = 0
	last_start_reason = &""
	clear_gate = Callable()
	spawn_points = []


## One step of game time. Called from _physics_process; tests call it directly.
func advance(delta: float) -> void:
	match _state:
		State.FIGHTING:
			if not is_instance_valid(_target):
				_state = State.TARGET_DEAD
				return
			_wave_time += delta
			_room_time += delta
			_drop_freed_enemies()
			_spawn_pending()
			var is_last := wave_index >= wave_count - 1
			# Rules §8т.7: the last wave down, the ones left that hold the
			# room only while it fights (the fused) switch off - out of the count.
			if is_last and _pending.is_empty():
				_power_off_the_rest()
			if _alive.is_empty() and _pending.is_empty():
				if is_last:
					if _clear_open():
						_begin_clear_beat()
				else:
					_begin_wave(wave_index + 1, REASON_CLEARED)
			elif not is_last and _thinned_enough():
				_begin_wave(wave_index + 1, REASON_SHARE)
			elif not is_last and _wave_time >= _timeout():
				_begin_wave(wave_index + 1, REASON_TIMEOUT)
		State.CLEAR_BEAT:
			_beat_left -= delta
			if _beat_left <= 0.0:
				_state = State.CLEARED
				cleared.emit()
				Events.room_cleared.emit()


## Rules §8ш.3: the elites still to come with no shield (the snitch's;
## RunDirector sets it at a room's start).
var bare_elites: int = 0
## The room is a crowded one (TierComposer.crowded; RunDirector sets it at a room's start) - TypistGate's room
## cap, on tier 3 alone.
var crowded: bool = false
## Rules §8ц.3: the house's guard (a module, &"" none) on
## house/guard_share of the creeps, shooters and shock-workers that come.
var house_guard: StringName = &""
var _guard_rng := RandomNumberGenerator.new()
## §8ям.12б: the brutes' and loaders' armour drawn on its own, so the room's other draws do not shift.
var _armor_rng := RandomNumberGenerator.new()


## Rules §8т.2: an enemy made by someone else (the fused the room's
## generator put) taken into the count - the room waits for it as for its own.
func adopt(enemy: Node3D) -> void:
	if enemy == null or _alive.has(enemy):
		return
	track(enemy)
	enemy_spawned.emit(enemy)


## Rules §8яу.40 («Без передышки»): `scene` stands up at `at` (as a
## wave's under its mark) and the room waits for it - only while the room fights
## (not in its clear beat). The enemy, or null.
func spawn_at(scene: PackedScene, at: Vector3) -> Node3D:
	return _spawn_enemy(scene, at, false) if _state == State.FIGHTING and _arena != null else null


## Rules §8у.13 (the Brigade's breaks): `scenes` sent in now
## through the room's ways in, as a wave from the world comes - counted
## (alive_count), no wave of their own.
## Rules §8ям.7: `kinds` (EntryPoint.KIND_*) - only by the
## room's ways of those kinds while it has any (the crowding's tenants by its
## doors); none - by any. `one_way` (the crowding's crush): all by one
## of them, one after another. The ways' indices it used (none when placed).
## §8яэ.5 («Внеплановая проверка»): `elite` - which of them come elite (none by default).
func send_in(scenes: Array[PackedScene], kinds: Array[StringName] = [], one_way: bool = false, elite: Array[bool] = []) -> Array[int]:
	var used: Array[int] = []
	if scenes.is_empty() or _arena == null:
		return used
	var elites: Array[bool] = []
	var apart: Array[bool] = []
	for index in scenes.size():
		elites.append(index < elite.size() and elite[index])
		apart.append(false)
	var before := _pending.size()
	if not _send_through_ways_in(scenes, elites, apart, maxi(wave_index, 0), kinds, one_way):
		_place(scenes, elites, apart)
		return used
	for entry: Dictionary in _pending.slice(before):
		var index := int((entry.get("way", {}) as Dictionary).get("index", -1))
		if index >= 0 and not used.has(index):
			used.append(index)
	return used


## §8т.7: when only those that switch off (power_off) are left of the room, off
## they go and out of the count.
func _power_off_the_rest() -> void:
	if _alive.is_empty():
		return
	for enemy in _alive:
		if not is_instance_valid(enemy) or enemy is not Fused:
			return
	for enemy in _alive.duplicate():
		(enemy as Fused).power_off()
		_alive.erase(enemy)
		_out_of_count.append(enemy)


## The room's wave `index` (from 0), null past them.
func wave_def(index: int) -> WaveDef:
	return _waves[index] if index >= 0 and index < _waves.size() else null


func _clear_open() -> bool:
	return not clear_gate.is_valid() or bool(clear_gate.call())


## Rules §8ф.7: the enemies on their way in, not out of their way yet
## (the roof's count of the alive).
func pending_count() -> int:
	return _pending.size()


## Enemies spawned by this director that are still alive, the ones under their spawn mark included.
func alive_count() -> int:
	return _alive.size()


func get_enemies() -> Array[Node3D]:
	return _alive.duplicate()


## Enemies of the current wave still alive (survivors of earlier waves not
## counted), the ones still to come later in it too.
func wave_alive_count() -> int:
	var count := 0
	for enemy in _wave_members:
		# A freed one cannot even be looked for in a typed array.
		if is_instance_valid(enemy) and _alive.has(enemy):
			count += 1
	for pending in _pending:
		if pending["wave"] == wave_index:
			count += 1
	return count


## How many enemies the current wave brought.
func wave_size() -> int:
	return _wave_size


## How many enemies an entry of `count` brings with `wave/count_scale`: rounded
## up, never below none.
static func scaled_count(count: int, scale: float) -> int:
	return maxi(ceili(maxi(count, 0) * maxf(scale, 0.0) - 0.0001), 0)


## True from start() until the room is cleared, stopped or the target dies.
func is_running() -> bool:
	return _state == State.FIGHTING or _state == State.CLEAR_BEAT


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


## Seconds the current wave waits before the next comes whatever is alive: its
## own (rules §8в.15, the tier's) or `wave/timeout`.
func _timeout() -> float:
	var wave := _waves[wave_index] if wave_index >= 0 and wave_index < _waves.size() else null
	return wave.timeout if wave != null and wave.timeout >= 0.0 else _tuned(&"wave/timeout")


func _begin_clear_beat() -> void:
	_state = State.CLEAR_BEAT
	_beat_left = _tuned(&"wave/clear_beat")


func _begin_wave(index: int, reason: StringName) -> void:
	_state = State.FIGHTING
	wave_index = index
	last_start_reason = reason
	_wave_time = 0.0
	_low_since = -1.0
	_spawn_wave(_waves[index])
	wave_started.emit(index, wave_count)
	Events.wave_started.emit(index, wave_count)


## The next wave may come before this one is dead: `wave/next_at_alive_share`
## is on, the wave has been here `wave/spawn_telegraph`, and no more than that
## share of what it brought is alive.
##
## A wave may carry its own rule: a share of its own, or "no more than
## next_alive_max alive; with one of a scene in next_without among them, after
## `wave/shooter_grace` more at the latest" (the shooters are killed last, so the
## third wave would wait for an empty room).
func _thinned_enough() -> bool:
	if _wave_size <= 0 or _wave_time < _tuned(&"wave/spawn_telegraph"):
		return false
	var wave := _waves[wave_index]
	if wave.next_alive_max >= 0:
		if wave_alive_count() > wave.next_alive_max:
			_low_since = -1.0
			return false
		if _low_since < 0.0:
			_low_since = _wave_time
		return not _any_alive_of(wave.next_without) or _wave_time - _low_since >= _tuned(&"wave/shooter_grace")
	var share := wave.next_share if wave.next_share >= 0.0 else _tuned(&"wave/next_at_alive_share")
	if share <= 0.0:
		return false
	return wave_alive_count() <= share * _wave_size + 0.0001


## §8ж.2: the current wave is where the next one would come - thinned to its share (`_thinned_enough`) or past its
## timeout - asked of the room's last wave too, by a rule tied to «the second wave» in a room of one (the ambush's,
## §8ж.1: the crowding's tenants, §8ям.7). The room's last wave only: before it the waves move on by themselves.
func next_due() -> bool:
	if _state != State.FIGHTING or wave_index < 0 or wave_index < wave_count - 1:
		return false
	return _thinned_enough() or _wave_time >= _timeout()


## True while an enemy of the current wave made from one of `scenes` is alive or still to come.
func _any_alive_of(scenes: Array[PackedScene]) -> bool:
	if scenes.is_empty():
		return false
	for enemy in _wave_members:
		if is_instance_valid(enemy) and _alive.has(enemy) and enemy is Actor and scenes.has((enemy as Actor).wave_scene):
			return true
	for pending in _pending:
		if pending["wave"] == wave_index and scenes.has(pending["scene"]):
			return true
	return false


## One enemy per scene of the wave (times `wave/count_scale`) on the spawn
## points in turn; the ones that share a point are spread around it.
func _spawn_wave(wave: WaveDef) -> void:
	_wave_members.clear()
	_wave_size = 0
	if wave == null:
		return
	var scenes: Array[PackedScene] = []
	var elites: Array[bool] = []
	var apart: Array[bool] = []
	var later := 0
	var scale := _tuned(&"wave/count_scale")
	for entry in wave.entries:
		if entry == null or entry.scene == null:
			continue
		var count := scaled_count(entry.count, scale) if entry.scaled else maxi(entry.count, 0)
		for i in count:
			# The elites of an entry stay as many as the table says, the first ones.
			var elite := i < mini(entry.elite, maxi(entry.count, 0))
			if entry.delay > 0.0:
				_pending.append({"wave": wave_index, "time": entry.delay, "scene": entry.scene, "elite": elite, "apart": entry.apart})
				later += 1
				continue
			scenes.append(entry.scene)
			elites.append(elite)
			apart.append(entry.apart)
	if extras.is_valid():
		for scene: PackedScene in extras.call(wave_index):
			scenes.append(scene)
			elites.append(false)
			apart.append(false)
	_ambush = wave.ambush
	_ambush_ways = wave.ambush_ways if wave.ambush else 0
	if wave.from_world and _send_through_ways_in(scenes, elites, apart, wave_index):
		_delay_late_ones_by_their_queue()
		_wave_size = scenes.size() + later
		return
	later += TYPIST_GATE.hold_over(scenes, elites, apart, _alive, _pending, wave_index, TYPIST_GATE.most(self, crowded))
	_place(scenes, elites, apart)
	_wave_size = _wave_members.size() + later


## The ways in of the room the enemies may come through now: not nearer to the
## target than `wave/entry_min_distance` (with none, the farthest one), in a seeded
## random order. Empty when the room has none. A room that lets enemies in by no
## more than RoomLayout.ways_at_once ways at once (the corridor) gives the ways
## still letting some in first, and new ones only up to that many in use.
## The wave being sent is an ambush (WaveDef.ambush): the nearest ways first.
var _ambush: bool = false
## Of the nearest ways that many only (WaveDef.ambush_ways); 0 all.
var _ambush_ways: int = 0


func ways_in() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _arena == null:
		return out
	var all := _arena.entry_points()
	var target_at := _target.global_position
	var far_enough := _tuned(&"wave/entry_min_distance")
	var farthest := -1
	var farthest_distance := -1.0
	for index in all.size():
		var at: Vector3 = all[index]["at"]
		var distance := Vector2(at.x - target_at.x, at.z - target_at.z).length()
		if distance >= far_enough:
			var way := all[index].duplicate()
			way["index"] = index
			out.append(way)
		if distance > farthest_distance:
			farthest_distance = distance
			farthest = index
	if out.is_empty() and farthest >= 0:
		var way := all[farthest].duplicate()
		way["index"] = farthest
		out.append(way)
	SHUFFLE.in_place(out, _rng)
	if _ambush:
		# Rules §8а.6: the vents' creeps come out of the ways nearest the hero.
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var at_a: Vector3 = a["at"]
			var at_b: Vector3 = b["at"]
			return Vector2(at_a.x - target_at.x, at_a.z - target_at.z).length() < Vector2(at_b.x - target_at.x, at_b.z - target_at.z).length())
		if _ambush_ways > 0 and out.size() > _ambush_ways:
			out.resize(_ambush_ways)
	var limit: int = _arena.layout.ways_at_once if _arena.layout != null else 0
	if limit <= 0 or out.is_empty():
		return out
	var busy := _busy_ways()
	var kept: Array[Dictionary] = []
	for way in out:
		if busy.has(way["index"]):
			kept.append(way)
	var room := limit - busy.size()
	for way in out:
		if room <= 0:
			break
		if not busy.has(way["index"]):
			kept.append(way)
			room -= 1
	# Every way in use is too near the hero now: one new one all the same.
	if kept.is_empty():
		kept.append(out[0])
	return kept


## §8яи (a wide body stuck where its way in's line met a pillar or a tank, the
## next one in pressing it): of `ways`, the ones whose line is clear for a body of `radius`
## (EntryPoints.clear_reach to its line's end); with none such, the one clear
## the farthest - the best there is (the net of ducts: none clear 4 m; an
## elite brute's 0.9 m where only the brute's 0.78 has a way).
func ways_clear_for(ways: Array[Dictionary], radius: float = EntryPoints.WIDE_BODY) -> Array[Dictionary]:
	var reaches: Array[float] = []
	var best := 0.0
	for way in ways:
		var reach := way_reach(way, radius)
		reaches.append(reach)
		best = maxf(best, reach)
	var full := EntryPoints.line_end() - 0.001
	var out: Array[Dictionary] = []
	for index in ways.size():
		if reaches[index] >= full:
			out.append(ways[index])
	if out.is_empty():
		for index in ways.size():
			if reaches[index] >= best - 0.001:
				out.append(ways[index])
	return out


## How far the line of the way in `way` (an entry of Arena.entry_points()) is
## clear for a body of `radius`; kept for the room's layout.
func way_reach(way: Dictionary, radius: float = EntryPoints.WIDE_BODY) -> float:
	if _arena == null or _arena.layout == null:
		return 0.0
	if _reach_layout != _arena.layout:
		_reach_layout = _arena.layout
		_reaches.clear()
	var key := "%d@%.2f@%d" % [way.get("index", -1), radius, hash([_arena.layout.drops, _arena.layout.blocks])]
	if _reaches.has(key):
		return _reaches[key]
	var floor_at := _arena.to_local(way["at"] as Vector3)
	var inward3: Vector3 = way["inward"]
	var inward := Vector2(inward3.x, inward3.z).normalized()
	var at := Vector2(floor_at.x, floor_at.z) - inward * EntryPoints.DEPTH
	var reach := EntryPoints.clear_reach(_arena.layout, at, inward, radius)
	# Its line clear all along, and no route on for that body from the walk's
	# end (the courtyard's north vent for a brute): not quite clear - it would stand.
	if reach >= EntryPoints.line_end() - 0.001 and _arena.nav != null:
		var end := EntryPoints.walk_end(at, inward)
		var spawn := _arena.layout.player_spawn
		var route := _arena.nav.with_radius(radius + Enemy.NAV_MARGIN).find_path(Vector3(end.x, 0.0, end.y), Vector3(spawn.x, 0.0, spawn.y))
		if route.is_empty():
			reach = EntryPoints.line_end() - EntryPoints.WALK_STEP
	_reaches[key] = reach
	return reach


## The room's ways in, all (Arena.entry_points(), each with its "index").
## Rules §8ям.7: the open ways (ways_in) of `kinds`; none of them open
## (all too near the hero) - the room's farthest of those kinds; the room has
## none of them - ways_in() as ever.
func _ways_of_kinds(kinds: Array[StringName]) -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	for way in ways_in():
		if kinds.has(StringName(way.get("kind", &""))):
			open.append(way)
	if not open.is_empty():
		return open
	var farthest: Dictionary = {}
	var farthest_distance := -1.0
	for way in _all_ways():
		if not kinds.has(StringName(way.get("kind", &""))):
			continue
		var at: Vector3 = way["at"]
		var distance := Vector2(at.x - _target.global_position.x, at.z - _target.global_position.z).length() if is_instance_valid(_target) else 0.0
		if distance > farthest_distance:
			farthest_distance = distance
			farthest = way
	if farthest.is_empty():
		return ways_in()
	return [farthest] as Array[Dictionary]


func _all_ways() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _arena == null:
		return out
	var all := _arena.entry_points()
	for index in all.size():
		var way := all[index].duplicate()
		way["index"] = index
		out.append(way)
	return out


## §8яи (a brute grows in the game, §8ж.4): the radius of `scene`'s
## enemy as it comes - its scene's body_radius times its growth (Enemy.grown_scale,
## an elite's with it) - one instance made per kind, never in the tree; 0 for
## no enemy. Kept per scene and elite.
func body_width(scene: PackedScene, elite: bool = false) -> float:
	if scene == null:
		return 0.0
	var key := "%s|%s" % [scene.resource_path, elite]
	if not _widths.has(key):
		var width := 0.0
		var node := scene.instantiate()
		if node is Enemy:
			var enemy := node as Enemy
			enemy.is_elite = elite
			width = enemy.body_radius * enemy.grown_scale()
		if node != null:
			node.free()
		_widths[key] = width
	return _widths[key]


## True when `scene`'s enemy comes as wide as EntryPoints.WIDE_FROM or wider.
func is_wide(scene: PackedScene, elite: bool = false) -> bool:
	return body_width(scene, elite) >= EntryPoints.WIDE_FROM


## The ways in that still have enemies to let in (index -> true).
func _busy_ways() -> Dictionary:
	var busy := {}
	for pending in _pending:
		if pending.has("way"):
			busy[pending["way"]["index"]] = true
	return busy


## Sends the enemies of wave `member_of` through the room's ways in: each way is
## lit `wave/entry_warning` before its first one steps out, the ones that share a
## way come ENTRY_STAGGER apart, the `apart` ones come from opposite walls. False
## (and nothing done) when the room has no ways in. `kinds`: send_in's.
func _send_through_ways_in(scenes: Array[PackedScene], elites: Array[bool], apart: Array[bool], member_of: int, kinds: Array[StringName] = [], one_way: bool = false) -> bool:
	if scenes.is_empty():
		return true
	var ways := ways_in() if kinds.is_empty() else _ways_of_kinds(kinds)
	if one_way and ways.size() > 1:
		ways = [ways[0]] as Array[Dictionary]
	if ways.is_empty():
		return false
	var opposite := _opposite_pair(ways)
	var warning := _tuned(&"wave/entry_warning")
	var used: Dictionary[int, int] = {}
	var next_way := 0
	var apart_count := 0
	# §8яи: the wide ones by the ways whose line is clear for their own body only.
	var next_wide := 0
	for i in scenes.size():
		var way: Dictionary
		if apart[i]:
			way = opposite[apart_count % 2]
			apart_count += 1
		else:
			way = ways[next_way % ways.size()]
			next_way += 1
		var width := body_width(scenes[i], elites[i])
		if width >= EntryPoints.WIDE_FROM:
			var wide_ways := ways_clear_for(ways, width)
			# None of the ways open now holds it while one of the room's does (that
			# one too near the hero, or past ways_at_once): by that one - §8яи over
			# the distance: a wide one never goes by a way that does not hold while another holds.
			var full := EntryPoints.line_end() - 0.001
			if way_reach(wide_ways[0], width) < full:
				var room_ways := ways_clear_for(_all_ways(), width)
				if not room_ways.is_empty() and way_reach(room_ways[0], width) >= full:
					wide_ways = room_ways
			if not wide_ways.has(way):
				way = wide_ways[next_wide % wide_ways.size()]
				next_wide += 1
		var index: int = way["index"]
		var queued: int = used.get(index, 0)
		used[index] = queued + 1
		_pending.append({
			"wave": member_of, "time": 0.0, "due": _room_time + warning + queued * ENTRY_STAGGER,
			"scene": scenes[i], "elite": elites[i], "apart": apart[i], "way": way,
		})
	for index: int in used:
		_arena.announce_entry(index, warning + (used[index] - 1) * ENTRY_STAGGER)
	return true


## A late one of the wave (WaveEntry.delay: the second brute, +5 s) counts its
## delay from when the first of its kind steps out, not from the wave's start:
## that one may wait its turn at its way, ENTRY_STAGGER for each before it.
func _delay_late_ones_by_their_queue() -> void:
	var first_out: Dictionary = {}
	for pending in _pending:
		if pending["wave"] == wave_index and pending.has("way"):
			first_out[pending["scene"]] = minf(first_out.get(pending["scene"], INF), pending["due"])
	var on_time := _room_time + _tuned(&"wave/entry_warning")
	for pending in _pending:
		if pending["wave"] == wave_index and not pending.has("way") and first_out.has(pending["scene"]):
			pending["time"] += first_out[pending["scene"]] - on_time


## Two ways in on opposite walls, as far apart as there are; with no such pair,
## the two farthest apart (the one twice when alone).
static func _opposite_pair(ways: Array[Dictionary]) -> Array[Dictionary]:
	var best: Array[Dictionary] = [ways[0], ways[0]]
	var best_distance := -1.0
	var any_opposite := false
	for a in ways.size():
		for b in range(a + 1, ways.size()):
			var opposite: bool = OPPOSITE_WALLS.get(ways[a].get("wall", &""), &"-") == ways[b].get("wall", &"")
			if any_opposite and not opposite:
				continue
			var distance := (ways[a]["at"] as Vector3).distance_squared_to(ways[b]["at"])
			if (opposite and not any_opposite) or distance > best_distance:
				any_opposite = any_opposite or opposite
				best_distance = distance
				best = [ways[a], ways[b]]
	return best


## Puts the enemies on the spawn points in turn, the ones that share a point
## spread round it; the `apart` ones go to the two points farthest apart.
func _place(scenes: Array[PackedScene], elites: Array[bool], apart: Array[bool]) -> void:
	if scenes.is_empty():
		return
	var points := _pick_spawn_points()
	var far_pair := _farthest_pair(points)
	var used_per_point: Dictionary[int, int] = {}
	var placed: Array[Vector3] = []
	var next_slot := 0
	var apart_count := 0
	for i in scenes.size():
		var point: Vector3
		var slot: int
		if apart[i]:
			point = far_pair[apart_count % 2]
			slot = -1 - (apart_count % 2)
			apart_count += 1
		else:
			slot = next_slot % points.size()
			next_slot += 1
			point = points[slot]
		var already: int = used_per_point.get(slot, 0)
		used_per_point[slot] = already + 1
		var at := _spread(point, already, placed)
		placed.append(at)
		var enemy := _spawn_enemy(scenes[i], at, elites[i])
		if enemy != null and _alive.has(enemy) and not _wave_members.has(enemy):
			_wave_members.append(enemy)


## One enemy out of a way in: it stands at the way and walks in (Enemy.enter_from).
func _step_in(scene: PackedScene, elite: bool, way: Dictionary) -> void:
	var enemy := _spawn_enemy(scene, way["at"], elite, way)
	if enemy != null and _alive.has(enemy) and not _wave_members.has(enemy):
		_wave_members.append(enemy)


## True while a body stands on the spot `pending` steps out at by its way
## (WAY_MOUTH: on top of one held up in the way's mouth), WAY_MOUTH.WAIT_MAX at most.
func _mouth_waits(pending: Dictionary) -> bool:
	if not is_inside_tree() or not WAY_MOUTH.taken(get_tree(), pending["way"], body_width(pending["scene"], pending["elite"])):
		return false
	if not pending.has("held"):
		pending["held"] = _room_time
		_arena.announce_entry(int((pending["way"] as Dictionary).get("index", -1)), WAY_MOUTH.WAIT_MAX)
	return _room_time - float(pending["held"]) < WAY_MOUTH.WAIT_MAX


## The two of `points` farthest from each other (the one point twice when alone).
static func _farthest_pair(points: Array[Vector3]) -> Array[Vector3]:
	var best: Array[Vector3] = [points[0], points[0]]
	var best_distance := -1.0
	for a in points.size():
		for b in range(a + 1, points.size()):
			var distance := points[a].distance_squared_to(points[b])
			if distance > best_distance:
				best_distance = distance
				best = [points[a], points[b]]
	return best


## Enemies of a wave that come later: each when its time in the wave is up -
## SPAWNS_PER_TICK of them a tick at most (three bodies built in one frame cost 28-39 ms);
## the rest whose time came, the next ticks in the same order (the queue's end
## first), its RNG drawn in the same order.
func _spawn_pending() -> void:
	var spawned := 0
	var typists_most := TYPIST_GATE.most(self, crowded) if not _pending.is_empty() else 0
	for i in range(_pending.size() - 1, -1, -1):
		if spawned >= SPAWNS_PER_TICK:
			return
		var pending: Dictionary = _pending[i]
		if TYPIST_GATE.waits(pending, _alive, _pending, typists_most):
			continue
		if pending.has("way") and pending.has(TYPIST_GATE.HELD):
			# Held at the gate past its warning: its way lights again, it steps out after.
			pending.erase(TYPIST_GATE.HELD)
			pending["due"] = maxf(float(pending["due"]), _room_time + _tuned(&"wave/entry_warning"))
			_arena.announce_entry(int((pending["way"] as Dictionary).get("index", -1)), _tuned(&"wave/entry_warning"))
			continue
		if pending.has("way"):
			if _room_time < pending["due"] or _mouth_waits(pending):
				continue
		elif pending["wave"] == wave_index and _wave_time < pending["time"]:
			continue
		_pending.remove_at(i)
		var members_before := _wave_members.size()
		var scenes: Array[PackedScene] = [pending["scene"]]
		var elites: Array[bool] = [pending["elite"]]
		var apart: Array[bool] = [pending["apart"]]
		if pending.has("way"):
			_step_in(pending["scene"], pending["elite"], pending["way"])
		elif _waves[pending["wave"]].from_world and _send_through_ways_in(scenes, elites, apart, pending["wave"]):
			# A late one of a wave from the world: its way in lights up now, it steps out after the warning.
			continue
		else:
			_place(scenes, elites, apart)
		spawned += 1
		# One of an earlier wave is no member of this one.
		if pending["wave"] != wave_index and _wave_members.size() > members_before:
			_wave_members.pop_back()


## Room spawn points not closer than wave/min_spawn_distance to the target, in a
## seeded random order. When none qualifies: only the farthest one.
func _pick_spawn_points() -> Array[Vector3]:
	var all: Array[Vector3] = spawn_points.duplicate() if not spawn_points.is_empty() else _arena.get_enemy_spawns()
	if all.is_empty():
		push_warning("WaveDirector: the room has no enemy spawn points, using its centre")
		return [_arena.global_position]
	var target_position := _target.global_position
	var min_distance := _tuned(&"wave/min_spawn_distance")
	var valid: Array[Vector3] = []
	var farthest := all[0]
	var farthest_distance := -1.0
	for point in all:
		var distance := Vector2(point.x - target_position.x, point.z - target_position.z).length()
		if distance >= min_distance:
			valid.append(point)
		if distance > farthest_distance:
			farthest_distance = distance
			farthest = point
	if valid.is_empty():
		return [farthest]
	SHUFFLE.in_place(valid, _rng)
	return valid


## The first enemy of a point stands on it; the next ones go around it on rings,
## on free floor and away from enemies already placed in this wave.
func _spread(point: Vector3, already_here: int, placed: Array[Vector3]) -> Vector3:
	if already_here == 0:
		return point
	var spread := _tuned(&"wave/spawn_spread")
	@warning_ignore("integer_division")
	var ring := 1 + (already_here - 1) / SPREAD_TRIES
	var base_angle := _rng.randf() * TAU
	for i in SPREAD_TRIES:
		var angle := base_angle + TAU * float(i) / float(SPREAD_TRIES)
		var candidate := point + Vector3(cos(angle), 0.0, sin(angle)) * spread * float(ring)
		if _is_free(candidate) and _is_apart(candidate, placed, spread * 0.9):
			return candidate
	return point


func _is_free(world_point: Vector3) -> bool:
	var local := _arena.to_local(world_point)
	# Rules §8с.12: nobody comes in on a belt or a press's plate.
	return _arena.layout.is_free(Vector2(local.x, local.z), ENEMY_RADIUS) and not _arena.layout.on_machine(Vector2(local.x, local.z), ENEMY_RADIUS)


func _is_apart(point: Vector3, others: Array[Vector3], min_distance: float) -> bool:
	for other in others:
		if point.distance_to(other) < min_distance:
			return false
	return true


## Returns the enemy, or null when the scene could not be used.
func _spawn_enemy(scene: PackedScene, at: Vector3, elite: bool, way: Dictionary = {}) -> Actor:
	var node := scene.instantiate()
	var enemy := node as Actor
	if enemy == null:
		push_error("WaveDirector: %s is not an Actor's scene" % scene.resource_path)
		node.free()
		return null
	enemy.wave_scene = scene
	# The spawner's contract is an Actor's (setup, make_elite, spawn_in, enter_from).
	enemy.setup(_target, _arena.nav)
	if elite:
		dress_elite(enemy)
	# §8ц.3: the house's guard, drawn on its own (the room's draws do not shift).
	if house_guard != &"" and HouseGuard.ROLES.has(enemy.role) and _guard_rng.randf() < HouseGuard.tuned(HouseGuard.SHARE_KEY):
		HouseGuard.put(enemy, house_guard)
	var parent: Node = spawn_parent if spawn_parent != null else self
	var parent_3d := parent as Node3D
	if enemy is Brute:
		(enemy as Brute).armored_roll = _armor_rng.randf()
	# Placed before add_child, so physics interpolation starts at the spawn point.
	enemy.position = parent_3d.to_local(at) if parent_3d != null else at
	parent.add_child(enemy)
	if not way.is_empty():
		enemy.enter_from(way, _tuned(&"wave/spawn_telegraph"))
	else:
		enemy.spawn_in(_tuned(&"wave/spawn_telegraph"))
	track(enemy)
	enemy_spawned.emit(enemy)
	return enemy


## `actor` an elite as the waves bring one (before add_child): made elite; rules §8в.14 - in the drum's loop a
## share of the elites come shielded (drawn only there, so the room's draws elsewhere do not shift); rules §8ш.3 -
## the snitch's word: the next elite with none.
func dress_elite(actor: Actor) -> void:
	actor.make_elite()
	var shielded := actor is Enemy and Guards.shield_drawn(_rng)
	if bare_elites > 0:
		bare_elites -= 1
		shielded = false
	if shielded:
		EliteShield.give(actor as Enemy)


## The wave waits for this enemy until it dies or leaves the tree; enemy_spawned is not sent (adopt() sends it).
func track(enemy: Node3D) -> void:
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null:
		push_error("WaveDirector: %s has no Health child, the wave will not wait for it" % enemy.name)
		return
	if health.is_dead():
		return
	_alive.append(enemy)
	health.died.connect(_on_enemy_died.bind(enemy), CONNECT_ONE_SHOT)
	enemy.tree_exited.connect(_on_enemy_gone.bind(enemy), CONNECT_ONE_SHOT)


func _drop_freed_enemies() -> void:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]):
			_alive.remove_at(i)
	for i in range(_wave_members.size() - 1, -1, -1):
		if not is_instance_valid(_wave_members[i]):
			_wave_members.remove_at(i)


func _on_enemy_died(_hit: HitInfo, enemy: Node3D) -> void:
	_alive.erase(enemy)


## An enemy removed without dying (freed by other code) must not hold the wave forever.
func _on_enemy_gone(enemy: Node3D) -> void:
	_alive.erase(enemy)


func _on_target_died(_hit: HitInfo) -> void:
	if is_running():
		_state = State.TARGET_DEAD

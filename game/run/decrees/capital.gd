## Rules §8ям.6 (task 31.11, the author's tasks/31_roomds.md; the lead's 093642f
## after the critic's review): «Капремонт». The floor a grid of sections
## (`decree/capital_cell` 4 m; a room's size not a multiple of it - its rest to
## the edge sections, so no strip under 1.6 m between a pit and a wall, R-55).
## A section by a door or a way in (`decree/capital_door_keep` 2 m from it) or
## under a thing (a column, a kit) never falls.
##
## The room comes in with `decree/capital_start` 3 sections down (31.11d). A fall
## takes `decree/capital_group` 3 sections joined in a line under one crack
## (31.11d: the author's rooms 12-35 s). The first cracks `decree/capital_first`
## 1 s after the first wave is in; the next `decree/capital_period` 10-12 s
## after the last (the room's draw) or sooner - as another 1/N of the room's
## enemies (its waves' table) is down, N the falls that leave
## ~`decree/capital_keep` 40 % of its floor - never within `decree/capital_gap`
## 4 s of the last. Each is warned
## `decree/capital_warn` 3 s: its outline red and filling (a danger's telegraph),
## cracks, dust, a tremble; the enemies keep off it and walk off it ([РЕШЕНИЕ]:
## else every fall kills a crowd for free) - one stunned, flung or held stays and
## falls. The order from the edges in, by the room's seed; a fall that would cut
## a piece of the floor off the doors is never picked.
##
## Fallen, it is a pit as the shaft (§2.13): a flung or thrown enemy falls and
## dies (the layout's drops: Enemy's own fall), one on it as it falls too; the
## hero never - its edge a wall to him (Layers.EDGE), the walking enemies held by
## its rail (Layers.RAIL); the hero on it as it falls set out beside it. Its
## look the shaft of a floor down - the slab's broken edge, its walls, the floor
## below (CapitalPit's shader), no black hole.
## The record (§8ям.5): `sections`, `fell` (enemies down its pits), `edge_damage`
## (the hero's damage taken within EDGE_NEAR of a pit).
extends Decree

const KNOBS := {
	&"decree/capital_cell": 4.0,
	&"decree/capital_period": 11.0,
	&"decree/capital_period_spread": 1.0,
	&"decree/capital_gap": 4.0,
	&"decree/capital_warn": 3.0,
	&"decree/capital_keep": 0.4,
	&"decree/capital_door_keep": 2.0,
	## §8ям.6 (31.11d, the critic's measure: the author's rooms 19-35 s, 94 % of
	## the floor left at the last wave): the sections of one fall, joined in a line
	## under one crack; the sections down as the room is entered.
	&"decree/capital_group": 3.0,
	&"decree/capital_start": 3.0,
	## The first crack this long after the first wave is in, s (not the clock's
	## 10-12 s; the lead's (а)); below 0: by the clock and the kills as the rest.
	&"decree/capital_first": 1.0,
}
## The places of its rooms by tier (CapitalRooms).
const EDGE_NEAR := 1.5
## A section under this share of a cell (the rest of a size) joins its neighbour.
const REST_MIN := 1.6
## §8ям.6 (31.11b): an enemy walking off a cracked section is done this far past its edge, m.
const WALKED_OFF := 0.3
## A role's own run when its role has no `<role>/speed` knob, m/s.
const RUN_DEFAULT := 5.0
## §8ям.6: an enemy in its swing stays on a cracked section - its own committed
## moves (the roles' own; a telegraph up, a melee's token held: _in_swing).
const SWINGS: Array[StringName] = [&"is_winding_up", &"is_charging", &"is_grabbing", &"is_leaping", &"is_lit", &"is_beaming", &"is_stamping", &"is_seal_flying"]
## §8ям.6 (31.11c, rules b5fcb23): the hero's body the floor is walked by (the
## lead's 0.45; capital_floor.gd), besides the widest of the room's waves.
const HERO_BODY := 0.45
## The floor as it is walked (its grid, the cells reached from the doors).
const CapitalFloor := preload("res://run/decrees/capital_floor.gd")
## The hero set out beside a falling section this far past its edge.
const SET_OUT := 0.55
## The draws of the order: its jitter (m) on a section's distance from the middle.
const ORDER_JITTER := 1.5
const SHAKE := 0.25
const DUST_COLOR := Color(0.62, 0.6, 0.56, 0.55)
## The pits' collision bodies' height.
const BODY_HIGH := 3.0
## Tier 2 (the lead: «в одном стиле с его чистыми проёмами»): game-developer-3's
## clean opening's edge (a steel angle, a yellow and black band) round a pit,
## once it is there; no railings (a section falls in the floor's middle).
const PIT_EDGE_PATH := "res://art/pit_edge.gd"

## The sections (the floor's rects, room space) and which may fall.
var sections: Array[Rect2] = []
var can_fall: Array[bool] = []
var fallen: Array[bool] = []
## The section warned now (-1 none; the first of `cracked`), its time left; the
## sections the room's falls take (the ones down at its start among them).
var warned: int = -1
var warn_left: float = 0.0
var falls_due: int = 0
## §8ям.6 (31.11d): every section under the crack now (decree/capital_group in a
## line); the sections down as the room was entered.
var cracked: Array[int] = []
var fallen_at_start: Array[int] = []

var _order: Array[int] = []
## The sections across a row (lay_sections: a section's index is row * this + column).
var _columns: int = 1
## The falls of the fight (cracks) the room has, and those come - the kills'
## share of the room's enemies brings each (1/N).
var _cracks_due: int = 1
var _cracks_done: int = 0
## Seconds since the room's first wave came in (-1 not yet).
var _first_in: float = -1.0
## The floor's walking grid (laid at its first use, anew by lay_sections()).
var _floor: CapitalFloor = CapitalFloor.new()
var _since_fall: float = 0.0
var _period: float = 11.0
var _enemies_total: int = 0
var _killed: int = 0
## §8ям.6: the enemies walking off the cracked section now (Enemy.walk_off).
var _walking: Array[Enemy] = []
var _telegraph: Telegraph
var _cracks: Array[MeshInstance3D] = []
var _dusts: Array[CPUParticles3D] = []
var _fight_over: bool = false
## Task 33.11 (the author on seed 691527, room 7: «резкая просадка фпс» - its floor
## with no line left to fall searched whole every frame): the next fall sought
## SEEK_PER_FRAME lines a frame, its lines in order for the fall state they were
## drawn for (_seek_key: the sections down), the next to test; none left - none
## sought till another falls.
const SEEK_PER_FRAME := 4
var _seek_lines: Array = []
var _seek_at: int = 0
var _seek_key: int = -1
## Task 33.11b: the lines tested for the fall state (line -> joined), and whether one
## joined line waited for a way in use (_keeps_ways): another pass then, not none left.
var _seek_joined: Dictionary = {}
var _seek_deferred: bool = false
## Task 33.11d (the author on build task-34, seed 990099, room 3: «дичайшие просадки»;
## 33.11b's pass of a fall state whose joined lines all waited for a way in use walked
## every line with its ways' reckoning every frame): lines looked at a frame at most,
## the tested ones too; the ways' lines reckoned once a physics frame (index -> [its
## start, inward, reach]) for the radius of then.
const SEEK_LOOKS_PER_FRAME := 12
var _ways_frame: int = -1
var _ways_lines: Dictionary = {}


func templates(_path: StringName, tier: int) -> Array[StringName]:
	return CapitalRooms.TIER_1 if tier <= 1 else CapitalRooms.TIER_2


func begin() -> void:
	layout = arena.layout if is_instance_valid(arena) else layout
	if layout == null:
		return
	lay_sections()
	_order = fall_order()
	_enemies_total = maxi(_room_enemies(), 1)
	var candidates := can_fall.count(true)
	var keep := clampf(knob(&"decree/capital_keep"), 0.0, 1.0)
	falls_due = mini(roundi(float(sections.size()) * (1.0 - keep)), candidates)
	_period = _draw_period()
	counters["sections"] = 0.0
	counters["fell"] = 0.0
	counters["edge_damage"] = 0.0
	# §8ям.6 (31.11d): the room comes in part fallen - its rule seen from the first
	# frame, somewhere to throw them at once.
	_collapse_at_start()
	_cracks_due = maxi(ceili(float(falls_due - fallen.count(true)) / float(_group_size())), 1)
	_cracks_done = 0
	if not Events.enemy_died.is_connected(_on_enemy_died):
		Events.enemy_died.connect(_on_enemy_died)
	if not Events.enemy_fell.is_connected(_on_enemy_fell):
		Events.enemy_fell.connect(_on_enemy_fell)
	if not Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.connect(_on_player_hit)
	_telegraph = Telegraph.new()
	_telegraph.name = "CapitalTelegraph"
	own(_telegraph)


func tick(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: its cracks and falls at the world's pace (Четвёртое измерение)
	if layout == null or _fight_over:
		return
	_since_fall += delta
	if _first_in >= 0.0:
		_first_in += delta
	elif is_instance_valid(waves) and not waves.get_enemies().is_empty():
		_first_in = 0.0
	if not cracked.is_empty():
		warn_left -= delta
		_show_warning(delta)
		_walk_off()
		if warn_left <= 0.0:
			_fall_group(cracked.duplicate())
		return
	if fallen.count(true) >= falls_due:
		return
	var gap := knob(&"decree/capital_gap")
	var warn := knob(&"decree/capital_warn")
	# The next by the clock, or sooner by the kills (1/N of the room's enemies);
	# the first decree/capital_first after the first wave is in (31.11d).
	var first := knob(&"decree/capital_first")
	var by_first := first >= 0.0 and _cracks_done == 0 and _first_in >= first
	var by_clock := _since_fall + warn >= _period
	var by_kills := _killed * _cracks_due >= (_cracks_done + 1) * _enemies_total
	if (by_first or by_clock or by_kills) and _since_fall + warn >= gap:
		var next := _seek_group()
		if not next.is_empty():
			_warn_group(next)


func cleared() -> void:
	# The fight over: no more falls; one warned stays whole.
	_fight_over = true
	for index in cracked:
		_unblock(sections[index])
	cracked.clear()
	warned = -1
	_clear_warning()
	_end_walks()


func end() -> void:
	for signal_and_call: Array in [[Events.enemy_died, _on_enemy_died], [Events.enemy_fell, _on_enemy_fell], [Events.player_hit, _on_player_hit]]:
		var event: Signal = signal_and_call[0]
		if event.is_connected(signal_and_call[1]):
			event.disconnect(signal_and_call[1])
	_end_walks()
	super()


# --- the sections ------------------------------------------------------------------

## The floor's grid: `decree/capital_cell` cells, a size's rest to its edge cells
## (none narrower than REST_MIN: joined to its neighbour). A section may fall
## unless by a door or a way in, or under a thing.
func lay_sections() -> void:
	sections.clear()
	can_fall.clear()
	fallen.clear()
	_floor = CapitalFloor.new()
	_seek_key = -1
	var room := layout.bounds()
	var cell := maxf(knob(&"decree/capital_cell"), 1.0)
	var xs := _cuts(room.position.x, room.size.x, cell)
	var zs := _cuts(room.position.y, room.size.y, cell)
	var keep := knob(&"decree/capital_door_keep")
	var doors: Array[Vector2] = []
	for door in layout.doors:
		doors.append(door)
	for point in layout.entry_points:
		doors.append(point)
	_columns = xs.size() - 1
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var rect := Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j])
			sections.append(rect)
			fallen.append(false)
			can_fall.append(_may_fall(rect, doors, keep))


## The cuts of a span from `from`, `length` long, into `cell`s - its rest split
## between its two edge cells (or joined into the edge one, too small for two).
static func _cuts(from: float, length: float, cell: float) -> Array[float]:
	var count := maxi(floori(length / cell), 1)
	var rest := length - float(count) * cell
	var widths: Array[float] = []
	for _k in count:
		widths.append(cell)
	if rest > 0.001:
		if count >= 2 and rest * 0.5 >= 0.0:
			widths[0] += rest * 0.5
			widths[count - 1] += rest * 0.5
		else:
			widths[0] += rest
	var out: Array[float] = [from]
	for width in widths:
		out.append(out[-1] + width)
	return out


func _may_fall(rect: Rect2, doors: Array[Vector2], keep: float) -> bool:
	for door in doors:
		if rect.grow(keep).has_point(door):
			return false
	for index in layout.obstacles.size():
		if layout.obstacles[index].intersects(rect) and not layout.is_broken(index):
			return false
	if layout.has_shaft() and layout.shaft.intersects(rect):
		return false
	for hatch in layout.hatches:
		if hatch.intersects(rect):
			return false
	for drop in layout.drops:
		if drop.intersects(rect):
			return false
	# The hero's spawn stays: he comes in on firm floor.
	return not rect.grow(1.0).has_point(layout.player_spawn)


## The sections that may fall, from the edges in (their middles' distance from
## the room's, jittered by the room's draw).
func fall_order() -> Array[int]:
	var middle := layout.bounds().get_center()
	var keyed: Array = []
	for index in sections.size():
		if can_fall[index]:
			keyed.append([sections[index].get_center().distance_to(middle) + rng.randf_range(-ORDER_JITTER, ORDER_JITTER), index])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var out: Array[int] = []
	for pair: Array in keyed:
		out.append(int(pair[1]))
	return out


## The next section by the order that leaves the floor walkable from the doors
## (_keeps_floor_joined); -1 none.
func next_section() -> int:
	for index in _order:
		if fallen[index] or cracked.has(index):
			continue
		if _keeps_floor_joined(index):
			return index
	return -1


## §8ям.6 (31.11d): the next fall's sections - decree/capital_group of them (no
## more than the falls due leave) joined in a line, a row's or a column's, under
## one crack; the first by the order that has such a line keeping the floor
## joined, a shorter line only when no full one does; [] none.
func next_group() -> Array[int]:
	for line: Array[int] in _group_lines():
		if _keeps_group_joined(line) and _keeps_ways(line):
			return line
	return []


## next_group()'s lines in its order, each once.
func _group_lines() -> Array:
	var size := mini(_group_size(), falls_due - fallen.count(true))
	var out: Array = []
	for length in range(size, 0, -1):
		for index in _order:
			if fallen[index] or cracked.has(index):
				continue
			for line: Array in _lines_through(index, length):
				if not out.has(line):
					out.append(line)
	return out


## Task 33.11: next_group() a few lines a frame (SEEK_PER_FRAME) - the same line,
## a few frames later at most; [] while none is found yet or none is left.
func _seek_group() -> Array[int]:
	var key := fallen.count(true)
	if key != _seek_key:
		_seek_key = key
		_seek_lines = _group_lines()
		_seek_at = 0
		_seek_joined.clear()
		_seek_deferred = false
	var tested := 0
	var looked := 0
	while tested < SEEK_PER_FRAME and looked < SEEK_LOOKS_PER_FRAME:
		looked += 1
		if _seek_at >= _seek_lines.size():
			# 33.11b: a joined line waited for a way in use - another pass next frame.
			if _seek_deferred:
				_seek_at = 0
				_seek_deferred = false
			return []
		var line: Array[int] = _seek_lines[_seek_at]
		_seek_at += 1
		if not _seek_joined.has(line):
			tested += 1
			_seek_joined[line] = _keeps_group_joined(line)
		if not _seek_joined[line]:
			continue
		if not _keeps_ways(line):
			_seek_deferred = true
			continue
		_seek_key = -1
		return line
	return []


## Task 33.11b (the lead after dev1's bot on build task-33, 0c305169, seed 691527,
## 1.10 capital_flat_mirrored: a fall by the north way's line mid-fight, a brute
## sent by it): no fall on the line of a way in use now - lit (its enemies on
## their way, Arena.announce_entry) or one still walking in by it. With `group`
## down too, each such way's line keeps its reach for the room's widest body
## (§8яи: EntryPoints.clear_reach's steps). The director reckons its ways anew
## after each fall (WaveDirector._way_reach by the floor's state).
func _keeps_ways(group: Array[int]) -> bool:
	if not is_instance_valid(arena) or group.is_empty():
		return true
	var radius: float = _floor_walkers().back()
	var start := maxf(EntryPoint.DEPTH, radius + Enemy.ENTRY_CLEAR)
	var frame := Engine.get_physics_frames()
	if frame != _ways_frame:
		_ways_frame = frame
		_ways_lines.clear()
	var entries := EntryPoints.of(arena)
	for index in entries.size():
		if not _in_use(entries[index]):
			continue
		if not _ways_lines.has(index):
			_ways_lines[index] = _way_line(entries[index], radius)
		var at: Vector2 = _ways_lines[index][0]
		var inward: Vector2 = _ways_lines[index][1]
		var reach: float = _ways_lines[index][2]
		var along := start
		while along <= reach + 0.001:
			var point := at + inward * minf(along, reach)
			for k in group:
				if sections[k].grow(radius).has_point(point):
					return false
			along += EntryPoints.WALK_STEP
	return true


## 33.11d: way `entry`'s line as WaveDirector reckons it: [its start, inward (room
## space), its reach for a body of `radius`].
func _way_line(entry: EntryPoint, radius: float) -> Array:
	var way := entry.as_entry()
	var floor_at := arena.to_local(way["at"] as Vector3)
	var inward3: Vector3 = way["inward"]
	var inward := Vector2(inward3.x, inward3.z).normalized()
	var at := Vector2(floor_at.x, floor_at.z) - inward * EntryPoint.DEPTH
	return [at, inward, EntryPoints.clear_reach(layout, at, inward, radius)]


## 33.11b: a way in use - lit, or an enemy still walking in near its mouth.
func _in_use(entry: EntryPoint) -> bool:
	if entry.is_lit():
		return true
	if not is_instance_valid(waves):
		return false
	var at: Vector3 = entry.as_entry()["at"]
	for node in waves.get_enemies():
		var enemy := node as Enemy
		if enemy != null and enemy.is_entering() and Enemy.flat_distance(enemy.global_position, at) <= EntryPoints.line_end() + 0.5:
			return true
	return false


## The fall's size (decree/capital_group, 1-3).
func _group_size() -> int:
	return clampi(roundi(knob(&"decree/capital_group")), 1, 3)


## The lines of `length` sections through `index` that may fall now: a row's
## (left to right), then a column's (top to bottom).
func _lines_through(index: int, length: int) -> Array:
	var lines: Array = []
	var rows := ceili(float(sections.size()) / float(maxi(_columns, 1)))
	var column := index % _columns
	@warning_ignore("integer_division")
	var row := index / _columns
	for along: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		for back in length:
			var line: Array[int] = []
			for step in length:
				var at := Vector2i(column, row) + along * (step - back)
				if at.x < 0 or at.x >= _columns or at.y < 0 or at.y >= rows:
					break
				var k := at.y * _columns + at.x
				if k >= sections.size() or not can_fall[k] or fallen[k] or cracked.has(k):
					break
				line.append(k)
			if line.size() == length and not lines.has(line):
				lines.append(line)
	return lines


## With `index` fallen too (-1: as it is): _keeps_group_joined([index]).
func _keeps_floor_joined(index: int) -> bool:
	var group: Array[int] = []
	if index >= 0:
		group.append(index)
	return _keeps_group_joined(group)


## With `group` fallen too, every cell of the floor that a walker's body
## (_floor_walkers) reached from the doors as the room began - the ways in among them -
## it reaches still, but those under the pits and by their edges. §8ям.6 (31.11c,
## the critic's soak 31.19 on tier 2: t2_capital_shop, 4 runs of 4 stuck - its
## back corner behind a lathe cut off by falls the sections' shared sides called
## joined): the floor is joined by its walking, the things on it in its way.
func _keeps_group_joined(group: Array[int]) -> bool:
	if not _floor.is_laid():
		_floor.lay(layout, sections, _floor_walkers())
	var down: Array[Rect2] = []
	for k in sections.size():
		if fallen[k] or cracked.has(k):
			down.append(sections[k])
	var more: Array[Rect2] = []
	for k in group:
		more.append(sections[k])
	return _floor.joined(down, hash([fallen, cracked]), more)


## The bodies the floor is walked by (their navs' radii): the hero's, the widest
## of the room's waves' if wider.
func _floor_walkers() -> Array[float]:
	var walkers: Array[float] = [HERO_BODY]
	var widest := _widest_body() + Enemy.NAV_MARGIN
	if widest > HERO_BODY + 0.01:
		walkers.append(widest)
	return walkers


## The widest body of the room's waves as they come in (WaveDirector's
## _body_width: its scene's body_radius by its growth, an elite's too); 0 with
## no waves.
func _widest_body() -> float:
	var widest := 0.0
	if not is_instance_valid(waves):
		return widest
	for index in waves.wave_count:
		var wave := waves.wave_def(index)
		if wave == null:
			continue
		for entry in wave.entries:
			if entry == null or entry.scene == null:
				continue
			widest = maxf(widest, waves._body_width(entry.scene, false))
			if entry.elite > 0:
				widest = maxf(widest, waves._body_width(entry.scene, true))
	return widest


# --- the warning -------------------------------------------------------------------

func _warn(index: int) -> void:
	var group: Array[int] = [index]
	_warn_group(group)


## §8ям.6 (31.11d): `group`'s sections cracked under one crack - each its cracks
## and dust, one outline round them all (a line: one rect), one tremble.
func _warn_group(group: Array[int]) -> void:
	cracked = group.duplicate()
	warned = group[0]
	warn_left = knob(&"decree/capital_warn")
	for index in group:
		# Its floor off the enemies' ways from now (they keep off it, walk off it).
		_block(sections[index])
		var cracks := _make_cracks(sections[index])
		own(cracks)
		_cracks.append(cracks)
		var dust := _make_dust(sections[index], 14, 1.6)
		own(dust)
		dust.emitting = true
		_dusts.append(dust)
	Events.camera_shake_requested.emit(SHAKE * 0.4)


## The rect round the cracked sections (a line of them: theirs merged).
func _cracked_rect() -> Rect2:
	var rect := sections[cracked[0]]
	for index in cracked:
		rect = rect.merge(sections[index])
	return rect


func _show_warning(_delta: float) -> void:
	var share := 1.0 - clampf(warn_left / maxf(knob(&"decree/capital_warn"), 0.01), 0.0, 1.0)
	_telegraph.show_polygon(_outline(_cracked_rect()), lerpf(0.25, Telegraph.ALPHA_ZONE, share))
	for k in _cracks.size():
		var cracks := _cracks[k]
		if cracks == null or not is_instance_valid(cracks) or k >= cracked.size():
			continue
		var rect := sections[cracked[k]]
		# Its cracks darken and its slab trembles more as it comes.
		var material := cracks.material_override as StandardMaterial3D
		if material != null:
			material.albedo_color.a = lerpf(0.25, 0.95, share)
		var tremble := 0.012 * share
		cracks.position = Vector3(rect.get_center().x + randf_range(-tremble, tremble), 0.012, rect.get_center().y + randf_range(-tremble, tremble))


## §8ям.6 (31.11b; QA's seed 30601: a creep standing mid-section, nudged, fell
## 1 cm short): the cracked section a telegraph to the enemies - one on it walks
## off at its own run to the nearest floor the nav keeps (round the pits), its
## target and attack waiting (Enemy.walk_off); one stunned, frozen, flung, thrown,
## held or in its swing stays (and falls with it) - its swing over, it walks too.
func _walk_off() -> void:
	if not is_instance_valid(waves):
		return
	var rect := _cracked_rect()
	for node in waves.get_enemies():
		var enemy := node as Enemy
		if enemy == null or not is_instance_valid(enemy) or _walking.has(enemy) or not _on(enemy.global_position, rect):
			continue
		if not _may_walk(enemy):
			continue
		enemy.walk_off(_off_goal(enemy, rect), _run_speed(enemy))
		_walking.append(enemy)
	for enemy in _walking.duplicate():
		if not is_instance_valid(enemy):
			_walking.erase(enemy)
		elif enemy.is_held() or enemy.is_thrown() or enemy.health == null or enemy.health.is_dead() \
				or not rect.grow(WALKED_OFF).has_point(_local(enemy.global_position)):
			enemy.walk_off_end()
			_walking.erase(enemy)


## Every walk off over (the section down, the fight over, the decree's end).
func _end_walks() -> void:
	for enemy in _walking:
		if is_instance_valid(enemy):
			enemy.walk_off_end()
	_walking.clear()


func _may_walk(enemy: Enemy) -> bool:
	if enemy.health == null or enemy.health.is_dead() or enemy.rooted or enemy.is_entering():
		return false
	if enemy.is_stunned() or enemy.is_frozen() or enemy.is_thrown() or enemy.is_held() or enemy.knockback_velocity().length() > 1.0:
		return false
	return not _in_swing(enemy)


## In its swing (§8ям.6: it stays): its attack's telegraph up, one of its role's
## committed moves (SWINGS), a melee's or a leap's token held.
static func _in_swing(enemy: Enemy) -> bool:
	var telegraph: Variant = enemy.get(&"telegraph")
	if telegraph is Telegraph and is_instance_valid(telegraph) and (telegraph as Telegraph).visible:
		return true
	for swing in SWINGS:
		if enemy.has_method(swing) and bool(enemy.call(swing)):
			return true
	var hero := enemy.target
	return is_instance_valid(hero) and (AttackTokens.holds(hero, AttackTokens.MELEE, enemy) or AttackTokens.holds(hero, AttackTokens.LEAP, enemy))


## Its own run: its role's `<role>/speed` knob (a creep's for one built on the
## creep without its own: the shock-worker), at its pace now.
static func _run_speed(enemy: Enemy) -> float:
	var key := StringName(String(enemy.role) + "/speed")
	if not Tuning.has_key(key) and enemy is Creep:
		key = &"creep/speed"
	var speed := enemy.tune(key) if Tuning.has_key(key) else RUN_DEFAULT
	return speed * enemy.pace()


## Where it walks to: the open floor nearest it by its nav (the section and the
## pits are off it: the layout's blocks and drops); with no nav, straight off by the
## nearest side toward the floor that stays (_way_off).
func _off_goal(enemy: Enemy, rect: Rect2) -> Vector3:
	var here := enemy.global_position
	var nav: RoomNav = enemy.nav if enemy.nav != null else (arena.nav if is_instance_valid(arena) else null)
	if nav != null:
		var open := nav.nearest_open(Vector2(here.x, here.z))
		if open != Vector2(here.x, here.z):
			return Vector3(open.x, here.y, open.y)
	var at := _local(here)
	var out := at + _way_off(rect, at) * (_distance_off(rect, at) + WALKED_OFF + 0.3)
	var world := arena.to_global(Vector3(out.x, 0.0, out.y))
	return Vector3(world.x, here.y, world.z)


func _clear_warning() -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.clear()
	for cracks in _cracks:
		if cracks != null and is_instance_valid(cracks):
			cracks.queue_free()
	_cracks.clear()
	for dust in _dusts:
		if dust != null and is_instance_valid(dust):
			dust.emitting = false
	_dusts.clear()


# --- the fall ------------------------------------------------------------------------

func _fall(index: int) -> void:
	var group: Array[int] = [index]
	_fall_group(group)


## §8ям.6 (31.11d): `group`'s sections down at once - one fall of the fight
## (its period drawn anew, the kills' share counted), each its pit; `quiet`: the
## room's start (decree/capital_start) - no dust, no shake, no fall counted.
func _fall_group(group: Array[int], quiet: bool = false) -> void:
	# Whoever is still on it falls with it, its walk off or not.
	_end_walks()
	for index in cracked:
		if not group.has(index):
			_unblock(sections[index])
	cracked.clear()
	warned = -1
	if not quiet:
		_since_fall = 0.0
		_period = _draw_period()
		_cracks_done += 1
	_clear_warning()
	var whole := sections[group[0]]
	for index in group:
		fallen[index] = true
		whole = whole.merge(sections[index])
	# The hero on it, or his body over its edge: set out beside it (its edge a
	# wall to him), never over another pit (31.11e).
	if is_instance_valid(player) and whole.grow(HERO_BODY).has_point(_local(player.global_position)):
		var world := _hero_out(whole)
		if player.has_method(&"teleport"):
			player.call(&"teleport", Vector3(world.x, player.global_position.y, world.z))
		else:
			player.global_position = Vector3(world.x, player.global_position.y, world.z)
	for index in group:
		_pit(index, quiet)
	if not quiet:
		Events.camera_shake_requested.emit(SHAKE)


## Where the hero goes off `whole` (31.11e, the critic's T0: set out by a side
## onto another pit, he fell there every frame): the open floor nearest him by the
## room's nav (the cracked sections its blocks, the pits and walls off it); with
## none off `whole`, by its nearest side toward the floor that stays (_way_off).
func _hero_out(whole: Rect2) -> Vector3:
	var here := player.global_position
	if is_instance_valid(arena) and arena.nav != null:
		var open := arena.nav.nearest_open(Vector2(here.x, here.z))
		if open != Vector2(here.x, here.z) and not whole.grow(HERO_BODY).has_point(_local(Vector3(open.x, 0.0, open.y))):
			return Vector3(open.x, here.y, open.y)
	var at := _local(here)
	var out := at + _way_off(whole, at) * (_distance_off(whole, at) + SET_OUT)
	var world := arena.to_global(Vector3(out.x, 0.0, out.y))
	return Vector3(world.x, here.y, world.z)


## Section `index` a pit: the enemies on it go down with it, the flung fall
## (drops), nobody walks in (rail), never the hero (edge); its look.
func _pit(index: int, quiet: bool) -> void:
	var rect := sections[index]
	if not quiet:
		count("sections")
	if is_instance_valid(waves):
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and is_instance_valid(enemy) and _on(enemy.global_position, rect) and not enemy.is_held():
				enemy.call(&"_fall", Enemy.SHAFT_TAG)
	layout.drops.append(rect)
	_unblock(rect)
	_refresh_nav(rect)
	_bodies(rect, index)
	var clean := _tier_two() and ResourceLoader.exists(PIT_EDGE_PATH)
	var pit := CapitalPit.make(rect, not clean)
	pit.name = "CapitalPit%d" % index
	own(pit)
	if clean:
		var edge_script := load(PIT_EDGE_PATH) as GDScript
		if edge_script != null and edge_script.has_method(&"build"):
			var edge: Variant = edge_script.call(&"build", rect, geometry(), [] as Array[Vector2], false)
			if edge is Node:
				_owned.append(edge)
	if not quiet:
		var burst := _make_dust(rect, 40, 0.9)
		own(burst)
		burst.one_shot = true
		burst.emitting = true


## §8ям.6 (31.11d): decree/capital_start sections down as the room is entered, one
## by one by the order and the floor's joins (as a fall's), none with a wave's
## spawn mark, an enemy or the hero on it.
func _collapse_at_start() -> void:
	var start := mini(roundi(knob(&"decree/capital_start")), falls_due)
	fallen_at_start.clear()
	for _n in start:
		var picked := -1
		for index in _order:
			if fallen[index] or not _empty_at_start(sections[index]):
				continue
			if _keeps_floor_joined(index):
				picked = index
				break
		if picked < 0:
			break
		var group: Array[int] = [picked]
		_fall_group(group, true)
		fallen_at_start.append(picked)


## No spawn mark of a wave's, no enemy, not the hero on `rect`.
func _empty_at_start(rect: Rect2) -> bool:
	for mark in layout.enemy_spawns:
		if rect.grow(1.0).has_point(mark):
			return false
	if is_instance_valid(player) and rect.grow(1.0).has_point(_local(player.global_position)):
		return false
	if is_instance_valid(waves):
		for node in waves.get_enemies():
			if is_instance_valid(node) and rect.grow(1.0).has_point(_local((node as Node3D).global_position)):
				return false
	return true


func _bodies(rect: Rect2, index: int) -> void:
	for pair: Array in [[Layers.RAIL, "CapitalRail%d"], [Layers.EDGE, "CapitalEdge%d"]]:
		var body := StaticBody3D.new()
		body.name = String(pair[1]) % index
		body.collision_layer = int(pair[0])
		body.collision_mask = 0
		body.position = Vector3(rect.get_center().x, BODY_HIGH * 0.5, rect.get_center().y)
		var shape := BoxShape3D.new()
		shape.size = Vector3(rect.size.x, BODY_HIGH, rect.size.y)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		own(body)


func _block(rect: Rect2) -> void:
	layout.blocks.append(rect)
	# 33.11c: floor one may stand on, no wall (Enemy's guard leaves who is on it).
	layout.cracks.append(rect)
	_refresh_nav(rect)


func _unblock(rect: Rect2) -> void:
	var at := layout.blocks.find(rect)
	if at >= 0:
		layout.blocks.remove_at(at)
	layout.cracks.erase(rect)
	_refresh_nav(rect)


func _refresh_nav(rect: Rect2) -> void:
	if is_instance_valid(arena) and arena.nav != null:
		arena.nav.open(rect)


# --- the record ----------------------------------------------------------------------

func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	_killed += 1


func _on_enemy_fell(_enemy: Node3D, at: Vector3) -> void:
	if on_pit(at):
		count("fell")


func _on_player_hit(hit: HitInfo) -> void:
	if hit != null and is_instance_valid(player) and near_pit(player.global_position, EDGE_NEAR):
		count("edge_damage", hit.amount)


## True when `world` is over a fallen section.
func on_pit(world: Vector3) -> bool:
	return near_pit(world, 0.0)


func near_pit(world: Vector3, margin: float) -> bool:
	if layout == null:
		return false
	var at := _local(world)
	for index in sections.size():
		if fallen[index] and sections[index].grow(margin).has_point(at):
			return true
	return false


# --- helpers -------------------------------------------------------------------------

## A room of tier 2 (the workshops' look).
func _tier_two() -> bool:
	return String(layout.id).begins_with(RoomTemplates.T2_PREFIX) or layout.id == AssemblyHall.ID


## The room's enemies by its waves' table (the director's).
func _room_enemies() -> int:
	var total := 0
	var rows: Variant = director.get(&"_room_waves") if is_instance_valid(director) else null
	if rows is Array:
		for wave: Variant in rows:
			if wave is Array:
				total += (wave as Array).size()
	return total


func _draw_period() -> float:
	var spread := knob(&"decree/capital_period_spread")
	return knob(&"decree/capital_period") + rng.randf_range(-spread, spread)


func _local(world: Vector3) -> Vector2:
	var local := arena.to_local(world) if is_instance_valid(arena) else world
	return Vector2(local.x, local.z)


func _on(world: Vector3, rect: Rect2) -> bool:
	return rect.has_point(_local(world))


## The way from `at` (in `rect`) out of it by its nearest side, toward the floor
## that stays (a side on a fallen neighbour or a wall is passed over).
func _way_off(rect: Rect2, at: Vector2) -> Vector2:
	var options: Array = [
		[at.x - rect.position.x, Vector2.LEFT], [rect.end.x - at.x, Vector2.RIGHT],
		[at.y - rect.position.y, Vector2.UP], [rect.end.y - at.y, Vector2.DOWN],
	]
	options.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var room := layout.bounds().grow(-0.5)
	for option: Array in options:
		var way: Vector2 = option[1]
		var past := at + way * (float(option[0]) + 0.6)
		if room.has_point(past) and not _on_fallen(past):
			return way
	return options[0][1]


func _distance_off(rect: Rect2, at: Vector2) -> float:
	var way := _way_off(rect, at)
	if way == Vector2.LEFT:
		return at.x - rect.position.x
	if way == Vector2.RIGHT:
		return rect.end.x - at.x
	if way == Vector2.UP:
		return at.y - rect.position.y
	return rect.end.y - at.y


func _on_fallen(at: Vector2) -> bool:
	for index in sections.size():
		if fallen[index] and sections[index].has_point(at):
			return true
	return false


func _outline(rect: Rect2) -> PackedVector3Array:
	var points := PackedVector3Array()
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		points.append(arena.to_global(Vector3(corner.x, 0.0, corner.y)))
	return points


## The section's cracks: a quad of dark lines over its floor (its own texture,
## drawn by its seed), fading in.
func _make_cracks(rect: Rect2) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "CapitalCracks"
	var quad := PlaneMesh.new()
	quad.size = rect.size
	mesh.mesh = quad
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = CapitalPit.cracks_texture(rng.randi())
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
	material.roughness = 1.0
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = Vector3(rect.get_center().x, 0.012, rect.get_center().y)
	return mesh


func _make_dust(rect: Rect2, amount: int, life: float) -> CPUParticles3D:
	var mote := SphereMesh.new()
	mote.radius = 0.06
	mote.height = 0.12
	mote.radial_segments = 6
	mote.rings = 3
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.vertex_color_use_as_albedo = true
	mote.material = grey
	var dust := CPUParticles3D.new()
	dust.name = "CapitalDust"
	dust.mesh = mote
	dust.amount = amount
	dust.lifetime = life
	dust.emitting = false
	dust.position = Vector3(rect.get_center().x, 0.1, rect.get_center().y)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(rect.size.x * 0.45, 0.05, rect.size.y * 0.45)
	dust.direction = Vector3.UP
	dust.spread = 35.0
	dust.gravity = Vector3(0.0, -1.5, 0.0)
	dust.initial_velocity_min = 0.4
	dust.initial_velocity_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, DUST_COLOR)
	fade.set_color(1, Color(DUST_COLOR, 0.0))
	dust.color_ramp = fade
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust

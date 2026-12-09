## Rules §8ям.6 (task 31.11, the author's tasks/31_roomds.md; the lead's 093642f
## after the critic's review): «Капремонт». The floor a grid of sections
## (`decree/capital_cell` 4 m; a room's size not a multiple of it - its rest to
## the edge sections, so no strip under 1.6 m between a pit and a wall, R-55).
## A section by a door or a way in (`decree/capital_door_keep` 2 m from it) or
## under a thing (a column, a kit) never falls.
##
## One falls after `decree/capital_period` 10-12 s from the last (the room's
## draw) or sooner - as another 1/N of the room's enemies (its waves' table) is
## down, N the falls that leave ~`decree/capital_keep` 40 % of its floor by its
## last wave - never within `decree/capital_gap` 4 s of the last. Each is warned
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
## §8ям.6 (31.11c, rules b5fcb23): the floor's walking grid (_keeps_floor_joined) -
## its cell, m (RoomNav.CELL); the hero's body it is walked by (the lead's 0.45),
## besides the widest of the room's waves (_walkers); a door's or a way's open
## cell looked for this far off it.
const FLOOR_STEP := 0.5
const HERO_BODY := 0.45
const DOOR_REACH := 3.0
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
## The section warned now (-1 none), its time left; the falls the room has (N).
var warned: int = -1
var warn_left: float = 0.0
var falls_due: int = 0

var _order: Array[int] = []
## The floor's walking grid (_lay_floor_grid): its corner, its cells across and
## down (0: not laid), each cell's room to stand; per walker, the cells it
## reached from the doors as the room began.
var _grid_from: Vector2 = Vector2.ZERO
var _grid_w: int = 0
var _grid_h: int = 0
var _clearance: PackedFloat32Array = PackedFloat32Array()
var _reached_at_start: Array[PackedByteArray] = []
## The bodies the floor is walked by (their navs' radii): the hero's, the widest
## of the room's waves' if wider.
var _walkers: Array[float] = []
var _since_fall: float = 0.0
var _period: float = 11.0
var _enemies_total: int = 0
var _killed: int = 0
## §8ям.6: the enemies walking off the cracked section now (Enemy.walk_off).
var _walking: Array[Enemy] = []
var _telegraph: Telegraph
var _cracks: MeshInstance3D
var _dust: CPUParticles3D
var _fight_over: bool = false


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
	if layout == null or _fight_over:
		return
	_since_fall += delta
	if warned >= 0:
		warn_left -= delta
		_show_warning(delta)
		_walk_off()
		if warn_left <= 0.0:
			_fall(warned)
		return
	if fallen.count(true) >= falls_due:
		return
	var gap := knob(&"decree/capital_gap")
	var warn := knob(&"decree/capital_warn")
	# The next by the clock, or sooner by the kills (1/N of the room's enemies).
	var by_clock := _since_fall + warn >= _period
	var by_kills := _killed * falls_due >= (fallen.count(true) + 1) * _enemies_total
	if (by_clock or by_kills) and _since_fall + warn >= gap:
		var next := next_section()
		if next >= 0:
			_warn(next)


func cleared() -> void:
	# The fight over: no more falls; one warned stays whole.
	_fight_over = true
	if warned >= 0:
		_unblock(sections[warned])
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
	_grid_w = 0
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
		if fallen[index] or index == warned:
			continue
		if _keeps_floor_joined(index):
			return index
	return -1


## With `index` fallen too (-1: as it is), every cell of the floor that a
## walker's body (_walkers) reached from the doors as the room began - a way's
## in among them - it reaches still, but those under the pits and by their edges. §8ям.6 (31.11c, the
## critic's soak 31.19 on tier 2: t2_capital_shop, 4 runs of 4 stuck - its back
## corner behind a lathe cut off by falls the sections' shared sides called
## joined): the floor is joined by its walking, the things on it in its way.
func _keeps_floor_joined(index: int) -> bool:
	_lay_floor_grid()
	for walker in _walkers.size():
		var open := _open_cells(_walkers[walker], index)
		var reached := _from_doors(open)
		var at_start := _reached_at_start[walker]
		for cell in open.size():
			if at_start[cell] == 1 and open[cell] == 1 and reached[cell] == 0:
				return false
	return true


## The floor's walking grid (once a room, lay_sections() lays it anew): each
## cell's room to stand - its distance to the walls and to every thing (unbroken),
## the shaft, a hatch, a pit or a block not the decree's own, measured as
## RoomLayout.is_free grows them - and what each walker reached as the room began.
func _lay_floor_grid() -> void:
	if _grid_w > 0:
		return
	var room := layout.bounds()
	_grid_from = room.position
	_grid_w = maxi(ceili(room.size.x / FLOOR_STEP), 1)
	_grid_h = maxi(ceili(room.size.y / FLOOR_STEP), 1)
	var solids: Array[Rect2] = []
	for index in layout.obstacles.size():
		if not layout.is_broken(index):
			solids.append(layout.obstacles[index])
	if layout.has_shaft():
		solids.append(layout.shaft)
	solids.append_array(layout.hatches)
	for rect in layout.drops + layout.blocks:
		if not sections.has(rect):
			solids.append(rect)
	_clearance.resize(_grid_w * _grid_h)
	for y in _grid_h:
		for x in _grid_w:
			var at := _cell_at(x + y * _grid_w)
			var room_left := minf(minf(at.x - room.position.x, room.end.x - at.x), minf(at.y - room.position.y, room.end.y - at.y))
			for solid in solids:
				room_left = minf(room_left, _apart(at, solid))
			_clearance[x + y * _grid_w] = room_left
	_walkers = [HERO_BODY]
	var widest := _widest_body() + Enemy.NAV_MARGIN
	if widest > HERO_BODY + 0.01:
		_walkers.append(widest)
	_reached_at_start.clear()
	for radius in _walkers:
		var open := PackedByteArray()
		open.resize(_clearance.size())
		for cell in _clearance.size():
			open[cell] = 1 if _clearance[cell] >= radius else 0
		_reached_at_start.append(_from_doors(open))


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

## The cells a body of `radius` stands in with the fallen sections, the cracked
## one and `index` (-1 none) down - none within `radius` of their edges.
func _open_cells(radius: float, index: int) -> PackedByteArray:
	var open := PackedByteArray()
	open.resize(_clearance.size())
	for cell in _clearance.size():
		open[cell] = 1 if _clearance[cell] >= radius else 0
	for k in sections.size():
		if fallen[k] or k == warned or k == index:
			var near := sections[k].grow(radius)
			var first := Vector2i(floori((near.position.x - _grid_from.x) / FLOOR_STEP), floori((near.position.y - _grid_from.y) / FLOOR_STEP))
			var last := Vector2i(ceili((near.end.x - _grid_from.x) / FLOOR_STEP), ceili((near.end.y - _grid_from.y) / FLOOR_STEP))
			for y in range(maxi(first.y, 0), mini(last.y + 1, _grid_h)):
				for x in range(maxi(first.x, 0), mini(last.x + 1, _grid_w)):
					if _apart(_cell_at(x + y * _grid_w), sections[k]) < radius:
						open[x + y * _grid_w] = 0
	return open


## The open cells walked to from the doors (each door's nearest open cell, up to
## DOOR_REACH from it), side by side.
func _from_doors(open: PackedByteArray) -> PackedByteArray:
	var reached := PackedByteArray()
	reached.resize(open.size())
	var queue := PackedInt32Array()
	for door in layout.doors:
		var start := _nearest_open(open, door)
		if start >= 0 and reached[start] == 0:
			reached[start] = 1
			queue.append(start)
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		var x := cell % _grid_w
		for next: int in [cell - 1 if x > 0 else -1, cell + 1 if x < _grid_w - 1 else -1, cell - _grid_w, cell + _grid_w]:
			if next >= 0 and next < open.size() and open[next] == 1 and reached[next] == 0:
				reached[next] = 1
				queue.append(next)
	return reached


func _nearest_open(open: PackedByteArray, point: Vector2) -> int:
	var best := -1
	var best_distance := DOOR_REACH
	var reach := ceili(DOOR_REACH / FLOOR_STEP)
	var cx := floori((point.x - _grid_from.x) / FLOOR_STEP)
	var cy := floori((point.y - _grid_from.y) / FLOOR_STEP)
	for y in range(maxi(cy - reach, 0), mini(cy + reach + 1, _grid_h)):
		for x in range(maxi(cx - reach, 0), mini(cx + reach + 1, _grid_w)):
			var cell := x + y * _grid_w
			var distance := _cell_at(cell).distance_to(point)
			if open[cell] == 1 and distance < best_distance:
				best_distance = distance
				best = cell
	return best


func _cell_at(cell: int) -> Vector2:
	@warning_ignore("integer_division")
	var y := cell / _grid_w
	return _grid_from + Vector2((float(cell % _grid_w) + 0.5) * FLOOR_STEP, (float(y) + 0.5) * FLOOR_STEP)


## How far `at` is out of `rect` the way RoomLayout.is_free grows it (the larger
## of its two sides' gaps; below 0 inside).
static func _apart(at: Vector2, rect: Rect2) -> float:
	return maxf(maxf(rect.position.x - at.x, at.x - rect.end.x), maxf(rect.position.y - at.y, at.y - rect.end.y))


# --- the warning -------------------------------------------------------------------

func _warn(index: int) -> void:
	warned = index
	warn_left = knob(&"decree/capital_warn")
	# Its floor off the enemies' ways from now (they keep off it, walk off it).
	_block(sections[index])
	_cracks = _make_cracks(sections[index])
	own(_cracks)
	_dust = _make_dust(sections[index], 14, 1.6)
	own(_dust)
	_dust.emitting = true
	Events.camera_shake_requested.emit(SHAKE * 0.4)


func _show_warning(_delta: float) -> void:
	var rect := sections[warned]
	var share := 1.0 - clampf(warn_left / maxf(knob(&"decree/capital_warn"), 0.01), 0.0, 1.0)
	_telegraph.show_polygon(_outline(rect), lerpf(0.25, Telegraph.ALPHA_ZONE, share))
	if _cracks != null and is_instance_valid(_cracks):
		# Its cracks darken and its slab trembles more as it comes.
		var material := _cracks.material_override as StandardMaterial3D
		if material != null:
			material.albedo_color.a = lerpf(0.25, 0.95, share)
		var tremble := 0.012 * share
		_cracks.position = Vector3(rect.get_center().x + randf_range(-tremble, tremble), 0.012, rect.get_center().y + randf_range(-tremble, tremble))


## §8ям.6 (31.11b; QA's seed 30601: a creep standing mid-section, nudged, fell
## 1 cm short): the cracked section a telegraph to the enemies - one on it walks
## off at its own run to the nearest floor the nav keeps (round the pits), its
## target and attack waiting (Enemy.walk_off); one stunned, frozen, flung, thrown,
## held or in its swing stays (and falls with it) - its swing over, it walks too.
func _walk_off() -> void:
	if not is_instance_valid(waves):
		return
	var rect := sections[warned]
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
	if _cracks != null and is_instance_valid(_cracks):
		_cracks.queue_free()
	_cracks = null
	if _dust != null and is_instance_valid(_dust):
		_dust.emitting = false


# --- the fall ------------------------------------------------------------------------

func _fall(index: int) -> void:
	var rect := sections[index]
	# Whoever is still on it falls with it, its walk off or not.
	_end_walks()
	warned = -1
	fallen[index] = true
	_since_fall = 0.0
	_period = _draw_period()
	_clear_warning()
	count("sections")
	# The hero on it: set out beside it (its edge a wall to him).
	if is_instance_valid(player) and _on(player.global_position, rect):
		var at := _local(player.global_position)
		var out := at + _way_off(rect, at) * (_distance_off(rect, at) + SET_OUT)
		var world := arena.to_global(Vector3(out.x, 0.0, out.y))
		if player.has_method(&"teleport"):
			player.call(&"teleport", Vector3(world.x, player.global_position.y, world.z))
		else:
			player.global_position = Vector3(world.x, player.global_position.y, world.z)
	# The enemies on it go down with it.
	if is_instance_valid(waves):
		for node in waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and is_instance_valid(enemy) and _on(enemy.global_position, rect) and not enemy.is_held():
				enemy.call(&"_fall", Enemy.SHAFT_TAG)
	# A pit now: the flung fall (drops), nobody walks in (rail), never the hero (edge).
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
	var burst := _make_dust(rect, 40, 0.9)
	own(burst)
	burst.one_shot = true
	burst.emitting = true
	Events.camera_shake_requested.emit(SHAKE)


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
	_refresh_nav(rect)


func _unblock(rect: Rect2) -> void:
	var at := layout.blocks.find(rect)
	if at >= 0:
		layout.blocks.remove_at(at)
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

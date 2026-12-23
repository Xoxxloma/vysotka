## The roof's boss's room (§8ф): the horde's first wave by the ways in as the roof begins, the core calling the
## others one at a time; the roof's entrance first over the core held (roof/intro), else the core and its antennas with
## the waves; the core's fall drops the roof's enemies and darkens the city, and the run is told (BossPort.core_down).
extends BossRoom

## Rules §8ф: the roof's core.
var _core: HouseCore
## §8ф.5: the fight begun (the core and the antennas in the room's count).
var _live: bool = false
## Rules §8ф: the horde's waves the core calls in turn and the next of them; §8ф.5: the room's waves waiting for the
## entrance's end.
var _rows: Array = []
var _wave: int = 0
var _due: Array[WaveDef] = []
## The fight under way: an entrance of an older one finds a newer ticket and does nothing.
var _ticket: int = 0


func waves(rng: RandomNumberGenerator) -> Array:
	by_ways_in = true
	timed = true
	# §8ф.3 with §8ф.7: the horde's first wave as the roof begins; the core calls the others one at a time.
	var rows := _horde(rng)
	return [rows[0]] if not rows.is_empty() else []


## §8ф.5: the entrance first - the core held, the hero still, no wave; the fight (its first wave, the room's count)
## as it ends.
func begin(due: Array[WaveDef]) -> bool:
	if port.tuned(&"roof/intro") < 0.5:
		return false
	_start(false, due)
	_intro()
	return true


## §8ф.3: the roof's core and its antennas, in the room's count, with the waves.
func on_begun(took: bool) -> void:
	if not took:
		_start(true, [] as Array[WaveDef])


## The core while it stands (null before its fight).
func boss_body() -> Actor:
	return _core if _core != null and is_instance_valid(_core) else null


## §8ф.3: the spire's board; null off the roof's arena.
func _board() -> LedBoard:
	var room := port.arena
	if room == null or room.layout == null or room.layout.id != RoofRoom.ID:
		return null
	return RoofLook.board_of(room)


## Rules §8ф: the horde's waves of tier 2 (its second half, the path's creeps, the workshops' shock-workers and a
## fixer, as §8ф.3 has the core call them).
func _horde(rng: RandomNumberGenerator) -> Array:
	var rows := TierPlan.waves_of(Tiers.HORDE, true, true, port.run.path, Workforce.elite_role(true, {Roles.WELDER: true, Roles.LOADER: true, Roles.FIXER: true}, rng), [], 2)
	# §8яв.2: tier 2's workers, a fixer in the second wave.
	rows = Workforce.swap(rows)
	if rows.size() >= 2:
		(rows[1] as Array).append({"role": Roles.FIXER, "elite": false})
	# §8ф.7: a wave no bigger than the roof holds (roof/alive_max).
	var most := _alive_max()
	for wave: Array in rows:
		if wave.size() > most:
			wave.resize(most)
	_rows = rows
	_wave = 1
	return rows


func _alive_max() -> int:
	return roundi(Tuning.f(&"roof/alive_max", HouseCore.TUNING[&"roof/alive_max"]))


## Rules §8ф.3: the core at its kit's front, facing the roof, and its three antennas - all in the room's count (the
## drum works between the waves); it calls the waves and raises the antennas again. Not `live` (§8ф.5): the entrance
## first, `due` the room's waves its end starts.
func _start(live: bool, due: Array[WaveDef]) -> void:
	_due = due
	# Rules §8яа.5: the roof's floor (the stage past the last tier).
	port.raise_floor(PsychosisLoop.tuned(&"psychosis/floor_roof"))
	_live = live
	_ticket += 1
	var room := port.arena
	var parent := _parent()
	var scene := load(HouseCore.SCENE) as PackedScene
	_core = scene.instantiate() as HouseCore if scene != null else null
	if _core == null:
		return
	var at := room.to_global(Vector3(RoofRoom.CORE_FRONT.x, 0.0, RoofRoom.CORE_FRONT.y))
	_core.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	_core.setup(port.hero, room.nav)
	parent.add_child(_core)
	_core.face(Vector3.BACK)
	_core.call_wave = call_wave
	_core.raise_antenna = raise_antenna
	_core.fell.connect(_on_core_fell)
	_core.held = not live
	if live:
		port.waves.adopt(_core)
	for spot in RoofRoom.ANTENNAS:
		var spot_at := room.to_global(Vector3(spot.x, 0.0, spot.y))
		_core.antenna_spots.append(spot_at)
		_core.add_antenna(raise_antenna(spot_at, 1.0))


## The node the room's bodies go under (the waves' spawn parent, else the waves).
func _parent() -> Node:
	var spawner := port.waves
	return spawner.spawn_parent if spawner.spawn_parent != null else spawner


## §8ф.3: an antenna at `at` (world, on the floor) with `share` of its health, in the room's count.
func raise_antenna(at: Vector3, share: float) -> RoofAntenna:
	var scene := load(RoofAntenna.SCENE) as PackedScene
	var antenna := scene.instantiate() as RoofAntenna if scene != null else null
	if antenna == null:
		return null
	var parent := _parent()
	antenna.hp_share = share
	antenna.position = (parent as Node3D).to_local(at) if parent is Node3D else at
	antenna.setup(port.hero, port.arena.nav)
	parent.add_child(antenna)
	if _live:
		port.waves.adopt(antenna)
	return antenna


## Rules §8ф.5: the roof's entrance over the core held - the spire's board, the Housekeeper's line; the fight from its
## end (at once with no stage to play it).
func _intro() -> void:
	var cue := STAGE_CUE.new(STAGE_CUE.ROOF)
	cue.actor = _core
	cue.board = _board()
	var ticket := _ticket
	cue.finished.connect(func(_skipped: bool) -> void: _begin_fight(ticket))
	port.entrance(cue)


## §8ф.5: the entrance over - the roof's first wave, the core and its antennas into the room's count, the core let go,
## the board back to its notices.
func _begin_fight(ticket: int) -> void:
	if ticket != _ticket or not port.fighting() or _live:
		return
	_live = true
	var spawner := port.waves
	spawner.start(_due, port.arena, port.hero, port.run.rng(RunState.STREAM_SPAWNS))
	_due = []
	if boss_body() != null:
		spawner.adopt(_core)
		_core.held = false
		for antenna in _core.standing():
			spawner.adopt(antenna)
	var spire := _board()
	if spire != null:
		spire.still = false
	port.update_drum()


## §8ф.7: the core's call - the next wave of the roof's horde, whole, through the ways in; none (0) while it would
## bring the roof's enemies past roof/alive_max (the core asks again soon). The enemies sent.
func call_wave() -> int:
	if _rows.is_empty() or not port.fighting():
		return 0
	var rows: Array = _rows[_wave % _rows.size()]
	var scenes: Array[PackedScene] = []
	for enemy: Dictionary in rows:
		var scene: PackedScene = port.enemy_scenes.get(enemy["role"])
		if scene != null:
			scenes.append(scene)
	if scenes.is_empty() or _alive() + scenes.size() > _alive_max():
		return 0
	port.waves.send_in(scenes)
	_wave += 1
	# §8ф.9: «Крыша · волна N» - the first wave 1, each call one more.
	Events.wave_started.emit(_core.waves_called + 1 if boss_body() != null else _wave, -1)
	return scenes.size()


## §8ф.7: the roof's enemies alive (its waves', those on their way in too), the core and its antennas not counted.
func _alive() -> int:
	var count := port.waves.pending_count()
	for enemy in port.waves.get_enemies():
		if is_instance_valid(enemy) and not (enemy is HouseCore or enemy is RoofAntenna):
			count += 1
	return count


## Rules §8ф.4 with §8х.10: the core fell - the room cleared, every enemy of the roof drops (no kill of the hero's, no
## scrap), the beams and the zones gone, the waves stopped, the city dark from the spire; the run told (its pass, its
## end) with the roof's two places; its card (§8ч.2).
func _on_core_fell(core: HouseCore) -> void:
	if not port.fighting():
		return
	port.clear()
	var spawner := port.waves
	for enemy in spawner.get_enemies():
		if enemy == core or not is_instance_valid(enemy):
			continue
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and not health.is_dead():
			var drop := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, HouseCore.FALL_TAG)
			drop.true_damage = true
			health.apply_hit(drop)
	var tree := spawner.get_tree()
	for beam in tree.get_nodes_in_group(RoofBeam.GROUP):
		(beam as RoofBeam).cancel()
	for zone in tree.get_nodes_in_group(FixerZone.GROUP):
		(zone as FixerZone).cancel()
	spawner.stop()
	port.update_drum()
	# §8ф.4: the city goes dark from the spire, the board types «ПОРЯДОК…» and goes out.
	RoofLook.go_dark(port.arena, port.tuned(&"roof/fall_sec"))
	var room := port.arena
	var spots := RoofRoom.spots(room) if room != null and room.layout != null and room.layout.id == RoofRoom.ID else {}
	var light: Vector3 = spots.get("light", Vector3.ZERO)
	var hatch: Vector3 = spots.get("hatch", Vector3.ZERO)
	port.core_down(light, hatch)
	Archive.open_card(def.role)

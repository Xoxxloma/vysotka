## Tier 4's boss's room (tier4.md §1.19): the Conductor on his stage, the groups of his orchestra on their stands, the
## corps de ballet and the Prima he calls out, the stage's own look told of the fight; his draws the run's, his stages
## paid in scrap as they come.
extends BossRoom

const LINKS := preload("res://enemies/conductor_links.gd")
const SECTION := preload("res://enemies/orchestra_section.tscn")
const PRIMA := preload("res://enemies/prima.tscn")
const CORPS := preload("res://enemies/corps_ballet.tscn")
const PALACE_FLOOR := preload("res://rooms/palace/palace_floor.gd")
const STAGE_LOOK := preload("res://art/boss_stage_look.gd")
## Where the corps de ballet comes out before the curtain (the room's XZ); it is called out when fewer than so many of
## it are left.
const CORPS_AT: Array[Vector2] = [Vector2(-7.0, -7.6), Vector2(-5.0, -7.6), Vector2(5.0, -7.6), Vector2(7.0, -7.6)]
const CORPS_LEFT := 2
## The Prima's crash into a stand counts this far past its edge (m).
const CRASH_REACH := 0.9
## §8ц.1: his attacks the house keeps - each may begin its part of the fight; his forte ends every series of his and the
## chandelier is the stage's, so they are not among them. A blow's tag is its attack.
const KEPT: Array[StringName] = [
	LINKS.LEGATO, LINKS.GLISSANDO, LINKS.TUSH, LINKS.FANFARE, LINKS.TIMPANI, LINKS.CYMBALS,
	LINKS.UPBEAT, LINKS.SWEEP, LINKS.LUNGE, LINKS.CADENCE,
]
## Him, once he is in; his groups on their stands; the corps he has called out.
var _him: Conductor
var _sections: Array[OrchestraSection] = []
var _corps: Array[Actor] = []
var _stage: STAGE_LOOK


func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()


func on_begun(_took: bool) -> void:
	port.seed_bodies()
	_stage = port.arena.find_child("BossStageLook", true, false) as STAGE_LOOK
	_seat_orchestra()
	if is_instance_valid(_him):
		_give_sections()


## The groups on their stands, in everybody's way: part of the room's geometry, gone with it.
func _seat_orchestra() -> void:
	var holder := port.arena.get_node(^"Geometry") as Node3D
	for kind: StringName in PalaceRooms.ORCHESTRA:
		var rect := PalaceRooms.ORCHESTRA[kind]
		var section := SECTION.instantiate() as OrchestraSection
		section.seat(kind, rect)
		section.setup(port.hero, port.arena.nav)
		holder.add_child(section)
		PALACE_FLOOR.block(port.arena, rect)
		_sections.append(section)


func _give_sections() -> void:
	for section in _sections:
		_him.seat(section)


func on_spawned(boss: Actor) -> void:
	var conductor := boss as Conductor
	if conductor == null:
		return
	var size := port.arena.layout.size
	var middle := port.arena.global_position
	var podium := port.arena.to_global(Vector3(PalaceRooms.PODIUM.x, 0.0, PalaceRooms.PODIUM.y))
	conductor.take_stage(Rect2(Vector2(middle.x, middle.z) - size * 0.5, size), podium)
	_him = conductor
	conductor.greeting = port.greeting()
	conductor.music = music
	conductor.remembered = remembered()
	conductor.recalled.connect(tell_experience)
	conductor.call_corps = _call_corps
	conductor.orchestra.call_prima = _call_prima
	conductor.phase_changed.connect(_on_phase)
	conductor.rings_changed.connect(_on_rings)
	conductor.applauded.connect(_on_applauded)
	conductor.orchestra.chandelier_swung.connect(_on_chandelier)
	port.watch_scrap(conductor)
	_give_sections()


# --- the stage's look -----------------------------------------------------------------------

## Stage 2: the curtain opens and stays so. Stage 3: the lights go, one is left on him; the corps has left with the music.
func _on_phase(phase: int) -> void:
	if phase == Conductor.LAST_PHASE:
		for dancer in _corps:
			if is_instance_valid(dancer):
				dancer.queue_free()
		_corps.clear()
	if not is_instance_valid(_stage):
		return
	_stage.curtain(phase > 1)
	_stage.spotlight(phase == Conductor.LAST_PHASE, _him)


func _on_rings(count: int) -> void:
	if is_instance_valid(_stage):
		_stage.rings(count)


## The hall claps in its light: over his end the dark goes, his trophy and the doors are seen.
func _on_applauded() -> void:
	if is_instance_valid(_stage):
		_stage.clap()
		_stage.spotlight(false)


func _on_chandelier(at: Vector3, seconds: float) -> void:
	if is_instance_valid(_stage):
		_stage.chandelier(at, seconds)


# --- who he calls out -------------------------------------------------------------------------

func _world(at: Vector2) -> Vector3:
	return port.arena.to_global(Vector3(at.x, 0.0, at.y))


## Four of the corps de ballet from behind the curtain, unless enough of the last ones still dance.
func _call_corps() -> void:
	var left: Array[Actor] = []
	for dancer in _corps:
		if is_instance_valid(dancer) and not dancer.health.is_dead():
			left.append(dancer)
	_corps = left
	if _corps.size() >= CORPS_LEFT:
		return
	for at in CORPS_AT:
		var dancer := port.waves.spawn_at(CORPS, _world(at)) as Actor
		if dancer != null:
			_corps.append(dancer)


func _call_prima(at: Vector3) -> Prima:
	var dancer := port.waves.spawn_at(PRIMA, at) as Prima
	if dancer != null:
		dancer.crashed.connect(_on_prima_crashed)
	return dancer


## She ran into a stand: a body thrown into it.
func _on_prima_crashed(at: Vector3) -> void:
	for section in _sections:
		if is_instance_valid(section) and section.reach_to(at) <= CRASH_REACH:
			section.ram()


# --- the house, the hits, his body ------------------------------------------------------------

func attack_of(hit: HitInfo) -> StringName:
	return hit.tag if KEPT.has(hit.tag) else &""


func speak(text: String, seconds: float) -> Actor:
	if not is_instance_valid(_him) or _him.is_final():
		return null
	_him.lines.say_text(text, seconds)
	return _him


## His blow wherever it lands: each carries him as its source, one that outlived him its tag.
func killer_kind(hit: HitInfo, _its_tier: bool, _here: bool) -> String:
	var his := is_instance_valid(hit.source) and hit.source is Conductor
	return String(def.id) if his or String(hit.tag).begins_with("conductor") else ""


## He goes away where he fell: his trophy waits for it.
func trophy_waits_for() -> Node:
	return _falling()


func _falling() -> Conductor:
	for node: Node in port.waves.get_children() if port.waves != null else []:
		if node is Conductor and not node.is_queued_for_deletion():
			return node as Conductor
	return null

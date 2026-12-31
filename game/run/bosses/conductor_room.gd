## Tier 4's boss's room (tier4.md §1.19): the Conductor on his stage, the groups of his orchestra on their stands, the
## stage's own look told of the fight; his draws the run's, his stages paid in scrap as they come.
extends BossRoom

const SECTION := preload("res://enemies/orchestra_section.tscn")
const PALACE_FLOOR := preload("res://rooms/palace/palace_floor.gd")
const STAGE_LOOK := preload("res://art/boss_stage_look.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
## §8ц.1: his own attacks the house keeps beside every one of the groups' - those that may begin his phrase; the rest
## answer a hero who stands by somebody. A blow's tag is its attack.
const KEPT_OF_HIS: Array[StringName] = [PHRASES.THREE, PHRASES.SWEEP]
## Him, once he is in; his groups on their stands.
var _him: Conductor
var _sections: Array[OrchestraSection] = []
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
	conductor.parts.remembered = remembered()
	conductor.parts.recalled.connect(tell_experience)
	conductor.music = music
	if _stage_stands():
		_stage.hear(music)
	conductor.phase_changed.connect(_on_phase)
	conductor.rings_changed.connect(_on_rings)
	conductor.applauded.connect(_on_applauded)
	port.watch_scrap(conductor)
	_give_sections()


# --- the stage's look -----------------------------------------------------------------------

## His hall is in the room: another room built under his last tick (the hero down as he goes) takes it out of the tree
## before he is freed himself.
func _stage_stands() -> bool:
	return is_instance_valid(_stage) and _stage.is_inside_tree()


## Stage 2: the curtain opens and stays so. Stage 3: the lights go, one is left on him.
func _on_phase(phase: int) -> void:
	if not _stage_stands():
		return
	_stage.curtain(phase > 1)
	_stage.spotlight(phase == Conductor.LAST_PHASE, _him)


func _on_rings(count: int) -> void:
	if _stage_stands():
		_stage.rings(count)


## The hall claps in its light: over his end the dark goes, his trophy and the doors are seen.
func _on_applauded() -> void:
	if _stage_stands():
		_stage.clap()
		_stage.spotlight(false)


# --- the house, the hits, his body ------------------------------------------------------------

func speak(text: String, seconds: float) -> Actor:
	if not is_instance_valid(_him) or _him.is_final():
		return null
	_him.lines.say_text(text, seconds)
	return _him


## His blow wherever it lands: each carries him as its source, one that outlived him its tag.
func killer_kind(hit: HitInfo, _its_tier: bool, _here: bool) -> String:
	var his := is_instance_valid(hit.source) and hit.source is Conductor
	return String(def.id) if his or String(hit.tag).begins_with("conductor") else ""


func attack_of(hit: HitInfo) -> StringName:
	return hit.tag if PHRASES.GROUP_OF.has(hit.tag) or KEPT_OF_HIS.has(hit.tag) else &""


## He goes away where he fell: his trophy waits for it.
func trophy_waits_for() -> Node:
	return _falling()


func _falling() -> Conductor:
	for node: Node in port.waves.get_children() if port.waves != null else []:
		if node is Conductor and not node.is_queued_for_deletion():
			return node as Conductor
	return null

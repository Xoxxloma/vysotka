## Tier 4's boss's room (tier4.md §1.19): the Conductor alone on his stage, his draws the run's, his phases paid in
## scrap as they come.
extends BossRoom

## §8ц.1: his attacks the house keeps - each may begin its part of the fight; his forte ends every series of his, so
## it is not one of them. A blow's tag is its attack.
const KEPT: Array[StringName] = [
	Conductor.DUEL.LUNGE, Conductor.DUEL.CADENCE,
	Conductor.SCORE.WAVE, Conductor.SCORE.FANFARE, Conductor.SCORE.TIMPANI,
]
## Him, once he is in.
var _him: Conductor


func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()


func on_begun(_took: bool) -> void:
	port.seed_bodies()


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
	# Each part of the fight is told a blow of its own only: the podium has no pair of batons for one of the floor.
	var kept := remembered()
	if Conductor.SCORE.PAIR_OF.has(kept):
		conductor.score.remembered = kept
	else:
		conductor.duel.remembered = kept
	conductor.duel.recalled.connect(tell_experience)
	conductor.score.recalled.connect(tell_experience)
	port.watch_scrap(conductor)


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

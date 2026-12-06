## Rules §8х.2 (task 21, idea 7): the scenes of the breakthroughs 2-4 - «Дело»,
## «Кузов», «Время» - as sets for the Cutscene (as BeforeTheJob: a Node3D with
## steps(), camera, actors). Slice A: each the night yard of «Перед делом» with
## its own line (a stand-in till slice B builds their own sets).
class_name BreakthroughScenes
extends RefCounted

const JOB := &"the_job"
const VAN := &"the_van"
const TIME := &"the_time"
## The scene of breakthrough N (2-4); 1 is «Перед делом» (BeforeTheJob).
const BY_BREAKTHROUGH: Dictionary[int, StringName] = {1: BeforeTheJob.ID, 2: JOB, 3: VAN, 4: TIME}
## Their one line (§8х.2: «Дело» - «Обнаружен посторонний»; «Кузов» - the
## doctor's «Ещё держится»; «Время» none).
const LINES: Dictionary[StringName, StringName] = {JOB: &"SCENE_JOB_LINE", VAN: &"SCENE_VAN_LINE", TIME: &""}


## The id of breakthrough `n`'s scene (&"" for none).
static func id_of(n: int) -> StringName:
	return BY_BREAKTHROUGH.get(n, &"")


## The set of breakthrough `n`'s scene (a Node3D with steps(), camera, actors), not
## in the tree yet; null for none.
static func make(n: int) -> Node3D:
	var id := id_of(n)
	if id.is_empty():
		return null
	var scene := BeforeTheJob.new()
	scene.set_meta(&"scene_id", id)
	scene.set_meta(&"line", LINES.get(id, &""))
	return scene


## The steps of a set made by make(): BeforeTheJob's, its line under them.
static func steps_of(scene: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = (scene as BeforeTheJob).steps()
	var line: StringName = scene.get_meta(&"line", &"")
	if not line.is_empty():
		out.insert(out.size() - 1, {"kind": &"subtitle", "key": line, "sec": 2.5})
	return out

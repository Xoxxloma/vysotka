## Rules §8х.2 (task 21, idea 7): the scenes of the breakthroughs 2-4 - «Дело»
## (JobScene), «Кузов» (VanScene), «Время» (TimeScene) - sets for the Cutscene
## built on BeforeTheJob's (a Node3D with steps(), camera, actors), their lines
## in their steps.
class_name BreakthroughScenes
extends RefCounted

const JOB := &"the_job"
const VAN := &"the_van"
const TIME := &"the_time"
## The scene of breakthrough N (2-4); 1 is «Перед делом» (BeforeTheJob).
const BY_BREAKTHROUGH: Dictionary[int, StringName] = {1: BeforeTheJob.ID, 2: JOB, 3: VAN, 4: TIME}
## Their one line (§8х.2: «Дело» - «Обнаружен посторонний»; «Кузов» - the
## doctor's «Ещё держится»; «Время» none).
const LINES: Dictionary[StringName, StringName] = {JOB: JobScene.LINE, VAN: VanScene.LINE, TIME: &""}


## The id of breakthrough `n`'s scene (&"" for none).
static func id_of(n: int) -> StringName:
	return BY_BREAKTHROUGH.get(n, &"")


## The set of breakthrough `n`'s scene (a BeforeTheJob: steps(), camera,
## actors), not in the tree yet; null for none (1's is the run's own end).
static func make(n: int) -> BeforeTheJob:
	var id := id_of(n)
	var scene: BeforeTheJob = null
	match id:
		JOB:
			scene = JobScene.new()
		VAN:
			scene = VanScene.new()
		TIME:
			scene = TimeScene.new()
	if scene == null:
		return null
	scene.set_meta(&"scene_id", id)
	return scene


## The steps of a set made by make() (its own, its line among them).
static func steps_of(scene: Node3D) -> Array[Dictionary]:
	return (scene as BeforeTheJob).steps()

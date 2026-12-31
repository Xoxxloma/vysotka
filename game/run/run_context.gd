## The run's scene (engineering §14 П2): the director's neighbours (room, hero, waves, drum), the enemies' scenes, the
## tier's plan and the house's count, typed. The director fills it (setup(), bind_drum(), begin(), _ready()); the run's
## services read it through their ScenePort as it is when asked (director/services.gd). It holds no service: they are
## the services' assembly's (RunDirector.services).
class_name RunContext
extends RefCounted

## The room of the run (RunDirector.setup); it is rebuilt in place room by room.
var arena: Arena
## The hero (RunDirector.setup): the game's Player, a test's HeroStub.
var hero: Hero
var waves: WaveDirector
## The run's drum (RunDirector.bind_drum); null - a run with no drum, everything about it left out.
var drum: DrumController
## Rules §8ц: the house's memory, its count of the runs (the director makes it as it is ready).
var house: HouseMemory
## The run's enemies' scenes by role (RunDirector.setup: the registry's, setup's own over them); the rest asked
## by warm_scene.
var enemy_scenes: Dictionary[StringName, PackedScene] = {}
## Rules §8а: the plan of the tier under way (RunDirector.plan()): laid as a run begins and at each tier's stairs,
## null with no run.
var plan: TierPlan


## `role`'s scene of the run: setup's, else loaded from `path` the first time asked (a boss's room, the Host's
## studio). Null with no such file.
func warm_scene(role: StringName, path: String) -> PackedScene:
	if not enemy_scenes.has(role) and ResourceLoader.exists(path):
		enemy_scenes[role] = load(path) as PackedScene
	return enemy_scenes.get(role)

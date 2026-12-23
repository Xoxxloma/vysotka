## What a run's parts share (engineering §4.2): the director's neighbours (room, hero, waves, drum) and its parts,
## typed. The director makes and fills it; a part reads its host's state through the host's public entries.
## A part keeping this is a Node child of the director: a RefCounted part held both ways would never free.
class_name RunContext
extends RefCounted

## The parts' scripts (no class_name).
const RoomsPart := preload("res://run/director/rooms.gd")
const RoomsPort := preload("res://run/director/rooms_port.gd")
const BossesPart := preload("res://run/director/bosses.gd")
const BossesPort := preload("res://run/director/bosses_port.gd")
const F1Part := preload("res://run/director/f1.gd")
const F1Port := preload("res://run/director/f1_port.gd")
const DoorsPart := preload("res://run/director/doors.gd")
const DoorsPort := preload("res://run/director/doors_port.gd")
const EasterPort := preload("res://run/director/easter_port.gd")
const RewardsPart := preload("res://run/director/rewards.gd")
const RewardsPort := preload("res://run/director/rewards_port.gd")
const PurchasesPart := preload("res://run/director/purchases.gd")
const PurchasesPort := preload("res://run/director/purchases_port.gd")
const DecreesPart := preload("res://run/director/decrees.gd")
const DecreesPort := preload("res://run/director/decrees_port.gd")
const TalksPart := preload("res://run/director/talks.gd")
const TalksPort := preload("res://run/director/talks_port.gd")
const EventsPart := preload("res://run/director/events.gd")
const EventsPort := preload("res://run/director/events_port.gd")
const FightPart := preload("res://run/director/fight.gd")
const FightPort := preload("res://run/director/fight_port.gd")
## The run's scene as the room's course sees it (its ports' `scene`).
const ScenePort := preload("res://run/director/scene_port.gd")
## The room's course put together: its services on their ports.
const RoomCourse := preload("res://run/director/room_course.gd")
const EndingsPart := preload("res://run/director/endings.gd")
const EndingsPort := preload("res://run/director/endings_port.gd")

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

## The director's parts, by the types it makes them of.
var rooms: RoomsPart
var bosses: BossesPart
var f1: F1Part
var doors: DoorsPart
var rewards: RewardsPart
var purchases: PurchasesPart
var decrees: DecreesPart
var talks: TalksPart
var events: EventsPart
var fight: FightPart
var endings: EndingsPart


## `role`'s scene of the run: setup's, else loaded from `path` the first time asked (a boss's room, the Host's
## studio). Null with no such file.
func warm_scene(role: StringName, path: String) -> PackedScene:
	if not enemy_scenes.has(role) and ResourceLoader.exists(path):
		enemy_scenes[role] = load(path) as PackedScene
	return enemy_scenes.get(role)

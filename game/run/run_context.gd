## What a run's parts share (plan §2.4, engineering §4.2): the director's neighbours - the room, the hero, the waves,
## the drum - and its parts, typed. The director makes one and fills it; a part reads it, its host's own state
## through the host's public entries. A part that keeps this is a Node child of the director: a RefCounted part
## holding this while this holds the part would be a cycle that never frees.
class_name RunContext
extends RefCounted

## The parts' scripts (no class_name).
const RoomsPart := preload("res://run/director/rooms.gd")
const BossesPart := preload("res://run/director/bosses.gd")
const F1Part := preload("res://run/director/f1.gd")
const DoorsPart := preload("res://run/director/doors.gd")
const RewardsPart := preload("res://run/director/rewards.gd")
const PurchasesPart := preload("res://run/director/purchases.gd")
const DecreesPart := preload("res://run/director/decrees.gd")
const TalksPart := preload("res://run/director/talks.gd")
const EventsPart := preload("res://run/director/events.gd")
const FightPart := preload("res://run/director/fight.gd")
const EndingsPart := preload("res://run/director/endings.gd")

## The room of the run (RunDirector.setup); it is rebuilt in place room by room.
var arena: Arena
## The hero (RunDirector.setup): the game's Player, a test's HeroStub.
var hero: Hero
var waves: WaveDirector
## The run's drum (RunDirector.bind_drum); null - a run with no drum, everything about it left out.
var drum: DrumController
## Rules §8ц: the house's memory, its count of the runs (the director makes it as it is ready).
var house: HouseMemory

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

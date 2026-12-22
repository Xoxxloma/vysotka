## What a run's parts share (plan §2.4, engineering §4.2): the director's neighbours - the room, the hero, the waves,
## the drum - and its parts, typed. The director makes one and fills it; a part reads it, its host's own state
## through the host's public entries. A part that keeps this is a Node child of the director: a RefCounted part
## holding this while this holds the part would be a cycle that never frees.
class_name RunContext
extends RefCounted

## The room of the run (RunDirector.setup); it is rebuilt in place room by room.
var arena: Arena
## The hero's body (RunDirector.setup). Node3D while tests hand in bodies that are not a Hero; it narrows to Hero
## when they all are.
var hero: Node3D
var waves: WaveDirector
## The run's drum (RunDirector.bind_drum); null - a run with no drum, everything about it left out.
var drum: DrumController

## The director's parts, by the types it makes them of.
var rooms: RunDirector.RoomsPart
var bosses: RunDirector.BossesPart
var f1: RunDirector.F1Part
var doors: RunDirector.DoorsPart
var rewards: RunDirector.RewardsPart
var purchases: RunDirector.PurchasesPart
var decrees: RunDirector.DecreesPart
var talks: RunDirector.TalksPart
var events: RunDirector.EventsPart
var fight: RunDirector.FIGHT
var endings: RunDirector.ENDINGS

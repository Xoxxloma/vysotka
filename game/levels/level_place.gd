## One labelled place of a level: what it is called and who stands in it.
class_name LevelPlace
extends RefCounted

var title: String = ""
## RoomHall.ROOM, HALL, STAIRS or LIFT.
var kind: StringName = RoomHall.ROOM
## Archetype ids (RunPlanner.RAIDER, ...). Empty: nobody lives here.
var group: Array[StringName] = []
## Which enemy of the group carries an implant: an index into `group`, -1 for nobody.
var carrier: int = -1
## The carrier: who the part is taken from. Shown when the player chooses an implant.
var note: String = ""

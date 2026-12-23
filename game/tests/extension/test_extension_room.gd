## Extension probe «a new room» (docs/tasks/112_target_plan.md §1.5; docs/engineering.md §14 П4, П8): a stand-in room
## with a thing of its own is built and fought in through the extension point alone. Green means, with no file of the
## game edited:
## 1. the room is one row of the rooms' registry (its family, its layout's function, its floor), added at run time
##    through the registry's own entry and taken out after; its own thing is one row of the room things' registry by
##    kind (its script under tests/extension/), not a new field of RoomLayout;
## 2. its id goes into a tier's pool at run time (TierDef.pools); on the game's defaults the plan draws it, the arena
##    builds it with its thing (the builder names no family: no PalaceRooms.build, no prefix t2_/t3_/t4_, no `if
##    is_auditorium` in a look), a wave fights in it and its doors open when it is cleared.
## Owner: step 4 (the rooms' registry, the things by kind, the tier's dress as TierDef's field).
extends TestCase

const ROOM := &"probe_room"


func test_a_new_room_is_built_with_its_thing_and_fought_in() -> bool:
	pending("task 112 step 4: the rooms' and things' rows at run time; Arena builds %s" % ROOM)
	return true

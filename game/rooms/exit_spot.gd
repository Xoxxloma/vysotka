## One way off a floor of a level: where it is and which way it faces.
class_name ExitSpot
extends Resource

const LIFT := &"lift"
const HOLE := &"hole"

@export var kind: StringName = LIFT
## Lift: the middle of the cabin doorway. Hole: the centre of the weak slab.
## x = world X, y = world Z, like everything in RoomLayout.
@export var position: Vector2
## Lift only: unit vector out of the cabin into the hall.
@export var facing: Vector2

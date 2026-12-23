## The roof's core fell (rules §8ф.4, §8х.10), as the run tells it (docs/engineering.md §14 П3): Events.roof_core_fell
## carries it - the passes counted with this one, the breakthroughs, the roof's two places (the light, the hatch).
class_name RoofFall
extends RefCounted

var passes: int = 0
var breakthroughs: int = 0
var light: Vector3 = Vector3.ZERO
var hatch: Vector3 = Vector3.ZERO

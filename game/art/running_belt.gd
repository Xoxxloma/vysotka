## The belt of a treadmill, a mesh of its kit (nb_walk_belt): it runs back under its runner at PACE, whose clip is made
## for the same pace (NeighbourLook.PACES). No class_name: preload("res://art/running_belt.gd").
extends MeshInstance3D

## Metres a second: a light jog.
const PACE := 2.4
## The drawing's round (the slats and the arrows both come back in it, metres): `travel` stays small.
const ROUND := 1.2

var _travel: float = 0.0


func _process(delta: float) -> void:
	_travel = fposmod(_travel + PACE * delta * WorldTime.of(self), ROUND)
	(material_override as ShaderMaterial).set_shader_parameter(&"travel", _travel)

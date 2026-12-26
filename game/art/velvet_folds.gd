## A theatre's cloth in vertical folds: a curtain, a valance, a fringe under it. The velvet itself is the auditorium's.
## No class_name: preload("res://art/velvet_folds.gd").
extends RefCounted

const FOLD := 0.45
const FOLD_DEEP := 0.09
const STEPS := 6.0


## From `x0` to `x1`, its back on `z`, its folds toward +Z, from `low` to `high`; `low_by`, `drop` (x -> m, both may be
## empty): how much its lower edge alone goes up there, how much the whole cloth hangs down.
static func hang(x0: float, x1: float, z: float, low: float, high: float, deep: float = FOLD_DEEP, low_by: Callable = Callable(), drop: Callable = Callable()) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(ceili((x1 - x0) / FOLD * STEPS), 2)
	for i in steps + 1:
		var x := lerpf(x0, x1, float(i) / steps)
		var at := z + deep * (0.5 + 0.5 * cos(TAU * (x - x0) / FOLD))
		var down: float = drop.call(x) if drop.is_valid() else 0.0
		var up: float = low_by.call(x) if low_by.is_valid() else 0.0
		tool.add_vertex(Vector3(x, low + up - down, at))
		tool.add_vertex(Vector3(x, high - down, at))
	for i in steps:
		var a := i * 2
		for index: int in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			tool.add_index(index)
	tool.generate_normals()
	return tool.commit()

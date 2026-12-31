## «Манекен» (rules §8яо.1): the hero's grey projection stood at the aim point (Decoy), its circle of reach and the
## hero's point left there a moment (§8ящ: Q fires at the cursor with no aim before). Overclocked (§8яу.3): its
## `decoy/sec` ×overclock/duration.
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")

## Its echoes.
var _echoes: Array[AIM_SHAPE.Echo] = []


func cast(shot: Shot) -> void:
	var at := shot.aim_point()
	_echoes.append(AIM_SHAPE.Echo.new({"kind": AIM_SHAPE.RING, "at": at, "radius": Decoy.tuned(&"decoy/radius"), "point": true}))
	OVERCLOCK.longer(shot.overclocked, [&"decoy/sec"], func() -> void: Decoy.place(shot.stage, shot.hero, at))


func advance(delta: float) -> void:
	for index: int in range(_echoes.size() - 1, -1, -1):
		_echoes[index].left -= delta
		if _echoes[index].left <= 0.0:
			_echoes.remove_at(index)


## Its echoes, fading.
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for echo: AIM_SHAPE.Echo in _echoes:
		echo.add_faded(out)
	return out

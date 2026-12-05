## A room light whose energy follows a Tuning knob live (the author turns it in
## F1): light_energy = base * the knob * share - share the room's (0 where the
## room has none of it: the floor's fill in the ventilation). Put on a light
## made in code by TunedLight.tune(); RoomLook's floor fill, centre lamps and the
## figures' own share of the moon and the tubes (Q-34 after the author's build).
class_name TunedLight
extends Light3D

const SCRIPT_PATH := "res://art/tuned_light.gd"

var key: StringName = &""
var default: float = 1.0
var base: float = 1.0
var share: float = 1.0


## `light` (any Light3D, in the tree or not) made a TunedLight of `knob`.
static func tune(light: Light3D, knob: StringName, knob_default: float, energy: float) -> TunedLight:
	light.set_script(load(SCRIPT_PATH))
	var tuned := light as TunedLight
	tuned.key = knob
	tuned.default = knob_default
	tuned.base = energy
	Tuning.value_changed.connect(tuned._on_tuning)
	tuned.apply()
	return tuned


## The room's share of it (0-1), applied now.
func set_share(value: float) -> void:
	share = value
	apply()


func apply() -> void:
	light_energy = base * Tuning.f(key, default) * share
	visible = light_energy > 0.0


func _on_tuning(changed: StringName, _value: float) -> void:
	if changed == key:
		apply()

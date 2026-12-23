## «Белый шум» (rules §8яу.19): a white discharge of the glitch on every enemy on screen (§8яб.3, Shot.discharge),
## `mod/white_noise_damage` each, no push; always overclocked (ModuleDb.always_overclocked). No aim of its own.
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	## §8яу.19: its discharge on each enemy on screen.
	&"mod/white_noise_damage": 15.0,
}


func _init() -> void:
	tuning = TUNING


func cast(shot: Shot) -> void:
	shot.discharge(shot.tune(&"mod/white_noise_damage", TUNING[&"mod/white_noise_damage"]))

## «Русская рулетка» (rules §8ям.10), tiers 1-2: while the room fights the drum recharges faster and the fists
## hit softer; every shot's chamber is drawn from the firing ones (an overclocked one weighs
## `decree/roulette_overclock_weight`), «?» over the hero till the shot - with one that fires nothing to draw (§8яяг.15). Record (§8ям.5): shots, misfires.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 4).
const ORDER := 4
## §8ян.6: never on a horde - minutes of fists x0.5 there: wearing, not dangerous.
const NOT_ON: Array[StringName] = [Tiers.HORDE]

const TUNING_OWN: Dictionary[StringName, float] = {
	&"decree/roulette_reload": 0.5,
	&"decree/roulette_fists": 0.5,
}
## The fists' blows it weakens: the series' (its last too); never fists/damage_scale -
## the dash's strike reads it too. The loop's strong strike has its own strike/solo_damage.
const FIST_KEYS: Array[StringName] = [&"fists/damage", &"fists/finisher_damage"]

var _controller: DrumController


static func own_tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func begin() -> void:
	modify(&"drum/cooldown", Tuning.Op.MUL, maxf(own_tuned(&"decree/roulette_reload"), 0.0))
	for key in FIST_KEYS:
		modify(key, Tuning.Op.MUL, maxf(own_tuned(&"decree/roulette_fists"), 0.0))
	_controller = drum if is_instance_valid(director) else null
	if _controller != null:
		_controller.draw = ShooterEffects.draw_chamber
	for key: String in ["shots", "misfires", "overclocked"]:
		counters[key] = 0.0
	Events.drum_fired.connect(_on_drum_fired)


func end() -> void:
	if is_instance_valid(_controller) and _controller.draw == ShooterEffects.draw_chamber:
		_controller.draw = Callable()
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	super()


func _on_drum_fired(result: ShotResult) -> void:
	if not is_begun():
		return
	count("shots")
	if result.outcome == Drum.OUT_MISFIRE:
		count("misfires")
	elif result.overclocked:
		count("overclocked")

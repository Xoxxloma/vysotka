## Rules §8ям.10 (task 31.15, the author's tasks/31_roomds.md): «Русская
## рулетка», tier 2 on. While the room fights:
## - the drum recharges `decree/roulette_reload` 0.5 of its time (drum/cooldown);
##   the fists - the series and the strong strike's own blow - hit
##   `decree/roulette_fists` 0.5 as hard; the throws and the dash's strike as ever;
## - every shot's chamber is drawn (DrumController.draw, ShooterEffects.draw_chamber): the firing (active)
##   ones - never an empty one, nor a passive one (38.2, the author on question
##   50: «только стреляющие»); an overclocked one (§8яу.1, task 50: in place of
##   the cursed one) weighs `decree/roulette_overclock_weight` (ShooterEffects') against each
##   other's 1 (2 - «рулетка на максимум»); none of them - the drum fires in
##   turn, as with no roulette (the lead). «Пулемётная лента» draws so too;
## - over the hero «?» till the shot, then the drawn chamber (ChamberMark);
## - its record: shots, misfires, the overclocked ones (§8ям.5).
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	&"decree/roulette_reload": 0.5,
	&"decree/roulette_fists": 0.5,
}
## The fists' blows it weakens: the series' (its last too); never fists/damage_scale -
## the dash's strike reads it too. (The loop's strong strike has its own strike/solo_damage,
## which the decree never touched.)
const FIST_KEYS: Array[StringName] = [&"fists/damage", &"fists/finisher_damage"]

var _controller: DrumController


static func own_tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func begin() -> void:
	modify(&"drum/cooldown", Tuning.Op.MUL, maxf(own_tuned(&"decree/roulette_reload"), 0.0))
	for key in FIST_KEYS:
		modify(key, Tuning.Op.MUL, maxf(own_tuned(&"decree/roulette_fists"), 0.0))
	_controller = director.get(&"_drum") as DrumController if is_instance_valid(director) else null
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


func _on_drum_fired(result: Dictionary) -> void:
	if not is_begun():
		return
	count("shots")
	if StringName(result.get("outcome", &"")) == Drum.OUT_MISFIRE:
		count("misfires")
	elif bool(result.get("overclocked", false)):
		count("overclocked")

## Rules §8ям.10 (task 31.15, the author's tasks/31_roomds.md): «Русская
## рулетка», tier 2 on. While the room fights:
## - the drum recharges `decree/roulette_reload` 0.5 of its time (drum/cooldown);
##   the fists - the series and the strong strike's own blow - hit
##   `decree/roulette_fists` 0.5 as hard; the throws and the dash's strike as ever;
## - every shot's chamber is drawn (DrumController.draw): the firing (active)
##   ones - never an empty one, nor a passive one (38.2, the author on question
##   50: «только стреляющие»); an overclocked one (§8яу.1, task 50: in place of
##   the cursed one) weighs `decree/roulette_overclock_weight` 1 against each
##   other's 1 (2 - «рулетка на максимум»); none of them - the drum fires in
##   turn, as with no roulette (the lead). «Пулемётная лента» draws so too;
## - over the hero «?» till the shot, then the drawn chamber (ChamberMark);
## - its record: shots, misfires, the overclocked ones (§8ям.5).
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	&"decree/roulette_reload": 0.5,
	&"decree/roulette_fists": 0.5,
	&"decree/roulette_overclock_weight": 1.0,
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
		_controller.draw = draw_chamber
	for key: String in ["shots", "misfires", "overclocked"]:
		counters[key] = 0.0
	Events.drum_fired.connect(_on_drum_fired)


func end() -> void:
	if is_instance_valid(_controller) and _controller.draw == draw_chamber:
		_controller.draw = Callable()
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	super()


## The chamber of a shot: a firing one (an active module: no empty one, no
## passive one - 38.2), an overclocked one weighing
## decree/roulette_overclock_weight; when there is none, the chamber the shot in
## turn fires (as with no roulette: the hammer's, past the skipped ones).
static func draw_chamber(drum: Drum, rng: RandomNumberGenerator) -> int:
	var chambers: Array[int] = []
	var weights: Array[float] = []
	var total := 0.0
	for chamber in drum.chamber_count():
		var weight := _weight(drum, chamber)
		if weight <= 0.0:
			continue
		chambers.append(chamber)
		weights.append(weight)
		total += weight
	if chambers.is_empty():
		return drum.shot_chamber()
	var roll := rng.randf() * total
	for index in chambers.size():
		roll -= weights[index]
		if roll < 0.0:
			return chambers[index]
	return chambers[-1]


## A chamber's weight in the draw: 0 for one never drawn (skipped, empty,
## passive), an overclocked one's decree/roulette_overclock_weight.
static func _weight(drum: Drum, chamber: int) -> float:
	if drum.is_skipped(chamber) or drum.module_at(chamber) == ModuleDb.NONE or drum.is_passive_chamber(chamber):
		return 0.0
	if drum.is_overclocked_chamber(chamber):
		return maxf(own_tuned(&"decree/roulette_overclock_weight"), 0.0)
	return 1.0


func _on_drum_fired(result: Dictionary) -> void:
	if not is_begun():
		return
	count("shots")
	if StringName(result.get("outcome", &"")) == Drum.OUT_MISFIRE:
		count("misfires")
	elif bool(result.get("overclocked", false)):
		count("overclocked")

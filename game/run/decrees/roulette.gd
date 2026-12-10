## Rules §8ям.10 (task 31.15, the author's tasks/31_roomds.md): «Русская
## рулетка», tier 2 on. While the room fights:
## - the drum recharges `decree/roulette_reload` 0.5 of its time (drum/cooldown);
##   the fists - the series and the strong strike's own blow - hit
##   `decree/roulette_fists` 0.5 as hard; the throws and the dash's strike as ever;
## - every shot's chamber is drawn (DrumController.draw): the firing (active)
##   ones and the cursed one when it is open (unsealed) and loaded with its
##   glitch - never an empty or a sealed one, nor the cursed one empty of its
##   glitch (31.15b, QA: it was drawn, «ОСЕЧКА · пусто»), nor a passive one
##   (38.2, the author on question 50: «только стреляющие»); the cursed one
##   weighs `decree/roulette_cursed_weight` 1 against each other's 1 (2 -
##   «рулетка на максимум»); none of them - the drum fires in turn, as with no
##   roulette (the lead);
## - over the hero «?» till the shot, then the drawn chamber (ChamberMark);
## - its record: shots, misfires, the cursed ones (§8ям.5).
extends Decree

const TUNING_OWN: Dictionary[StringName, float] = {
	&"decree/roulette_reload": 0.5,
	&"decree/roulette_fists": 0.5,
	&"decree/roulette_cursed_weight": 1.0,
}
## The fists' blows it weakens: the series' (its last too) and the strong
## strike's own (Strike: strike/damage); never fists/damage_scale - the dash's
## strike reads it too.
const FIST_KEYS: Array[StringName] = [&"fists/damage", &"fists/finisher_damage", &"strike/damage"]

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
	for key: String in ["shots", "misfires", "cursed"]:
		counters[key] = 0.0
	Events.drum_fired.connect(_on_drum_fired)


func end() -> void:
	if is_instance_valid(_controller) and _controller.draw == draw_chamber:
		_controller.draw = Callable()
	if Events.drum_fired.is_connected(_on_drum_fired):
		Events.drum_fired.disconnect(_on_drum_fired)
	super()


## The chamber of a shot: a firing one (an active module: no empty one, no
## passive one - 38.2) or the cursed one, open (not sealed) and loaded with its
## glitch (an empty chamber as any other empty: 31.15b), weighing
## decree/roulette_cursed_weight; when there is none, the chamber the shot in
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
		return drum.shot_chamber(true)
	var roll := rng.randf() * total
	for index in chambers.size():
		roll -= weights[index]
		if roll < 0.0:
			return chambers[index]
	return chambers[-1]


## A chamber's weight in the draw: 0 for one never drawn (skipped, empty,
## passive, the cursed one closed or empty of its glitch).
static func _weight(drum: Drum, chamber: int) -> float:
	if drum.is_skipped(chamber):
		return 0.0
	if chamber == drum.black_chamber():
		if not drum.glitch_loaded:
			return 0.0
		return maxf(own_tuned(&"decree/roulette_cursed_weight"), 0.0)
	if drum.module_at(chamber) == ModuleDb.NONE or drum.is_passive_chamber(chamber):
		return 0.0
	return 1.0


func _on_drum_fired(result: Dictionary) -> void:
	if not is_begun():
		return
	count("shots")
	match StringName(result.get("outcome", &"")):
		Drum.OUT_MISFIRE:
			count("misfires")
		Drum.OUT_GLITCH:
			count("cursed")

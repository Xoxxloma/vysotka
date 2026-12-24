## A drum shot's crit (§8яф.23): its chance is `shot_crit/chance` (the cards') and what a thing of the run adds against
## one enemy (Crit.give), `crit/chance_max` at most. One draw a shot, made at its first blow with the cards'
## chance of that moment; each enemy the shot touches is held against it once, so every blow on him, the shot's pool
## and its repeat are crits or none is. A crit lies over `module/damage_max`. It is no crit of the fists:
## Events.player_crit never says it (HitInfo.shot_crit does).
class_name ShotCrit
extends RefCounted

## The shot is judged: false at its first blow when that one is no crit, true once at the first that is. A shot that
## touches nobody says nothing, nor does a repeat of one judged already.
signal judged(crit: bool)

const TUNING: Dictionary[StringName, float] = {
	## The chance of a shot's crit on any enemy.
	&"shot_crit/chance": 0.0,
	## A crit's factor: its own, no card of the fists' crits grows it.
	&"shot_crit/mult": 2.0,
}
## No draw made yet.
const UNDRAWN := -1.0

var _rng: RandomNumberGenerator
var _draw: float = UNDRAWN
## The cards' chance as it was drawn: what the shot itself changes is the next one's.
var _own: float = 0.0
## judged(true) said.
var _crit: bool = false
## The enemies touched (instance id) -> a crit on him.
var _on: Dictionary[int, bool] = {}


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## What this shot's blow on `target` is multiplied by: `shot_crit/mult` for a crit, else 1.
func factor(target: Actor) -> float:
	var id := target.get_instance_id()
	if not _on.has(id):
		if _draw == UNDRAWN:
			_draw = _rng.randf()
			_own = tuned(&"shot_crit/chance")
		_on[id] = _draw < Crit.capped(_own + Crit.on_target(target))
		_judge(_on[id])
	return maxf(tuned(&"shot_crit/mult"), 1.0) if _on[id] else 1.0


func _judge(crit: bool) -> void:
	if crit and not _crit:
		_crit = true
		judged.emit(true)
	elif not crit and _on.size() == 1:
		judged.emit(false)

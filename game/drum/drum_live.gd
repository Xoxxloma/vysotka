## The drum in a fight as the screens read it (engineering §14 П3): its model (Drum), whether there is a fight,
## the answers the HUD draws - the charge, the wheel, the psychosis and the ampoules, the trophies'
## slots - and the signals of it. DrumController is it and overrides what it owns; the HUD, the
## cursor, the hints and the hero's mark name this contract, not the controller. The defaults are no drum in a
## fight: off, nothing charged, no psychosis. What it answers from the model alone (the misfire number, the
## hammer shown, a trophy slot) it answers here for its heir too.
class_name DrumLive
extends Node

## Rules §8яд: a press of the ampoule that pricked nothing - `reason` AMPOULE_AT_FLOOR (not spent) or
## AMPOULE_NONE (none left). The heir emits it (DrumController).
@warning_ignore("unused_signal")
signal ampoule_refused(reason: StringName)
## The wheel (§8яу.48-55): the hammer clicked on - DrumWheel.click's {from, to, module, stood,
## shots, q}; `settled` true when it only left a chamber the wheel never stops on (no click: no sound,
## no record). The heir emits it.
@warning_ignore("unused_signal")
signal wheel_clicked(click: Dictionary)
## Rules §8яяг: a press of F went on with module `module`'s last shot (ModuleEffect.again), no shot spent. The heir emits it.
@warning_ignore("unused_signal")
signal went_on(module: StringName)

## Rules §8яу.33: which key fired a shot (its record's `via`). §8ящ: F's only, never the strong strike.
const VIA_F := &"f"
## Why a press pricked nothing (ampoule_refused; the hero's caption says it).
const AMPOULE_AT_FLOOR := &"at_floor"
const AMPOULE_NONE := &"none"
## The shots it holds and their charge (stock()).
const STOCK := preload("res://drum/shot_stock.gd")

var drum: Drum = Drum.new()
## There are live enemies in the room (set by the run director). While false the
## keys do nothing and the cooldown stands.
var combat_active: bool = false:
	set(value):
		if combat_active == value:
			return
		combat_active = value
		Events.drum_changed.emit()
## Rules §8яф.6: the trophies' say on a slot's info - (info: Dictionary) -> void, it fills the info's
## plan, count and count_most (Trophies sets it as it takes the drum).
var slot_say: Callable = Callable()
## Rules §8яс.11: the spare shots' say on the stock - (stock: STOCK) -> void (ShooterEffects sets it as it takes the drum).
var stock_say: Callable = Callable()


## `drum/enabled`: 0 switches the whole drum off.
func is_enabled() -> bool:
	return false


## The cooldown is over. Says nothing about enemies.
func is_ready() -> bool:
	return false


## A press of F would act now: ready, there are live enemies, not silenced (§8яу.9).
func can_act() -> bool:
	return false


## Rules §8т.8: the hero in a fixer's field - the drum jammed.
func is_jammed() -> bool:
	return false


## Rules §8яэ.4: the Kadrovik's «Опечатать» holds - F silent (the widget wears its stamp).
func is_sealed() -> bool:
	return false


## §8ям.10: a roulette's draw on among two chambers and more - the next one is not known.
func is_drawn() -> bool:
	return false


## The widget shows the hammer (§8в.7, §8б.5): always, but under a roulette's draw
## (§8ям.10: no chamber is under the hammer before the shot).
func hammer_visible() -> bool:
	return not is_drawn()


## The misfire number for the widget: Drum.forecast_shown().
func forecast() -> Dictionary:
	return drum.forecast_shown(hammer_visible())


func cooldown_left() -> float:
	return 0.0


## The length of the running cooldown as it was when it started; 0 when none has
## run yet.
func cooldown_total() -> float:
	return 0.0


## The drum's shots now: its own by its recharge, the spare ones as they are said (stock_say).
func stock() -> STOCK:
	var out := STOCK.new()
	if is_ready():
		out.ready = 1
	elif cooldown_total() > 0.0:
		out.fill = clampf(1.0 - cooldown_left() / cooldown_total(), 0.0, 1.0)
	if stock_say.is_valid():
		stock_say.call(out)
	return out


## Rules §8яб.7, §8ящ: what F's shot would fire now - the module's id, ModuleDb.NONE for nothing.
func shot_under_hammer() -> StringName:
	return ModuleDb.NONE


## The wheel holds the hammer (§8яу.48-55).
func wheel_holds() -> bool:
	return false


## The share of the wheel's wait still left (the widget's ring); -1 while it does not turn (one firing chamber or none).
func wheel_share() -> float:
	return -1.0


## The seconds of the wheel's wait still left (the ring's colour).
func wheel_left() -> float:
	return 0.0


## The drum of this run is the rewards' one (rules §8б).
func rewards() -> bool:
	return false


## Rules §8яф.6, §8яф.17: slot `index` for the widget - {id (&"" an empty one), boss (whose slot: &"trio",
## &"brigade"; &"" none yet), locked (the game has no boss of that tier yet), ready (1: no trophy has a pause
## of its own now), plan (0 and up, no top, «Встречный план»'s; else -1), count and count_most (§8яф.22:
## «Личное дело»'s sheets and the most it holds now; else -1)} - the last three said by the trophies
## (slot_say). An index outside the slots: an empty locked one.
func trophy_slot(index: int) -> Dictionary:
	var slots := drum.trophy_slots()
	var id: StringName = slots[index] if index >= 0 and index < slots.size() else ModuleDb.NONE
	var boss := ModuleDb.slot_boss(index) if index >= 0 and index < slots.size() else &""
	var out := {"id": id, "boss": boss, "locked": boss == &"", "ready": 1.0, "plan": -1.0, "count": -1, "count_most": -1}
	if slot_say.is_valid() and is_inside_tree():
		slot_say.call(out)
	return out


## Psychosis (its scale) lives in this run: the drum set up and on.
func psychosis_shown() -> bool:
	return false


## Psychosis on the 0..100 scale; 0 with the drum switched off.
func psychosis_total() -> float:
	return 0.0


func psychosis_base() -> float:
	return 0.0


## Rules §8яа: psychosis has a floor whenever it lives (the drum set up and on).
func floor_on() -> bool:
	return false


## §8яа.1: the floor now (0 out of floor_on()).
func psychosis_floor() -> float:
	return 0.0


## The ampoules this run has less those used.
func ampoules_left() -> int:
	return 0


## §8яа.3: an ampoule may be pricked now - one left, psychosis over the floor.
func can_use_ampoule() -> bool:
	return false


## §8яд: the ring by the ampoule's row - full while one may be pricked now, empty otherwise.
func ampoule_hold_share() -> float:
	return 1.0 if can_use_ampoule() else 0.0

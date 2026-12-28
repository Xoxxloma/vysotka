## «Гиперболоид» gathers the fists' crits (rules §8яяг): each makes the next beam `rail_focus/share` stronger, MOST of them at
## most; the fists crit oftener by `rail_focus/chance`. A new room takes what is gathered.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_focus/share": 0.22,
	&"rail_focus/share_l2": 0.27,
	&"rail_focus/share_l3": 0.32,
	&"rail_focus/chance": 0.1,
}
const MOST := 3
const SOURCE := &"rail_focus"

var _crits: int = 0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.CRIT, _on_crit)
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.ADD, tune(&"rail_focus/chance"))


func stop() -> void:
	Tuning.remove_modifiers(SOURCE)


func room_started() -> void:
	_crits = 0


func shot_started(shot: Shot) -> void:
	if _crits > 0:
		shot.might.raise(tune(&"rail_focus/share") * _crits)
	_crits = 0


## The shot's own crit is not the fists'.
func _on_crit(enemy: Actor, hit: HitInfo) -> void:
	if not hit.crit or _crits >= MOST:
		return
	_crits += 1
	CHARGE_LOOK.fly(port.stage, enemy.global_position, port.hero)
	if _crits == MOST:
		CHARGE_LOOK.flash(port.hero)

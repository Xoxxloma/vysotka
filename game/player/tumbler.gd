## Rules §8яс.11 (task 44.5, step 2; matrix v3: «Неваляшка», the heavyweight's
## move - its card in run/cards/heavy.gd; the lead's answers): while `player/tumbler`
## is on (the card taken), the hero who has asked for no walk and no dash for
## `upgrade/tumbler_still` (0.5 s; his punches do not move him) stands: no push
## moves him (Player.apply_knockback, Strike.UNPUSHABLE - nor breaks his strong
## strike's windup off: BREAK_TAGS' blows still do), the damage he takes times
## `upgrade/tumbler_taken` and the fists' damage + `upgrade/tumbler_fists` (the
## game's numbers by upgrade/power, Upgrades.powered) - modifiers of SOURCE, laid as
## he takes his stand and taken off as he moves. Under Player as «Tumbler»; no class
## name (preload("res://player/tumbler.gd")).
extends Node

const TUNING: Dictionary[StringName, float] = {
	## 1: the card is taken (heavy.gd's apply), 0: none of this.
	&"player/tumbler": 0.0,
}
## The modifiers of his stand are this source's.
const SOURCE := &"tumbler"
## A walk asked for under this (the stick's dead zone) is no walk.
const STILL_INPUT := 0.1

## Seconds he has asked for no walk and no dash.
var still_for: float = 0.0
var _standing: bool = false


func _ready() -> void:
	Tuning.f(&"player/tumbler", TUNING[&"player/tumbler"])


func _exit_tree() -> void:
	_stand(false)


## True while he stands (the card on, still long enough).
func is_standing() -> bool:
	return _standing


func _physics_process(delta: float) -> void:
	var player := get_parent() as Player
	if player == null:
		return
	var on := Tuning.f(&"player/tumbler", TUNING[&"player/tumbler"]) >= 0.5
	var moving := player.is_dashing() or player.get_move_input().length() >= STILL_INPUT
	still_for = 0.0 if moving or not on else still_for + delta
	_stand(on and not player.health.is_dead() and still_for >= Upgrades.leveled(&"upgrade/tumbler_still"))


func _stand(now: bool) -> void:
	if now == _standing:
		return
	_standing = now
	var player := get_parent()
	if now:
		Tuning.add_modifier(SOURCE, &"player/damage_taken_scale", Tuning.Op.MUL, Upgrades.powered(&"upgrade/tumbler_taken"))
		# Task 67: the cards' fists together no more than upgrade/fists_max («Карепин» first).
		Tuning.add_modifier(SOURCE, &"fists/damage_scale", Tuning.Op.ADD, Upgrades.LEVELS.fists_left(Upgrades.powered(&"upgrade/tumbler_fists"), Upgrades.level_of(Upgrades.KAREPIN)))
		if player != null:
			player.set_meta(Strike.UNPUSHABLE, true)
	else:
		Tuning.remove_modifiers(SOURCE)
		if player != null and player.has_meta(Strike.UNPUSHABLE):
			player.remove_meta(Strike.UNPUSHABLE)

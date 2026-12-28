## The stand-in passive of the extension probe «the words of a build» (test_extension_build_words.gd): it takes every word
## and writes each as it comes, keeps a charge for the next dash, and lets off a wave of its own when it is told to.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"probe_words/blow": 5.0,
}

## What it heard, in order.
static var heard: Array[String] = []


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)
	hear(BuildWords.STRIKE, _on_enemy.bind("strike"))
	hear(BuildWords.CRIT, _on_crit)
	hear(BuildWords.WALL, _on_enemy.bind("wall"))
	hear(BuildWords.KILL, _on_enemy.bind("weak kill"), true)
	hear(BuildWords.HURT, _on_hurt)


func shot_started(shot: Shot) -> void:
	heard.append("shot")
	charge()
	shot.might.raise(0.5)


func shot_meets(shot: Shot, enemy: Actor) -> void:
	if shot.might.was_weakened(enemy):
		shot.might.raise(0.25, enemy)


func room_started() -> void:
	heard.append("room charged" if is_charged() else "room")


func _on_dash(flight: bool) -> void:
	if flight:
		heard.append("flight")
	else:
		heard.append("dash charged" if spend() else "dash")


func _on_crit(_enemy: Actor, hit: HitInfo) -> void:
	heard.append("fist crit" if hit.crit else "shot crit")


func _on_enemy(enemy: Actor, _hit: HitInfo, word: String) -> void:
	heard.append(word)
	if not enemy.health.is_dead():
		strike(enemy, tune(&"probe_words/blow"))


func _on_hurt(_hit: HitInfo, blocked: bool) -> void:
	heard.append("blocked" if blocked else "hurt")
	if not blocked:
		let_off(0.5, {&"module/wave/radius": 3.0})

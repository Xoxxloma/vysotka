## The stand-in passive's effect of the extension probe «a chamber's own passive» (test_extension_passive.gd): it turns
## the shot's shape by a word, writes what it hears of the shot, and gives everyone the shot struck a blow of its own.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"probe_passive/blow": 7.0,
	&"probe_passive/blow_l2": 11.0,
	&"probe_passive/word": 3.0,
}

## What it heard, in order: "listen", "start", "hit", "end", "room", "stop"; the steps it was given.
static var heard: Array[String] = []
static var steps: int = 0
static var hurt_hits: int = 0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	heard.append("listen")
	follow(Events.enemy_hit, _on_enemy_hit)


func advance(_delta: float) -> void:
	steps += 1


func room_started() -> void:
	heard.append("room")


func stop() -> void:
	heard.append("stop")


func shape(shot: Shot) -> void:
	shot.shape(&"probe_word", tune(&"probe_passive/word"))


func shot_started(shot: Shot) -> void:
	heard.append("start %.0f" % shot.shaped(&"probe_word"))


func shot_hit(shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	heard.append("hit")
	strike(enemy, tune(&"probe_passive/blow"), Vector3.ZERO, 0.0, shot)


func shot_ended(shot: Shot, at: Vector3) -> void:
	heard.append("end %d %s" % [shot.struck_ids.size(), at.is_equal_approx(shot.origin)])


func _on_enemy_hit(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void:
	hurt_hits += 1

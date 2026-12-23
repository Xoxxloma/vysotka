## «Четвёртое измерение» (rules §8яо.2): the world slower, the hero as ever (drum/slowtime.gd, WorldTime; a boss's share
## of it). Overclocked (§8яу.3): its `slowtime/sec` ×overclock/duration, read as it begins.
extends ModuleEffect

const OVERCLOCK := preload("res://drum/overclock.gd")
const SLOWTIME := preload("res://drum/slowtime.gd")


func cast(shot: Shot) -> void:
	OVERCLOCK.longer(shot.overclocked, [&"slowtime/sec"], func() -> void: SLOWTIME.start(shot.hero))

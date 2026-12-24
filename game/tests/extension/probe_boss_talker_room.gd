## The extension probe's stand-in boss that remembers the hero (test_extension_boss_memory.gd): the probe boss's room
## with its fight's mark and its voice, by BossRoom's hooks alone. Its own file only.
extends "res://tests/extension/probe_boss_room.gd"

const MARK := &"left"

## What it said over the hero it felled, and for how long.
var said: String = ""
var said_for: float = 0.0
## Its body as it said it.
var speaker: Actor


func mark() -> StringName:
	return MARK


func speak(text: String, seconds: float) -> Actor:
	said = text
	said_for = seconds
	speaker = port.waves.get_enemies()[0] as Actor
	return speaker

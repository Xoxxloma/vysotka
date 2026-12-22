## A stand-in for the boss in run-flow tests: a stub enemy that takes and keeps a seed as Boss.seed_with
## does, with her `persona`, persona_changed and the record signals under the Boss's names.
## No class_name, as the other stubs: preload() or load() it.
extends "res://tests/stubs/stub_enemy.gd"

signal persona_changed(persona: StringName, reason: StringName)
## The Boss's record signals (rules §7а.11), emitted by the tests.
signal phase_changed(phase: int)
signal turn_ended(who: StringName, damage: float)
signal shield_raised
signal shield_broken(cause: StringName)
signal window_opened(attack: StringName, seconds: float)
signal change_hastened(seconds: float)

var seeded: int = 0
## Her personality now, as the Boss names it (Boss.PERSONAS).
var persona: StringName = &"cook"


## Changes the personality as the Boss does (for the playtest record's tests).
func change_persona(to: StringName) -> void:
	persona = to
	persona_changed.emit(to, &"test")


func seed_with(value: int) -> void:
	seeded = value


## A packed scene of the stand-in, for RunDirector.setup's role &"boss".
static func make_boss_scene() -> PackedScene:
	var node: Node3D = new()
	node.set(&"role", &"boss")
	node.set(&"display_name", "Трёхликая")
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	return packed

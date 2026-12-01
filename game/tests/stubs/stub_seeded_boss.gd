## A stand-in for the boss in tests of the run flow: a stub enemy that takes a
## seed the way game-developer2's Boss does (seed_with) and keeps it to be read,
## and has her `persona`, persona_changed and the signals of the record of task 7
## under the Boss's names.
## No class_name, as the other stubs: preload() or load() it.
extends "res://tests/stubs/stub_enemy.gd"

signal persona_changed(persona: StringName, reason: StringName)
## The Boss's signals of the record of task 7 (rules §7а.11), emitted by the tests.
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

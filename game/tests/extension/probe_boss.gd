## The extension probe's stand-in boss's body (test_extension_boss.gd): an Actor with the spawner contract (the
## stand-in enemy's), a boss's body by its trait, its role its BossDef's id. Its own file only: the game names it
## nowhere.
extends "res://tests/stubs/stub_enemy.gd"

const ID := &"probe_boss"
const HP := 40.0


func _init() -> void:
	super()
	role = ID
	display_name = "Пробный босс"
	traits.assign([Traits.BOSS_BODY])
	health.max_hp = HP
	health.hp = HP

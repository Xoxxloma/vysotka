## The stand-in owner of the extension probe «a new tier with its own boss» (test_extension_alarm.gd): the health of a
## level's own boss (named by its row, BossDef.hp_key) and of a boss inside the tier's rooms (named by its trait,
## Knob.BOSS_HP). The game names it nowhere.
extends RefCounted

const LEVEL_BOSS := &"probe_level_boss/hp"
const ROOM_BOSS := &"probe_room_boss/hp"
## The share of the level's boss's health before the first win over it (BossDef.hp_shares).
const FIRST_SHARE := &"probe_level_boss/first"
const TUNING: Dictionary[StringName, float] = {
	LEVEL_BOSS: 400.0,
	ROOM_BOSS: 150.0,
	FIRST_SHARE: 0.5,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {ROOM_BOSS: Knob.BOSS_HP}


## Its reading of knob `key` of its own, as a body reads its health.
static func hp(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])

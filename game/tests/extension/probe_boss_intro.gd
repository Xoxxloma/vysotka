## The extension probe's stand-in boss's entrance (test_extension_boss.gd): a BossEntrance by its BossDef's `intro`
## alone - the hero still for SECONDS, then over by itself; the call it played kept for the test. Its own file only: the
## stage makes it by the path.
extends BossEntrance

const SECONDS := 0.3

## The call it played (the test reads its boss and its body).
var cue: STAGE_CUE
var _age: float = 0.0


func play(p_cue: STAGE_CUE) -> void:
	cue = p_cue
	_player = cue.hero
	_running = true
	_hold_hero(true)


func _process(delta: float) -> void:
	if not _running:
		return
	_age += delta
	if _age >= SECONDS:
		_running = false
		_hold_hero(false)
		finished.emit(false)

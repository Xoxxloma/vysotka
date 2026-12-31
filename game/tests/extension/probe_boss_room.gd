## The extension probe's stand-in boss's room (test_extension_boss.gd): the rules of its room by BossRoom's hooks
## alone - its boss alone at the arena's spawn point, the body kept as it comes in and its entrance called for (its
## BossDef's, StageCue.entrance), its trophy a step before where it stood. Its own file only: the director makes it by
## its BossDef's path.
extends BossRoom

## Its trophy this far before its body (+z, toward the hall).
const TROPHY_FRONT := 1.5

## The hooks as the director called them, in order (the test reads it).
var called: Array[StringName] = []
var body: Actor
var _stood_at: Vector3 = Vector3.INF


func on_entered() -> void:
	called.append(&"on_entered")


func waves(_rng: RandomNumberGenerator) -> Array:
	called.append(&"waves")
	return boss_waves()


func on_begun(_took: bool) -> void:
	called.append(&"on_begun")


func on_spawned(actor: Actor) -> void:
	if actor != null and actor.role == def.role:
		called.append(&"on_spawned")
		body = actor
		_stood_at = actor.global_position
		actor.health.died.connect(func(_hit: HitInfo) -> void: called.append(&"fell"))
		var cue := STAGE_CUE.entrance(def)
		cue.actor = actor
		cue.finished.connect(func(skipped: bool) -> void: called.append(&"entrance_skipped" if skipped else &"entrance_over"))
		port.entrance(cue)


func trophy_spot() -> Vector3:
	called.append(&"trophy_spot")
	return _stood_at + Vector3(0.0, 0.0, TROPHY_FRONT) if _stood_at != Vector3.INF else super()

## «Разрядник» ends in a blast (rules §8яяг): the last of the chain bursts - `chain_burst/damage` to him and to all within
## `chain_burst/radius` m of him, thrown off at `chain_burst/push` m/s.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const BLAST_LOOK := preload("res://art/dash_blast_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_burst/damage": 20.0,
	&"chain_burst/damage_l2": 25.0,
	&"chain_burst/damage_l3": 30.0,
	&"chain_burst/radius": 2.5,
	&"chain_burst/push": 10.0,
}
const SOUND := &"kinetic_wave"
## The look over the floor's ring: its flash's light, its sparks.
const FLASH := 6.0
const SPARKS := 34


func _init() -> void:
	tuning = TUNING


func shot_told(shot: Shot, word: StringName, at: Vector3, _enemy: Actor) -> void:
	if word != CHAIN.LAST:
		return
	var radius := shot.lengthened(tune(&"chain_burst/radius"))
	for enemy in port.targets():
		var offset := Shot.flat(enemy.global_position) - at
		if offset.length() > radius:
			continue
		# The last himself: thrown on along the bolt.
		var away := offset if offset.length() >= Shot.POINT_BLANK else at - shot.from()
		strike(enemy, tune(&"chain_burst/damage"), away.normalized(), tune(&"chain_burst/push"), shot)
	BLAST_LOOK.kinetic(port.room(), at, radius)
	ChamberFx.flash(port.room(), at, ChamberFx.FLASH_WHITE, FLASH, 0.18, radius * 2.0)
	ChamberFx.sparks_burst(port.room(), at + Vector3(0.0, Shot.LINE_HEIGHT, 0.0), SPARKS, 7.0, 0.45)
	Events.sfx.emit(SOUND, at)

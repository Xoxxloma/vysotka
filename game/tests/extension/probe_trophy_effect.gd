## The stand-in trophy of test_extension_trophy.gd: a punch that landed owes its enemy a share of itself, struck on the
## next step; its slot counts the punches owed so far, to PUNCHES.
extends TrophyEffect

const TUNING: Dictionary[StringName, float] = {
	&"trophy/probe/share": 0.5,
}

const PUNCHES := 9

var _owed: Dictionary[Actor, float] = {}
var _punches: int = 0


func _init() -> void:
	tuning = TUNING


func counted() -> Vector2i:
	return Vector2i(_punches, PUNCHES)


func listen() -> void:
	Events.enemy_hit.connect(_on_enemy_hit)


func advance(_delta: float) -> void:
	for enemy in _owed:
		if strike(enemy, _owed[enemy]):
			Events.trophy_worked.emit(id, PROC, 1.0)
	_owed.clear()


func leave_room() -> void:
	_owed.clear()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if held() and port.by_hero(hit) and hit.kind == HitInfo.KIND_MELEE:
		_punches += 1
		_owed[enemy as Actor] = hit.amount * tune(&"trophy/probe/share")

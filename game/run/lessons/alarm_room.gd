## The class's third room, the drill: mannequins roll to the hero in a ring, his punches charge the drum, one shot of
## «Импульс Гарина» lays them all down. A felled one is replaced till a shot lands, so the charge never runs out of
## bodies; a shot that missed only charges anew.
extends "res://run/lessons/mannequin_lesson.gd"

const HINT_CHARGE := &"CLASS_HINT_CHARGE"
const HINT_FIRE := &"CLASS_HINT_FIRE"
const RING := 8
## They come up this far from the hero at least, by the walls.
const FROM_WALL := 0.9
const COMES_AFTER := 0.9
## The drum's first charge here, s: longer than a shot's, so the punches are felt in it.
const FIRST_CHARGE := 8.0

## The ring's places with nobody yet: bearing's number -> seconds left.
var _due: Dictionary[int, float] = {}
var _standing: Array[Mannequin] = []


func room() -> StringName:
	return ClassRooms.ALARM


func place() -> StringName:
	return &"CLASS_PLACE_ALARM"


func board() -> StringName:
	return &"CLASS_ALARM"


func has_drum() -> bool:
	return true


func begin() -> void:
	Events.enemy_hit.connect(_on_enemy_hit)
	for index in RING:
		_due[index] = 0.12 * index
	if port.drum != null:
		port.drum.start_cooldown(FIRST_CHARGE)
	tell(HINT_CHARGE)


func _physics_process(delta: float) -> void:
	if is_passed or port.hero == null:
		return
	for index: int in _due.keys():
		_due[index] -= delta
		if _due[index] <= 0.0:
			_due.erase(index)
			_bring(index)
	tell(HINT_FIRE if port.drum != null and port.drum.is_ready() else HINT_CHARGE)


## The `index`-th of the ring comes up by the wall on its side of the hero and rolls to its place. Counted among the
## room's enemies: the drum works while one stands.
func _bring(index: int) -> void:
	var bearing := TAU * float(index) / float(RING)
	var half := port.arena.layout.size * 0.5 - Vector2.ONE * FROM_WALL
	var body := add_mannequin(Vector2(cos(bearing) * half.x, sin(bearing) * half.y))
	_standing.append(body)
	port.waves.track(body)
	body.health.died.connect(_on_fell.bind(index, body), CONNECT_ONE_SHOT)
	body.rise()
	body.roll_round(bearing)


func _on_fell(_hit: HitInfo, index: int, body: Mannequin) -> void:
	_standing.erase(body)
	if not is_passed:
		_due[index] = COMES_AFTER


func _on_enemy_hit(struck: Actor, hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_DRUM and is_mannequin(struck) and not is_passed:
		pass_on()
		for body in _standing:
			body.hold()

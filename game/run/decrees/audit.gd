## «Внеплановая проверка» (rules §8яэ.5), tiers 3-4: every blow an enemy lands on the hero (never a hazard,
## a pit, a machine) counts; at `decree/audit_hits` one elite comes in through the room's ways, once a room.
## An elite is one of the tier's roles that may come elite (Roles.may_be_elite: §8яэ.3, §8ях.3), the Nomenklatura man
## where he fits.
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 8).
const ORDER := 8
## §8яю.2: it brings an elite of its own - never into a room that has one.
const NOT_ON: Array[StringName] = [Tiers.ELITE]

const KNOBS := {
	&"decree/audit_hits": 3.0,
}
const COUNT_KEY := &"DECREE_AUDIT_COUNT"
const CAME_KEY := &"DECREE_AUDIT_CAME"

## The roles of the room's waves (compose's), in their order.
var _roles: Array[StringName] = []


func compose(rows: Array, _tier: int) -> Array:
	_roles.clear()
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role := StringName(enemy.get("role", &""))
			if role != &"" and not _roles.has(role):
				_roles.append(role)
	return rows


func begin() -> void:
	counters["hits"] = 0.0
	counters["came"] = 0.0
	Events.player_hit.connect(_on_player_hit)


func end() -> void:
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)
	super()


## The auditor's role: the first of the room's roles that is an elite of the tier and has a scene, else the tier's own
## (TierDef.auditor); the typist in place of the Nomenklatura man where the floor is shut.
func auditor_role() -> StringName:
	if not is_instance_valid(director) or director.run == null:
		return &""
	var room: RoomLayout = layout if layout != null else (arena.layout if is_instance_valid(arena) else null)
	for role in _roles:
		if Roles.may_be_elite(role, director.run.level) and enemy_scenes.has(role) and _stands(role, room):
			return role
	var sent := Tiers.def(director.run.level).auditor
	if not _stands(sent, room):
		sent = Roles.TYPIST
	return sent if enemy_scenes.has(sent) else &""


## The Nomenklatura man has a floor to charge over in `room` (§8ях.6); the others stand anywhere.
static func _stands(role: StringName, room: RoomLayout) -> bool:
	return role != Roles.NOMENKLATURA or OfficeForce.open_floor(room)


func _on_player_hit(hit: HitInfo) -> void:
	if not is_begun() or hit == null or not is_instance_valid(hit.source):
		return
	if hit.source is not Enemy and not (is_instance_valid(waves) and waves.get_enemies().has(hit.source)):
		return
	if not is_instance_valid(director) or director.state != RunLive.State.FIGHT or counters["came"] > 0.0:
		return
	count("hits")
	var most := roundi(knob(&"decree/audit_hits"))
	var hits := int(counters["hits"])
	if hits < most:
		tell_count(Strings.of(COUNT_KEY) % [hits, most])
		return
	var role := auditor_role()
	var scenes: Dictionary = enemy_scenes
	if role == &"" or not is_instance_valid(waves):
		return
	var sent: Array[PackedScene] = [scenes[role]]
	var elite: Array[bool] = [true]
	waves.send_in(sent, [], false, elite)
	count("came")
	tell_count(Strings.of(COUNT_KEY) % [hits, most])
	tell_event(Strings.of(CAME_KEY))

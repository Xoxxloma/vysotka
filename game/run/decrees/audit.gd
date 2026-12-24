## «Внеплановая проверка» (rules §8яэ.5), tier 3 only: every blow an enemy lands on the hero (never a hazard,
## a pit, a machine) counts; at `decree/audit_hits` one elite comes in through the room's ways, once a room.
## On tier 3 an elite is only the typist, the Nomenklatura man (where he fits) or the shredder (§8яэ.3, §8ях.3).
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 8).
const ORDER := 8

const KNOBS := {
	&"decree/audit_hits": 3.0,
}
const COUNT_KEY := &"DECREE_AUDIT_COUNT"
const CAME_KEY := &"DECREE_AUDIT_CAME"
## The roles never sent as the auditor (an elite of theirs is none).
const NEVER: Array[StringName] = [&"fused", &"department", &"phantom"]

## The roles of the room's waves (compose's), in their order.
var _roles: Array[StringName] = []


func compose(rows: Array, _tier: int) -> Array:
	_roles.clear()
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			var role := StringName(enemy.get("role", &""))
			if role != &"" and not _roles.has(role) and not NEVER.has(role):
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


## The auditor's role: the room's roles' first with a scene, else the tier's heavy (TierDef.auditor). The
## office's (its heavy the Nomenklatura man): one of tier 3's elites, the typist where the floor is shut.
func auditor_role() -> StringName:
	var scenes: Dictionary = {}
	if is_instance_valid(director):
		scenes = enemy_scenes
	var level: int = director.run.level if is_instance_valid(director) and director.run != null else 1
	var room: RoomLayout = layout if layout != null else (arena.layout if is_instance_valid(arena) else null)
	var heavy := Tiers.def(level).auditor
	var office := heavy == Roles.NOMENKLATURA
	for role in _roles:
		if scenes.has(role) and (not office or _tier3_elite(role, room)):
			return role
	if office and not OfficeForce.open_floor(room):
		heavy = Roles.TYPIST
	return heavy if scenes.has(heavy) else &""


## §8яэ.3: tier 3's auditor - one of its elites, the Nomenklatura man where he fits.
static func _tier3_elite(role: StringName, room: RoomLayout) -> bool:
	return Roles.may_be_elite(role, OfficeForce.TIER) and (role != Roles.NOMENKLATURA or OfficeForce.open_floor(room))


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

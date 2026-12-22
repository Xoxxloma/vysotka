## Rules §8яэ.5 (task 71, the author 17.12: «внеплановая проверка»): «Внеплановая
## проверка», tier 3 only. Every blow an enemy lands on the hero (Events.player_hit
## with an Enemy or one of the room's its source - never a hazard, a pit, a machine) counts; at
## `decree/audit_hits` 3 an elite comes in through the room's ways
## (WaveDirector.send_in, elite) - one a room: of the roles the room has brought
## (its waves' rows) the first an elite may be (TierPlan's elites: never the
## fused, a clerk or a copy), else a brute's place of the tier. The boards and the
## HUD's mark say the count (DECREE_AUDIT_COUNT, tell_count), the boards the
## arrival (DECREE_AUDIT_CAME, tell_event). Its record: hits, came.
## R-108 (the lead, §8яэ.3): on tier 3 an elite is only the typist, the
## Nomenklatura man, the shredder (§8ях.3, Roles.elites(OfficeForce.TIER)); the tier's heavy
## is the Nomenklatura man (§8ях.6) where he fits (OfficeForce.open_floor: no
## corridor, 10 x 8 m of floor, 70.1), else the typist.
extends Decree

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
	var scenes: Dictionary = director.get(&"_enemy_scenes") if is_instance_valid(director) else {}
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


## R-108: tier 3's auditor - one of its elites, the Nomenklatura man where he fits.
static func _tier3_elite(role: StringName, room: RoomLayout) -> bool:
	return Roles.may_be_elite(role, OfficeForce.TIER) and (role != Roles.NOMENKLATURA or OfficeForce.open_floor(room))


func _on_player_hit(hit: HitInfo) -> void:
	if not is_begun() or hit == null or not is_instance_valid(hit.source):
		return
	if hit.source is not Enemy and not (is_instance_valid(waves) and waves.get_enemies().has(hit.source)):
		return
	if not is_instance_valid(director) or director.state != RunDirector.State.FIGHT or counters["came"] > 0.0:
		return
	count("hits")
	var most := roundi(knob(&"decree/audit_hits"))
	var hits := int(counters["hits"])
	if hits < most:
		tell_count(Strings.of(COUNT_KEY) % [hits, most])
		return
	var role := auditor_role()
	var scenes: Dictionary = director.get(&"_enemy_scenes")
	if role == &"" or not is_instance_valid(waves):
		return
	var sent: Array[PackedScene] = [scenes[role]]
	var elite: Array[bool] = [true]
	waves.send_in(sent, [], false, elite)
	count("came")
	tell_count(Strings.of(COUNT_KEY) % [hits, most])
	tell_event(Strings.of(CAME_KEY))

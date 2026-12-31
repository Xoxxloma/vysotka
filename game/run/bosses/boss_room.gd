## The rules of a boss's room (docs/engineering.md §14 П11): its arena, its waves, what it does as its fight begins,
## as its boss comes in and falls, where its trophy lies. One script a boss (BossDef.room) from this one, as Decree's
## a decree; the director makes it (make) and calls the hooks - it names no boss.
class_name BossRoom
extends RefCounted

const BossPort := preload("res://run/bosses/boss_port.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
## The run's stream of the bosses' own choices (Boss.seed_with and the like).
const STREAM_BOSS := 5
## §8ц.2: «ОПЫТ УЧТЁН» stands on its boards this long.
const EXPERIENCE_TEXT := &"LED_EXPERIENCE"
const EXPERIENCE_SEC := 3.0

var def: BossDef
var port: BossPort
## Its fight's hold on its track: how loud, how quick, a stumble, a jump, its end (RoomInfo.lead takes it to the music).
var music := MusicLead.new()
## Its waves come by the room's ways in (a horde's, §8д A4), not at its arena's spawn point; each wave timed
## (§8в.15: tier/wave_timeout). Set by waves().
var by_ways_in: bool = false
var timed: bool = false
## Where its boss fell (felled(), the world): its body may be gone by the time its trophy is laid; INF not yet.
var _fell_at: Vector3 = Vector3.INF
## §8ц.1: the hero's damage in this fight by its boss's attacks (attack_of's names).
var _hurt_by: Dictionary[StringName, float] = {}


## The room of `boss` (its BossDef.room script) on `p_port`; a plain one, with an error, when the script is none.
static func make(boss: BossDef, p_port: BossPort) -> BossRoom:
	var script := load(boss.room) as GDScript if ResourceLoader.exists(boss.room) else null
	var room: BossRoom = script.new() as BossRoom if script != null else null
	if room == null:
		push_error("BossRoom: %s has no room script %s" % [boss.id, boss.room])
		room = BossRoom.new()
	room.def = boss
	room.port = p_port
	return room


## Its room's template (RoomTemplates' id): its arena.
func arena() -> StringName:
	return def.arena


## Its own track as its fight plays (§13.11, MusicDirector): its BossDef's; &"" the tier's.
func track() -> StringName:
	return def.track


## The room entered: its place picked, before it is laid out.
func on_entered() -> void:
	pass


## Its waves' table (the director's rows: [[{role, elite}]]); `rng` the tier's stream.
func waves(_rng: RandomNumberGenerator) -> Array:
	return []


## The rules of its next waves for `count` waves: a horde's by the ways in (§8а.2, TierPlan.wave_rules); [] none.
func wave_rules(count: int) -> Array:
	return TierPlan.wave_rules(Tiers.HORDE, count) if by_ways_in else []


## Its fight begins with `due` its waves: true - the room starts them itself (its entrance first), false - the
## director does.
func begin(_due: Array[WaveDef]) -> bool:
	return false


## Its fight begun: its waves on their way (`took` false) or its own start under way (`took` true).
func on_begun(_took: bool) -> void:
	pass


## A body of its waves has come in (null - no Actor): its boss's fall is told by its death (felled).
func watch(body: Actor) -> void:
	if body != null and body.role == def.role:
		body.health.died.connect(func(_hit: HitInfo) -> void: felled(body), CONNECT_ONE_SHOT)


## Its boss's body `boss` is falling where it stands now: told by its death, or by itself before that
## (Events.boss_fell) - the first counts.
func felled(boss: Actor) -> void:
	if _fell_at == Vector3.INF and is_instance_valid(boss) and boss.is_inside_tree():
		_fell_at = boss.trophy_spot(port.floor_spot)


## A body of its waves has come in (WaveDirector.enemy_spawned): its boss, the ones it calls; null - no Actor.
func on_spawned(_boss: Actor) -> void:
	pass


## Events.boss_fell: a boss's body down (null - only told so).
func after_fall(_boss: Actor) -> void:
	pass


## The run ends in its room (won, died, left): what it keeps of the fight.
func on_run_closed() -> void:
	keep_worst()


## §8ц.1: its boss's attack the blow `hit` on the hero was of, by the name the house keeps (BossDef.house_key); &""
## one it keeps nothing of.
func attack_of(_hit: HitInfo) -> StringName:
	return &""


## The hero took `hit` in its fight.
func on_hero_hit(hit: HitInfo) -> void:
	var attack := attack_of(hit)
	if attack != &"":
		_hurt_by[attack] = _hurt_by.get(attack, 0.0) + hit.amount


## §8ц.1: the attack that hurt the hero most in its fight kept by the house for the next one; the fight hurt him with
## none - the last one's stays.
func keep_worst() -> void:
	if def.house_key == "" or not HouseMemory.enabled() or not port.run.writes_progress:
		return
	var worst: StringName = &""
	for attack: StringName in _hurt_by:
		if worst == &"" or _hurt_by[attack] > _hurt_by[worst]:
			worst = attack
	if worst != &"":
		HouseMemory.keep_boss(def.house_key, String(worst))


## §8ц.2: the attack the house answers this run with: its boss begins with it; &"" none.
func remembered() -> StringName:
	return StringName(port.house_answer(def.id, def.house_field))


## §8ц.2: its boss begins with it now - «ОПЫТ УЧТЁН» on the boards over the fight.
func tell_experience() -> void:
	var told := false
	for node: Node in port.arena.get_tree().get_nodes_in_group(LedBoard.GROUP):
		if node is LedBoard and port.arena.is_ancestor_of(node):
			(node as LedBoard).show_still(Strings.world(EXPERIENCE_TEXT), EXPERIENCE_SEC)
			told = true
	if not told:
		Events.caption_requested_for.emit(Strings.of(EXPERIENCE_TEXT), Events.CAPTION_INFO, EXPERIENCE_SEC)


## Who killed the hero, asked of every level's boss (the run's endings): its BossDef.id when the blow `hit` is its
## boss's - its body, its men, an attack of its that outlived it; `its_tier` the run on its tier, `here` in its own
## room, where the room's other blows may be its too; "" not its.
func killer_kind(_hit: HitInfo, _its_tier: bool, _here: bool) -> String:
	return ""


## §8ц.9: what the save keeps of its fight beside who won it, asked as the fight ends (the Trio's head in front):
## its lines about the fight are picked by it. &"" nothing.
func mark() -> StringName:
	return &""


## §8ц.9: its boss says `text` for `seconds` over the hero it has just felled: its body, that stays in the room
## while the rest of it goes; null - nobody here to say it.
func speak(_text: String, _seconds: float) -> Actor:
	return null


## Its boss's body still falling as its tier is won (never one that stands): the room's end of the enemies leaves it to its fall, and it goes with
## the room at the latest; null - nothing of it is left by then.
func fallen_body() -> Actor:
	return null


## Its fallen boss still says its last word: the tier's caption waits for it.
func says_last_word() -> bool:
	return false


## Its boss's body while it stands (the roof's core); null none it keeps.
func boss_body() -> Actor:
	return null


## Its trophy waits till this body is gone (null - laid at once).
func trophy_waits_for() -> Node:
	return null


## Where its trophy lies (the world), its boss down: by its body as it fell (Actor.trophy_spot); the room's middle
## where no boss fell (a stand-in's horde).
func trophy_spot() -> Vector3:
	return _fell_at if _fell_at != Vector3.INF else port.arena.global_position


## Its boss alone (its BossDef's role, its scene loaded once), one wave of one - at the arena's spawn point.
func boss_waves() -> Array:
	port.warm(def.role, def.scene)
	return [[{"role": def.role, "elite": false}]]


## A stand-in's horde where no boss fights (§8с.1): the tier's horde waves (its second half, the path's
## creeps, its density) by the ways in, timed - as tier 1's tables make them (stand_in_roles gives them the tier's).
func stand_in_rows(rng: RandomNumberGenerator) -> Array:
	by_ways_in = true
	timed = true
	return TierPlan.waves_of(Tiers.HORDE, true, true, port.run.path, TierPlan.elite_role(true, rng), [], port.run.level)


## The stand-in's `rows` with the tier's roles: tier 2's workers (§8яв.2) past tier 1.
func stand_in_roles(rows: Array) -> Array:
	return rows if Tiers.def(port.run.level).base else Workforce.swap(rows)

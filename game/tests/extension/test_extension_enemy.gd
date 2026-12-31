## Extension probe «a new enemy» (docs/tasks/112_target_plan.md §1.1; docs/engineering.md §14 П8): a stand-in enemy
## joins the game through the extension point alone and fights. Green means, with no file of the game edited:
## 1. a stand-in role (its script from Enemy, its scene from enemy_base.tscn, both under tests/extension/) is one row of
##    the roles' registry, added at run time through the registry's own entry and taken out after: its tier, its place
##    in the line (RoleDef's slot, so the next tier's force replaces it by the place, not by its name), its traits
##    (Traits), its card, its sounds;
## 2. its knobs scale with the tier by their traits (Knob.TIER_HP, Knob.TIER_DAMAGE), no list of names in Tiers;
## 3. a fighting room of its tier on the game's defaults gives it out, it hits the hero and dies to his fists; the run's
##    log counts it by its role (Actor.role) and the death screen names it (Actor.display_name), no `is` class check of
##    it anywhere.
## Owner: step 3 (the roles' rows and the tier's force by slot; step 1 closes the bus and the traits, places 10-15).
extends TestCase

const ProbeEnemy := preload("res://tests/extension/probe_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const TierGrowth := preload("res://tests/stubs/tier_growth.gd")
const ROLE := &"probe_enemy"
const TIER := 3
const SCENE := "res://tests/extension/probe_enemy.tscn"
## Its row as Roles.TABLE's: a plain one of tier 3, the line's place, a metal body, its card, its death's sound, its
## draw among the tier's specials by its own knobs.
const ROW: Array = [
	SCENE, "res://tests/extension/probe_enemy.gd", TIER, RoleDef.KIND_PLAIN,
	{"slot": RoleDef.LINE, "traits": [Traits.METAL], "card": "PROBE", "death": &"probe_death",
		"mix": &"probe_enemy/mix", "most": &"probe_enemy/max"},
]
## The run's start on tier 3's stairs; no basement, story, shop or lift in the way, the waves at once - the harness's,
## not the rules': modifiers of SOURCE, taken off after.
const KNOBS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"run/start_tier": float(TIER),
	&"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0, &"room/fade": 0.0, &"lift/on": 0.0,
}
const SOURCE := &"test_extension_enemy"
const LOG_DIR := "user://test_extension_enemy"
## The fighting rooms walked at most till one gives it out.
const ROOMS := 6

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _hero: HeroStub
var _log: RunLog
## The hits it landed on the hero.
var _hits_on_hero: int = 0


func cleanup() -> void:
	Roles.take(ROLE)
	if is_instance_valid(_log):
		_log.free()
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if DirAccess.dir_exists_absolute(LOG_DIR):
		for file in DirAccess.get_files_at(LOG_DIR):
			DirAccess.remove_absolute(LOG_DIR.path_join(file))
		DirAccess.remove_absolute(LOG_DIR)


func test_a_new_enemy_joins_by_its_role_row_and_fights() -> bool:
	check(RoleDef.row_errors(ROW).is_empty(), "its row a role's: %s" % [RoleDef.row_errors(ROW)])
	var def := RoleDef.from_row(ROLE, ROW)
	check(def != null, "its RoleDef")
	if def == null:
		return true
	Roles.give(def)
	check_eq(Roles.of(ROLE), def, "the registry given it by its own entry")
	check(Roles.of_tier(TIER).has(ROLE), "its tier's force has it")
	_check_its_place()
	_check_its_card()
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	_build()
	await frames(1)
	_director.begin(112077)
	await physics_frames(3)
	if _director.on_stairs():
		RunSteps.answer_finds(_director)
		_director.basement_talk().exit_asked.emit()
		await RunSteps.room_built(_director)
	var body := await _its_room()
	check(body != null, "a fighting room of tier %d gives it out on the game's defaults (now: level %d, room %d, %s, state %d)" % [
		TIER, _director.run.level, _director.run.room, _director.run.path, _director.state])
	if body == null:
		return true
	check_eq(String(body.scene_file_path), SCENE, "its body its row's scene")
	check(body.has_trait(Traits.METAL), "its row's traits on its body")
	check_eq(AudioDirector.death_of(body), def.death, "its death's sound its row's")
	_check_its_numbers(body)
	await _hit_by(body)
	check(_hits_on_hero > 0, "it hits the hero")
	await _beaten(body)
	check(not is_instance_valid(body) or body.health.is_dead(), "it dies to his fists")
	var kills: Dictionary = _log.room_record(false).get("kills_by_role", {})
	var counted: int = kills.get(String(ROLE), 0)
	check_eq(counted, 1, "the run's log counts it by its role (%s)" % [kills])
	check(Archive.cards_open().has(ROLE), "its card opened as it fell")
	var stats := _log.end_stats()
	var named := (stats["who"] as Array).filter(func(row: Dictionary) -> bool: return row["who"] == String(ROLE))
	var name: String = (named[0] as Dictionary)["name"] if not named.is_empty() else ""
	check_eq(name, "Пробный", "the death screen's «who hit» names it by its display_name: %s" % [stats["who"]])
	Roles.take(ROLE)
	check(Roles.of(ROLE) == null and not Roles.of_tier(TIER).has(ROLE), "taken out: the registry's own again")
	check(not Archive.cards().has(ROLE), "... its card with it")
	return true


## Its slot: on tier 4 its place (an elite's slot of its role) is the palace's role of the line's place - found by the
## place in the rows, never by its name; on its own tier it stays itself.
func _check_its_place() -> void:
	var line_role := &""
	for other: RoleDef in Roles.all():
		if other.tier == PalaceForce.TIER and other.slot == RoleDef.LINE:
			line_role = other.id
			break
	check(line_role != &"", "control: tier 4 has a role of the line's place")
	check_eq(Roles.in_place_of(ROLE, PalaceForce.TIER), line_role, "the next tier puts its line's role in its place")
	check_eq(Roles.in_place_of(ROLE, TIER), ROLE, "its own tier keeps it")
	var rows: Array = [[{"role": ROLE, "elite": true}, {"role": Roles.CREEP, "elite": false}, {"role": Roles.CREEP, "elite": false}]]
	PalaceForce.new().compose(rows, 3, false, Tiers.STAIRS, null, 7)
	var elites: Array = (rows[0] as Array).filter(func(enemy: Dictionary) -> bool: return enemy.get("elite", false))
	var taken: StringName = (elites[0] as Dictionary)["role"] if elites.size() == 1 else &""
	check_eq(taken, line_role, "tier 4's force: its elite's slot the line's role (%s)" % [rows])


## Its card in the archive, before the elite's, by its row's strings name.
func _check_its_card() -> void:
	var cards := Archive.cards()
	check(cards.has(ROLE) and cards.find(ROLE) < cards.find(Archive.ROLES_END), "its card among the roles' cards: %s" % [cards])
	check_eq(Archive.card_name(ROLE), "PROBE", "its card's strings name its row's")


## Its numbers on tier 3: its health and its blow its owner's defaults times the tier's (its knobs' traits), the
## health the tier's rungs too (§8яю.2).
func _check_its_numbers(body: Enemy) -> void:
	var hp := Knob.default_of(&"probe_enemy/hp") * Tiers.knob("enemy_hp", TIER) * TierGrowth.enemies_hp(TIER)
	check_near(body.health.max_hp, hp, "its health ×tier %d's by its trait (Knob.TIER_HP)" % TIER, 0.01)
	var blow := Knob.default_of(&"probe_enemy/damage") * Tiers.knob("enemy_dmg", TIER) * Enemy.damage_scale_of(body)
	check_near(body.tune(&"probe_enemy/damage"), blow, "its blow ×tier %d's by its trait (Knob.TIER_DAMAGE)" % TIER, 0.01)


## A run of the director with the game's role scenes but stand-ins for the others' (they only fill the waves), its log.
func _build() -> void:
	_arena = add_node(Arena.new()) as Arena
	_hero = add_node(HeroStub.new(100000.0)) as HeroStub
	_give_hurtbox(_hero)
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	for other: RoleDef in Roles.all():
		if other.id != ROLE:
			scenes[other.id] = StubEnemy.make_scene(other.id, String(other.id))
	_director.setup(_arena, _hero, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _hero, _waves)
	# The stand-in hero tells his hits as the player does (Events.player_hit: the log's «who hit»).
	_hero.health.damaged.connect(func(hit: HitInfo) -> void:
		Events.player_hit.emit(hit)
		if is_instance_valid(hit.source) and hit.source is Enemy and (hit.source as Enemy).role == ROLE:
			_hits_on_hero += 1)


## The stand-in hero's body an enemy's blow finds (a Hurtbox on the player's layer, his Health behind it).
static func _give_hurtbox(hero: HeroStub) -> void:
	var box := Hurtbox.new()
	box.name = "Hurtbox"
	box.health = hero.health
	box.collision_layer = Layers.PLAYER_HURTBOX
	box.collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	box.add_child(collider)
	hero.add_child(box)


## Through the doors into tier 3's fighting rooms till one gives it out: its body (null after ROOMS); the others of a
## room down as they come.
func _its_room() -> Enemy:
	for room in ROOMS:
		for step in 900:
			if _director.state != RunDirector.State.FIGHT:
				break
			for enemy in _waves.get_enemies():
				if enemy is Enemy and (enemy as Enemy).role == ROLE:
					return enemy as Enemy
			for enemy in _waves.get_enemies():
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
			await physics_frames(2)
		if not await _next_door():
			break
	return null


func _next_door() -> bool:
	for step in 120:
		RunSteps.answer_finds(_director)
		for door in _arena.get_doors():
			if door.is_open():
				door.entered.emit(door.kind)
				await RunSteps.room_built(_director)
				return true
		await physics_frames(1)
	return false


## The hero stands by it till it lands a blow (the others of the room down, out of the way).
func _hit_by(body: Enemy) -> void:
	for step in 600:
		if _hits_on_hero > 0 or not is_instance_valid(body):
			return
		for enemy in _waves.get_enemies():
			if enemy != body and enemy is not Enemy:
				(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		_hero.global_position = body.global_position + Vector3(0.0, 0.0, 1.2)
		await physics_frames(2)


## His fists on it till it falls.
func _beaten(body: Enemy) -> void:
	for step in 40:
		if not is_instance_valid(body) or body.health.is_dead():
			return
		body.health.apply_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE, _hero))
		await physics_frames(2)

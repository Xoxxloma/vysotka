## The easter rooms and the Zone (§8яяа): `easter/chance` a tier, at most one a run, the Zone on tier 2;
## anomalies with a way out always, two hits kill; a death or the win leads to an exit room with the health
## of the way in; a nut lights an anomaly.
extends TestCase

const SOURCE := &"test_easter83"
const RULES := preload("res://run/easter/easter_rooms.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const PLAN := preload("res://run/easter/zone_plan.gd")
const FIELD := preload("res://run/easter/zone_field.gd")
const ROOM := preload("res://rooms/zone_room.gd")
const EASTER := preload("res://run/director/easter.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const LEVELS := preload("res://run/card_levels.gd")
const SETTINGS_FILE := "user://test_easter83.cfg"
const LOG_DIR := "user://test_easter83_logs"
## The numbers of §8яяа.
const CHANCE := 0.15
const COUNT_MIN := 10
const COUNT_MAX := 14
const LIT_SEC := 5.0
const NUT_RANGE := 6.0
const SEEDS := 20
## The hero's half-width for the way's own check (the test's flood), m.
const HERO_RADIUS := 0.4
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _arena: Arena
var _player: Node3D
var _waves: WaveDirector
var _log: RunLog


## A hero with an aim - its cursor's point on the floor, the stick or the mouse.
class AimStub:
	extends "res://tests/stubs/hero_stub.gd"

	func get_aim_direction() -> Vector3:
		var way := Vector3(aim_point.x - global_position.x, 0.0, aim_point.z - global_position.z)
		return way.normalized() if way.length() > 0.01 else Vector3.FORWARD


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	MetaStore.lay_preset(null, {})
	if FileAccess.file_exists(SETTINGS_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	Tiers.clear_numbers()
	Upgrades.clear()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A director over stub enemies, the real hero or a stub; `preset` the shelter's purchases
## (`meta/start_preset`: 0 the save's - none, 15 «15 забегов»).
func _build(real_hero: bool, preset: float = 0.0) -> void:
	for pair: Array in [[&"run/tiers", 2.0], [&"wave/spawn_telegraph", 0.0], [&"wave/clear_beat", 0.0]]:
		_knob(pair[0], pair[1])
	if preset > 0.0:
		Settings.path = SETTINGS_FILE
		Settings.reload()
		Settings.set_run_style(&"")
		_knob(LEVELS.STAGE_KEY, -1.0)
	_knob(&"meta/start_preset", preset)
	MetaStore.new_game()
	MetaPerks.open_tier(2)
	_arena = add_node(Arena.new()) as Arena
	_player = add_node(PLAYER_SCENE.instantiate() if real_hero else HeroStub.new()) as Node3D
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, Roles.LOADER, Roles.WELDER, Roles.INSPECTOR]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, _player, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, _player, _waves)


func _easter() -> EASTER:
	return _director.services.doors.easter


func _health() -> Health:
	return _player.get(&"health") as Health


# --- the chance -----------------------------------------------------------------------


## `easter/chance` 0.15 a tier by the seed; `easter/force` always; the Zone tier 2's;
## `easter/only` its number.
func test_the_knobs_and_the_chance() -> bool:
	RULES.register()
	for key: StringName in [&"easter/chance", &"easter/force", &"easter/only"]:
		check(Tuning.has_key(key), "§8яяа.1 `%s` in F1" % key)
	_knob(&"easter/chance", CHANCE)
	var drawn := 0
	var runs := 4000
	for seed in runs:
		if RULES.drawn(seed * 7919 + 13, 2):
			drawn += 1
	var share := float(drawn) / float(runs)
	check(absf(share - CHANCE) <= 0.025, "§8яяа.1 about 15 %% of the tiers draw it: %.3f" % share)
	check(RULES.drawn(1234, 2) == RULES.drawn(1234, 2), "the draw the seed's, the same each time")
	_knob(&"easter/chance", 0.0)
	check(not RULES.drawn(77, 2), "chance 0: none")
	_knob(&"easter/force", 1.0)
	check(RULES.drawn(77, 2), "§8яяа.1 force: always")
	check_eq(RULES.of_tier(2), RULES.ZONE, "§8яяа.2 the Zone - tier 2's")
	check_eq(RULES.of_tier(1), RULES.CORRIDOR, "§8яяа.3 the Corridor - tier 1's")
	check_eq(RULES.of_tier(3), RULES.NIGHT, "§8яяа.4 the Night shift - tier 3's")
	_knob(&"easter/only", 1.0)
	check_eq(RULES.of_tier(2), RULES.ZONE, "only 1: the Zone")
	check_eq(RULES.of_tier(1), &"", "only 1: tier 1 none")
	_knob(&"easter/only", 2.0)
	check_eq(RULES.of_tier(2), &"", "only 2: the Corridor alone - tier 2 none")
	check_eq(RULES.of_tier(1), RULES.CORRIDOR, "only 2: the Corridor")
	return true


## With force a run's tier 2 shows the easter's door once - in the second place of a room
## whose one way on leads to a plain fight - and never again in the run.
func test_one_door_a_run_on_its_tier() -> bool:
	_knob(&"easter/force", 1.0)
	_knob(&"run/start_tier", 2.0)
	_build(false)
	_director.begin(83101)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	check(_director.on_stairs(), "control: tier 2's stairs")
	RunSteps.answer_finds(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)
	check_eq(_director.run.level, 2, "control: tier 2")
	var shown := 0
	var shown_in: Array[int] = []
	for step in 30:
		if _director.room_type() == Tiers.BOSS:
			break
		await _clear_room()
		RunSteps.answer_finds(_director)
		var doors := _arena.get_doors()
		for index in doors.size():
			if doors[index].is_open() and doors[index].kind == EASTER.KIND_DOOR:
				shown += 1
				shown_in.append(_director.run.room)
				check_eq(index, 1, "§8яяа.1 the easter's door in the room's second place")
				check_eq(doors[index].get_label(), Strings.of(EASTER.DOOR_KEY), "its sign «Проход запрещён»")
				check_eq(doors[index].get_sign(), EASTER.SIGN, "its own stencil (the nut)")
				check(RULES.fits(_director.plan(), _director.run.room), "a room whose way on is one plain fight")
		if not await _next_plain_door():
			break
	check_eq(shown, 1, "§8яяа.1 one easter's door in the run (rooms %s)" % [shown_in])
	check_eq(StringName(_director.run.easter.get("id", &"")), RULES.ZONE, "the run keeps it: the Zone's")
	return true


# --- the death and the two hits --------------------------------------------------------


## «15 забегов»: armour and «Защита» bought, one life of «Вторая попытка». The first
## anomaly leaves him alive with his armour, the second kills - caught: the exit room,
## his health of the way in, the life kept, the run on.
func test_two_hits_kill_with_the_15_runs_upgrades() -> bool:
	_build(true, 15.0)
	_director.begin(83201)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	check(MetaPerks.steps_acting(&"armor") > 0 and MetaPerks.steps_acting(&"guard") > 0, "control: «Броня» and «Защита» act")
	check_eq((_player as Player).revive.lives, 1, "control: one life of «Вторая попытка»")
	check(_health().max_armor > 0.0, "control: the hero has armour")
	await _two_hits_and_back(1)
	return true


func test_two_hits_kill_without_upgrades() -> bool:
	_build(true, 0.0)
	_director.begin(83202)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	check_eq((_player as Player).revive.lives, 0, "control: no life")
	await _two_hits_and_back(0)
	return true


func _two_hits_and_back(lives: int) -> void:
	var health := _health()
	var died := [0]
	var on_died := func(_hit: HitInfo) -> void: died[0] += 1
	Events.player_died.connect(on_died)
	health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	(_player as Player).invulnerable_for(0.0)
	var room_before := _director.run.room
	_easter().enter(RULES.ZONE)
	await RunSteps.room_built(_director)
	var entry := health.hp
	check_eq(_director.room_type(), EASTER.ZONE, "control: in the Zone")
	var field := _easter().field
	check(field != null, "control: its field")
	if field == null:
		Events.player_died.disconnect(on_died)
		return
	var anomalies: Array[Dictionary] = field.get(&"anomalies")
	check(anomalies.size() >= 2, "control: anomalies")
	var armor := health.armor
	(_player as Hero).teleport(_arena.to_global(_at(anomalies[0])))
	await physics_frames(2)
	check(not health.is_dead() and health.hp > 0.0, "§8яяа.2 one anomaly does not kill (hp %.1f of %.1f)" % [health.hp, health.max_hp])
	check_near(health.hp, entry - health.max_hp * FIELD.tuned(&"zone/damage"), "§8яяа.2 a bit over half his most health, armour and «Защита» no cut", 0.6)
	check(FIELD.tuned(&"zone/damage") > 0.5 and FIELD.tuned(&"zone/damage") < 0.6, "the share a bit over half: %.2f" % FIELD.tuned(&"zone/damage"))
	check_near(health.armor, armor, "his armour kept")
	check_eq(_director.room_type(), EASTER.ZONE, "still in the Zone")
	(_player as Hero).teleport(_arena.to_global(_at(anomalies[1])))
	await physics_frames(4)
	check_eq(_director.room_type(), EASTER.EXIT, "§8яяа.1 the second kills - the exit room")
	check_eq(died[0], 0, "no death of the run")
	check(not health.is_dead(), "he stands")
	check_near(health.hp, entry, "§8яяа.1 his health of the way in")
	check_eq((_player as Player).revive.lives, lives, "§8яяа.1 no life spent")
	check_eq(_director.state, RunDirector.State.CLEARED, "the run on")
	check(_director.get_rewards().is_empty() and _director.get_upgrade_pickups().is_empty(), "no reward after a death")
	var open := _arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check_eq(open.size(), 1, "its one way on")
	if not open.is_empty():
		(open[0] as Door).entered.emit((open[0] as Door).kind)
		await RunSteps.room_built(_director)
	check_eq(_director.run.room, room_before + 2, "§8яяа.1 the tier on past the fight the easter took")
	check(_director.room_type() != EASTER.EXIT and _director.room_type() != EASTER.ZONE, "out of the easter")
	Events.player_died.disconnect(on_died)
	var events: Array = _log.snapshot().get("events", [])
	var ends := events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "easter" and event.get("step", "") == "end")
	check_eq(ends.size(), 1, "§8яяа.1 the log: the easter's end")
	if not ends.is_empty():
		check_eq(String(ends[0].get("outcome", "")), "death", "its outcome")
		check(float(ends[0].get("sec", -1.0)) >= 0.0, "its seconds")
	if lives > 0:
		_own_death_again(health)


## Out of the easter his say at death his own again: a killing blow spends a life of his (the revive's say), the
## easter catches nothing (its interceptor off his health, Health.add_death_interceptor).
func _own_death_again(health: Health) -> void:
	var revive := (_player as Player).revive
	var lives := revive.lives
	(_player as Player).invulnerable_for(0.0)
	health.invulnerable = false
	var blow := HitInfo.make(health.hp + health.armor + 1.0, HitInfo.KIND_MELEE)
	blow.true_damage = true
	health.apply_hit(blow)
	check_eq(revive.lives, lives - 1, "his say at death his own again (the revive's): a life spent")
	revive.stop()


# --- the win and the rewards -----------------------------------------------------------


## Out by the Zone's way: the exit room with three rewards, his health of the way in though hurt inside
## (a bonus level); the wish hidden till taken - one more life; the others gone; the log keeps the reward.
func test_the_way_out_the_rewards_the_wish() -> bool:
	_build(true, 0.0)
	_director.begin(83301)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	var health := _health()
	health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	(_player as Player).invulnerable_for(0.0)
	_easter().enter(RULES.ZONE)
	await RunSteps.room_built(_director)
	var entry := health.hp
	check(entry < health.max_hp, "control: hurt before it (%.1f of %.1f)" % [entry, health.max_hp])
	var blow := HitInfo.make(health.max_hp * 0.3, HitInfo.KIND_MELEE)
	blow.true_damage = true
	health.apply_hit(blow)
	await physics_frames(2)
	check(health.hp < entry - 1.0, "control: hurt inside (%.1f of %.1f)" % [health.hp, entry])
	var out := _arena.get_doors().filter(func(door: Door) -> bool: return door.is_open())
	check_eq(out.size(), 1, "the Zone's one way out")
	if out.is_empty():
		return true
	check_eq((out[0] as Door).get_label(), Strings.of(EASTER.OUT_KEY), "§8яяа.2 «Комната»")
	(out[0] as Door).entered.emit((out[0] as Door).kind)
	await RunSteps.room_built(_director)
	check_eq(_director.room_type(), EASTER.EXIT, "the exit room")
	check(_arena.get_doors().all(func(door: Door) -> bool: return door.is_held()), "§8б.13а its door waits for one of the three")
	check_near(health.hp, entry, "§8яяа.1 won: his health of the way in, the hurt inside gone")
	check_eq(_director.get_upgrade_pickups().size(), 1, "§8яяа.2 a card")
	var rewards := _director.get_rewards()
	check_eq(rewards.size(), 2, "§8яяа.2 the big scrap and the wish")
	var wish: RewardPickup = null
	for pickup in rewards:
		if pickup.reward == EASTER.WISH:
			wish = pickup
	check(wish != null, "the wish there")
	if wish == null:
		return true
	check_eq(wish.title(), Strings.of(EASTER.WISH_KEY), "§8яяа.2 hidden: «Настоящее желание»")
	var lives := (_player as Player).revive.lives
	wish.taken.emit(wish)
	check(_arena.get_doors().all(func(door: Door) -> bool: return door.is_open()), "one taken: open")
	await physics_frames(2)
	check_eq((_player as Player).revive.lives, lives + 1, "§8яяа.2 the wish: one more life")
	check(_director.get_rewards().is_empty() and _director.get_upgrade_pickups().is_empty(), "the others gone")
	var events: Array = _log.snapshot().get("events", [])
	var steps: Array[String] = []
	for event: Dictionary in events:
		if event.get("type", "") == "easter":
			steps.append(String(event.get("step", "")))
	check(steps.has("enter") and steps.has("end") and steps.has("reward"), "§8яяа.1 the log: in, out, the reward: %s" % [steps])
	return true


## The card: its choice of three, each a level as in any choice; no card more, though the plan has a decree for the
## room it stands in the place of (§8яь.3).
func test_the_card_its_choice_of_three() -> bool:
	_build(false)
	_director.begin(83302)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	# The Zone is the second tier's.
	_director.run.level = 2
	_easter().enter(RULES.ZONE)
	await RunSteps.room_built(_director)
	_director.plan().rooms[_director.run.room - 1]["decree"] = &"test"
	_easter().on_door(EASTER.KIND_OUT)
	await physics_frames(4)
	var cards := _director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "control: the card")
	if cards.is_empty():
		return true
	cards[0].taken.emit(cards[0])
	await physics_frames(1)
	var offered := _director.services.rewards.offered_upgrades()
	check_eq(offered.size(), 3, "its choice of three")
	check(_director.get_rewards().is_empty(), "the scrap and the wish gone")
	for id in offered:
		var card := Upgrades.card(_director.run, id)
		check(int(card["level"]) == -1 or int(card["level"]) == int(card["level_from"]) + 1, "§8яь.3 «%s» one level (%d from %d)" % [card["title"], card["level"], card.get("level_from", 0)])
	return true


## The card of the way out a ration as a room's (§8яяа.2): its hologram goes through the posters of the upgrades the
## run may still draw - the teacher's perks of its pool too - as many as a ration shows.
func test_the_card_shows_the_run_s_posters() -> bool:
	_build(false)
	_director.begin(83303)
	await physics_frames(3)
	await RunSteps.out_of_basement(_director)
	_easter().enter(RULES.ZONE)
	await RunSteps.room_built(_director)
	_easter().on_door(EASTER.KIND_OUT)
	await physics_frames(4)
	var cards := _director.get_upgrade_pickups()
	check_eq(cards.size(), 1, "control: the card")
	if cards.is_empty():
		return true
	var holo := cards[0].find_child("Holo", true, false) as Node3D
	check(holo != null, "its hologram")
	if holo == null:
		return true
	var want: Array[String] = []
	for id in Upgrades.candidates(_director.run.upgrades, _director.run_teacher_perks()):
		if want.size() < FindLook.SHOWS and ResourceLoader.exists(CardKind.poster_path(id)):
			want.append(CardKind.poster_path(id))
	var shows: Array[String] = holo.get(&"shows")
	check(not want.is_empty(), "control: posters to show")
	check_eq(shows, want, "§8яяа.2 the posters of what the run may still draw")
	return true


# --- the nut ---------------------------------------------------------------------------


## A nut over an anomaly ends there and lights it for 5 s; one over clear floor lies there.
func test_a_nut_lights_the_anomaly() -> bool:
	check_near(Tuning.default_of(&"zone/lit_sec") if Tuning.has_key(&"zone/lit_sec") else FIELD.TUNING[&"zone/lit_sec"], LIT_SEC, "§8яяа.2 5 s of light")
	check_near(FIELD.TUNING[&"zone/nut_range"], NUT_RANGE, "§8яяа.2 a throw of 6 m")
	var layout := ROOM.make_zone(8301)
	var hero := add_node(Node3D.new()) as Node3D
	var field := FIELD.new()
	add_node(field)
	field.setup(layout, 8301, hero)
	var throw := _clear_throw(layout, field.anomalies)
	check(not throw.is_empty(), "control: a clear throw at an anomaly")
	if throw.is_empty():
		return true
	var index: int = throw["index"]
	var found := [-1, &""]
	field.nut_found.connect(func(kind: StringName, at: int) -> void:
		found[0] = at
		found[1] = kind)
	hero.global_position = Vector3(throw["from"].x, 0.0, throw["from"].y)
	check(not field.is_lit(index), "control: unseen before")
	check(field.throw_nut(hero.global_position + throw["way"] * NUT_RANGE), "a nut thrown")
	await seconds(0.8)
	check_eq(found[0], index, "§8яяа.2 the nut found it")
	check_eq(found[1], field.anomalies[index]["kind"], "by its kind")
	check(field.is_lit(index), "§8яяа.2 lit")
	check(field.lit_left(index) > LIT_SEC - 1.0 and field.lit_left(index) <= LIT_SEC, "for 5 s: %.2f left" % field.lit_left(index))
	var lit := 0
	for other in field.anomalies.size():
		if field.is_lit(other):
			lit += 1
	check_eq(lit, 1, "only that one")
	await seconds(LIT_SEC)
	check(not field.is_lit(index), "dark again after 5 s")
	# A nut over clear floor stays there, a mark.
	var clear := _clear_floor_throw(layout, field.anomalies)
	if not clear.is_empty():
		hero.global_position = Vector3(clear["from"].x, 0.0, clear["from"].y)
		var before := field.nut_count()
		field.throw_nut(hero.global_position + clear["way"] * NUT_RANGE)
		await seconds(1.0)
		check_eq(field.nut_count(), before + 1, "a nut on clear floor lies there")
	return true


## E throws the nut to the point under the cursor, aimed as an active ability - it lies there; a cursor
## past 6 m: 6 m toward it; the stick: 6 m along the aim. The ring under the cursor shows the spot first.
func test_a_nut_falls_at_the_aim_point() -> bool:
	var layout := ROOM.make_zone(8302)
	var hero := add_node(AimStub.new()) as AimStub
	var field := FIELD.new()
	add_node(field)
	field.setup(layout, 8302, hero)
	var clear := _clear_floor_throw(layout, field.anomalies)
	check(not clear.is_empty(), "control: a clear stretch of floor")
	if clear.is_empty():
		return true
	var from := Vector3(clear["from"].x, 0.0, clear["from"].y)
	var way: Vector3 = clear["way"]
	hero.global_position = from
	# The cursor 3.5 m off: the nut there, not at 6 m.
	var target := from + way * 3.5
	hero.aim_point = target
	await physics_frames(2)
	var marks := field.aim_marks()
	check(not marks.is_empty() and (marks[0]["at"] as Vector3).distance_to(target) < 0.01, "§8яяа.2 the ring under the cursor before the throw: %s" % [marks])
	check(field.throw_at_aim(), "E: a nut thrown")
	await seconds(0.9)
	var lying := field.lying_nuts()
	check_eq(lying.size(), 1, "the nut lies")
	if lying.size() == 1:
		check(Vector2(lying[0].x, lying[0].z).distance_to(Vector2(target.x, target.z)) < 0.1, "§8яяа.2 at the aim's point: %s, aimed %s" % [lying[0], target])
	# The cursor 9 m off: 6 m toward it.
	hero.aim_point = from + way * 9.0
	await seconds(0.5)
	check(field.throw_at_aim(), "E again")
	await seconds(0.9)
	lying = field.lying_nuts()
	check_eq(lying.size(), 2, "two lie")
	if lying.size() == 2:
		var far := from + way * NUT_RANGE
		check(Vector2(lying[1].x, lying[1].z).distance_to(Vector2(far.x, far.z)) < 0.1, "§8яяа.2 no farther than 6 m: %s" % lying[1])
	# The stick: 6 m along the aim.
	hero.gamepad = true
	hero.aim_point = from + way * 2.0
	check(field.aim_point().distance_to(from + way * NUT_RANGE) < 0.01, "the stick: 6 m along the aim")
	return true


# --- the way out -----------------------------------------------------------------------


## 20 seeds: 10-14 anomalies of the three kinds, none at the spawn, a way to the way out
## (the test's own flood over the floor).
func test_a_way_out_on_20_seeds() -> bool:
	for seed in SEEDS:
		var layout := ROOM.make_zone(seed * 101 + 7)
		var anomalies := PLAN.make(layout, seed * 101 + 7)
		check(anomalies.size() >= COUNT_MIN and anomalies.size() <= COUNT_MAX, "seed %d: %d anomalies (10-14)" % [seed, anomalies.size()])
		var kinds := {}
		for anomaly in anomalies:
			kinds[anomaly["kind"]] = int(kinds.get(anomaly["kind"], 0)) + 1
			check((anomaly["at"] as Vector2).distance_to(layout.player_spawn) > float(anomaly["radius"]) + HERO_RADIUS, "seed %d: none at the spawn" % seed)
		check_eq(kinds.size(), 3, "seed %d: the three kinds" % seed)
		check(_way(layout, anomalies), "§8яяа.2 seed %d: a way from the spawn to the way out" % seed)
	return true


## The test's flood: 0.25 m cells, the hero's half-width clear of walls, things and rounds.
func _way(layout: RoomLayout, anomalies: Array[Dictionary]) -> bool:
	var step := 0.25
	var half := layout.size * 0.5
	var door := layout.doors[0]
	var goal := door + layout.inward_normal(door) * 0.8
	var start := layout.player_spawn
	var seen := {}
	var queue: Array[Vector2i] = [Vector2i(roundi(start.x / step), roundi(start.y / step))]
	seen[queue[0]] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var point := Vector2(cell) * step
		if point.distance_to(goal) <= step * 1.5:
			return true
		for next: Vector2i in [cell + Vector2i(1, 0), cell - Vector2i(1, 0), cell + Vector2i(0, 1), cell - Vector2i(0, 1)]:
			if seen.has(next):
				continue
			var at := Vector2(next) * step
			if absf(at.x) > half.x - HERO_RADIUS or absf(at.y) > half.y - HERO_RADIUS or not layout.is_free(at, HERO_RADIUS):
				continue
			var inside := false
			for anomaly in anomalies:
				if at.distance_to(anomaly["at"]) <= float(anomaly["radius"]) + HERO_RADIUS:
					inside = true
					break
			if inside:
				continue
			seen[next] = true
			queue.append(next)
	return false


# --- helpers ---------------------------------------------------------------------------


static func _at(anomaly: Dictionary) -> Vector3:
	var at: Vector2 = anomaly["at"]
	return Vector3(at.x, 0.0, at.y)


## A spot 3 m off an anomaly from which a nut flies over it first: {index, from, way}.
func _clear_throw(layout: RoomLayout, anomalies: Array[Dictionary]) -> Dictionary:
	for index in anomalies.size():
		var at: Vector2 = anomalies[index]["at"]
		for angle in 8:
			var way := Vector2.from_angle(TAU * angle / 8.0)
			var from := at - way * 3.0
			if not layout.is_free(from, 0.5) or PLAN.at_point(anomalies, from, 0.3) >= 0:
				continue
			if _first_on_line(anomalies, from, way) == index:
				return {"index": index, "from": from, "way": Vector3(way.x, 0.0, way.y)}
	return {}


## A spot from which a 6 m throw passes over no anomaly and stays in the room.
func _clear_floor_throw(layout: RoomLayout, anomalies: Array[Dictionary]) -> Dictionary:
	for x in range(-12, 13, 2):
		for z in range(-8, 9, 2):
			var from := Vector2(x, z)
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var to := from + way * (NUT_RANGE + 1.0)
				if not layout.bounds().grow(-1.0).has_point(to) or PLAN.at_point(anomalies, from, 0.3) >= 0:
					continue
				if _first_on_line(anomalies, from, way, NUT_RANGE + 1.0) < 0:
					return {"from": from, "way": Vector3(way.x, 0.0, way.y)}
	return {}


static func _first_on_line(anomalies: Array[Dictionary], from: Vector2, way: Vector2, length: float = NUT_RANGE) -> int:
	var walked := 0.0
	while walked <= length:
		var found := PLAN.at_point(anomalies, from + way * walked)
		if found >= 0:
			return found
		walked += 0.05
	return -1


## The room's fight over: its waves stopped, the director told it is cleared (the doors
## are what the test looks at; a tier 2's fused or elite need not be fought through).
func _clear_room() -> void:
	if _director.state != RunDirector.State.FIGHT:
		return
	_waves.stop()
	_director.end_room()
	await physics_frames(2)


## Through the room's first open door that is not the easter's; false with none.
func _next_plain_door() -> bool:
	RunSteps.answer_finds(_director)
	for door in _arena.get_doors():
		if door.is_open() and door.kind != EASTER.KIND_DOOR:
			door.entered.emit(door.kind)
			await RunSteps.room_built(_director)
			return true
	failures.append("no open door after room %d" % _director.run.room)
	return false

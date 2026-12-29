## The run log's «build» of a room (run/run_log_build.gd): whose each blow on the enemies was - a perk's, his own hands',
## his chamber's, nobody's -, all of it together the room's damage; F's second presses the chamber took and those that went
## to the drum; the chamber's shots that struck nobody. The boss's room: whether the boss fell.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LogCase := preload("res://tests/run_log_case.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
## Longer than «Стриж»'s flight, s.
const FLY_SEC := 0.45
const ON_LANE := Vector3(0.5, 0.0, -4.0)

var _rig: Rig
var _log: RunLog
var _director: LogCase.DirectorStub


func cleanup() -> void:
	if is_instance_valid(_log):
		_log.free()
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	super()


## «Стриж» with `passives` in the hero's drum and the log listening, a fight's room on.
func _stage(passives: Array[StringName] = []) -> void:
	_rig = Rig.new(self, &"lunge", passives)
	_director = LogCase.DirectorStub.new()
	add_node(_director)
	_director.begin(132)
	_log = RunLog.new()
	add_node(_log)
	_log.setup(_director, _rig.rig.drum, _rig.hero)
	_director.enter(1, 1, &"fight")
	await physics_frames(2)


func _press() -> void:
	_rig.rig.drum.fire()
	await _rig.wait(FLY_SEC)


func _room() -> Dictionary:
	var rooms: Array = _log.snapshot()["rooms"]
	return rooms[-1]


## The damage of the parts of `build` and of nobody's, summed.
static func _sum(build: Dictionary) -> float:
	var sum := 0.0
	for part: String in ["perks", "own"]:
		for line: Dictionary in (build[part] as Dictionary).values():
			sum += line["damage"] as float
	return sum + (build["no_owner"]["damage"] as float) + (build["environment"] as float)


func _check_the_sum(room: Dictionary) -> void:
	var dealt := 0.0
	for amount: float in (room["damage_dealt"] as Dictionary).values():
		dealt += amount
	check(dealt > 0.0, "control: damage dealt")
	check_near(_sum(room["build"] as Dictionary), dealt, "whose it was, all together: the room's damage", 0.1)


func test_a_flight_its_wound_and_the_way_back() -> bool:
	await _stage([&"lunge_bleed", &"lunge_ticket"])
	var on_lane := _rig.dummy(ON_LANE)
	await physics_frames(2)
	await _press()
	on_lane.clear_knockback()
	on_lane.global_position = ON_LANE
	await _press()  # The way back.
	await _press()  # The one way back is spent, the drum not charged yet.
	await _rig.wait(5.0)
	var room := _room()
	var build: Dictionary = room["build"]
	_check_the_sum(room)
	var lane := _rig.blows(on_lane, &"lunge")
	var wound := _rig.blows(on_lane, &"lunge_bleed")
	var own: Dictionary = build["own"]["lunge"]
	var perk: Dictionary = build["perks"]["lunge_bleed"]
	check_eq([own["kind"], own["hits"], own["procs"]], ["chamber", lane.size(), 2], "the chamber's own blows: there and back")
	check_near(own["damage"] as float, lane.reduce(func(sum: float, blow: float) -> float: return sum + blow, 0.0) as float, "their damage", 0.05)
	check(wound.size() > 1, "control: the wound bit")
	check_eq([perk["kind"], perk["hits"]], ["passive", wound.size()], "the wound's bites are the passive's")
	check_near(perk["damage"] as float, wound.reduce(func(sum: float, blow: float) -> float: return sum + blow, 0.0) as float, "their damage", 0.05)
	check(not (build["perks"] as Dictionary).has("lunge_ticket"), "the way back strikes by the lane's blows, it has none of its own")
	check_eq(build["again"], {"lunge": {"taken": 1, "to_drum": 1, "denied": 1}}, "F after the shot: one the chamber took, one the drum refused")
	check_eq([build["shots"], build["missed"]], [1, 0], "one shot, it struck")
	on_lane.queue_free()
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	build = _room()["build"]
	check_eq([build["shots"], build["missed"]], [2, 1], "the second struck nobody")
	check_eq(build["again"]["lunge"], {"taken": 1, "to_drum": 2, "denied": 1}, "and its F was the drum's")
	_director.enter(1, 2, &"fight")
	build = _room()["build"]
	check_eq([build["shots"], build["again"], build["perks"], build["own"]], [0, {}, {}, {}], "a new room counts anew")
	return true


## «Молот»'s ring is the strong strike's part and has no tag of its own; the record gives it to the card.
func test_the_ring_of_the_strike_is_the_card_s() -> bool:
	await _stage()
	Upgrades.apply({&"hammer": 1})
	var ahead := _rig.dummy(Vector3(0.0, 0.0, -1.5))
	var behind := _rig.dummy(Vector3(0.0, 0.0, 2.0))
	await physics_frames(3)
	var strike := _rig.hero.get_node(ModuleEffects.STRIKE_PATH) as Strike
	check(strike.try_strike(), "control: the strike")
	await _rig.wait(strike.windup() + 0.1)
	var room := _room()
	_check_the_sum(room)
	check_near(room["build"]["own"]["strike"]["damage"] as float, Rig.lost(ahead), "ahead: the strike", 0.05)
	check(Rig.lost(behind) > 0.0, "control: the ring struck behind him")
	check_eq(room["build"]["perks"]["hammer"]["kind"], "card", "the ring: the card's")
	check_near(room["build"]["perks"]["hammer"]["damage"] as float, Rig.lost(behind), "its damage", 0.05)
	return true


func _land(enemy: Actor, amount: float, kind: StringName, source: Node, tag: StringName = &"", trophy: StringName = &"") -> void:
	var hit := HitInfo.make(amount, kind, source, Vector3.FORWARD, 0.0, tag)
	hit.trophy = trophy
	Events.enemy_hit.emit(enemy, hit)


func test_whose_each_blow_is() -> bool:
	await _stage()
	var one := _rig.dummy(Vector3(5.0, 0.0, 5.0))
	var two := _rig.dummy(Vector3(5.0, 0.0, 7.0))
	var hero := _rig.hero
	for enemy: Actor in [one, two]:
		_land(enemy, 10.0, HitInfo.KIND_MELEE, hero)
		_land(enemy, 30.0, HitInfo.KIND_DRUM, hero, &"kinetic")
	await physics_frames(1)
	_land(one, 30.0, HitInfo.KIND_DRUM, hero, &"kinetic")
	_land(one, 40.0, HitInfo.KIND_MELEE, hero, HitInfo.TAG_STRIKE)
	_land(two, 20.0, HitInfo.KIND_MELEE, hero, HitInfo.TAG_STRIKE, &"ram_drive")
	_land(two, 5.0, HitInfo.KIND_DRUM, hero, &"thermo_loop")
	_land(two, 8.0, HitInfo.KIND_AREA, hero, &"thorns")
	_land(one, 12.0, HitInfo.KIND_MELEE, hero, Enemy.WALL_TAG)
	# An enemy's own blow into another, tagged as a chamber is.
	_land(one, 7.0, HitInfo.KIND_AREA, two, &"lunge")
	_land(one, 3.0, HitInfo.KIND_AREA, null, EnvTarget.TAGS[&"pipe"])
	var room := _room()
	var build: Dictionary = room["build"]
	_check_the_sum(room)
	check_eq(build["own"], {
		"punch": {"kind": "hand", "damage": 20.0, "hits": 2, "procs": 1},
		"strike": {"kind": "hand", "damage": 40.0, "hits": 1, "procs": 1},
	}, "his hands: a punch on two is one")
	check_eq(build["perks"], {
		"kinetic": {"kind": "card", "damage": 90.0, "hits": 3, "procs": 2},
		"ram_drive": {"kind": "trophy", "damage": 20.0, "hits": 1, "procs": 1},
		"thermo_loop": {"kind": "trophy", "damage": 5.0, "hits": 1, "procs": 1},
		"thorns": {"kind": "passive", "damage": 8.0, "hits": 1, "procs": 1},
	}, "the perks': a card, trophies, a passive")
	check_eq(build["no_owner"], {"damage": 19.0, "hits": 2, "by": {"wall": 12.0, "lunge": 7.0}}, "nobody's: the wall's, an enemy's")
	check_near(build["environment"] as float, 3.0, "the room's own")
	var short: Dictionary = PlaytestExport.summary(_log.snapshot())
	var played: Dictionary = short["rooms"][-1]
	check_near(_sum(played["build"] as Dictionary) - 3.0, played["damage_dealt"] as float, "the playtest's: its damage dealt, which knows no environment", 0.1)
	check_eq(short["totals"]["build"]["rooms"]["perks"], build["perks"], "the run's rooms")
	check_eq(short["totals"]["build"]["bosses"], {}, "no boss's room yet")
	return true


## A trophy says by itself how often it worked; its puddle's every bite is no work of its own.
func test_a_trophy_works_as_often_as_it_says() -> bool:
	await _stage()
	var one := _rig.dummy(Vector3(5.0, 0.0, 5.0))
	Events.trophy_worked.emit(&"thermo_loop", &"proc", 1.0)
	for bite in 3:
		_land(one, 5.0, HitInfo.KIND_DRUM, _rig.hero, &"thermo_loop")
		await physics_frames(1)
	check_eq(_room()["build"]["perks"]["thermo_loop"], {"kind": "trophy", "damage": 15.0, "hits": 3, "procs": 1}, "three bites of one puddle")
	return true


## The room of a boss is won when the boss fell in it, not when the room is over.
func test_a_boss_s_room_says_whether_it_fell() -> bool:
	await _stage()
	for won: bool in [true, false]:
		_director.run.level += 1
		_director.room_started.emit(Contracts.room({"level": _director.run.level, "room": 9, "fight": true, "kind": &"fight", "type": Tiers.BOSS}))
		await physics_frames(1)
		if won:
			_director.run.bosses_won += 1
	_director.end(false, "brigade")
	var rooms: Array = _log.snapshot()["rooms"]
	check_eq(rooms.map(func(room: Dictionary) -> bool: return room["boss_won"]), [false, true, false], "a fight, a boss beaten, a boss that beat him")
	check(rooms[-1]["finished"] as bool, "control: that room is over all the same")
	return true

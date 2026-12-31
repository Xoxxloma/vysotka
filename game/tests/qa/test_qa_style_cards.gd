## Acceptance, rules §8яс.11, §8б.11, §8яо.5 (the cards of «Тяжёлый» and «Ловкач»): the seven cards say the
## table's numbers at their three levels; «Утилизатор» heals for a death of a slam so much a room at most, through a real
## door, and what the shaft gives is not under it. What each of the seven strikes with: test_heavy_cards44, test_torsion51,
## test_shove_cards, test_qa_dash34, test_qa_chamber_perks_deaths, test_now_then.
extends "res://tests/qa/qa_chamber.gd"

const SAID := preload("res://tests/stubs/said.gd")
## The numbers a card must say at levels 1, 2, 3.
const SAYS: Dictionary[StringName, Array] = {
	&"hydraulics": [["60"], ["80"], ["100"]],
	&"torsion": [["2,5", "80"], ["2,5", "120"], ["2", "150"]],
	&"hammer": [["70"], ["80"], ["90"]],
	&"windup": [["50"], ["75"], ["100"]],
	&"hard_landing": [["100"], ["140"], ["180"]],
	&"chapaev": [["40"], ["60"], ["80"]],
	&"utilizer": [["1", "4"], ["2", "7"], ["3", "10"]],
}
## The blows a flight ends in.
const SLAMS: Array[StringName] = [&"wall", &"bump", &"bumped"]
const MOST: Array[float] = [4.0, 7.0, 10.0]


func test_the_cards_say_the_table_s_numbers() -> bool:
	await _run(&"rail")
	for id: StringName in SAYS:
		for level in LEVELS:
			var line := Upgrades.line(id, level)
			var said := SAID.numbers(line)
			for number: String in SAYS[id][level - 1]:
				check(said.has(number), "`%s` level %d says %s: «%s»" % [id, level, number, line])
			check(not line.contains("{"), "`%s` level %d: nothing left out: «%s»" % [id, level, line])
	await finish()
	return true


func _take(id: StringName, level: int) -> void:
	director.run.upgrades[id] = level
	Upgrades.apply(director.run.upgrades)
	await physics_frames(2)


## How many died of slams since death `from`.
func _slams(from: int) -> int:
	return deaths.slice(from).filter(func(death: Dictionary) -> bool: return SLAMS.has(death["tag"])).size()


## Creeps of 1 health sent by the hero into others of 1 till `dead` at least are dead of the slams. What it gave the hero.
func _slam_dead(dead: int) -> float:
	player.health.hp = 40.0
	var from := deaths.size()
	for i in dead + 6:
		if _slams(from) >= dead:
			break
		var spot := open_spot_near(player.global_position + Vector3(4.0, 0.0, 0.0), 1.6)
		var flyer := spawn(&"creep", spot)
		var victim := spawn(&"creep", spot + Vector3(1.2, 0.0, 0.0))
		await physics_frames(2)
		flyer.health.hp = 2.0
		victim.health.hp = 1.0
		flyer.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, player, Vector3.RIGHT, 12.0))
		await game_seconds(0.5)
	check(_slams(from) >= dead, "control: %d dead of slams" % _slams(from))
	return player.health.hp - 40.0


func test_the_utilizer_s_ceiling_is_the_room_s() -> bool:
	for level in LEVELS:
		await start_main(12900, CALM)
		no_hit_stop()
		await clear_room()
		await _take(&"utilizer", level)
		var most := MOST[level - 1]
		var from := deaths.size()
		var given := await _slam_dead(2)
		check_near(given, minf(float(level * _slams(from)), most), "level %d: %d for each dead of a slam" % [level, level], 0.01)
		given += await _slam_dead(6)
		check_near(given, most, "level %d: the most of the room" % level, 0.01)
		check_near(await _slam_dead(2), 0.0, "level %d: and no more in it" % level, 0.01)
		player.health.hp = 40.0
		var kind := next_door()
		check(kind != &"" and await walk_through(kind), "control: the next room")
		await physics_frames(5)
		check_near(await _slam_dead(6), most, "level %d: the next room gives it anew" % level, 0.01)
		await finish()
	return true

## Rules §8яс.11 and §8яяг.18: the shooter's «Дублёр» and «Рикошет» with the passives of every chamber - a repeat's passive
## strikes with the repeat's own half, a kill of a passive's blow rings off for a share of its chamber's. The game's numbers.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const SOURCE := &"test_passives_with_cards"
## A chamber -> its own blow.
const BLOWS: Dictionary[StringName, float] = {
	&"lunge": 30.0, &"wave": 25.0, &"harpoon": 30.0, &"rail": 40.0, &"chain": 25.0, &"arson": 20.0,
}
## «Дублёр»: the shot that goes twice, how long after it.
const EVERY := 4
const LATE := 0.5
## Longer than any shot goes on: a canister's pool burns out.
const POOL := 7.0

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## The drum holds `chamber` and `id`; the hero holds `card` at its first level.
func _stage(chamber: StringName, id: StringName, card: StringName) -> void:
	if _rig != null:
		_rig.close()
	_rig = Rig.new(self, chamber, [id])
	_rig.run.upgrades = {card: 1}
	Upgrades.apply(_rig.run.upgrades)
	await physics_frames(2)


## What `id` strikes the one `at` m ahead with - a boss `boss` - by a shot that goes twice, its repeat done.
func _by_a_shot_and_its_repeat(chamber: StringName, id: StringName, at: float, boss: bool) -> Array[float]:
	await _stage(chamber, id, ShooterEffects.DOUBLER)
	for shot in EVERY - 1:
		_rig.rig.drum.module_cast.emit(chamber)
	await _rig.wait(LATE + 1.0)
	_rig.rig.effects.reset_history()
	_rig.hero.teleport(Vector3.ZERO)
	var foe := _rig.dummy(Vector3(0.0, 0.0, -at))
	if boss:
		foe.traits.append(Traits.BOSS_BODY)
	await physics_frames(2)
	_rig.hits.clear()
	_rig.rig.drum.module_cast.emit(chamber)
	await _rig.wait(LATE - 0.1)
	if boss:  # A stand-in of one, it stands no throw as he does.
		foe.clear_knockback()
		foe.global_position = Vector3(0.0, 0.0, -at)
	await _rig.wait(POOL)
	var out := _rig.blows(foe, id)
	foe.free()
	return out


func test_a_repeat_s_passive_strikes_for_the_repeat_s_half() -> bool:
	for row: Array in [
		[&"wave", &"wave_pull", 3.0, true, 6.0],
		[&"harpoon", &"harpoon_splash", 6.0, false, 12.0],
		[&"rail", &"rail_push", 4.0, true, 12.0],
		[&"chain", &"chain_burst", 4.0, false, 20.0],
		[&"arson", &"arson_blast", 5.0, false, 18.0],
	]:
		var id: StringName = row[1]
		var whole: float = row[4]
		var got := await _by_a_shot_and_its_repeat(row[0] as StringName, id, row[2] as float, row[3] as bool)
		check_eq(got, [whole, whole * 0.5] as Array[float], "%s: by the shot, by its repeat" % id)
	return true


## A flight is never repeated (design §8яс: a dash is the hero's own), its passive neither.
func test_a_flight_is_not_repeated_nor_its_passive() -> bool:
	check_eq(await _by_a_shot_and_its_repeat(&"lunge", &"lunge_plow", 8.0, true), [18.0] as Array[float], "once")
	return true


## Every passive of every chamber: whom its blow kills, his neighbour takes the ricochet, one a kill.
func test_a_passive_s_kill_rings_off_for_the_chamber_s_share() -> bool:
	for chamber: StringName in BLOWS:
		for id in ModuleDb.own_passives(chamber):
			await _stage(chamber, id, ShooterEffects.RICOCHET)
			var dies := _rig.dummy(Vector3(0.0, 0.0, -8.0), 1.0)
			var next := _rig.dummy(Vector3(4.5, 0.0, -8.0))
			await physics_frames(2)
			_rig.rig.passives.acting(id).strike(dies, 5.0)
			await _rig.wait(0.2)
			check(not is_instance_valid(dies) or dies.health.is_dead(), "control: %s killed him" % id)
			check_eq(_rig.blows(next, ShooterEffects.RICOCHET_TAG), [BLOWS[chamber] * 0.5] as Array[float], "%s: half a blow of %s" % [id, chamber])
			next.free()
	return true

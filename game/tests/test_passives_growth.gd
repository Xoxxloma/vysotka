## Rules §8яяг.17: whatever a chamber's own passive strikes with grows as the chamber's damage does, by its level and its
## overclock - its own wave, beam or bolt, a blow beside the shot, one long after it - and its card shows the grown
## number. On the game's defaults: a chamber of level 3, overclocked.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LINES := preload("res://drum/module_lines.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const WAVE := 25.0
const BEAM := 40.0
const BOLT := 25.0
const FIST := 10.0
const STRIKE := 30.0
## ×1.5 by the third level, ×1.5 by the overclock.
const GROWN := 2.25
const LANDED := 0.7

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super()


## `chamber` of level 3, overclocked, with `id` alone in the drum; the bodies of before gone, the hero at the origin.
func _stage(chamber: StringName, id: StringName) -> void:
	if _rig == null:
		_rig = Rig.new(self, chamber, [])
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(chamber, [])
	_rig.hold(chamber, [id])
	_rig.raise_chamber(chamber)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(3)


func _fire() -> void:
	check(_rig.rig.drum.fire(), "control: the drum's shot")
	await _rig.wait(LANDED)


## The strong strike landed on `enemy`, as the game tells of it.
func _strike(enemy: Enemy) -> void:
	Events.enemy_hit.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, HitInfo.TAG_STRIKE))


func _wall(enemy: Enemy) -> void:
	Events.wall_slammed.emit(enemy, HitInfo.make(1.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0, Enemy.WALL_TAG))


## The one blow of `id` on `enemy` is `amount` grown.
func _check_grown(enemy: Enemy, id: StringName, amount: float) -> void:
	var blows := _rig.blows(enemy, id)
	check_eq(blows.size(), 1, "%s: one blow" % id)
	if not blows.is_empty():
		check_near(blows[0], amount * GROWN, "%s: with the level and the overclock" % id, 0.01)


func test_its_own_wave_beam_and_bolt() -> bool:
	for row: Array in [[&"wave", &"wave_strike", WAVE * 0.55], [&"rail", &"rail_strike", BEAM * 0.55]]:
		var id: StringName = row[1]
		await _stage(row[0] as StringName, id)
		await _fire()
		var ahead := _rig.dummy(Vector3(0.0, 0.0, -2.5))
		await physics_frames(2)
		_strike(ahead)
		await _rig.wait(0.2)
		_check_grown(ahead, id, row[2] as float)
	await _stage(&"wave", &"wave_hurt")
	var near := _rig.dummy(Vector3(0.0, 0.0, -2.5))
	await physics_frames(2)
	_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	await _rig.wait(0.2)
	_check_grown(near, &"wave_hurt", WAVE * 0.7)
	await _stage(&"chain", &"chain_touch")
	await _fire()
	var passed := _rig.dummy(Vector3(1.0, 0.0, -2.0))
	await physics_frames(2)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
	await _rig.wait(0.5)
	_check_grown(passed, &"chain_touch", BOLT * 0.5)
	return true


func test_a_blow_beside_the_shot() -> bool:
	await _stage(&"chain", &"chain_ground")
	var slammed := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_wall(slammed)
	_check_grown(slammed, &"chain_ground", 15.0)
	await _stage(&"chain", &"chain_heir")
	var dead := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var heir := _rig.dummy(Vector3(3.0, 0.0, -3.0))
	await physics_frames(2)
	dead.slow(5.0, 0.5)
	dead.hurtbox.take_hit(PlayerDamage.hit(5000.0, HitInfo.KIND_MELEE, _rig.hero, Rig.AHEAD, 0.0))
	_check_grown(heir, &"chain_heir", 15.0)
	await _stage(&"lunge", &"lunge_guard")
	await _fire()
	var by_him := _rig.dummy(_rig.hero.global_position + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	_rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	_check_grown(by_him, &"lunge_guard", 15.0)
	return true


## A repeat of «Дублёр»'s, half as strong, comes between: the fire's and the sparks' blows are by the player's own shot.
func test_a_blow_after_the_shot() -> bool:
	for id: StringName in [&"arson_ember", &"arson_poke"]:
		await _stage(&"arson", id)
		await _fire()
		_rig.rig.effects.repeat(_rig.rig.effects.shot_of(&"arson"), 0.5)
		await _rig.wait(LANDED)
		_rig.rig.effects.reset_history()
		var burning := _rig.dummy(Vector3(0.0, 0.0, -2.5))
		await physics_frames(2)
		ARSON.ignite(burning, _rig.rig.effects.shot_of(&"arson"))
		if id == &"arson_ember":
			_wall(burning)
		else:
			_strike(burning)
		_check_grown(burning, id, 16.0 if id == &"arson_ember" else 11.0)
	await _stage(&"chain", &"chain_fists")
	await _fire()
	_rig.rig.effects.repeat(_rig.rig.effects.shot_of(&"chain"), 0.5)
	var struck := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	await _rig.punch()
	_check_grown(struck, &"chain_fists", 5.0)
	return true


## «Запал»: what the fire adds to the fists and to the strong strike.
func test_the_fire_on_the_fists() -> bool:
	await _stage(&"arson", &"arson_fists")
	await _fire()
	_rig.hero.teleport(Vector3(0.0, 0.0, -3.5))
	var foe := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(3)
	_rig.hits.clear()
	await _rig.punch()
	check_near(_rig.blows(foe, &"")[0], FIST + 3.0 * GROWN, "a fist", 0.01)
	await _rig.wait(1.0)
	(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
	await _rig.wait(0.8)
	check_near(_rig.blows(foe, HitInfo.TAG_STRIKE)[0], STRIKE + 10.0 * GROWN, "the strong strike", 0.01)
	return true


## The number on the card is what the blow takes.
func test_the_card_shows_the_grown_number() -> bool:
	for row: Array in [[&"chain", &"chain_ground", 15.0], [&"lunge", &"lunge_bleed", 7.0], [&"harpoon", &"harpoon_leash", 18.0], [&"arson", &"arson_ember", 16.0]]:
		var chamber: StringName = row[0]
		var id: StringName = row[1]
		var amount: float = row[2]
		await _stage(chamber, id)
		var drum := _rig.rig.drum.drum
		check(_says(LINES.augment_line(id, 1, drum), amount * GROWN), "%s: %s" % [id, LINES.augment_line(id, 1, drum)])
		var card := {}
		LINES.held_card(card, drum, id)
		check(_says(card["line"] as String, amount * GROWN), "%s held: %s" % [id, card["line"]])
		_rig.hold(chamber, [id])
		check(_says(LINES.augment_line(id, 1, _rig.rig.drum.drum), amount), "%s, the chamber plain: its own" % id)
	return true


static func _says(line: String, amount: float) -> bool:
	return line.contains(" %d" % roundi(amount))

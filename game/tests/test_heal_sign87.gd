## Task 87 (the author 21.12: «у меня откуда то хил пассивный и я не понимаю откуда»,
## then «можно просто зелененьким +6», no block in the pause): the moment a purchase of
## the shelter heals the hero in the fight a small green number shows over his head -
## «Подпитка»'s every 15th enemy (+3 a step: «+3», «+6» on two), the revive's needle
## («Вторая попытка», the health it gave back). Only what he really got: full - none.
## Green, a neutral sign: not red (the enemies'), not teal (his), not the static's white.
extends TestCase

const SOURCE := &"test_heal_sign87"
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HEAL_SIGN := preload("res://ui/heal_sign.gd")
const HUD_SIGNS := preload("res://ui/hud_signs.gd")
## The revive's scene pinned short (test_revive80's): the needle at 1.05 s.
const SCENE: Dictionary[StringName, float] = {
	&"revive/fall_sec": 0.6, &"revive/shot_sec": 0.9, &"revive/rise_sec": 0.6,
	&"revive/shot_at": 0.5, &"revive/wave_at": 0.5,
}
const NEEDLE_SEC := 1.05

var _director: RunDirector
var _player: Player


func cleanup() -> void:
	super.cleanup()
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"meta/perks", MetaPerks.TUNING[&"meta/perks"])
	Tuning.set_value(&"meta/enabled", MetaPerks.TUNING[&"meta/enabled"])


## A run with the real hero and director, `steps` bought (laid at the shelter's door).
func _run(steps: Dictionary) -> void:
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))
	for key: StringName in SCENE:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, SCENE[key])
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	# The HUD's signs put the number over him (Events.heal_sign_requested).
	add_node(HUD_SIGNS.new())
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(arena, _player, waves, scenes)
	_director.begin(8787)
	await physics_frames(2)


func _hit(amount: float) -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 4.0)


func _kill(enemy: Node3D, count: int) -> void:
	for i in count:
		Events.enemy_died.emit(enemy, _hit(1.0))


func _said() -> Array[String]:
	var mark := HEAL_SIGN.of(_player)
	var out: Array[String] = []
	if mark != null:
		out.assign(mark.get(&"said"))
	return out


func test_the_feed_shows_its_green_number() -> bool:
	await _run({&"feed": 1})
	_player.health.hp = 50.0
	var enemy := Node3D.new()
	add_node(enemy)
	_kill(enemy, 14)
	check(_said().is_empty(), "no number before the 15th: %s" % [_said()])
	_kill(enemy, 1)
	check_eq(_said(), ["+3"] as Array[String], "the 15th: «+3» over him")
	var mark := HEAL_SIGN.of(_player)
	check(mark != null and mark.visible, "the number shown")
	if mark == null:
		return true
	check(mark.global_position.y > _player.global_position.y + 1.8, "over his head: %.2f m" % (mark.global_position.y - _player.global_position.y))
	var colour := mark.modulate
	var red := (colour.h < 0.03 or colour.h > 0.95) and colour.s > 0.5
	var teal := colour.h > 0.4 and colour.h < 0.55 and colour.s > 0.35
	check(colour.h > 0.22 and colour.h < 0.4 and colour.s > 0.3, "green: %s (h %.2f s %.2f)" % [colour, colour.h, colour.s])
	check(not red and not teal and colour.s > 0.2, "no signal colour, no static's white: %s" % colour)
	check(not mark.text.contains("Подпитка"), "a number alone, no name: «%s»" % mark.text)
	await seconds(HEAL_SIGN.SECONDS + 0.2)
	check(not mark.visible, "gone after %.1f s" % HEAL_SIGN.SECONDS)
	MetaStore.set_steps(&"feed", 2)
	_kill(enemy, 15)
	check_eq(_said().back() if not _said().is_empty() else "", "+6", "two steps: «+6»")
	return true


func test_full_health_shows_nothing() -> bool:
	await _run({&"feed": 1})
	_player.health.hp = _player.health.max_hp
	var enemy := Node3D.new()
	add_node(enemy)
	_kill(enemy, 15)
	check(_said().is_empty(), "full: nothing given, no number: %s" % [_said()])
	_player.health.hp = _player.health.max_hp - 1.0
	_kill(enemy, 15)
	check_eq(_said(), ["+1"] as Array[String], "one short of the most: «+1», what he got")
	return true


func test_no_feed_no_number() -> bool:
	await _run({})
	_player.health.hp = 50.0
	var enemy := Node3D.new()
	add_node(enemy)
	_kill(enemy, 30)
	check(_said().is_empty(), "not bought: no number: %s" % [_said()])
	return true


func test_the_revive_needle_shows_the_health_back() -> bool:
	await _run({&"second_wind": 1})
	var lethal := HitInfo.make(_player.health.hp + 50.0, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 0.0)
	lethal.true_damage = true
	_player.health.apply_hit(lethal)
	check(_player.revive.is_playing(), "control: the revive's scene")
	check(_said().is_empty(), "no number while he falls")
	await seconds(NEEDLE_SEC + 0.2)
	var back := roundi(_player.health.hp)
	check(back > 1, "control: the health back at the needle: %d" % back)
	check_eq(_said().size(), 1, "one number at the needle: %s" % [_said()])
	if not _said().is_empty():
		check(_said()[0].begins_with("+"), "«+N»: %s" % _said()[0])
		check(absi(int(_said()[0].trim_prefix("+")) - back) <= 1, "the health it gave: %s, he has %d" % [_said()[0], back])
	return true

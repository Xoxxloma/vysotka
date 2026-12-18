## Task 78.7 (the author on the Kadrovik's waves: «придумать еще пару связок двойных и
## после этого замешать 1 одинарная две двойные 1 одинарная 3 двойные - пауза»; the
## critic's package, item 4): the Triple-Faced's doubles - a blow of her body and a
## throw at once, two of each face's own blows joined, no new blow but the joining:
## - the cook: «ковш + ножи» - the blow from above, the fan of knives thrown with her
##   free hand as it lands (their lines red over its windup); «выпад + кипяток» -
##   «Выпад», the boiling water thrown as its windup begins to where he dodges it: each
##   side of its strip and beyond him on it (their own red circles, `boil_warn`);
## - the cleaner: «разгон + обвал за спиной» - her run, the collapse as its windup
##   begins, its aimed chunks behind the hero on her line (`boss/cleaner/collapse_behind`
##   past him, across it): no way back; task 79.3 - none lands on her way (BossRuns.off_way:
##   set out to its sides), she runs clear of them; «швабра + обвал» -
##   the sweep, the collapse as its windup begins (its chunks aimed at him as ever);
## - the concierge: «ключи + свисток» - the keys, the whistle as they fly (only when
##   her whistle may come); «две связки ключей крест-накрест» - two bunches at once,
##   one at him, one `keys_second_angle` off it to the side he goes (red lines both).
## BossCombos picks a double for a wave's double step (pick), begins it (begin); the
## Boss calls on_windup(), draw() in a windup, on_strike(), clear_look() off a windup.
## The second throw's lines are drawn by a telegraph of its own (the Boss's draws the
## blow's). No class_name: preload("res://enemies/boss_doubles.gd").
extends RefCounted

## When the throw goes: as the blow's windup begins (it has its own warning), or as
## the blow lands (its lines drawn over the windup here).
const AT_WINDUP := &"windup"
const AT_STRIKE := &"strike"
## The throws (the Boss's blows but two): the collapse behind him; the second keys.
const COLLAPSE_BEHIND := &"collapse_behind"
const KEYS_CROSS := &"keys_cross"
## Each face's doubles: name (the tally's, the window's), the blow («blows», as a
## combo's), the throw with it («with», «at»), «near» (the sweep's reach and a step),
## «lunge» (within `boss/cook/lunge_len`), «keys» / «whistle» (when they may come).
const DOUBLES: Dictionary[StringName, Array] = {
	&"cook": [
		{"name": &"ladle_knives", "double": true, "blows": [&"slam"], "with": &"knives", "at": AT_STRIKE},
		{"name": &"lunge_boil", "double": true, "lunge": true, "blows": [&"lunge"], "with": &"boil", "at": AT_WINDUP},
	],
	&"cleaner": [
		{"name": &"charge_collapse", "double": true, "blows": [&"charge"], "with": COLLAPSE_BEHIND, "at": AT_WINDUP},
		{"name": &"mop_collapse", "double": true, "near": true, "blows": [&"mop"], "with": &"collapse", "at": AT_WINDUP},
	],
	# Her keys in a wave (BossCombos.KEYS_NOW): not after her pause between keys, never with
	# `keys_crowd` of her creeps out; «blow» - the blow the throw goes with.
	&"concierge": [
		{"name": &"keys_whistle", "double": true, "keys": true, "whistle": true, "blows": [&"keys_now"], "blow": &"keys", "with": &"whistle", "at": AT_STRIKE},
		{"name": &"keys_cross", "double": true, "keys": true, "blows": [&"keys_now"], "blow": &"keys", "with": KEYS_CROSS, "at": AT_STRIKE},
	],
}
## The throws' sounds where they are not the blow's own (BossFigure.BLOW_SOUNDS).
const SOUNDS: Dictionary[StringName, StringName] = {COLLAPSE_BEHIND: &"collapse", KEYS_CROSS: &"keys"}
## The boiling water off «Выпад»'s strip: past its edge by this much more than a puddle's radius (m).
const SIDE_MARGIN := 0.3
## The chunks behind him: across her line, in steps of this many metres (the first on it).
const BEHIND_SPREAD := 1.8
const BEHIND_STEPS: Array[float] = [0.0, -1.0, 1.0, -2.0, 2.0]
## The knives' lines over the windup, as the Boss draws them (Boss._draw_windup).
const KNIFE_LINE := 8.0
const KNIFE_LINE_WIDTH := 0.12
const KEYS_LINE_WIDTH := 0.9

## The double begun, its throw not yet gone ({} none); its throw armed for the strike.
var pending: Dictionary = {}
var armed: bool = false
## The second keys' way (taken as the windup begins).
var _way: Vector3 = Vector3.ZERO
var _look: Telegraph


## A double of `boss`'s face the moment allows, not `last` when another may; {} none.
func pick(boss: Boss, last: StringName) -> Dictionary:
	var fit: Array[Dictionary] = []
	var distance := boss.distance_to_target()
	for one: Dictionary in DOUBLES.get(boss.persona, []):
		if bool(one.get("near", false)) and distance > boss.tune(&"boss/cleaner/sweep_radius") + boss.body_radius + boss.tune(&"boss/combo_step"):
			continue
		if bool(one.get("lunge", false)) and distance > boss.tune(&"boss/cook/lunge_len"):
			continue
		if bool(one.get("keys", false)) and not boss.keys_may(true):
			continue
		if bool(one.get("whistle", false)) and not boss.whistle_may():
			continue
		fit.append(one)
	var fresh := fit.filter(func(one: Dictionary) -> bool: return one["name"] != last)
	if not fresh.is_empty():
		fit.assign(fresh)
	return {} if fit.is_empty() else fit[boss.rng().randi() % fit.size()]


## `one` begun (BossCombos): its throw waits for its blow's windup.
func begin(one: Dictionary) -> void:
	pending = one if one.has("with") else {}
	armed = false


## Her windup of `blow` began: the throw now, or armed for the strike (its lines drawn).
func on_windup(boss: Boss, blow: StringName) -> void:
	if pending.is_empty() or blow != _blow(pending):
		return
	if pending["at"] == AT_WINDUP:
		_throw(boss, pending["with"])
		pending = {}
		return
	armed = true
	if pending["with"] == KEYS_CROSS:
		_way = boss.combos._second_keys(boss)


## Each frame of her windup: the throw's lines, red (it is about to strike).
func draw(boss: Boss) -> void:
	if not armed or pending.is_empty():
		return
	var look := _telegraph(boss)
	match StringName(pending["with"]):
		&"knives":
			var starts := PackedVector3Array()
			var ends := PackedVector3Array()
			for direction in boss._knife_directions():
				var start := boss.knife_start(direction)
				starts.append(start)
				ends.append(start + direction * KNIFE_LINE)
			look.show_lines(starts, ends, KNIFE_LINE_WIDTH, Telegraph.ALPHA_ZONE)
		KEYS_CROSS:
			var here := Enemy.flat(boss.global_position)
			look.show_line(here, here + _way * boss.tune(&"boss/concierge/keys_reach"), KEYS_LINE_WIDTH, Telegraph.ALPHA_ZONE)


## Her blow lands: its throw with it.
func on_strike(boss: Boss, blow: StringName) -> void:
	if not armed or pending.is_empty() or blow != _blow(pending):
		return
	var with: StringName = pending["with"]
	pending = {}
	armed = false
	clear_look()
	_throw(boss, with)


## Her windup over or cut off: the throw's lines gone.
func clear_look() -> void:
	if _look != null and is_instance_valid(_look):
		_look.clear()


## Her change (or a combo cut off): nothing pending.
func cut() -> void:
	pending = {}
	armed = false
	clear_look()


## The blow of `one` its throw goes with.
static func _blow(one: Dictionary) -> StringName:
	return StringName(one.get("blow", one["blows"][0]))


func _throw(boss: Boss, with: StringName) -> void:
	boss._figure._voice(SOUNDS.get(with, with), false)
	match with:
		&"knives":
			boss._throw_knives()
		&"boil":
			Boss.BOILING.throw(boss, _dodge_spots(boss))
		&"collapse":
			boss._collapse()
		COLLAPSE_BEHIND:
			boss._collapse()
			_behind(boss)
		&"whistle":
			if boss.whistle_may():
				boss._whistle()
				boss._figure.say(Strings.of(Boss.LINE_CALL))
		KEYS_CROSS:
			var keys := BossKeysThrow.new().setup(boss, boss.weapon_point(), _way, boss.tune(&"boss/concierge/keys_reach"),
				boss.tune(&"boss/concierge/keys_speed"), boss.tune(&"boss/concierge/keys_damage"))
			boss.get_parent().add_child(keys)


## «Выпад + кипяток»: where he dodges her strip - each side of it by him and past him on it.
func _dodge_spots(boss: Boss) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not boss.has_live_target():
		return out
	var hero := Enemy.flat(boss.target.global_position)
	var way := boss.direction_to_target()
	var side := way.cross(Vector3.UP)
	var radius := boss.tune(&"boss/cook/boil_puddle_radius")
	var off := boss.tune(&"boss/cook/lunge_width") * 0.5 + radius + SIDE_MARGIN
	for spot: Vector3 in [hero + side * off, hero - side * off, hero + way * off]:
		Boss.BOILING._add(boss, out, spot, radius)
	return out


## «Разгон + обвал за спиной»: the collapse's aimed chunks fall behind him on her line
## (where the floor is free; else under him as ever).
func _behind(boss: Boss) -> void:
	if not boss.has_live_target():
		return
	var way := boss.direction_to_target()
	var side := way.cross(Vector3.UP)
	var past := Enemy.flat(boss.target.global_position) + way * boss.tune(&"boss/cleaner/collapse_behind")
	var arena := boss.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	var k := 0
	for fall: Dictionary in boss._falls:
		if not bool(fall["aimed"]):
			continue
		var spot := past + side * BEHIND_SPREAD * BEHIND_STEPS[mini(k, BEHIND_STEPS.size() - 1)]
		k += 1
		if arena != null and arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), float(fall["radius"])):
				continue
		fall["at"] = spot
		fall["aimed"] = false


## The throw's own telegraph (the Boss's draws her blow): made once, hers.
func _telegraph(boss: Boss) -> Telegraph:
	if _look == null or not is_instance_valid(_look):
		_look = boss.make_telegraph()
		_look.name = "TelegraphDouble"
		_look.ring_width = Boss.RING_WIDTH
	return _look

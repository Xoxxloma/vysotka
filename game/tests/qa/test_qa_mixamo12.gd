## Acceptance, rules 8g.16 (task 12; the author's clips 1a05f02): the hero's blows on
## Mixamo's clips - a series of three (jab, cross, hook), a strong strike (an uppercut),
## a strike out of a dash; each a windup, a blow, a return; the clip's blow lands in the
## frame of the hit (its hit-stop and its sound) - the clip fitted to the game's time;
## its speed by the attack speed («Рефлекс Палова»). Punch_Combo_1 no more.
##
## The code (game-developer): MixamoClip, HeroLook.move_clip(move) -> ["mixamo/<move>",
## from, to], HeroLook.move_impact(move) (the clip's second of the blow), the look's
## AnimationPlayer. Until the code holds `class_name MixamoClip`, PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const MARKER := "class_name MixamoClip"
## The clip's second at the hit may be off the blow by this (one tick of the windup's
## playing, game-developer: about 0.1 s of the clip for the series).
const IMPACT_SLACK := 0.12

var _look: HeroLook
var _started: Array = []
var _at_hits: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, {&"creep/hp": 5000.0, &"creep/damage": 0.0, &"psychosis/bonus_max": 0.0}.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(3)
	_look = null
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			_look = node
			break
	_started = []
	_at_hits = []
	var anim := _player()
	if anim != null:
		anim.animation_started.connect(func(clip: StringName) -> void: _started.append(String(clip)))
	Events.enemy_hit.connect(_on_hit)


func _teardown() -> void:
	if Events.enemy_hit.is_connected(_on_hit):
		Events.enemy_hit.disconnect(_on_hit)
	await finish()


func _player() -> AnimationPlayer:
	if _look == null:
		return null
	var anim: Variant = _look.get(&"animation_player")
	if anim is AnimationPlayer:
		return anim
	var found := _look.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


## The clip and its second at the moment a blow of the hero lands, and how far ahead
## his fists are then.
func _on_hit(_enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or hit.source != player:
		return
	var anim := _player()
	if anim != null:
		_at_hits.append([String(anim.current_animation), anim.current_animation_position, _fist_reach()])


## His arm's length, m: shoulder to elbow to hand in the skeleton's rest; -1 with none.
func _arm_length() -> float:
	if _look == null or _look.get(&"model") == null:
		return -1.0
	var skeletons := (_look.get(&"model") as Node).find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return -1.0
	var skeleton := skeletons[0] as Skeleton3D
	var chain: Array[int] = []
	for name: String in ["mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand"]:
		chain.append(skeleton.find_bone(name))
	if chain.has(-1):
		return -1.0
	var length := 0.0
	for i in range(1, chain.size()):
		var a := skeleton.global_transform * skeleton.get_bone_global_rest(chain[i - 1]).origin
		var b := skeleton.global_transform * skeleton.get_bone_global_rest(chain[i]).origin
		length += a.distance_to(b)
	return length


## How far ahead (along his aim) of his chest his farther fist is now, m; -1 with no
## skeleton. The game's own reading of a clip's blow is not used: this is the pose.
func _fist_reach() -> float:
	if _look == null or _look.get(&"model") == null:
		return -1.0
	var skeletons := (_look.get(&"model") as Node).find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return -1.0
	var skeleton := skeletons[0] as Skeleton3D
	var chest := skeleton.find_bone("mixamorig_Spine2")
	if chest < 0:
		return -1.0
	# The suite aims him right (_setup).
	var ahead := Vector3.RIGHT
	var from := skeleton.global_transform * skeleton.get_bone_global_pose(chest).origin
	var best := -INF
	for hand: String in ["mixamorig_LeftHand", "mixamorig_RightHand"]:
		var bone := skeleton.find_bone(hand)
		if bone >= 0:
			var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
			best = maxf(best, (at - from).dot(ahead))
	return best


## 16: the series is jab, cross, hook on Mixamo's clips; each clip a windup, a blow and a
## return round its blow; the clip at its blow in the frame of the hit; no Punch_Combo_1.
func test_the_series_is_jab_cross_hook_their_blows_in_the_hit_frame() -> bool:
	if not awaits_text(MARKER, "rules 8g.16: the Mixamo series"):
		return true
	await _setup(12601)
	check(_look != null and _player() != null, "control: the hero's look and its player")
	var bag := spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	for i in 3:
		bag.global_position = HERO + Vector3(1.6, 0.0, 0.0)
		bag.clear_knockback()
		await tap(&"punch")
		await game_seconds(0.3)
	var moves: Array[String] = ["jab", "cross", "hook"]
	# The blows' clips (his stance, 8g.22, plays between them).
	var idle_value: Variant = _look.get(&"idle_animation") if _look != null else null
	var idle := String(idle_value) if idle_value != null else ""
	var series := _started.filter(func(c: String) -> bool: return c.begins_with("mixamo/") and c != idle)
	check_eq(series.slice(0, 3), ["mixamo/jab", "mixamo/cross", "mixamo/hook"] as Array, "§8g.16 the series: jab, cross, hook: %s" % [_started])
	check(not _started.any(func(c: String) -> bool: return c.contains("Punch_Combo")), "§8g.16 no Punch_Combo_1: %s" % [_started])
	check_eq(_at_hits.size(), 3, "control: three blows landed")
	for k in mini(_at_hits.size(), 3):
		var move := moves[k]
		var span: Array = _look.call(&"move_clip", StringName(move))
		var impact := float(_look.call(&"move_impact", StringName(move)))
		check(span.size() >= 3 and float(span[1]) < impact - 0.1 and float(span[2]) > impact + 0.1, "§8g.16 %s: a windup before the blow and a return after it: %s, blow %.2f" % [move, span, impact])
		check_eq(_at_hits[k][0], "mixamo/" + move, "§8g.16 the hit lands on the clip of the %s" % move)
		check_near(float(_at_hits[k][1]), impact, "§8g.16 the %s's blow in the frame of the hit (its hit-stop and sound)" % move, IMPACT_SLACK)
		# The pose itself (not the game's reading of the clip): at the hit his fist is out
		# ahead of his chest by 0.7 of his arm or more - a blow, not a windup or a return.
		var at_hit := float(_at_hits[k][2])
		var arm := _arm_length()
		check(at_hit > -1.0 and arm > 0.0, "control: his fist and arm read from the skeleton")
		if at_hit > -1.0 and arm > 0.0:
			check(at_hit >= arm * 0.7, "§8g.16 the %s: at the hit the fist out %.2f m ahead of the chest (arm %.2f m; 0.7 of it %.2f)" % [move, at_hit, arm, arm * 0.7])
	await _teardown()
	return true


## 16: the strong strike (an uppercut) and the strike out of a dash on their clips, their
## blows in the frame of the hit.
func test_the_strong_strike_and_the_dash_strike_on_their_clips() -> bool:
	if not awaits_text(MARKER, "rules 8g.16: the strike and the dash strike"):
		return true
	# The strong strike: the long hook by default, the uppercut with anim/strike_clip 1
	# (the lead's choice, game-developer: its own clip "mixamo/strike_uppercut").
	for row: Array in [["strike", {&"grab/enabled": 0.0}, "mixamo/strike"], ["strike", {&"grab/enabled": 0.0, &"anim/strike_clip": 1.0}, "mixamo/strike_uppercut"], ["dash_strike", {}, "mixamo/dash_strike"]]:
		var move: String = row[0]
		var clip: String = row[2]
		await _setup(12602, row[1])
		if move == "strike":
			spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0))
			await physics_frames(2)
			# Rules 8ya-b.7 (task 23): a charged strike plays its chamber's clip (cast_*); the
			# strike's own clip is the uncharged one's - the drum recharging.
			if drum.has_method(&"_start_cooldown"):
				drum.call(&"_start_cooldown", 60.0)
				await physics_frames(1)
			await tap(&"grab")
			await game_seconds(0.6)
		else:
			place_player(HERO - Vector3(3.5, 0.0, 0.0))
			spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
			await physics_frames(2)
			Input.action_press(&"dash")
			await physics_frames(2)
			Input.action_release(&"dash")
			await tap(&"punch")
			await game_seconds(0.8)
		check(_started.has(clip), "§8g.16 the %s on its Mixamo clip %s: %s" % [move, clip, _started])
		check(not _at_hits.is_empty(), "control: the %s landed" % move)
		if not _at_hits.is_empty():
			var impact := float(_look.call(&"move_impact", StringName(move)))
			check_eq(_at_hits[0][0], clip, "§8g.16 the %s's hit on its clip" % move)
			check_near(float(_at_hits[0][1]), impact, "§8g.16 the %s's blow in the frame of the hit" % move, IMPACT_SLACK * 1.5)
		await _teardown()
	return true


## 16: «Рефлекс Палова» (the series' interval / 1.2): a jab's clip runs its span 1.2
## times faster.
func test_the_reflex_plays_the_clips_faster() -> bool:
	if not awaits_text(MARKER, "rules 8g.16: the clips' speed"):
		return true
	var lengths: Array[float] = []
	for interval: float in [RULES[&"fists/interval"], RULES[&"fists/interval"] / 1.2]:
		await _setup(12603, {&"fists/interval": interval})
		var anim := _player()
		await tap(&"punch")
		var from := clock.now
		var span: Array = _look.call(&"move_clip", &"jab")
		var until := clock.now + 1.0
		while clock.now < until and anim != null and (anim.current_animation == "mixamo/jab" and anim.current_animation_position < float(span[2]) - 0.01):
			await physics_frames(1)
		lengths.append(clock.now - from)
		await _teardown()
	check(lengths[0] > 0.05, "control: the jab played: %.3f s" % lengths[0])
	check_near(lengths[0] / maxf(lengths[1], 0.001), 1.2, "§8g.16 the reflex (interval / 1.2): the jab's clip 1.2 times faster: %.3f vs %.3f s" % [lengths[0], lengths[1]], 0.12)
	return true

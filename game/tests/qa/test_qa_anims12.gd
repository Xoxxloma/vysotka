## Acceptance, rules 8g.22 (task 12, 987bd8a, 9688e25; the author's clips a5f1d67,
## 01fb992): the hero's and the boss's clips.
## The Triple-Faced: each persona her own walk (the cook heavy, the cleaner in short
## quick steps, the warden shuffling - and she stands as an old woman); the walk changes
## at the change's «reboot» (8g.17, 1.4 of 1.75 s), with the tool; the clip follows her
## pace (the boss's knobs).
## The hero: a springy boxing stance standing still; a light blow on him a layer on his
## body (his legs run on), a heavy one (a brute, the boss, a blast) his whole body;
## his death on a knee, from a heavy blow flung back.
##
## The code (game-developer): BossLook.walk_animation, idle_animation, set_persona();
## HeroLook idle_animation ("mixamo/idle"), current_action() ("mixamo/hurt_small",
## "mixamo/hurt_large", "mixamo/death_knee", "mixamo/death_flyback"), legs().weight,
## is_dead_look(). Until the code holds the markers, PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const BOSS_MARKER := "func set_persona("
const HERO_MARKER := "const HURT_SMALL := &\"hurt_small\""
const PERSONAS: Array[StringName] = [&"cook", &"cleaner", &"concierge"]


func _hero_look() -> HeroLook:
	for node in player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null


func _anim_of(look: Node) -> AnimationPlayer:
	var anim: Variant = look.get(&"animation_player")
	if anim is AnimationPlayer:
		return anim
	var found := look.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


## A clip's motion in a few numbers: its length, its tracks, and its first rotation
## track's turn halfway through.
static func _motion_sign(clip: Animation) -> String:
	if clip == null:
		return "none"
	var turn := Quaternion.IDENTITY
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D and clip.track_get_key_count(t) > 1:
			turn = clip.rotation_track_interpolate(t, clip.length * 0.5)
			break
	return "%.3f/%d/%.3f,%.3f,%.3f" % [clip.length, clip.get_track_count(), turn.x, turn.y, turn.z]


## The Triple-Faced: her walk per persona, the warden's stance, the change at the reboot.
func test_each_persona_walks_her_own_walk_changed_at_the_reboot() -> bool:
	if not awaits_text(BOSS_MARKER, "rules 8g.22: the personas' walks"):
		return true
	await start_main(12701, {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 3.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(6.0, 0.0, 0.0)
	waves.add_child(boss)
	waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	var look: Node = null
	for node in boss.find_children("*", "", true, false):
		if node is BossLook:
			look = node
			break
	check(look != null, "control: her look")
	if look == null:
		await finish()
		return true
	var walks: Dictionary = {}
	var idles: Dictionary = {}
	walks[String(boss.get(&"persona"))] = String(look.get(&"walk_animation"))
	idles[String(boss.get(&"persona"))] = String(look.get(&"idle_animation"))
	# Two switches (cook -> cleaner -> concierge): the walk before 1.4 s of the switch the
	# old persona's, from it on the new one's.
	for n in 2:
		until = clock.now + 6.0
		while clock.now < until and not bool(boss.call(&"is_glitching")):
			await physics_frames(1)
		var from := clock.now
		var before := String(look.get(&"walk_animation"))
		var changed_at := -1.0
		while clock.now < from + 3.0 and bool(boss.call(&"is_glitching")):
			await physics_frames(1)
			if changed_at < 0.0 and String(look.get(&"walk_animation")) != before:
				changed_at = clock.now - from
		await physics_frames(3)
		check_near(changed_at, 1.4, "§8g.22 the walk changes at the reboot (1.4 of 1.75 s): %.2f" % changed_at, 3.0 * TICK)
		walks[String(boss.get(&"persona"))] = String(look.get(&"walk_animation"))
		idles[String(boss.get(&"persona"))] = String(look.get(&"idle_animation"))
	check_eq(walks.size(), 3, "control: three personas walked: %s" % [walks])
	var clips: Array = walks.values()
	check(clips.all(func(c: String) -> bool: return c.begins_with("mixamo/")), "§8g.22 the walks are the author's Mixamo clips: %s" % [walks])
	check(clips[0] != clips[1] and clips[1] != clips[2] and clips[0] != clips[2], "§8g.22 each persona her own walk: %s" % [walks])
	# Her own walk by what it is, not by its name: three clips of different motion.
	var anim := _anim_of(look)
	if anim != null:
		var signs: Array[String] = []
		for clip: String in clips:
			signs.append(_motion_sign(anim.get_animation(clip)) if anim.has_animation(clip) else "none")
		check(signs[0] != signs[1] and signs[1] != signs[2] and signs[0] != signs[2], "§8g.22 three different walks, not one under three names: %s" % [signs])
	check(String(idles.get("concierge", "")).begins_with("mixamo/"), "§8g.22 the warden stands as an old woman (her own stance): %s" % [idles])
	await finish()
	return true


## The hero's springy boxing stance standing still.
func test_the_hero_stands_in_a_boxing_stance() -> bool:
	if not awaits_text(HERO_MARKER, "rules 8g.22: the hero's stance"):
		return true
	await start_main(12702)
	no_hit_stop()
	await stage()
	place_player(HERO)
	await game_seconds(0.6)
	var look := _hero_look()
	var anim := _anim_of(look) if look != null else null
	check(anim != null, "control: the hero's player")
	if anim != null:
		check(String(look.get(&"idle_animation")).begins_with("mixamo/"), "§8g.22 the hero has a stance of his own: %s" % look.get(&"idle_animation"))
		check_eq(String(anim.assigned_animation), String(look.get(&"idle_animation")), "§8g.22 standing still, he plays his stance")
		check(anim.is_playing(), "§8g.22 the stance plays (springs), not a still pose")
	await finish()
	return true


## A light blow while he runs: a layer on his body, the legs run on; a heavy one (a
## brute's) his whole body.
func test_a_light_blow_on_his_body_a_heavy_one_his_whole_body() -> bool:
	if not awaits_text(HERO_MARKER, "rules 8g.22: the hero's hurt"):
		return true
	await start_main(12703, {&"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	place_player(Vector3(-8.0, 0.0, 2.0))
	var look := _hero_look()
	var creep := spawn(&"creep", Vector3(8.0, 0.0, 6.0))
	var brute := spawn(&"brute", Vector3(8.0, 0.0, -6.0))
	hold(&"move_right")
	await game_seconds(0.4)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, creep))
	await physics_frames(3)
	check_eq(String(look.call(&"current_action")), "mixamo/hurt_small", "§8g.22 a light blow: its clip on the body")
	var legs: Node = look.call(&"legs")
	# The legs run on: the thigh swings as in a run while the light blow's clip plays
	# (sampled as test_qa_punch12 does: the legs' layer posed, the thigh read).
	var rots: Array[Quaternion] = []
	for k in 8:
		if legs != null:
			legs.call(&"_process_modification")
			var skeleton := (legs as SkeletonModifier3D).get_skeleton()
			var bone := skeleton.find_bone("mixamorig_LeftUpLeg") if skeleton != null else -1
			if bone >= 0:
				rots.append(skeleton.get_bone_pose_rotation(bone))
		await physics_frames(3)
	var swing := 0.0
	for a in rots:
		for b in rots:
			swing = maxf(swing, rad_to_deg(a.angle_to(b)))
	check(swing >= 15.0, "§8g.22 a light blow while running: the legs run on, the thigh swings %.0f°" % swing)
	await game_seconds(0.6)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_MELEE, brute))
	await game_seconds(0.15)
	check_eq(String(look.call(&"current_action")), "mixamo/hurt_large", "§8g.22 a heavy blow (a brute's): its clip")
	check(legs != null and float(legs.get(&"weight")) <= 0.2, "§8g.22 a heavy blow: his whole body, the legs too (%.2f)" % (float(legs.get(&"weight")) if legs != null else -1.0))
	release(&"move_right")
	await finish()
	return true


## His death: on a knee from a light blow, flung back from a heavy one; the last pose held.
func test_his_death_on_a_knee_or_flung_back() -> bool:
	if not awaits_text(HERO_MARKER, "rules 8g.22: the hero's death"):
		return true
	for row: Array in [[&"creep", 8.0, "mixamo/death_knee"], [&"brute", 25.0, "mixamo/death_flyback"]]:
		await start_main(12704, {&"player/max_hp": 20.0})
		no_hit_stop()
		await stage()
		place_player(HERO)
		var look := _hero_look()
		var by := spawn(row[0], Vector3(8.0, 0.0, 6.0))
		await physics_frames(2)
		player.health.apply_hit(HitInfo.make(player.health.hp + 1.0, HitInfo.KIND_MELEE, by))
		await game_seconds(2.5)
		check_eq(String(look.call(&"current_action")), row[2], "§8g.22 killed by a %s: %s" % [row[0], row[2]])
		check(bool(look.call(&"is_dead_look")), "§8g.22 the last pose of his death held")
		await finish()
	return true

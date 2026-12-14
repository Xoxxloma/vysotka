## Task 59 polish (rules §8яц.6; the lead: «Выпад» had no clip of its own - the
## cleaner's run played - and sounded as the ladle's series, `cook_ladle`). The look and
## the sounds of the cook's «Выпад» and of the ladle's yank, from the files there are:
## - «Выпад» plays a clip of its own (BossLook.LUNGE_CLIP), not the cleaner's run (her
##   charge keeps it): drawn back over its windup, the ladle's hand thrust out before
##   her in the flight, the blow held as she lands;
## - it sounds a whoosh as she flies (`cook_lunge`) and a ram on whom she hits
##   (`cook_lunge_hit`); the yank its own (`cook_yank`); neither the ladle's series' sound;
## - each of the three has its files and a level.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const ENEMY_SFX := preload("res://audio/enemy_sfx.gd")
const LEVELS := preload("res://audio/sfx_levels.gd")
const SOURCE := &"test_cook_lunge_look59"
const FRAME := 1.0 / 60.0
const SOUNDS: Array[StringName] = [&"cook_lunge", &"cook_lunge_hit", &"cook_yank"]

var _arena: Arena
var _player: Player
var _heard: Array[StringName] = []


func _begin(at: Vector3, hero: Vector3) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = at
	add_node(boss)
	_heard.clear()
	Events.sfx.connect(_on_sfx)
	boss.become(Boss.COOK)
	boss.own_moves = false
	return boss


func _on_sfx(id: StringName, _at: Vector3) -> void:
	_heard.append(id)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.sfx.is_connected(_on_sfx):
		Events.sfx.disconnect(_on_sfx)
	super()


## How far the ladle's hand (her right) is out before her chest at `second` of `clip`.
func _reach(look: BossLook, clip: Animation, second: float) -> float:
	var pose := MixamoClip.pose_at(clip, look.skeleton, second)
	var chest := look.skeleton.find_bone("mixamorig_Spine2")
	var hand := look.skeleton.find_bone("mixamorig_RightHand")
	var front := MixamoClip.frame_of(look.skeleton) * Vector3.BACK
	return ((pose[hand] as Transform3D).origin - (pose[chest] as Transform3D).origin).dot(front)


func test_the_lunge_plays_its_own_clip_drawn_thrust_held() -> bool:
	var boss := await _begin(Vector3(-3.0, 0.0, 0.0), Vector3(2.0, 0.0, 0.0))
	var look := boss.look as BossLook
	check(look != null and look.has_model(), "her figure")
	if look == null or not look.has_model():
		return true
	check(look.animation_player.has_animation(BossLook.LUNGE_CLIP), "«Выпад»'s clip on her model")
	check(Boss.CLIPS[Boss.LUNGE] != Boss.CLIPS[Boss.CHARGE], "«Выпад» no more the cleaner's run: %s" % Boss.CLIPS[Boss.LUNGE])
	var hero := _player.global_position
	boss.perform(Boss.LUNGE)
	var during: Array[StringName] = []
	var drawn := -1.0
	var waited := 0.0
	while boss.state == Boss.State.WINDUP and waited < 2.0:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = hero
		_player.health.heal(1000.0)
		during.append(look.animation_player.assigned_animation)
		drawn = look.animation_player.current_animation_position
	check(during.all(func(clip: StringName) -> bool: return clip == StringName(BossLook.LUNGE_CLIP)), "its windup on its own clip: %s" % [during.slice(0, 3)])
	var blow := look.lunge_blow()
	check(blow > 0.1, "its blow found: %.2f s" % blow)
	check_near(drawn, blow * BossLook.LUNGE_DRAW, "its windup draws it back to LUNGE_DRAW of its blow", 0.05)
	var clip := look.animation_player.get_animation(BossLook.LUNGE_CLIP)
	var thrust := _reach(look, clip, blow) - _reach(look, clip, blow * BossLook.LUNGE_DRAW)
	check(thrust > 0.15, "the ladle's hand thrust out before her from its draw to its blow: %.2f m" % thrust)
	waited = 0.0
	while boss.state == Boss.State.LUNGE and waited < 1.0:
		await physics_frames(1)
		waited += FRAME
	check(boss.state == Boss.State.RECOVERY, "she landed: %s" % boss.state)
	await physics_frames(3)
	check(look.animation_player.assigned_animation == StringName(BossLook.LUNGE_CLIP), "landed, still its clip")
	check_near(look.animation_player.current_animation_position, blow, "its blow held as she lands", 0.04)
	var cleaner_run := Boss.CLIPS[Boss.CHARGE]
	check(cleaner_run.contains("Standard_Forward_Charge"), "the cleaner's charge keeps her run: %s" % cleaner_run)
	return true


func test_the_lunge_and_the_yank_sound_their_own() -> bool:
	var boss := await _begin(Vector3(-3.0, 0.0, 0.0), Vector3(2.0, 0.0, 0.0))
	var hero := _player.global_position
	boss.perform(Boss.LUNGE)
	var waited := 0.0
	while boss.state == Boss.State.WINDUP and waited < 2.0:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = hero
	waited = 0.0
	while boss.state == Boss.State.LUNGE and waited < 1.0:
		await physics_frames(1)
		waited += FRAME
		_player.health.heal(1000.0)
	check(_heard.has(&"cook_lunge"), "«Выпад»: a whoosh as she flies: %s" % [_heard])
	check(_heard.has(&"cook_lunge_hit"), "«Выпад»: a ram on whom she hits")
	check(not _heard.has(&"cook_ladle"), "«Выпад» no more the ladle's series' sound")
	await physics_frames(int(boss.tune(&"boss/cook/lunge_open") / FRAME) + 10)
	_heard.clear()
	boss.global_position = Vector3(0.0, 0.0, -2.0)
	var front := Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = front
	boss.perform(Boss.SLAM)
	waited = 0.0
	while waited < boss.tune(&"boss/cook/slam_windup") + boss.tune(&"boss/cook/yank_at") + boss.tune(&"boss/cook/yank_windup") + 0.3:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = front
		_player.health.heal(1000.0)
	check(_heard.has(&"cook_yank"), "the yank: its own sound: %s" % [_heard])
	check(not _heard.has(&"cook_ladle"), "the yank no more the ladle's series' sound")
	return true


func test_the_three_sounds_have_files_and_levels() -> bool:
	for id in SOUNDS:
		check(ENEMY_SFX.SOUNDS.has(id), "`%s` among the enemies' sounds" % id)
		if not ENEMY_SFX.SOUNDS.has(id):
			continue
		var row: Array = ENEMY_SFX.SOUNDS[id]
		var stem: String = row[4] if not String(row[4]).is_empty() else String(id)
		for n in int(row[0]):
			var path := "res://audio/sfx/enemies/%s_%02d.wav" % [stem, n + 1]
			check(ResourceLoader.exists(path), "`%s`: its file %s" % [id, path])
		check(LEVELS.LEVELS.has(id), "`%s`: its level (levels.py)" % id)
	return true

extends TestCase
## The clips and poses of the characters follow their states (D-037, piece 2):
## the creep's windup, lunge, stun, flight and grip; the brute's crouch and slam,
## its piston and the jam, made in code (no Elbow_Strike); the hero's punches,
## dash, grab and throw; corpses that play their death and sink.

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const TARGET_HP := 1000.0


## Stand-in for the player: a body with Health and a Hurtbox, the enemies' target.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		add_child(_capsule())
		health = Health.new()
		health.name = "Health"
		health.max_hp = TARGET_HP
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		hurtbox.add_child(_capsule())
		add_child(hurtbox)

	func _capsule() -> CollisionShape3D:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		return collider


var _world: Node3D


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	Input.action_release(&"dash")
	super.cleanup()


func _target(at: Vector3) -> TargetStub:
	var stub := TargetStub.new()
	stub.position = at
	_world.add_child(stub)
	return stub


func _spawn(scene: PackedScene, at: Vector3, target: Node3D, elite: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	if elite:
		enemy.make_elite()
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _look(character: Node) -> CharacterVisual:
	var look := character.get_node_or_null(^"Visual/Look") as CharacterVisual
	return look if look != null else character.get_node_or_null(^"Look") as CharacterVisual


func _wait(condition: Callable, frames_max: int) -> bool:
	for i in frames_max:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


## Where the playing clip is, in its own seconds.
func _at(look: CharacterVisual) -> float:
	return look.animation_player.current_animation_position


func test_the_creep_winds_up_thrusts_and_comes_back() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, -1.6))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	var look := _look(creep) as CreepLook
	check(look != null, "the creep's look is a CreepLook")
	check(await _wait(func() -> bool: return creep.state == Creep.State.WINDUP, 30), "the creep winds up")
	await physics_frames(3)
	# §8г.22: the author's attack_horizontal when it is there, else Thrust_Slash.
	var swing := look.swing_clip if not look.swing_clip.is_empty() else CreepLook.ATTACK
	var windup_end := look.swing_blow * CreepLook.WINDUP_SHARE if not look.swing_clip.is_empty() else CreepLook.WINDUP_END
	var lunge_end := look.swing_blow + CreepLook.BLOW_AFTER if not look.swing_clip.is_empty() else CreepLook.LUNGE_END
	check_eq(look.current_action(), swing, "the windup is its swing")
	var windup_at := _at(look)
	check(windup_at > 0.0 and windup_at < windup_end, "its first part, the blade drawn back: %.2f" % windup_at)
	check(await _wait(func() -> bool: return creep.state == Creep.State.LUNGE, 40), "the creep lunges")
	await physics_frames(2)
	var lunge_at := _at(look)
	check(lunge_at > windup_end + 0.02 and lunge_at <= lunge_end, "the lunge is the thrust, playing: %.2f" % lunge_at)
	check(await _wait(func() -> bool: return creep.state == Creep.State.RECOVERY, 40), "then it rests")
	await physics_frames(2)
	check(_at(look) >= CreepLook.LUNGE_END, "the way back after the thrust: %.2f" % _at(look))
	return true


## Task 81.5: knocked down (a hard push with its stun) it falls, lies and gets up; a
## stun alone - it stands and sways (test_stun_sway81).
func test_a_knocked_down_creep_falls_and_gets_up() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null) as Creep
	await physics_frames(2)
	var look := _look(creep)
	creep.apply_knockback(Vector3(8.0, 0.0, 0.0))
	creep.stun(0.6)
	await physics_frames(2)
	check_eq(look.current_action(), CreepLook.HIT, "knocked down: falls (BeHit_FlyUp)")
	check(_at(look) >= CreepLook.FALL_FROM, "from where it falls, not the flight up: %.2f" % _at(look))
	await seconds(0.45)
	check_eq(look.current_action(), CreepLook.HIT, "it lies while the stun lasts")
	await seconds(0.3)
	check_eq(look.current_action(), "", "and is up when the stun is over")
	return true


func test_held_and_thrown_creep() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	player.set_aim_override(Vector3.FORWARD)
	var creep := _spawn(CREEP_SCENE, Vector3(0.0, 0.0, -1.2), null) as Creep
	await physics_frames(3)
	var grab := player.get_node(^"WeaponMount/Grab") as Grab
	var hero := _look(player) as HeroLook
	var look := _look(creep)
	check(grab.try_grab(), "the hero grabs the creep")
	# The held poses blend in first (CharacterVisual.hold_pose), then stand still.
	await seconds(CharacterVisual.BLEND_SEC + 0.05)
	check_eq(look.current_action(), CreepLook.HIT, "held: it hangs limp")
	check(not look.animation_player.is_playing(), "a still pose")
	check_eq(hero.current_action(), HeroLook.PUNCH, "the hero holds it out")
	check_near(hero.animation_player.current_animation_position, HeroLook.ARM_OUT_AT, "a frame with the arm out", 0.02)
	check(not hero.animation_player.is_playing(), "held still")
	grab.press()
	check(await _wait(func() -> bool: return creep.is_thrown(), 10), "the throw")
	await physics_frames(2)
	check(look.animation_player.is_playing() and look.current_action() == CreepLook.HIT, "thrown: it flies")
	check(hero.current_action() == HeroLook.PUNCH and hero.animation_player.current_animation_position >= HeroLook.THROW.x, "the hero shoves it away")
	return true


## Task 68.6 (the author chose «об пол»; rules «Громила задания 60.9», p. 2): the
## circle is its clip, not the code's crouch - arms up through the windup, fists and
## piston into the floor at the blow (brute_circle_clip.gd's BLOW), up again in the
## pause, its model unbent all along; Elbow_Strike is never played.
func test_the_brute_slams_the_floor_on_its_clip_without_elbow_strike() -> bool:
	_slam_close()
	_begin()
	var target := _target(Vector3(0.0, 0.0, -2.0))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	var look := _look(brute) as BruteLook
	check(look != null, "the brute's look is a BruteLook")
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var mix := preload("res://art/brute_circle_clip.gd")
	var clips: Dictionary[String, bool] = {}
	check(await _wait(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 30), "the circle is wound up")
	await seconds(0.4)
	clips[look.current_animation()] = true
	check_eq(look.current_action(), look.circle_clip, "the windup plays the circle's clip")
	check(look.animation_player.current_animation_position < mix.BLOW, "before its blow")
	check(look.pose.distance_to(BruteLook.NEUTRAL) < 0.05, "no code crouch over it: %s" % str(look.pose))
	check(await _wait(func() -> bool: return brute.state == Brute.State.RECOVERY, 30), "the slam")
	await physics_frames(3)
	clips[look.current_animation()] = true
	check_eq(look.current_action(), look.circle_clip, "the pause plays the rest of it")
	check(look.animation_player.current_animation_position >= mix.BLOW, "past its blow: %.2f" % look.animation_player.current_animation_position)
	check(look.pose.distance_to(BruteLook.NEUTRAL) < 0.05, "its model unbent: %s" % str(look.pose))
	await seconds(1.0)
	clips[look.current_animation()] = true
	check(look.current_action() != look.circle_clip, "and is up again")
	check(not clips.has("Elbow_Strike"), "Elbow_Strike is never played: %s" % str(clips.keys()))
	return true


## Task 60.9 with 60.11 (the author picked «4», the mix): «Наскок» plays the
## author's clip - its windup over `brute/leap_windup`, its jump over
## `brute/leap_sec` to the piston's blow, its open stand over the recovery - with
## none of the code's poses; then he is back on his stance.
func test_the_brute_leaps_on_the_author_s_clip_and_stands_again() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, -5.0))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	var look := _look(brute) as BruteLook
	if look == null or not look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	check(look.animation_player.has_animation(look.leap_clip), "60.11: the leap's clip on him: «%s»" % look.leap_clip)
	var mix := preload("res://art/brute_leap_clip.gd")
	check(await _wait(func() -> bool: return brute.state == Brute.State.LEAP_WINDUP, 30), "«Наскок» is wound up")
	await seconds(0.3)
	check_eq(look.current_action(), look.leap_clip, "the windup plays the clip")
	check_eq(look.mode, BruteLook.Mode.LEAP, "no code pose over it")
	check(look.pose.distance_to(BruteLook.NEUTRAL) < 0.05, "its model unbent: %s" % look.pose)
	var at := look.animation_player.current_animation_position
	check(at > 0.15 and at < mix.WINDUP_END, "half the windup in, the clip's crouch on the way to its takeoff: %.2f of %.2f" % [at, mix.WINDUP_END])
	check(look.steam() == null or look.steam().emitting, "the piston hisses through it")
	check(await _wait(func() -> bool: return brute.state == Brute.State.LEAP, 30), "the jump")
	await physics_frames(2)
	at = look.animation_player.current_animation_position
	check(at >= mix.WINDUP_END - 0.01 and at <= mix.LAND, "the jump plays the flight: %.2f" % at)
	check(await _wait(func() -> bool: return brute.state == Brute.State.JAMMED, 30), "the blow")
	await seconds(0.2)
	check_eq(look.current_action(), look.leap_clip, "open after the blow: still the clip")
	check_eq(look.mode, BruteLook.Mode.LEAP, "not the piston's jammed pose")
	at = look.animation_player.current_animation_position
	check(at >= mix.LAND and at < mix.END, "its open stand: %.2f" % at)
	check(await _wait(func() -> bool: return brute.state != Brute.State.JAMMED, 120), "it stands open its 0.8 s")
	await seconds(0.3)
	check(look.current_action().is_empty(), "then back to its stance: «%s»" % look.current_action())
	check_eq(look.mode, BruteLook.Mode.MOVE, "and its look's movement")
	return true


## D-040: it hunches and trembles through the charge's windup, runs leaning hard
## into it, and sags when it meets a wall.
func test_the_brute_hunches_runs_leaning_and_sags_at_the_wall() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, -9.0))
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 3.0, 0.4)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, -10.0)  # Task 60.1: within its 10 m run.
	_world.add_child(wall)
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	var look := _look(brute) as BruteLook
	check(await _wait(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 30), "the charge is wound up")
	await seconds(0.75)  # Task 60.1: past its aim's 0.7 s.
	check_eq(look.mode, BruteLook.Mode.CHARGE_WINDUP, "the look hunches")
	check(look.pose.x < 0.85 and look.pose.y > 0.35, "low and leaning in: %s" % look.pose)
	var first := look.pose.x
	await physics_frames(3)
	check(absf(look.pose.x - first) > 0.001, "and trembles while it hisses")
	target.global_position = Vector3(5.0, 0.0, -9.0)
	check(await _wait(func() -> bool: return brute.state == Brute.State.CHARGE, 30), "the run")
	await seconds(0.2)
	check_eq(look.mode, BruteLook.Mode.CHARGE, "the look runs")
	check(look.pose.y > 0.4, "leaning hard into it: %s" % look.pose)
	check(await _wait(func() -> bool: return brute.is_stunned(), 90), "the wall")
	await seconds(0.4)
	check_eq(look.mode, BruteLook.Mode.STUN, "stunned at the wall")
	return true


## D-040: its own struck by a charge flash white, longer than a punch's flash.
func test_a_creep_struck_by_a_charge_flashes_white() -> bool:
	_begin()
	# Task 60.2: its own struck only with brute/friendly_fire on; task 110: and enemy/friendly_fire.
	Tuning.add_modifier(SLAM_SOURCE, &"brute/friendly_fire", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SLAM_SOURCE, &"enemy/friendly_fire", Tuning.Op.SET, 1.0)
	var target := _target(Vector3(0.0, 0.0, -10.0))
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, target) as Brute
	var creep := _spawn(CREEP_SCENE, Vector3(0.3, 0.0, -4.0), null) as Creep
	var look := _look(creep)
	check(await _wait(func() -> bool: return brute.state == Brute.State.CHARGE, 90), "the run")
	creep.global_position = Vector3(0.3, 0.0, -4.0)
	check(await _wait(func() -> bool: return creep.health.hp < creep.health.max_hp, 40), "the creep is struck")
	await seconds(0.2)
	var overlay: Material = null
	var meshes := look.model.find_children("*", "MeshInstance3D", true, false)
	if not meshes.is_empty():
		overlay = (meshes[0] as MeshInstance3D).material_overlay
	check(overlay is StandardMaterial3D, "0.2 s after the blow it still wears a flash")
	if overlay is StandardMaterial3D:
		var color := (overlay as StandardMaterial3D).albedo_color
		check(Color(color, 1.0).is_equal_approx(Color(Palette.WHITE, 1.0)), "a white one: %s" % color)
	return true


func test_an_elite_on_a_model_loses_the_bar() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null, true)
	await physics_frames(3)
	var bar := creep.get_node_or_null(^"Visual/Augmentation") as Node3D
	check(bar != null, "the elite has its bar (the capsule's mark)")
	if bar != null:
		check(not bar.visible, "with the model the bar is hidden: gold spot, size, caption")
	return true


func test_a_dead_creep_leaves_a_corpse_that_sinks() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3(1.0, 0.0, 0.0), null) as Creep
	await physics_frames(2)
	creep.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	check(not is_instance_valid(creep), "the creep is gone")
	var corpse := _world.get_node_or_null(^"Corpse") as Node3D
	check(corpse != null, "its body stays as a corpse")
	if corpse == null:
		return true
	check(corpse.global_position.distance_to(Vector3(1.0, 0.0, 0.0)) < 0.1, "where it died")
	check(corpse.is_in_group(CharacterVisual.CORPSES_GROUP), "known as a corpse")
	check(corpse.find_children("*", "CollisionObject3D", true, false).is_empty(), "a corpse is no body: nothing collides")
	var player := corpse.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	check_eq(String(player.current_animation), "BeHit_FlyUp", "it plays its death")
	await seconds(1.5)
	check(is_instance_valid(corpse) and corpse.position.y > -0.05, "lies a moment")
	await seconds(1.0)
	check(not is_instance_valid(corpse), "then sinks and is gone")
	return true


func test_no_corpse_down_the_shaft() -> bool:
	_begin()
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null) as Creep
	await physics_frames(2)
	creep.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, Enemy.SHAFT_TAG))
	await physics_frames(2)
	check(_world.get_node_or_null(^"Corpse") == null, "a fall down the shaft leaves nothing")
	return true


func test_the_brute_dies_on_its_dead_clip() -> bool:
	_begin()
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, null)
	await physics_frames(2)
	brute.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	await physics_frames(2)
	var corpse := _world.get_node_or_null(^"Corpse") as Node3D
	check(corpse != null, "the brute leaves a corpse")
	if corpse != null:
		var player := corpse.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		check_eq(String(player.current_animation), "Dead", "on the Dead clip")
	return true


func test_the_hero_punches_through_its_combo() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	player.set_aim_override(Vector3.RIGHT)
	await physics_frames(2)
	var fists := player.get_node(^"WeaponMount/Fists") as Fists
	var look := _look(player) as HeroLook
	check(look != null, "the hero's look is a HeroLook")
	var seen: Array[float] = []
	for step in 3:
		check(await _wait(func() -> bool: return fists.try_swing(), 60), "punch %d" % (step + 1))
		await physics_frames(1)
		# Rules §8г.16: each blow of the series its own clip (the author's jab,
		# cross and hook, or its part of Punch_Combo_1 without them).
		var clip: Array = look.move_clip(HeroLook.SERIES_MOVES[step])
		check_eq(look.current_action(), clip[0], "punch %d plays its clip" % (step + 1))
		var at := _at(look)
		seen.append(at)
		var to: float = clip[2] if float(clip[2]) >= 0.0 else look.animation_player.get_animation(clip[0]).length
		check(at >= float(clip[1]) - 0.01 and at <= to, "punch %d is its own part: %.2f" % [step + 1, at])
	check_near(look.rotation.y, atan2(-1.0, 0.0), "punching, it faces where it aims", 0.01)
	return true


## Rules §8г.12-13 (task 12; was a roll): one pose of the run leaning forward,
## the silhouette crumbles in teal noise, he is unseen all the dash, teal
## afterimages and a line on his way fade in 0.3 s, a teal flash where he appears.
func test_the_hero_vanishes_on_a_dash() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	await physics_frames(2)
	var look := _look(player) as HeroLook
	var vanish := look.dash_vanish()
	var arrow := player.get_node(^"AimPivot/FloorArrow") as Node3D
	var played: Array[String] = []
	look.animation_player.animation_started.connect(func(clip: StringName) -> void: played.append(String(clip)))
	check(player.dash_toward(Vector3.RIGHT), "the dash")
	await physics_frames(1)
	await frames(1)
	check(look.is_vanished(), "§8г.13 vanished from the dash's start")
	check_eq(look.current_action(), look.run_animation, "§8г.12 one pose of the run")
	check_near(look.model.rotation.x, DashVanish.LEAN, "§8г.12 leaning forward")
	var noise := look.body_meshes()[0].material_override as ShaderMaterial
	check(noise != null and noise.shader.code.contains("discard"), "§8г.12 the silhouette crumbles in noise")
	check_eq(noise.get_shader_parameter(&"color") if noise != null else null, Palette.HERO, "§8г.12 teal noise")
	await seconds(DashVanish.SCATTER_SEC + 0.03)
	check(player.is_dashing(), "the dash goes on")
	check(look.is_vanished() and not look.model.visible, "§8г.12 unseen on the way")
	check(not look.spot.visible and not arrow.visible, "his spot and his arrow too")
	check(look.ring() != null and not look.ring().visible, "§8яд.5г his ring too")
	check(vanish.shown_ghosts().size() >= 1, "§8г.12 an afterimage left")
	check(vanish.line_node().visible, "§8г.12 a line on the way")
	for i in 30:
		await physics_frames(1)
		if not player.is_dashing():
			break
	await frames(1)
	check(not look.is_vanished() and look.model.visible, "§8г.13 seen again at the dash's end")
	# §8яд.5г (task 25): his ring back under him; the soft spot stays hidden.
	check(look.ring() != null and look.ring().visible and arrow.visible, "§8яд.5г his ring and his arrow back")
	check(not look.spot.visible, "§8яд.5г the soft spot not back")
	check(vanish.flash_node().visible, "§8г.12 a flash where he appears")
	var ghosts := vanish.shown_ghosts()
	check_eq(ghosts.size(), DashVanish.GHOSTS.size(), "§8г.12 three afterimages on the way")
	var xs: Array[float] = []
	for ghost in ghosts:
		xs.append(ghost.global_position.x)
		var mesh := ghost.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var material := mesh.material_override as ShaderMaterial
		check_eq(material.get_shader_parameter(&"color"), Palette.HERO, "§8г.12 a teal afterimage")
	xs.sort()
	check(xs.size() == 3 and xs[2] - xs[0] > 1.5, "spread along the way: %s" % [xs])
	check_near(look.model.rotation.x, 0.0, "upright again")
	await seconds(DashVanish.GHOST_FADE_SEC + 0.1)
	check_eq(vanish.shown_ghosts().size(), 0, "§8г.12 the afterimages faded in 0.3 s")
	check(not vanish.line_node().visible, "the line too")
	check(look.body_meshes()[0].material_override == null, "the noise gone off him")
	check_eq(look.current_action(), "", "and the movement plays")
	check(not played.has("Roll_Dodge_1") and not played.has("Roll_Dodge_3"), "§8г.12 no roll: %s" % [played])
	return true


## The brute's slam round itself is off since task 4 (`brute/slam_close` 0):
## the tests of it switch it on for themselves.
const SLAM_SOURCE := &"legacy_slam"


func _slam_close() -> void:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)


## The critic's review of the run 1: the brute grabbed the hero with its arms
## still. They rise through the grab's windup, stay up through the hold, and come
## down with the throw in BruteLook.ARMS_DOWN_SEC; raised, each upper arm points
## forward and up from its shoulder (ArmsRaise over the animation).
func test_the_brute_raises_its_arms_for_the_grab() -> bool:
	_begin()
	var brute := _spawn(BRUTE_SCENE, Vector3.ZERO, null) as Brute
	await physics_frames(3)
	var look := _look(brute) as BruteLook
	check(look != null and look.has_model() and look.arms_raise() != null, "control: the brute's model with its arms' modifier")
	if look == null or look.arms_raise() == null:
		return true
	if not look.grab_clip.is_empty():
		# §8г.22: the author's grab_slam raises them (test_brute_grab): the modifier rests.
		look.set_process(false)
		brute.set_physics_process(false)
		brute.state = Brute.State.GRAB_HOLD
		look.call(&"_raise_arms", brute, 0.0)
		check(is_zero_approx(look.arms) and is_zero_approx(look.arms_raise().amount), "§8г.22 with the clip the arms are its, ArmsRaise at rest")
		return true
	look.set_process(false)
	brute.set_physics_process(false)
	brute.state = Brute.State.GRAB_WINDUP
	brute.set(&"_state_left", brute.tune(&"brute/grab_windup") * 0.5)
	look.call(&"_raise_arms", brute, 0.0)
	check_near(look.arms, 0.5, "half the windup: the arms half up", 0.01)
	brute.state = Brute.State.GRAB_HOLD
	look.call(&"_raise_arms", brute, 0.016)
	check_near(look.arms, 1.0, "the hold: up")
	check_near(look.arms_raise().amount, 1.0, "the modifier with them")
	brute.state = Brute.State.RECOVERY
	look.call(&"_raise_arms", brute, BruteLook.ARMS_DOWN_SEC * 0.5)
	check_near(look.arms, 0.5, "the throw: halfway down in half of ARMS_DOWN_SEC", 0.01)
	look.call(&"_raise_arms", brute, BruteLook.ARMS_DOWN_SEC)
	check_near(look.arms, 0.0, "down")
	# Raised all the way: the upper arms point forward and up.
	look.arms_raise().amount = 1.0
	await frames(3)
	var wanted := (look.global_basis * ArmsRaise.FORWARD_UP).normalized()
	for left: bool in [true, false]:
		var arm := look.arms_raise().arm_direction(left)
		check(arm.dot(wanted) > 0.95, "the %s arm forward and up: %s against %s" % ["left" if left else "right", arm, wanted])
	look.arms_raise().amount = 0.0
	await frames(3)
	check(look.arms_raise().arm_direction(true).dot(wanted) < 0.8, "control: let down, the animation has it")
	return true

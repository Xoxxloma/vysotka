## Task 68.6 (the author, 16 Dec: «у громил с первого яруса удар вокруг — нужна
## другая анимация и чуть-чуть ускорить»): the tier 1 brute's circle - the hero
## behind it within its reach (rules «Громила задания 60.9», p. 1-2) - lands 0.65 s
## after its windup began (`brute/telegraph`, was 0.8), never under the 0.5 s floor
## of blows by area (§7а.2); its pause after the blow as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_brute_circle68"
const FRAME := 1.0 / 60.0
## Task 68.6: the windup, and the floor it keeps (§7а.2).
const WINDUP := 0.65
const AREA_FLOOR := 0.5

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin(hero: Vector3) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	# It stands where it is: the circle comes from its place, no charge, no walk.
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"brute_circle68_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _brute() -> Brute:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, _arena.nav)
	brute.position = Vector3.ZERO
	add_node(brute)
	return brute


func _until(condition: Callable, limit: float) -> float:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return waited


func test_its_windup_is_0_65_s_above_the_floor_of_blows_by_area() -> bool:
	# The brute's own table: no brute of this file may have registered the key yet.
	check_near(Brute.TUNING[&"brute/telegraph"], WINDUP, "task 68.6: the circle's windup 0.65 s by default")
	check(Brute.TUNING[&"brute/telegraph"] >= AREA_FLOOR, "§7а.2: no blow by area winds up under 0.5 s")
	return true


func test_the_circle_behind_it_lands_0_65_s_after_its_windup_began() -> bool:
	# The brute looks along -Z: 2 m on +Z is at its back, within 3 m x its height.
	_begin(Vector3(0.0, 0.0, 2.0))
	var brute := _brute()
	await _until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 1.0)
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the hero at its back - it winds up its circle")
	check(brute.telegraph.visible, "control: the circle is drawn")
	var hp := _player.health.hp
	var windup := await _until(func() -> bool: return brute.state != Brute.State.TELEGRAPH, 2.0)
	check_near(windup, WINDUP, "task 68.6: the circle lands 0.65 s after its windup began", 2.0 * FRAME)
	check(_player.health.hp < hp, "the circle hit him at its back")
	check_eq(brute.state, Brute.State.RECOVERY, "then its pause")
	var pause := await _until(func() -> bool: return brute.state != Brute.State.RECOVERY, 2.0)
	check_near(pause, Tuning.default_of(&"brute/recovery"), "its pause after the blow as before (`brute/recovery`)", 2.0 * FRAME)
	return true


## Task 68.6, the author's choice «об пол» (rules «Громила задания 60.9», p. 2): the
## circle is its own clip - arms up through the windup, fists and piston into the
## floor at the blow (brute_circle_clip.gd's BLOW), its pause after it, then his own
## look again; dust rings out at the blow. The clip is made with the body, before
## any circle; no knob picks it (the other variants are gone).
func test_the_circle_plays_its_floor_slam_clip_made_beforehand() -> bool:
	check(not Tuning.keys().has(&"brute/circle_clip"), "no knob for the circle's look: the author chose «об пол»")
	var mix := preload("res://art/brute_circle_clip.gd")
	check(ResourceLoader.exists(mix.SOURCE), "its clip lies with the brute's own Mixamo clips")
	check(mix.SOURCE.begins_with("res://art/characters/brute/"), "in the brute's folder: %s" % mix.SOURCE)
	_begin(Vector3(0.0, 0.0, 2.0))
	var brute := _brute()
	# Its look as the body enters the room, before a single physics frame.
	var look := brute.get_node_or_null(^"Visual/Look") as BruteLook
	check(look != null and look.has_model(), "control: the brute's look with its model")
	check(brute.state != Brute.State.TELEGRAPH, "control: no circle yet")
	var clip := "%s/%s" % [BruteLook.GRAB_LIBRARY, BruteLook.CIRCLE_CLIP]
	check_eq(look.circle_clip, clip, "the circle's clip is made with the body")
	check(look.animation_player.has_animation(clip), "and on its player before the first circle")
	var dust := _dust(brute)
	await _until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 1.0)
	await physics_frames(2)
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the hero at its back - its circle")
	check_eq(look.current_action(), clip, "the windup plays its clip")
	check_eq(look.mode, BruteLook.Mode.CIRCLE, "no code pose over it")
	check(look.animation_player.current_animation_position < mix.BLOW, "before the blow in the windup")
	check(_dust(brute).all(func(id: int) -> bool: return dust.has(id)), "no dust before the blow")
	await _until(func() -> bool: return brute.state != Brute.State.TELEGRAPH, 2.0)
	await physics_frames(3)
	check_eq(brute.state, Brute.State.RECOVERY, "control: its pause")
	check_eq(look.current_action(), clip, "its pause plays the rest of the clip")
	check(look.animation_player.current_animation_position >= mix.BLOW, "past the blow in its pause: %.2f" % look.animation_player.current_animation_position)
	check(_dust(brute).any(func(id: int) -> bool: return not dust.has(id)), "the blow throws dust round")
	await _until(func() -> bool: return brute.state != Brute.State.RECOVERY, 2.0)
	await physics_frames(2)
	check_eq(look.current_action(), "", "after its pause the clip is over")
	check(look.mode != BruteLook.Mode.CIRCLE, "and the look's own again")
	return true


## ChamberFx.dust_ring's holders beside the brute (its puffs «Dust»; a second holder
## at once is renamed by the tree), by their ids: one of an earlier circle may go
## while this one waits.
func _dust(brute: Brute) -> Array[int]:
	var out: Array[int] = []
	for child in brute.get_parent().get_children():
		if child.get_node_or_null(^"Dust") is CPUParticles3D:
			out.append(child.get_instance_id())
	return out

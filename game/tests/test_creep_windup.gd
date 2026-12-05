## Rules §8г.22 (the lead, by the frames from above): the creep's windup is the
## author's attack_horizontal before its blow, over the whole telegraph; the
## lunge carries it through the blow.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func test_the_swing_drawn_back_the_whole_telegraph() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, -1.6)
	add_node(player)
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(player, null)
	add_node(creep)
	var look: CreepLook = null
	for node in creep.find_children("*", "Node3D", true, false):
		if node is CreepLook:
			look = node as CreepLook
	check(look != null, "control: its look")
	if look == null or not look.has_model():
		return true
	check(not look.swing_clip.is_empty(), "§8г.22 the author's attack_horizontal on it")
	check(look.swing_blow > 0.0, "its blow found on the creep's skeleton: %.2f" % look.swing_blow)
	var waited := 0
	while creep.state != Creep.State.WINDUP and waited < 120:
		await physics_frames(1)
		waited += 1
	check_eq(creep.state, Creep.State.WINDUP, "control: it winds up")
	check_eq(look.current_action(), look.swing_clip, "the windup is the swing")
	var windup_end := look.swing_blow * CreepLook.WINDUP_SHARE
	var positions: Array[float] = []
	while creep.state == Creep.State.WINDUP:
		positions.append(look.animation_player.current_animation_position)
		await physics_frames(1)
	check(positions.size() >= 10, "control: the telegraph: %d frames" % positions.size())
	for i in range(1, positions.size()):
		check(positions[i] >= positions[i - 1] - 0.001 and positions[i] <= windup_end + 0.02, "§8г.22 drawn back the whole telegraph: %.2f" % positions[i])
	if positions.size() > 2:
		check(positions[-1] > windup_end * 0.8, "at its end by the lunge: %.2f of %.2f" % [positions[-1], windup_end])
	await physics_frames(2)
	if creep.state == Creep.State.LUNGE:
		var at := look.animation_player.current_animation_position
		check(at >= windup_end - 0.02 and at <= look.swing_blow + CreepLook.BLOW_AFTER + 0.02, "§8г.22 the lunge through the blow: %.2f" % at)
	return true

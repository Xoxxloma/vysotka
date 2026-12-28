## Acceptance, rules 3a «Ощущение выстрела» on the loop's drum (§8д.21): the forearm's drum turns a chamber in 0.12 s
## at every click of the wheel (§8яу.49), the HUD's circle the same, and stands
## with one firing chamber (§8яяг.12); a click and a shot each its own sound; a shot - a 0.06 s hit-stop and a shake;
## no cursed chamber (§8яу.1); the drum on the arm a bracelet everywhere (§8к.11).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0}
## The drum as it was drawn: its body 28 cm across, 22 cm long; its chambers 8 cm, centred on its rim - 36 cm across
## with them. The rule: «примерно вдвое меньше в поперечнике и втрое короче ... каморы мельче, по ободу». Read as:
## across 0.4-0.6 of it, as long 0.25-0.45 of it, with its chambers no more than 0.6 of 36 cm, the chambers at most
## three quarters of theirs and on the rim.
const WAS_ACROSS := 0.28
const WAS_LONG := 0.22
const WAS_CHAMBER := 0.08
const WAS_WHOLE := 0.36
const HALF := Vector2(0.4, 0.6)
const THIRD := Vector2(0.25, 0.45)
const SMALLER := 0.75
const ON_RIM := 0.005
const SHELTER := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}

## The wheel's click as it sounds (§8яу.53).
const CLICK := &"drum_skip"

var _shakes := 0



## The game's drum, the loop.
func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	await physics_frames(3)


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)


func _arm() -> DrumArm:
	for node in player.find_children("*", "", true, false):
		if node is DrumArm:
			return node
	return null


func _widget() -> DrumWidget:
	return overlay.hud.drum_widget


## Presses `action` until the drum takes it (F waits out a lunge's flight); the record it sent, or null.
func _press(action: StringName) -> ShotResult:
	for attempt in 15:
		_ready_drum()
		var before := fired.size()
		await tap(action)
		for i in 2:
			if fired.size() > before:
				return fired[before]
			await physics_frames(1)
		await game_seconds(0.1)
	return null


## The chamber at the top of the circle (the least y on the screen).
func _top_chamber() -> int:
	var widget := _widget()
	var top := -1
	var least := INF
	for chamber: int in widget.chamber_count():
		var node: Variant = widget.chamber_node(chamber)
		if node is Control and (node as Control).is_visible_in_tree():
			var y := (node as Control).get_global_rect().get_center().y
			if y < least:
				least = y
				top = chamber
	return top


## How the arm and the circle turned after the wheel's click (the fight's time run on to it): the chambers each
## turned and the seconds each took (waits up to 1 s).
func _turn_after_click() -> Dictionary:
	var arm := _arm()
	var widget := _widget()
	var arm_from: float = arm.turned()
	var circle_from: float = widget.turned()
	var clicked := drum.wheel_holds()
	drum.advance(drum.wheel_left() + 0.01)
	var began := clock.now
	var arm_took := -1.0
	var circle_took := -1.0
	while clock.now - began < 1.0 and (arm_took < 0.0 or circle_took < 0.0):
		await physics_frames(1)
		if arm_took < 0.0 and not arm.is_turning():
			arm_took = clock.now - began
		if circle_took < 0.0 and not widget.is_turning():
			circle_took = clock.now - began
	return {
		"clicked": clicked, "arm": arm.turned() - arm_from, "circle": widget.turned() - circle_from,
		"arm_took": arm_took, "circle_took": circle_took,
	}


func test_the_drum_on_the_arm_and_the_circle_turn_a_chamber_in_0_12_s_at_a_click() -> bool:
	await _setup(4901)
	var arm := _arm()
	check(arm != null, "§3a the hero wears the drum on his forearm (DrumArm)")
	if arm == null:
		await finish()
		return true
	check_eq(arm.chamber_count(), 6, "§3a with §8яу.1: the drum on the arm has 6 chambers")
	check_eq(_widget().chamber_count(), 6, "§3a and so has the circle")
	# Six firing chambers: the wheel turns them one a click (§8яу.49-51).
	await _more_chambers([&"lunge", &"stun", &"chain", &"arson", &"casing"])
	for name: String in ["the first click", "the second click"]:
		var turn := await _turn_after_click()
		check(turn["clicked"], "control: the wheel holds the drum at %s" % name)
		check_near(turn["arm"], 1.0, "§3a at %s the drum on the arm turns one chamber" % name, 0.01)
		check_near(turn["circle"], 1.0, "§3a at %s the circle turns one chamber" % name, 0.01)
		check_near(turn["arm_took"], 0.12, "§3a the arm's turn takes 0.12 s at %s" % name, 3.0 * TICK)
		check_near(turn["circle_took"], 0.12, "§3a the circle's turn takes 0.12 s at %s" % name, 3.0 * TICK)
		await game_seconds(0.5)
		check_eq(_top_chamber(), drum.drum.hammer, "§3a after %s the chamber under the hammer is at the top of the circle" % name)
	await finish()
	return true


## `ids` in the drum's first empty chambers beside the run's own: with two firing chambers at least the wheel turns
## (§8яяг.12); its wait to the first click is drawn by the fight's next tick.
func _more_chambers(ids: Array[StringName]) -> void:
	for id in ids:
		for chamber: int in drum.drum.chamber_count():
			if drum.drum.is_empty_chamber(chamber):
				drum.install(chamber, id)
				break
	await physics_frames(3)


func test_the_drum_of_one_firing_chamber_stands_and_is_silent() -> bool:
	await _setup(4902)
	var arm := _arm()
	var from := Vector2(arm.turned(), _widget().turned())
	var counts := _play_counts()
	# Longer than any wait of the wheel.
	drum.advance(Tuning.f(&"drum/wheel_max", 0.0) + 1.0)
	await physics_frames(3)
	check(drum.is_ready(), "control: the fight's time ran, the drum is charged")
	check_eq(Vector2(arm.turned(), _widget().turned()), from, "§8яяг.12 one firing chamber: neither the arm's drum nor the circle turns")
	check_near(drum.wheel_share(), -1.0, "§8яяг.12 no ring of a wait to a click")
	check(not _played_since(counts).has(CLICK), "§8яяг.12 no click is heard: %s" % [_played_since(counts)])
	await finish()
	return true


## The longest hit-stop left over the next frames (the feel director's own clock).
func _stop_after() -> float:
	var feel: FeelDirector = main.get_node(^"FeelDirector")
	var longest := feel.hit_stop_left()
	for i in 4:
		await frames(1)
		longest = maxf(longest, feel.hit_stop_left())
	return longest


## A shot: a hit-stop of 0.06 s and a camera shake.
func test_a_shot_stops_the_frame_0_06_s_and_shakes() -> bool:
	Events.camera_shake_requested.connect(_on_shake)
	await _setup(4903)
	_shakes = 0
	var shot := await _press(&"drum_fire")
	var stop := await _stop_after()
	check_eq(shot.outcome if shot != null else &"", Drum.OUT_MODULE, "control: a module fired")
	check(stop > 0.04 and stop <= 0.06 + 0.001, "§3a a shot stops the frame 0.06 s: %.3f s left after it" % stop)
	check(_shakes >= 1, "§3a and shakes the camera")
	await finish()
	Events.camera_shake_requested.disconnect(_on_shake)
	return true


func _on_shake(_trauma: float) -> void:
	_shakes += 1


## §8к.11: the drum on the arm as drawn, in the frame of what holds it (the forearm's bone:
## the skeleton's own scale left out, as the code's sizes are; the drum's own scale and its
## knob's kept) - "across" its body's width across its turning axis (through Barrel's
## origin: the drum sits off the bone's axis, round the sleeve), "long" along it, "whole"
## across with its chambers, "chambers" [[size, off the axis]], "bodies" its Body meshes,
## "world" the holder's scale in the world.
static func drum_drawn(arm: DrumArm) -> Dictionary:
	var holder := arm.get_parent() as Node3D
	var into: Transform3D = holder.global_transform.affine_inverse()
	var turner: Node3D = arm.get_node_or_null(^"Barrel") as Node3D
	if turner == null:
		turner = arm
	var turning: Transform3D = into * turner.global_transform
	var axis := turning.basis.y.normalized()
	var centre := turning.origin
	var out := {"across": 0.0, "long": 0.0, "whole": 0.0, "chambers": [], "bodies": 0, "world": holder.global_basis.get_scale(), "names": []}
	var low := INF
	var high := -INF
	for node in arm.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		(out["names"] as Array).append(String(mesh.name))
		var to_holder: Transform3D = into * mesh.global_transform
		var far := 0.0
		var near := INF
		var away := -INF
		for vertex: Vector3 in mesh.mesh.get_faces():
			var off := to_holder * vertex - centre
			var along := off.dot(axis)
			far = maxf(far, (off - axis * along).length())
			near = minf(near, along)
			away = maxf(away, along)
		out["whole"] = maxf(float(out["whole"]), far * 2.0)
		# The chambers rebuilt for another count lose their names (the old ones freed at the frame's end:
		# «@MeshInstance3D@1247») - all but its Body.
		if String(mesh.name) != "Body":
			var middle := to_holder * mesh.get_aabb().get_center() - centre
			(out["chambers"] as Array).append([away - near, (middle - axis * middle.dot(axis)).length()])
		else:
			out["bodies"] = int(out["bodies"]) + 1
			out["across"] = maxf(float(out["across"]), far * 2.0)
			low = minf(low, near)
			high = maxf(high, away)
	if high > low:
		out["long"] = high - low
	return out


## The rule's lines on a drawn drum (drum_drawn): [held, what].
static func bracelet_lines(drawn: Dictionary, where: String) -> Array:
	var across: float = drawn["across"]
	var long: float = drawn["long"]
	var whole: float = drawn["whole"]
	var lines: Array = [
		[across >= WAS_ACROSS * HALF.x and across <= WAS_ACROSS * HALF.y,
			"§8к.11 %s the drum about half as wide across: %.3f m (was %.2f; %.3f-%.3f)" % [where, across, WAS_ACROSS, WAS_ACROSS * HALF.x, WAS_ACROSS * HALF.y]],
		[long >= WAS_LONG * THIRD.x and long <= WAS_LONG * THIRD.y,
			"§8к.11 %s the drum about a third as long: %.3f m (was %.2f; %.3f-%.3f)" % [where, long, WAS_LONG, WAS_LONG * THIRD.x, WAS_LONG * THIRD.y]],
		[whole <= WAS_WHOLE * HALF.y,
			"§8к.11 %s with its chambers no disc: %.3f m across (was %.2f; %.3f at most)" % [where, whole, WAS_WHOLE, WAS_WHOLE * HALF.y]],
	]
	var biggest := 0.0
	var off_rim := 0.0
	for chamber: Array in drawn["chambers"]:
		biggest = maxf(biggest, float(chamber[0]))
		off_rim = maxf(off_rim, absf(float(chamber[1]) - across * 0.5) - float(chamber[0]) * 0.5)
	lines.append([biggest <= WAS_CHAMBER * SMALLER, "§8к.11 %s the chambers smaller: %.3f m (was %.2f; %.3f at most)" % [where, biggest, WAS_CHAMBER, WAS_CHAMBER * SMALLER]])
	lines.append([off_rim <= ON_RIM, "§8к.11 %s the chambers on the rim: %.3f m off it" % [where, maxf(off_rim, 0.0)]])
	return lines


## Waits for the drum to go onto the forearm of the hero's model (DrumArm.MODEL_WAIT_FRAMES).
func _arm_on_forearm() -> DrumArm:
	var arm := _arm()
	for i in 90:
		if arm == null or arm.bone_name() != "":
			break
		await frames(1)
	return arm


## §8к.11: the drum on the arm a bracelet - in a fight's room and in the shelter, its knobs'
## defaults as they were (drum/arm_scale 1, drum/arm_glow 0).
func test_the_drum_on_the_arm_a_bracelet_everywhere() -> bool:
	check_near(DrumArm.TUNING[&"drum/arm_scale"], 1.0, "§8к.11 the knob drum/arm_scale 1 by default, as it was")
	check_near(DrumArm.TUNING[&"drum/arm_glow"], 0.0, "§8к.11 the knob drum/arm_glow 0 by default, as it was")
	for where: String in ["in a fight's room", "in the shelter"]:
		if where == "in the shelter":
			await start_shelter(4911, SHELTER)
			await physics_frames(10)
			check(director.in_basement(), "control: the run opens in the shelter")
		else:
			await _setup(4910)
		var arm := await _arm_on_forearm()
		check(arm != null and arm.bone_name() == DrumArm.BONE, "control: %s the drum on the forearm of the hero's model" % where)
		check(arm != null and arm.is_visible_in_tree(), "control: %s the drum shows" % where)
		if arm == null or arm.bone_name() == "":
			await finish()
			continue
		var drawn := drum_drawn(arm)
		check(int(drawn["bodies"]) >= 1, "control: %s the drum's body drawn" % where)
		check_eq((drawn["chambers"] as Array).size(), arm.chamber_count(), "control: %s its chambers drawn: %s" % [where, drawn["names"]])
		for line: Array in bracelet_lines(drawn, where):
			check(bool(line[0]), String(line[1]))
		print("QA §8к.11 %s the drum: %.3f across, %.3f long, %.3f with its chambers, the world x%s" % [where, drawn["across"], drawn["long"], drawn["whole"], drawn["world"]])
		await finish()
	return true


## The sounds, each its own: the wheel's click (§8яу.53), the shot; §8яу.1: no glitch's.
func test_click_and_shot_sound_each_its_own() -> bool:
	var heard: Dictionary = {}
	await _setup(4906)
	await _more_chambers([&"chain"])
	heard["shot"] = await _sounds_of(&"drum_fire")
	await game_seconds(0.8)
	heard["click"] = await _sounds_of_click()
	await finish()
	var names: Array[StringName] = []
	check((heard["click"] as Array).has(CLICK), "§8яу.53 the click is the ratchet's: %s" % [heard["click"]])
	for key: String in ["click", "shot"]:
		var sounds: Array = heard.get(key, [])
		check(not sounds.is_empty(), "§3a the %s has a sound" % key)
		for sound: StringName in sounds:
			if not names.has(sound):
				names.append(sound)
	check(names.size() >= 2, "§3a the click and the shot sound each its own: %s" % [heard])
	if heard.has("click") and heard.has("shot"):
		check(heard["click"] != heard["shot"], "§3a the click does not sound as the shot: %s" % [heard["click"]])
	return true


## The audio director's count of each sound played so far (a copy).
func _play_counts() -> Dictionary:
	var audio: Node = main.get_node(^"AudioDirector")
	return (audio.get(&"_play_counts") as Dictionary).duplicate()


## The sounds played since `counts` (_play_counts), sorted.
func _played_since(counts: Dictionary) -> Array:
	var played: Array = []
	var now := _play_counts()
	for sound: StringName in now:
		if int(now[sound]) > int(counts.get(sound, 0)):
			played.append(sound)
	played.sort()
	return played


## The sounds the audio director played for the wheel's click (the fight's time run on to it).
func _sounds_of_click() -> Array:
	var counts := _play_counts()
	drum.advance(drum.wheel_left() + 0.01)
	await physics_frames(2)
	return _played_since(counts)


## Presses `action` until the drum takes it and returns the sounds the audio
## director played for it.
func _sounds_of(action: StringName) -> Array:
	for attempt in 15:
		_ready_drum()
		var counts := _play_counts()
		var before := fired.size()
		await tap(action)
		await physics_frames(2)
		if fired.size() == before:
			await game_seconds(0.1)
			continue
		return _played_since(counts)
	return []

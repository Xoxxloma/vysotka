## Acceptance, rules 3a «Ощущение выстрела» (cf008ce; code 0d5d4fd, names from
## game-developer), every preset: the drum on the hero's forearm (DrumArm) turns
## one chamber in 0.12 s at every F and Q, 2-3 turns in 0.5 s at a spin; the
## circle on the screen (the HUD's drum widget) turns the same - the chamber under
## the hammer always at the top; sounds: a click (a turn, Q), a shot, a dry
## misfire (short), a glitch - each its own; a shot - a hit-stop of 0.06 s and a
## camera shake; a misfire - no hit-stop; the cursed chamber - a violet flash at
## the edges 0.25 s and a warp of the screen 0.3 s.
## §8к.11 (the author by the build task-16b, 5 December; the lead's b4a0fdc): the drum on
## the arm a bracelet, not a glowing disc wider than the shoulder - everywhere, the fight's
## rooms and the shelter.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0}
## §8к.11: the marker - game-developer's drum_arm.gd names the rule by its new sizes.
const BRACELET := "§8к.11"
## The drum as it was (1 December to b4a0fdc): its body 28 cm across, 22 cm long; its
## chambers 8 cm, centred on its rim - 36 cm across with them. The rule: «примерно вдвое
## меньше в поперечнике и втрое короче ... каморы мельче, по ободу». My reading: across
## 0.4-0.6 of it, as long 0.25-0.45 of it, with its chambers no more than 0.6 of 36 cm, the
## chambers at most three quarters of theirs and on the rim.
const WAS_ACROSS := 0.28
const WAS_LONG := 0.22
const WAS_CHAMBER := 0.08
const WAS_WHOLE := 0.36
const HALF := Vector2(0.4, 0.6)
const THIRD := Vector2(0.25, 0.45)
const SMALLER := 0.75
const ON_RIM := 0.005
const SHELTER := {&"run/basement": 1.0, &"run/structure": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"drum/preset": 1.0}

var _shakes := 0


func _setup(run_seed: int, preset: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged({&"drum/preset": float(preset)}).merged(knobs, true))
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


func _widget() -> Node:
	return overlay.hud.drum_widget


func _flash() -> CursedFlash:
	for node in overlay.find_children("*", "", true, false):
		if node is CursedFlash:
			return node
	return null


## Presses `action` until the drum takes it (F waits out a lunge's flight and
## Q's hold); the record it sent ({"outcome": "spin"} for R), or {}.
func _press(action: StringName) -> Dictionary:
	for attempt in 15:
		_ready_drum()
		var before := fired.size()
		var spins := spun
		await tap(action)
		for i in 2:
			if fired.size() > before:
				return fired[before]
			if spun > spins:
				return {"outcome": &"spin"}
			await physics_frames(1)
		await game_seconds(0.1)
	return {}


## The chamber at the top of the circle (the least y on the screen).
func _top_chamber() -> int:
	var widget := _widget()
	var top := -1
	var least := INF
	for chamber in int(widget.call(&"chamber_count")):
		var node: Variant = widget.call(&"chamber_node", chamber)
		if node is Control and (node as Control).is_visible_in_tree():
			var y := (node as Control).get_global_rect().get_center().y
			if y < least:
				least = y
				top = chamber
	return top


## How the arm and the circle turned after `action`: the chambers each turned and
## the seconds each took (waits up to 1 s).
func _turn_after(action: StringName) -> Dictionary:
	var arm := _arm()
	var widget := _widget()
	var arm_from: float = arm.turned()
	var circle_from: float = widget.call(&"turned")
	var record := await _press(action)
	var began := clock.now - 2.0 * TICK
	var arm_took := -1.0
	var circle_took := -1.0
	while clock.now - began < 1.0 and (arm_took < 0.0 or circle_took < 0.0):
		await physics_frames(1)
		if arm_took < 0.0 and not arm.is_turning():
			arm_took = clock.now - began
		if circle_took < 0.0 and not widget.call(&"is_turning"):
			circle_took = clock.now - began
	return {
		"record": record, "arm": arm.turned() - arm_from, "circle": float(widget.call(&"turned")) - circle_from,
		"arm_took": arm_took, "circle_took": circle_took,
	}


func test_the_drum_on_the_arm_and_the_circle_turn_a_chamber_in_0_12_s_at_f_and_q() -> bool:
	if not awaits("drum/preset", "rules 3a: the drum on the arm and the circle"):
		return true
	await _setup(4901, 3)
	var arm := _arm()
	check(arm != null, "§3a the hero wears the drum on his forearm (DrumArm)")
	if arm == null:
		await finish()
		return true
	check_eq(arm.chamber_count(), 7, "§3a step 3: the drum on the arm has 7 chambers")
	check_eq(int(_widget().call(&"chamber_count")), 7, "§3a and so has the circle")
	for action: StringName in [&"drum_fire", &"drum_click", &"drum_fire"]:
		var turn := await _turn_after(action)
		var name := "F" if action == &"drum_fire" else "Q"
		check(not (turn["record"] as Dictionary).is_empty(), "control: the drum took %s" % name)
		check_near(turn["arm"], 1.0, "§3a at %s the drum on the arm turns one chamber" % name, 0.01)
		check_near(turn["circle"], 1.0, "§3a at %s the circle turns one chamber" % name, 0.01)
		check_near(turn["arm_took"], 0.12, "§3a the arm's turn takes 0.12 s at %s" % name, 3.0 * TICK)
		check_near(turn["circle_took"], 0.12, "§3a the circle's turn takes 0.12 s at %s" % name, 3.0 * TICK)
		await game_seconds(0.5)
		check_eq(_top_chamber(), drum.drum.hammer, "§3a after %s the chamber under the hammer is at the top of the circle" % name)
	await finish()
	return true


## 4A: R spins the drum 2-3 turns in 0.5 s, on the arm and on the circle; the
## chamber under the hammer at the top after it.
func test_a_spin_turns_the_drum_2_to_3_times_in_0_5_s() -> bool:
	if not awaits("drum/preset", "rules 3a: the spin's turns"):
		return true
	await _setup(4902, 4)
	if _arm() == null:
		check(false, "§3a the hero wears the drum on his forearm (DrumArm)")
		await finish()
		return true
	var turn := await _turn_after(&"drum_spin")
	check_eq((turn["record"] as Dictionary).get("outcome", &""), &"spin", "control: the drum took R")
	for what: String in ["arm", "circle"]:
		var turns := float(turn[what]) / 7.0
		check(turns >= 2.0 - 0.01 and turns <= 3.0 + 0.01, "§3a at a spin the %s turns 2-3 times: %.2f" % [what, turns])
		check(float(turn[what + "_took"]) <= 0.5 + 3.0 * TICK and float(turn[what + "_took"]) > 0.3, "§3a in 0.5 s: %.2f s" % float(turn[what + "_took"]))
	await game_seconds(0.3)
	check_eq(_top_chamber(), drum.drum.hammer, "§3a after the spin the chamber under the hammer is at the top")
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


## A shot: a hit-stop of 0.06 s and a camera shake; a misfire: no hit-stop.
func test_a_shot_stops_the_frame_0_06_s_and_shakes_a_misfire_does_not() -> bool:
	if not awaits("drum/preset", "rules 3a: the hit-stop of a shot"):
		return true
	Events.camera_shake_requested.connect(_on_shake)
	await _setup(4903, 1)
	_shakes = 0
	var shot := await _press(&"drum_fire")
	var stop := await _stop_after()
	check_eq(shot.get("outcome", &""), Drum.OUT_MODULE, "control: a module fired")
	check(stop > 0.04 and stop <= 0.06 + 0.001, "§3a a shot stops the frame 0.06 s: %.3f s left after it" % stop)
	check(_shakes >= 1, "§3a and shakes the camera")
	await finish()
	await _setup(4904, 6, {&"drum/empty_mode": 0.0})
	var misfired := false
	for i in 40:
		var record := await _press(&"drum_fire")
		var after := await _stop_after()
		if record.get("outcome", &"") == Drum.OUT_MISFIRE:
			misfired = true
			check_near(after, 0.0, "§3a a misfire stops no frame")
			break
		await game_seconds(0.3)
	check(misfired, "control: a misfire came")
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
		# The chambers rebuilt for another count lose their names (the old ones freed at the
		# frame's end: «@MeshInstance3D@1247», QA's run in the shelter) - all but its Body.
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
	if not awaits_in("res://drum/drum_arm.gd", BRACELET, "rules 8k.11: the drum on the arm a bracelet (game-developer's DrumArm)"):
		return true
	check_near(DrumArm.TUNING[&"drum/arm_scale"], 1.0, "§8к.11 the knob drum/arm_scale 1 by default, as it was")
	check_near(DrumArm.TUNING[&"drum/arm_glow"], 0.0, "§8к.11 the knob drum/arm_glow 0 by default, as it was")
	for where: String in ["in a fight's room", "in the shelter"]:
		if where == "in the shelter":
			await start_main(4911, SHELTER)
			await physics_frames(10)
			check(bool(director.call(&"in_basement")), "control: the run opens in the shelter")
		else:
			await _setup(4910, 3)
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


## The cursed chamber: a violet flash at the edges 0.25 s, a warp of the screen 0.3 s.
func test_the_cursed_chamber_flashes_violet_0_25_s_and_warps_0_3_s() -> bool:
	if not awaits("drum/preset", "rules 3a: the cursed chamber's flash"):
		return true
	await _setup(4905, 3)
	var flash := _flash()
	check(flash != null, "§3a the run has the cursed flash (CursedFlash)")
	if flash == null:
		await finish()
		return true
	for i in 6:
		await _press(&"drum_fire")
		await game_seconds(0.4)
	check(not flash.is_flashing(), "control: no flash before the cursed chamber")
	var record := await _press(&"drum_fire")
	var at := clock.now - 2.0 * TICK
	check_eq(record.get("outcome", &""), Drum.OUT_GLITCH, "control: the seventh chamber of step 3 glitches")
	var edge_end := -1.0
	var warp_end := -1.0
	var edge_seen := false
	var warp_seen := false
	while clock.now - at < 1.0 and (edge_end < 0.0 or warp_end < 0.0):
		edge_seen = edge_seen or flash.edge_strength() > 0.0
		warp_seen = warp_seen or flash.warp_strength() > 0.0
		if edge_seen and edge_end < 0.0 and flash.edge_strength() <= 0.0:
			edge_end = clock.now - at
		if warp_seen and warp_end < 0.0 and flash.warp_strength() <= 0.0:
			warp_end = clock.now - at
		await physics_frames(1)
	check(edge_seen and warp_seen, "§3a the cursed shot flashes the edges and warps the screen")
	check_near(edge_end, 0.25, "§3a the edges flash 0.25 s", 3.0 * TICK)
	check_near(warp_end, 0.3, "§3a the screen warps 0.3 s", 3.0 * TICK)
	await finish()
	return true


## Four sounds, each its own: the click (Q), the shot, the dry misfire (short),
## the glitch.
func test_click_shot_misfire_and_glitch_sound_each_its_own() -> bool:
	if not awaits("drum/preset", "rules 3a: the sounds of the drum"):
		return true
	var heard: Dictionary = {}
	await _setup(4906, 3)
	heard["shot"] = await _sounds_of(&"drum_fire")
	await game_seconds(0.8)
	heard["click"] = await _sounds_of(&"drum_click")
	for i in 4:
		await _sounds_of(&"drum_fire")
		await game_seconds(0.4)
	heard["glitch"] = await _sounds_of(&"drum_fire")
	check_eq(fired[-1].get("outcome", &"") if not fired.is_empty() else &"", Drum.OUT_GLITCH, "control: the seventh chamber of step 3 is the cursed one")
	var audio: Node = main.get_node(^"AudioDirector")
	var streams: Dictionary = audio.get(&"_streams")
	await finish()
	await _setup(4907, 6, {&"drum/empty_mode": 0.0})
	for i in 40:
		var before := fired.size()
		var sounds := await _sounds_of(&"drum_fire")
		if fired.size() > before and fired[before].get("outcome", &"") == Drum.OUT_MISFIRE:
			heard["misfire"] = sounds
			break
	await finish()
	var names: Array[StringName] = []
	for key: String in ["click", "shot", "misfire", "glitch"]:
		var sounds: Array = heard.get(key, [])
		check(not sounds.is_empty(), "§3a the %s has a sound" % key)
		for sound: StringName in sounds:
			if not names.has(sound):
				names.append(sound)
	check(names.size() >= 4, "§3a the click, the shot, the misfire and the glitch sound each its own: %s" % [heard])
	for key: String in ["click", "shot", "misfire", "glitch"]:
		for other: String in ["click", "shot", "misfire", "glitch"]:
			if key < other and heard.has(key) and heard.has(other):
				check(heard[key] != heard[other], "§3a the %s does not sound as the %s: %s" % [key, other, heard[key]])
	var misfire: Array = heard.get("misfire", [])
	var shot: Array = heard.get("shot", [])
	if misfire.size() == 1 and shot.size() >= 1 and streams.has(misfire[0]):
		var dry: float = (streams[misfire[0]] as AudioStream).get_length()
		check(dry <= 0.1, "§3a the misfire is a short dry click: %.3f s" % dry)
	return true


## Presses `action` until the drum takes it and returns the sounds the audio
## director played for it.
func _sounds_of(action: StringName) -> Array:
	var audio: Node = main.get_node(^"AudioDirector")
	for attempt in 15:
		_ready_drum()
		var counts: Dictionary = (audio.get(&"_play_counts") as Dictionary).duplicate()
		var before := fired.size()
		await tap(action)
		await physics_frames(2)
		if fired.size() == before:
			await game_seconds(0.1)
			continue
		var played: Array = []
		var now: Dictionary = audio.get(&"_play_counts")
		for sound: StringName in now:
			if int(now[sound]) > int(counts.get(sound, 0)):
				played.append(sound)
		played.sort()
		return played
	return []

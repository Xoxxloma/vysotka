## The Trio's figure (§7а.6): her three-faced head-drum turned to the active face, its eyes lit, her tools, the
## change's and the finale's animation, her lines, voice and sparks; the stand-in's parts without the model. The
## model's look is BossLook; Boss holds this (Boss.figure). Preload it.
extends RefCounted

## The room's sound she asks her stand-ins of (AudioDirector is it).
const ROOM_SOUND := preload("res://core/room_sound.gd")

## §7а.7, the change of persona within the glitch (1.75 s): the shudder of
## the drum, its turn with an overshoot, the new eyes lighting; the finale.
const TUNING: Dictionary[StringName, float] = {
	&"boss/anim_shudder_end": 0.3,
	&"boss/anim_shudder_deg": 10.0,
	&"boss/anim_shudder_count": 3.0,
	&"boss/anim_turn_end": 1.1,
	&"boss/anim_overshoot_deg": 135.0,
	&"boss/anim_eyes_end": 1.4,
	&"boss/anim_blink": 0.2,
	&"boss/anim_bend_deg": 14.0,
	&"boss/anim_spins": 3.0,  # It stops on the face it spun from.
	## On the model: the old tool goes onto her back with the first shock, the new one into her hand when she
	## straightens (empty hands in the glitch).
	&"boss/anim_tool_out": 0.3,
	&"boss/anim_tool_in": 1.4,
	## §7а.7, phase 3: the compressed change, in seconds of `boss/glitch_sec_3`:
	## one jerk of the drum to anim3_shudder_end, then it spins by itself (1-2
	## turns over the usual) and clicks onto the new face at anim3_turn_end, its
	## eyes then; the new tool in her hand at anim3_tool_in (empty hands before).
	&"boss/anim3_shudder_end": 0.1,
	&"boss/anim3_turn_end": 0.6,
	&"boss/anim3_tool_in": 0.75,
	&"boss/anim3_spins_min": 1.0,
	&"boss/anim3_spins_max": 2.0,
	## The model (§7а.6, notes.md): where each face of the drum looks, degrees
	## from the model's front towards its left (even_drum_faces.py: 120 apart).
	&"boss/face_angle_concierge": -3.0,
	&"boss/face_angle_cook": 117.0,
	&"boss/face_angle_cleaner": -123.0,
}
## Phase 3 draws its change by its own moments (§7а.7): the knob of phase 1 ->
## the knob of phase 3, in seconds of its glitch.
const PHASE3_AT: Dictionary[StringName, StringName] = {
	&"boss/anim_shudder_end": &"boss/anim3_shudder_end",
	&"boss/anim_tool_out": &"boss/anim3_shudder_end",
	&"boss/anim_turn_end": &"boss/anim3_turn_end",
	&"boss/anim_tool_in": &"boss/anim3_tool_in",
	&"boss/anim_eyes_end": &"boss/anim3_tool_in",
}
## The tool each persona holds (BossLook.tool_transform) and its model's node.
const TOOL_IDS: Dictionary[StringName, StringName] = {Boss.COOK: &"ladle", Boss.CLEANER: &"mop", Boss.CONCIERGE: &"keys"}
const TOOLS: Dictionary[StringName, String] = {Boss.COOK: "Tool_Ladle", Boss.CLEANER: "Tool_Mop", Boss.CONCIERGE: "Tool_Keys"}
## The keys hang from her fist, their ring in it (the other tools are always
## firm in the fist): while she is shocked this far off the vertical at least,
## swinging with the shocks (degrees).
const DANGLE_MIN_DEG := 20.0
const DANGLE_SWING_DEG := 12.0
## Where on the model her tools go, by the place of each (the hand, the belt, the back).
const TOOL_FLIGHT := 0.3
## The eyes on the model, in the units of its file.
const EYE_SIZE := 0.02
## A weak red light before the active face (the eyes read from above).
const EYE_LIGHT := 0.5
const EYE_LIGHT_REACH := 1.2
const COLOR_THING := Color(0.55, 0.55, 0.58)
## The head: a drum of the three faces on her neck (HeadDrum: the bone of that
## name of the model takes its place), the active one forward; the eyes lit red
## on the active face alone (a material the code switches). In her hand the tool
## of the active persona, the other two at her belt and on her back (Tool_Ladle,
## Tool_Mop, Tool_Keys: the models take their places).
const HEAD_Y := 3.15
const FACE_OUT := 0.3
const PLACE_HAND := Vector3(0.6, 1.25, -0.45)
const PLACE_BELT := Vector3(-0.75, 1.1, 0.0)
const PLACE_BACK := Vector3(0.0, 1.7, 0.85)
const MOP_LENGTH := 1.8
const SPARK_SIZE := 0.07
## The static over the model in the glitch flickers between these, strong enough to read yet her body, drum and
## faces still seen through it.
const GLITCH_ALPHA := 0.2
const GLITCH_FLICKER := 0.1
const COLOR_FACE := Color(0.62, 0.55, 0.5)
const COLOR_EYE_OFF := Color(0.12, 0.08, 0.08)
## §7а.6, her lines: a caption over her for LINE_SEC at her change, when she calls creeps, when her shield is
## broken, in the finale; plain white, no signal colour.
const LINE_SEC := 1.5
const LINE_FADE := 0.3
const COLOR_LINE := Color(0.92, 0.93, 0.95)
## §7а.2: the sound of each persona (sfx_synth stand-ins) - the cook's pots and
## hiss, the cleaner's splash and crash, the concierge's whistle.
const VOICES: Dictionary[StringName, StringName] = {
	Boss.COOK: &"boss_cook", Boss.CLEANER: &"boss_cleaner", Boss.CONCIERGE: &"boss_whistle",
}

## Her line over her head (§7а.6): `text` (say()); the Boss tells it on as hers (line_said).
signal said(text: String)

var b: Boss
var _head: Node3D
var _eyes: Dictionary[StringName, StandardMaterial3D] = {}
var head_from: float = 0.0
var head_to: float = 0.0
## Her three tools (build_look makes them), by persona; where each is on the model (an attachment's name).
var tools: Dictionary[StringName, Node3D] = {}
var tool_place: Dictionary[StringName, StringName] = {}
## The persona whose tool hangs from her fist now (&"": none), how long the shock of a stun lasts yet.
var _dangling: StringName = &""
var _shock_left: float = 0.0
## The word over her head - her persona's name, the glitch's - and her line over it (Boss makes them).
var word: Label3D
var line: Label3D
## The change now (begin_change): its phase, the head's extra whole turns in phase 3, where the tool going away
## was, the cues of its sounds played.
var _glitch_phase: int = 1
var _extra_turns: int = 0
var _anim_old_place: Vector3 = Vector3.ZERO
var _anim_old_turn: Vector3 = Vector3.ZERO
var _anim_cues: int = 0
var _sparks: CPUParticles3D
## Each tool's flight on the model: from, to, the time left (Boss._tool_place says where it is).
var _tool_from: Dictionary[StringName, Transform3D] = {}
var _tool_left: Dictionary[StringName, float] = {}
var _tool_to: Dictionary[StringName, Transform3D] = {}
## The hanging keys swing with a stun's shocks; how long they have hung.
var _shocked: bool = false
var _dangle_time: float = 0.0
var _eye_lights: Dictionary[StringName, OmniLight3D] = {}
## The room's sound (core/room_sound.gd), looked up once alive (play_sound).
var _audio: Node
## Her line's time left over her head (say).
var _line_left: float = 0.0
## Her change now (begin_change): the persona it turns to and its glitch's length; her windup now (firm_for_windup).
var _next: StringName = &""
var _glitch_len: float = Boss.ANIM_SEC
var _windup_len: float = 1.0


func _init(host: Boss) -> void:
	b = host
	# The cleaner's charge into a wall or slipping, the concierge's shield broken - where she stands.
	b.crashed.connect(func() -> void: Events.sfx.emit(&"cleaner_wall_crash", b.global_position))
	b.slipped.connect(func() -> void: Events.sfx.emit(&"cleaner_slip", b.global_position))
	b.shield_broken.connect(func(_cause: StringName) -> void: Events.sfx.emit(&"shield_break", b.global_position))


## Her weapon, the tool in her hand (§7а.6): where it is on the floor. Each blow comes from it.
func weapon_point() -> Vector3:
	var tool: Node3D = tools.get(b.persona)
	if tool == null or not tool.is_inside_tree():
		return Flat.of(b.global_position)
	return Flat.of(tool.global_position)


## The angle the drum turns to so the face of `who` looks forward: on the model
## its knob (boss/face_angle_*), on the stand-in a third of a turn each.
func face_turn(who: StringName) -> float:
	if b.look != null:
		return deg_to_rad(_face_angle(Boss.CONCIERGE) - _face_angle(who))
	return -deg_to_rad(120.0) * Boss.PERSONAS.find(who)


## Where the face of `who` looks on the model, degrees (boss/face_angle_*).
func _face_angle(who: StringName) -> float:
	return b.tune(StringName("boss/face_angle_" + String(who)))


## The drum turned to `angle` (radians): the head bone on the model, the ring on the stand-in.
func set_drum(angle: float) -> void:
	if b.look != null:
		b.look.drum_angle = angle
	elif _head != null:
		_head.rotation.y = angle


## The turn of her head-drum now, radians.
func drum_angle() -> float:
	if b.look != null:
		return b.look.drum_angle
	return _head.rotation.y if _head != null else 0.0


func build_look() -> void:
	var holder := b.visual if b.visual != null else b
	if b.look != null:
		_build_on_model()
		return
	_head = Node3D.new()
	_head.name = "HeadDrum"
	_head.position = Vector3(0.0, HEAD_Y, 0.0)
	holder.add_child(_head)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_THING
	steel.metallic = 0.6
	steel.roughness = 0.45
	_head.add_child(_part(_cylinder(0.28, 0.5), steel, Vector3.ZERO, Vector3.ZERO))
	var skin := StandardMaterial3D.new()
	skin.albedo_color = COLOR_FACE
	for index in Boss.PERSONAS.size():
		var who := Boss.PERSONAS[index]
		var face := Node3D.new()
		face.name = "Face_%s" % String(who).capitalize()
		face.rotation.y = deg_to_rad(120.0) * index
		_head.add_child(face)
		face.add_child(_part(_box(Vector3(0.34, 0.42, 0.06)), skin, Vector3(0.0, 0.0, -FACE_OUT), Vector3.ZERO))
		var eye := StandardMaterial3D.new()
		eye.albedo_color = COLOR_EYE_OFF
		_eyes[who] = eye
		for side: float in [-1.0, 1.0]:
			face.add_child(_part(_sphere(0.035), eye, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.04), Vector3.ZERO))
		match who:
			Boss.COOK:
				# The cap of the cook.
				face.add_child(_part(_cylinder(0.14, 0.22), skin, Vector3(0.0, 0.3, -FACE_OUT + 0.05), Vector3.ZERO))
			Boss.CLEANER:
				# The kerchief of the cleaner.
				face.add_child(_part(_box(Vector3(0.38, 0.14, 0.12)), steel, Vector3(0.0, 0.2, -FACE_OUT + 0.02), Vector3.ZERO))
			_:
				# The glasses of the old concierge.
				for side: float in [-1.0, 1.0]:
					face.add_child(_part(_torus(0.06), steel, Vector3(side * 0.08, 0.05, -FACE_OUT - 0.05), Vector3(PI * 0.5, 0.0, 0.0)))
	_build_stand_in_tools(holder, steel)


## The stand-in's tools in her hand, at her belt and on her back (no model).
func _build_stand_in_tools(holder: Node3D, steel: Material) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_THING
	material.roughness = 0.6
	for who in Boss.PERSONAS:
		var tool := Node3D.new()
		tool.name = TOOLS[who]
		match who:
			Boss.COOK:
				# A short ladle with a big bowl: seen from above.
				tool.add_child(_part(_cylinder(0.045, 0.7), material, Vector3(0.0, 0.3, 0.0), Vector3.ZERO))
				tool.add_child(_part(_sphere(0.27), steel, Vector3(0.0, -0.15, 0.0), Vector3.ZERO))
			Boss.CLEANER:
				# The mop: the model of the props when it is there.
				var mop := PropModels.scene_of("mop")
				if mop != null:
					var model := mop.instantiate() as Node3D
					var box := PropModels.bounds_of("mop")
					var scale := MOP_LENGTH / maxf(box.size.y, 0.001)
					model.scale = Vector3.ONE * scale
					model.position = Vector3(-box.get_center().x, -box.position.y - box.size.y * 0.5, -box.get_center().z) * scale
					tool.add_child(model)
				else:
					tool.add_child(_part(_cylinder(0.04, MOP_LENGTH), material, Vector3.ZERO, Vector3.ZERO))
					tool.add_child(_part(_box(Vector3(0.55, 0.16, 0.26)), material, Vector3(0.0, -MOP_LENGTH * 0.5, 0.0), Vector3.ZERO))
			_:
				# A big bunch of keys with its whistle.
				tool.add_child(_part(_torus(0.22), steel, Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0)))
				for i in 5:
					tool.add_child(_part(_box(Vector3(0.05, 0.3, 0.03)), material, Vector3(-0.16 + i * 0.08, -0.3, 0.0), Vector3(0.0, 0.0, -0.35 + i * 0.17)))
				tool.add_child(_part(_cylinder(0.05, 0.22), steel, Vector3(0.26, -0.12, 0.0), Vector3(0.0, 0.0, PI * 0.5)))
		holder.add_child(tool)
		tools[who] = tool


## On the model (§7а.6): two glowing points of eyes on each face, children of
## its head bone, on the drum where each face looks, and a weak red light before
## the active one; the tools in her fist, at her belt, on her back.
func _build_on_model() -> void:
	var head := b.look.attachment(&"head")
	if head != null:
		for who in Boss.PERSONAS:
			var eye := StandardMaterial3D.new()
			eye.albedo_color = COLOR_EYE_OFF
			_eyes[who] = eye
			var angle := _face_angle(who)
			var glow := OmniLight3D.new()
			glow.name = "EyeLight_%s" % String(who).capitalize()
			glow.light_color = Palette.DANGER
			glow.light_energy = EYE_LIGHT
			glow.omni_range = EYE_LIGHT_REACH
			glow.position = b.look.eye_position(angle, 0.0, BossLook.EYES_AT + 0.12)
			glow.visible = false
			head.add_child(glow)
			_eye_lights[who] = glow
			for side: float in [-1.0, 1.0]:
				var point := _part(_sphere(EYE_SIZE), eye, b.look.eye_position(angle, side), Vector3.ZERO)
				point.name = "Eye_%s_%s" % [String(who).capitalize(), "L" if side < 0.0 else "R"]
				head.add_child(point)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.56, 0.58)
	steel.metallic = 0.6
	steel.roughness = 0.45
	for who in Boss.PERSONAS:
		var tool := Node3D.new()
		tool.name = TOOLS[who]
		_tool_parts(who, tool, steel)
		tools[who] = tool
		b.look.attachment(&"hand").add_child(tool)


## The parts of the tool of `who`, held at its origin, going out along +Y (the
## keys hang along -Y), in metres of the world (stand-ins till the models
## come; the mop is the model of the props).
func _tool_parts(who: StringName, tool: Node3D, steel: Material) -> void:
	match who:
		Boss.COOK:
			var ladle := BossLook.held_model(&"ladle", b.tune(&"boss/cook/ladle_scale"))
			if ladle != null:
				tool.add_child(ladle)
				return
			tool.add_child(_part(_cylinder(0.022, 0.75), steel, Vector3(0.0, 0.3, 0.0), Vector3.ZERO))
			var bowl := SphereMesh.new()
			bowl.radius = 0.15
			bowl.height = 0.15
			bowl.is_hemisphere = true
			tool.add_child(_part(bowl, steel, Vector3(0.0, 0.72, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))
		Boss.CLEANER:
			var mop := BossLook.held_model(&"mop")
			if mop != null:
				tool.add_child(mop)
			else:
				tool.add_child(_part(_cylinder(0.025, MOP_LENGTH), steel, Vector3(0.0, MOP_LENGTH * 0.43, 0.0), Vector3.ZERO))
		_:
			var keys := BossLook.held_model(&"keys")
			if keys != null:
				tool.add_child(keys)
				return
			var ring := TorusMesh.new()
			ring.inner_radius = 0.1
			ring.outer_radius = 0.125
			tool.add_child(_part(ring, steel, Vector3(0.0, -0.11, 0.0), Vector3(PI * 0.5, 0.0, 0.0)))
			for k in 6:
				tool.add_child(_part(_box(Vector3(0.03, 0.2, 0.012)), steel, Vector3(-0.09 + 0.036 * k, -0.32, 0.0), Vector3(0.0, 0.0, deg_to_rad(-20.0 + 8.0 * k))))
			tool.add_child(_part(_cylinder(0.025, 0.09), steel, Vector3(0.14, -0.24, 0.0), Vector3(0.0, 0.0, PI * 0.5)))


## On the model: puts `who`'s tool at `place` (&"hand" or its own place), at
## once or flying there in TOOL_FLIGHT; firm in the fist.
func put_tool(who: StringName, place: StringName, at_once: bool) -> void:
	var tool: Node3D = tools.get(who)
	var to := b.look.attachment(place) if b.look != null else null
	if tool == null or to == null:
		return
	if _dangling == who:
		_dangling = &""
	if tool.get_parent() != to:
		tool.reparent(to, true)
	tool_place[who] = place
	_tool_to[who] = b.look.tool_transform(TOOL_IDS[who], place, b.tune(&"boss/cook/ladle_scale") if who == Boss.COOK else 1.0)
	if at_once:
		tool.transform = _tool_to[who]
		_tool_left.erase(who)
	else:
		_tool_from[who] = tool.transform
		_tool_left[who] = TOOL_FLIGHT


func fly_tools(delta: float) -> void:
	for who: StringName in _tool_left.keys():
		_tool_left[who] -= delta
		var share := 1.0 - clampf(_tool_left[who] / TOOL_FLIGHT, 0.0, 1.0)
		var tool: Node3D = tools[who]
		tool.transform = _tool_from[who].interpolate_with(_tool_to[who], share)
		if _tool_left[who] <= 0.0:
			_tool_left.erase(who)


## A stun's shock on the model: the keys of `who` hang loose and swing for SHOCK_SEC.
func shake_loose(who: StringName) -> void:
	hold_loose(who, true)
	_shock_left = Boss.SHOCK_SEC


## A windup on the model: a tool other than the keys hanging is held firm again.
func firm_for_windup(seconds: float) -> void:
	_windup_len = seconds
	if b.look != null and _dangling != &"" and _dangling != Boss.CONCIERGE:
		_shock_left = 0.0
		hold_loose(&"", false)


## On the model: the keys of `who` hang from her fist (`shocked`: and swing
## with the shocks), or (&"") the ones hanging are held firm again; any other
## tool stays firm in the fist.
func hold_loose(who: StringName, shocked: bool) -> void:
	if b.look == null:
		return
	if who != Boss.CONCIERGE:
		who = &""
	if _dangling != &"" and _dangling != who:
		put_tool(_dangling, &"hand", true)
	_dangling = who
	_shocked = shocked and who != &""
	if who == &"":
		return
	var tool: Node3D = tools.get(who)
	if tool == null:
		_dangling = &""
		return
	if tool.get_parent() != b:
		tool.reparent(b, true)
	tool_place[who] = &"hand"
	_tool_left.erase(who)
	_dangle()


## The hanging tool follows her fist: down and a little outwards, off her body,
## never through the floor, swinging with the shocks (the keys hang ring up).
func _dangle() -> void:
	if b.look == null or _dangling == &"":
		return
	var tool: Node3D = tools.get(_dangling)
	var hand := b.look.attachment(&"hand")
	if tool == null or hand == null:
		return
	var fist := hand.global_transform * b.look.grip_at()
	var outward := Vector3(fist.x - b.global_position.x, 0.0, fist.z - b.global_position.z)
	outward = outward.normalized() if outward.length() > 0.01 else Vector3.LEFT
	var id: StringName = TOOL_IDS[_dangling]
	var length: float = BossLook.TOOL_LENGTH[id] * (b.tune(&"boss/cook/ladle_scale") if _dangling == Boss.COOK else 1.0)
	var least := DANGLE_MIN_DEG if _shocked else 3.0
	var lean := maxf(least, rad_to_deg(acos(clampf((fist.y - b.global_position.y - 0.05) / length, -1.0, 1.0))))
	var t := _dangle_time
	lean += DANGLE_SWING_DEG * sin(t * 23.0) * sin(t * 7.0) if _shocked else 4.0 * sin(t * 2.5)
	var y := (Vector3.DOWN * cos(deg_to_rad(lean)) + outward * sin(deg_to_rad(lean))).normalized()
	var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.99 else Vector3.RIGHT
	tool.global_transform = Transform3D(Basis(x, y, x.cross(y)), fist)


## Each tick on the model: the hanging tool follows the fist; the shock of a
## stun wears off; the keys in her hand hang from it.
func tick_hold(delta: float) -> void:
	if b.look == null:
		return
	_dangle_time += delta
	if _shock_left > 0.0:
		_shock_left -= delta
		if _shock_left <= 0.0 and b.state != Boss.State.GLITCH:
			hold_loose(&"", false)
	if _dangling == &"" and b.state != Boss.State.GLITCH and tool_place.get(Boss.CONCIERGE, &"") == &"hand" and not _tool_left.has(Boss.CONCIERGE):
		hold_loose(Boss.CONCIERGE, false)
	var held := b.persona if b.state != Boss.State.GLITCH else _next
	b.look.guard_wrist = held != Boss.CONCIERGE and tool_place.get(held, &"") == &"hand" and not _tool_left.has(held)
	_dangle()


## True when the tool of `who` is in her hand (on the model or the stand-in).
func tool_in_hand(who: StringName) -> bool:
	if b.look != null:
		return tool_place.get(who, &"") == &"hand" and not _tool_left.has(who)
	var tool: Node3D = tools.get(who)
	return tool != null and tool.position.is_equal_approx(PLACE_HAND)


## The moment `key` (a knob boss/anim_*) of the change now, in its drawn time
## of ANIM_SEC: phase 3 has its own moments (PHASE3_AT, in its seconds).
func anim_at(key: StringName) -> float:
	if _glitch_phase >= 3 and PHASE3_AT.has(key):
		return b.tune(PHASE3_AT[key]) * Boss.ANIM_SEC / maxf(_glitch_len, 0.01)
	return b.tune(key)


## How much shorter the glitch now is than the change drawn in it (ANIM_SEC).
func anim_k() -> float:
	return _glitch_len / Boss.ANIM_SEC


## Plays her clip `clip` over `seconds` on the model; «Выпад»'s windup draws its own clip back over the windup
## (BossLook.play_lunge_draw).
func play_clip(clip: String, seconds: float) -> void:
	if b.look != null:
		if clip == Boss.CLIPS[Boss.LUNGE] and b.state == Boss.State.WINDUP and b.look.play_lunge_draw(_windup_len):
			return
		b.look.play_action(clip, seconds)


## «Выпад»'s flight on the model - its clip to its blow in `seconds`.
func lunge(seconds: float) -> void:
	if b.look != null and not b.look.play_lunge(seconds):
		b.look.play_action(Boss.CLIPS[Boss.LUNGE], seconds + 0.3)


## The tool of `who` in her hand, the other two at her belt and on her back.
func hold_tool(who: StringName) -> void:
	if b.look != null:
		_dangling = &""
		_shock_left = 0.0
		for face in Boss.PERSONAS:
			put_tool(face, &"hand" if face == who else BossLook.rest_place(TOOL_IDS[face]), true)
		b.look.glitch_alpha = 0.0
		b.look.arm_spread = 1.0
		b.look.stutter(false)
		b.look.set_persona(who)
		return
	var others := Boss.PERSONAS.filter(func(p: StringName) -> bool: return p != who)
	tools[who].position = PLACE_HAND
	tools[who].rotation = Vector3.ZERO
	tools[others[0]].position = PLACE_BELT
	tools[others[0]].rotation = Vector3(0.0, 0.0, 0.4)
	tools[others[1]].position = PLACE_BACK
	tools[others[1]].rotation = Vector3(0.0, 0.0, 0.8)


## The turn of the drum: to the face of `who`, over the glitch (or at once).
func turn_head(who: StringName, at_once: bool) -> void:
	if _head == null and b.look == null:
		return
	head_from = drum_angle()
	head_to = face_turn(who)
	if at_once:
		set_drum(head_to)


## §7а.7, the change of persona `t` seconds into the glitch:
## - to anim_shudder_end the drum shudders on its place (+-anim_shudder_deg,
##   anim_shudder_count times), the old eyes blink out, white sparks of the glitch on her
##   body, she bends; a crackle;
## - to anim_turn_end it turns 120 degrees past to anim_overshoot_deg and back,
##   slowing at the end, all eyes dark, the old tool goes where the new one was;
##   a clank, the click of the lock;
## - to anim_eyes_end the new eyes light, blinking for anim_blink, the new tool
##   comes to her hand;
## - to the end she straightens up.
## Her change begins (Boss._glitch): the head turns to `next`, the tool going away is where it is now; `phase`
## and `extra_turns` (phase 3's whole turns) draw it.
func begin_change(next: StringName, phase: int, extra_turns: int, glitch_len: float) -> void:
	_next = next
	_glitch_len = glitch_len
	_glitch_phase = phase
	_extra_turns = extra_turns
	turn_head(next, false)
	_anim_old_place = tools[next].position
	_anim_old_turn = tools[next].rotation
	_anim_cues = 0


func animate_change(t: float) -> void:
	if _head == null and b.look == null:
		return
	var shudder_end := anim_at(&"boss/anim_shudder_end")
	var turn_end := anim_at(&"boss/anim_turn_end")
	var eyes_end := anim_at(&"boss/anim_eyes_end")
	var glitch := Boss.ANIM_SEC
	var turn := wrapf(head_to - head_from, -PI, PI)
	var over := deg_to_rad(b.tune(&"boss/anim_overshoot_deg")) / deg_to_rad(120.0)
	sparks_on(t < turn_end)
	if b.look != null:
		b.look.glitch_alpha = GLITCH_ALPHA + GLITCH_FLICKER * sin(t * 40.0)
		# §8г.17: the tool goes from her hand and comes into it in the noise.
		if t >= anim_at(&"boss/anim_tool_out") and tool_place.get(b.persona, &"") == &"hand":
			b.look.noise_tool(tools.get(b.persona))
			put_tool(b.persona, BossLook.rest_place(TOOL_IDS[b.persona]), false)
		if t >= anim_at(&"boss/anim_tool_in") and tool_place.get(_next, &"") != &"hand":
			put_tool(_next, &"hand", false)
			b.look.noise_tool(tools.get(_next))
	var bend := deg_to_rad(b.tune(&"boss/anim_bend_deg"))
	if b.visual != null and b.look == null:
		var leaning := clampf(t / maxf(shudder_end, 0.01), 0.0, 1.0)
		if t > eyes_end:
			leaning = 1.0 - clampf((t - eyes_end) / maxf(glitch - eyes_end, 0.01), 0.0, 1.0)
		b.visual.rotation.x = -bend * leaning
	if t < shudder_end:
		var count := 1.0 if _glitch_phase >= 3 else maxf(b.tune(&"boss/anim_shudder_count"), 1.0)
		var phase := t / maxf(shudder_end, 0.01) * count * TAU
		set_drum(head_from + deg_to_rad(b.tune(&"boss/anim_shudder_deg")) * sin(phase))
		var blinking := int(t / 0.06) % 2 == 0 and t < shudder_end * 0.7
		eyes_lit(b.persona if blinking else &"")
		return
	if t < turn_end:
		_animate_turn(t, shudder_end, turn_end, turn, over)
		return
	_animate_click(t, turn, turn_end, eyes_end)


## The drum's turn of a change (§8г.17: her body hangs in the glitch, the drum turns with its clicks), the old tool
## going where the new one was.
func _animate_turn(t: float, shudder_end: float, turn_end: float, turn: float, over: float) -> void:
	_cue(1, &"drum_spin")
	var share := (t - shudder_end) / maxf(turn_end - shudder_end, 0.01)
	var reach := 0.0
	if _extra_turns > 0:
		# Phase 3: it spins by itself, slowing to a click on the new face.
		var whole := turn + signf(turn if absf(turn) > 0.001 else -1.0) * TAU * _extra_turns
		set_drum(head_from + whole * (1.0 - (1.0 - share) * (1.0 - share)))
	elif share < 0.7:
		var a := share / 0.7
		reach = over * (a * a * (3.0 - 2.0 * a))
	else:
		var late := (share - 0.7) / 0.3
		reach = lerpf(over, 1.0, 1.0 - (1.0 - late) * (1.0 - late))
	if _extra_turns <= 0:
		set_drum(head_from + turn * reach)
	eyes_lit(&"")
	if b.look != null:
		return
	var old_tool := tools[b.persona]
	old_tool.position = PLACE_HAND.lerp(_anim_old_place, clampf(share * 1.3, 0.0, 1.0))
	old_tool.rotation = Vector3.ZERO.lerp(_anim_old_turn, clampf(share * 1.3, 0.0, 1.0))


## The new face clicked in: its eyes light, blinking, and the new tool comes to her hand.
func _animate_click(t: float, turn: float, turn_end: float, eyes_end: float) -> void:
	_cue(2, &"drum_skip")
	set_drum(head_from + turn)
	var lit := t - turn_end
	var blink := b.tune(&"boss/anim_blink")
	eyes_lit(_next if lit >= blink or int(lit / 0.05) % 2 == 0 else &"")
	if b.look != null:
		if t >= eyes_end and _anim_cues < 3:
			_anim_cues = 3
			# §8г.17: the reboot - at a jerk into the new persona's stance, her
			# walk with it (§8г.22).
			b.look.set_persona(_next)
			b.look.stutter(false)
			hold_loose(&"", false)
		return
	if t < eyes_end:
		var share := (t - turn_end) / maxf(eyes_end - turn_end, 0.01)
		var new_tool := tools[_next]
		new_tool.position = _anim_old_place.lerp(PLACE_HAND, share)
		new_tool.rotation = _anim_old_turn.lerp(Vector3.ZERO, share)
		var old_tool := tools[b.persona]
		old_tool.position = _anim_old_place
		old_tool.rotation = _anim_old_turn


## §7а.7, the finale: the drum spins on without a stop, anim_spins turns over
## the glitch, the eyes blink on the three faces in turn, the scream of all three.
func animate_finale(t: float) -> void:
	if _head == null and b.look == null:
		return
	var share := clampf(t / maxf(b.tune(&"boss/fall_glitch"), 0.01), 0.0, 1.0)
	set_drum(head_from + TAU * b.tune(&"boss/anim_spins") * share)
	sparks_on(true)
	eyes_lit(Boss.PERSONAS[int(t / 0.12) % Boss.PERSONAS.size()])
	if b.look != null:
		b.look.glitch_alpha = GLITCH_ALPHA + 0.05 + GLITCH_FLICKER * sin(t * 40.0)
	if b.visual != null and b.look == null:
		b.visual.rotation.x = -deg_to_rad(b.tune(&"boss/anim_bend_deg")) * minf(share * 3.0, 1.0)


## The eyes of `who` lit, the others dark (none for &"").
func eyes_lit(who: StringName) -> void:
	for face: StringName in _eyes:
		var on := face == who
		var eye := _eyes[face]
		eye.emission_enabled = on
		eye.emission = Palette.DANGER
		eye.emission_energy_multiplier = 3.0
		eye.albedo_color = Palette.DANGER if on else COLOR_EYE_OFF
	for face: StringName in _eye_lights:
		_eye_lights[face].visible = face == who


## The `index`-th sound of the change, once a glitch.
func _cue(index: int, sound: StringName) -> void:
	if _anim_cues >= index:
		return
	_anim_cues = index
	play_sound(sound)
	# §8г.17: a click of the drum bursts the noise.
	if b.look != null:
		b.look.noise_burst()


## Says `text` over her head for LINE_SEC (§7а.6); `seconds` past 0, for them (her last words).
func say(text: String, seconds: float = -1.0) -> void:
	if line == null or text.is_empty():
		return
	line.text = text
	line.visible = true
	line.modulate = COLOR_LINE
	_line_left = seconds if seconds > 0.0 else LINE_SEC
	said.emit(text)


func tick_line(delta: float) -> void:
	Boss.SIGNS.place_words(word, line, b.global_position)
	if _line_left <= 0.0:
		return
	_line_left -= delta
	line.modulate = Color(COLOR_LINE, clampf(_line_left / LINE_FADE, 0.0, 1.0))
	if _line_left <= 0.0:
		line.visible = false


## The sound of her persona now (§7а.2): her blow's own sound where she stands and, `say`, her persona's voice on
## it.
func play_voice(blow: StringName = &"", say: bool = true) -> void:
	if BLOW_SOUNDS.has(blow):
		Events.sfx.emit(BLOW_SOUNDS[blow], b.global_position)
	if not say:
		return
	if VOICES.has(b.persona):
		play_sound(VOICES[b.persona])
	Events.sfx.emit(StringName("boss_voice_%s" % b.persona), b.global_position)


## Her blows' sounds (EnemySfx).
const BLOW_SOUNDS: Dictionary[StringName, StringName] = {
	Boss.LADLE: &"cook_ladle", Boss.SLAM: &"cook_ladle_slam", Boss.BOIL: &"cook_boil_throw",
	Boss.KNIVES: &"cook_knives_throw", Boss.MOP: &"cleaner_mop_swing", Boss.COLLAPSE: &"ceiling_crack",
	Boss.CHARGE: &"cleaner_charge_windup", Boss.KEYS: &"keys_flight", Boss.WHISTLE: &"whistle",
	Boss.CHECK: &"docs_check",
}


## A sound of the room's (core/room_sound.gd: AudioDirector's stand-ins of sfx_synth, §7а.7); `file`, a recorded one of hers with it
## (the persona's change, the chute).
func play_sound(sound: StringName, file: StringName = &"") -> void:
	if file != &"":
		Events.sfx.emit(file, b.global_position)
	if _audio == null or not is_instance_valid(_audio):
		_audio = ROOM_SOUND.find_in(b.get_tree().root)
	if _audio != null:
		(_audio as ROOM_SOUND).play(sound)


## The glitch's white sparks on her body alone (§7а.3).
func sparks_off() -> void:
	if _sparks != null:
		_sparks.emitting = false


func sparks_on(on: bool) -> void:
	if _sparks == null:
		_sparks = CPUParticles3D.new()
		_sparks.name = "GlitchSparks"
		_sparks.amount = 40
		_sparks.lifetime = 0.35
		_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_sparks.emission_sphere_radius = 0.9
		_sparks.direction = Vector3.UP
		_sparks.spread = 180.0
		_sparks.initial_velocity_min = 0.6
		_sparks.initial_velocity_max = 2.0
		_sparks.gravity = Vector3.ZERO
		var spark := QuadMesh.new()
		# Small of itself: the particles' own scale is not to be trusted with a billboard.
		spark.size = Vector2(SPARK_SIZE, SPARK_SIZE)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		glow.albedo_color = Boss.COLOR_GLITCH
		spark.material = glow
		_sparks.mesh = spark
		_sparks.position = Vector3(0.0, 1.6, 0.0)
		_sparks.emitting = false
		(b.visual if b.visual != null else b).add_child(_sparks)
	_sparks.emitting = on


static func _part(mesh: PrimitiveMesh, material: Material, at: Vector3, turn: Vector3) -> MeshInstance3D:
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	return node


static func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _torus(radius: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.8
	mesh.outer_radius = radius
	return mesh

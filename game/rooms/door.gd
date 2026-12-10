## A doorway in the far wall of a room, with its sign in front of it. Closed
## while the room is fought; open(kind, label) lights it up and the player leaves
## by walking into it: `entered(kind)` is emitted once.
##
## The sign stands SIGN_OUT in front of the doorway, SIGN_HEIGHT up, wrapped to
## SIGN_WIDTH, in the door's colour. Above the door, or on it, it went under the
## room line of the interface: the camera keeps the far wall at the top edge of
## the screen once the player walks up to the doors.
##
## Walking past is not walking in: the player must stand in the doorway and push
## into the wall (his move input points into the door) for PUSH_SEC without a
## break. Somebody who runs along the wall and brushes the doorway stays in the
## room, and so does one who slides along it on a diagonal key.
##
## The node stands on the inner face of the wall and its +Z points into the room
## (Arena places it from RoomLayout.doors).
class_name Door
extends Node3D

## The player walked in. `kind` is what open() was given.
signal entered(kind: StringName)

## Every door of the room is in this group.
const GROUP := &"doors"
const KIND_NEXT := &"next"
const KIND_FIGHT := &"fight"
const KIND_REST := &"rest"
## Task 6, the forks of the tier (rules §8а.5): the ways up by the building -
## the stairs, the ventilation, the flats (game-developer's TierPlan names the
## paths the same). Such a doorway opens dark: what is beyond it is drawn as a
## part of the building (DoorLook), the hint over it.
const KIND_STAIRS := &"stairs"
const KIND_VENT := &"vent"
const KIND_FLATS := &"flats"
const PATHS: Array[StringName] = [KIND_STAIRS, KIND_VENT, KIND_FLATS]
const COLOR_WAY := Color(0.03, 0.03, 0.04)
const WIDTH := 2.4
const HEIGHT := 2.6
## How far into the room the place the player walks into reaches.
const DEPTH := 1.2
## How long the player has to push into the doorway to go through it.
const PUSH_SEC := 0.15
## The move input counts as pushing into the door within this many degrees of
## straight into the wall, the edge included (rules, section 8.3). A keyboard
## diagonal (45 degrees) is running along the wall, not into it.
const PUSH_DEG := 30.0
## Rounding slack of the edge: a push of exactly PUSH_DEG counts.
const PUSH_EDGE := 0.000001
## A stick tilted less than this is not pushing anywhere.
const PUSH_MIN_INPUT := 0.2
const COLOR_CLOSED := Color(0.05, 0.05, 0.07)
## §8ц.7: the sign of a way closed for maintenance - grey.
const COLOR_LOCKED := Color(0.6, 0.62, 0.66)
## The sign: its middle this far in front of the doorway and this high, wrapped
## to this width.
const SIGN_OUT := 1.6
const SIGN_HEIGHT := 1.0
const SIGN_WIDTH := 3.2
const SIGN_FONT_SIZE := 48
const SIGN_PIXEL := 0.008
## A sign of several lines (the boss's three, rules §8а.12): a line each, wider
## and smaller.
const SIGN_LONG_WIDTH := 10.0
const SIGN_LONG_FONT_SIZE := 36
## Rules §10.9: no sign under the room line at the top of the screen. The line
## (GameHud) ends at about this share of the screen's height; a sign whose top
## comes within SIGN_FADE_PX of it fades out, and is gone when it reaches it (the
## hero far south of the doors, the camera following him: the signs scroll up).
const ROOM_LINE_SHARE := 0.065
const SIGN_FADE_PX := 24.0
## §8яп.2 (35.3): a room's own signs - the layout's meta, per door in order:
## [its spot (x, up, out of the doorway), its width (m), its font size]
## (EventRoom: the small room's two signs apart, off the resident's name).
const SIGNS_META := &"door_signs"

## This door's sign: where, how wide, how large (a room's own: SIGNS_META).
var sign_spot := Vector3(0.0, SIGN_HEIGHT, SIGN_OUT)
var sign_width: float = SIGN_WIDTH
var sign_font: int = SIGN_FONT_SIZE
## The no-break space a dash on a sign keeps to its word with.
const NBSP := "\u00a0"
const COLOR_FRAME := Color(0.3, 0.32, 0.4)
## Rules §8л (task 17, the teacher's «Разведка путей»): under a fork's hint the
## rooms of its way in order, «стычка · бой · элитка» - smaller, in the ochre of
## our own (the teacher's scouting), the camera's up from the sign. Wrapped to
## about a doorway's spacing: the lines of a fork's three never run into each other.
const SCOUT_FONT_SIZE := 44
const SCOUT_WIDTH := 3.4
const SCOUT_GAP := 0.08
const SCOUT_SEPARATOR := " · "
const COLOR_SCOUT := Palette.ALLY
## §8ям.2: a decree's sign under the door's hint - its size, the gap to the
## hint's foot and between two of them, m.
const DECREE_SIZE := 0.62
const DECREE_GAP := 0.1
## Neutral, as everything in a room that is not a character or a danger: the
## sign says where a door leads; the rest is told by green, never by a signal colour.
const COLORS: Dictionary[StringName, Color] = {
	KIND_NEXT: Palette.WHITE,
	KIND_FIGHT: Palette.WHITE,
	KIND_REST: Palette.GREEN,
	KIND_STAIRS: Palette.WHITE,
	KIND_VENT: Palette.WHITE,
	KIND_FLATS: Palette.WHITE,
}

var kind: StringName = &""

var _open: bool = false
## Rules §8ц.7 (task 21): shut with its sign shown («НА ПРОФИЛАКТИКЕ»).
var _locked: bool = false
var _pushed: float = 0.0
var _panel: MeshInstance3D
var _panel_material: StandardMaterial3D
var _label: Label3D
## The sign's words as open() got them (the label shows them with no-break spaces).
var _text: String = ""
## §8л: the scouting's line under a fork's hint; "" for none.
var _scout: Label3D
var _scout_text: String = ""
## Rules §8ям.2 (task 31): the decrees of the way behind it - their signs under
## its hint, the Housekeeper's amber, side by side (set_decrees).
var _decree_ids: Array[StringName] = []
var _decree_signs: Array[Sprite3D] = []
## Half the sign's height, m: its text laid out by its font, wrapped to its width
## (open() measures it; the fade of §10.9 takes its top from it).
var _half_height: float = 0.0
var _trigger: Area3D


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	_show()


## Opens the doorway: `p_kind` says where it leads, `label` is written above it.
func open(p_kind: StringName, label: String) -> void:
	kind = p_kind
	_open = true
	_locked = false
	_pushed = 0.0
	_text = label
	# A dash keeps to the word before it (the long hints of §8б.18 wrap on a narrow sign).
	_label.text = label.replace(" — ", NBSP + "— ")
	var long := label.contains("\n")
	_label.font_size = SIGN_LONG_FONT_SIZE if long else sign_font
	_label.width = (SIGN_LONG_WIDTH if long else sign_width) / SIGN_PIXEL
	var font := _label.font if _label.font != null else ThemeDB.fallback_font
	var laid := font.get_multiline_string_size(_label.text, _label.horizontal_alignment, _label.width, _label.font_size)
	_half_height = (laid.y + _label.outline_size * 2.0) * SIGN_PIXEL * 0.5
	_scout_text = ""
	set_decrees([])
	_show()


func close() -> void:
	_open = false
	_locked = false
	_scout_text = ""
	set_decrees([])
	_show()


## Rules §8ц.7 (task 21, the house remembers): shut, its sign `label` shown
## grey - the way of `p_kind` closed for maintenance.
func lock(p_kind: StringName, label: String) -> void:
	open(p_kind, label)
	_open = false
	_locked = true
	_label.modulate = COLOR_LOCKED
	_show()
	_label.modulate = COLOR_LOCKED


func is_locked() -> bool:
	return _locked


## §8л («Разведка путей»): the rooms of this way under its hint, in order -
## `types` TierPlan's room types; empty clears the line.
## Rules §8ям.2: `decrees` (the rooms' decrees, &"" none; as many as `types`)
## name theirs - «стычка · бой (Капремонт) · элитка».
func set_scout(types: Array, decrees: Array = []) -> void:
	var words := PackedStringArray()
	for index in types.size():
		var type: StringName = types[index]
		var word := TierPlan.title_of(type) if TierPlan.TITLES.has(type) else String(type)
		var decree: StringName = decrees[index] if index < decrees.size() else &""
		if decree != &"":
			word += " (%s)" % Decree.name_of(decree)
		words.append(word)
	_scout_text = SCOUT_SEPARATOR.join(words)
	_show()


## Rules §8ям.2: the decrees of the way behind it, their signs under its hint
## (none: no sign). Cleared by open() and close().
func set_decrees(ids: Array) -> void:
	for plate in _decree_signs:
		if is_instance_valid(plate):
			plate.queue_free()
	_decree_signs.clear()
	_decree_ids.clear()
	for id: StringName in ids:
		var texture := Decree.icon(id)
		if texture == null:
			continue
		_decree_ids.append(id)
		var plate := Sprite3D.new()
		plate.name = "Decree_%s" % id
		plate.texture = texture
		plate.pixel_size = DECREE_SIZE / float(maxi(texture.get_width(), 1))
		plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plate.no_depth_test = true
		plate.shaded = false
		plate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		plate.modulate = Decree.AMBER
		plate.render_priority = 1
		plate.position = _label.position
		add_child(plate)
		_decree_signs.append(plate)
	if is_inside_tree():
		_show()


## The decrees whose signs are over it now (an open door's).
func get_decrees() -> Array[StringName]:
	return _decree_ids.duplicate() if _open else ([] as Array[StringName])


## The scouting's line under the hint, "" when there is none.
func get_scout() -> String:
	return _scout_text if _open else ""


func is_open() -> bool:
	return _open


## True when it opens as one of the tier's ways up (§8а.5).
func is_path() -> bool:
	return _open and PATHS.has(kind)


func get_label() -> String:
	return _text if _open or _locked else ""


## The point on the floor in front of the door: where to walk to go through it.
func get_entry_point() -> Vector3:
	return global_position + global_basis.z * (DEPTH * 0.5)


func _show() -> void:
	var color: Color = COLORS.get(kind, COLORS[KIND_NEXT]) if _open else COLOR_CLOSED
	# A way of the building opens dark: the stairs, the vent, the flat beyond it.
	_panel_material.albedo_color = COLOR_WAY if _open and PATHS.has(kind) else color
	_label.visible = _open or _locked
	_label.modulate = color
	_label.outline_modulate = Color.BLACK
	_scout.text = _scout_text
	_scout.visible = _open and not _scout_text.is_empty()
	for plate in _decree_signs:
		plate.visible = _open
	if _open:
		_fade_under_room_line()
	# Deferred: a door may be opened from inside a physics callback.
	_trigger.set_deferred(&"monitoring", _open)


func _build() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = COLOR_FRAME
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(WIDTH + 0.4, HEIGHT + 0.2, 0.12)
	frame_mesh.material = frame_material
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = frame_mesh
	frame.position = Vector3(0.0, (HEIGHT + 0.2) * 0.5, 0.06)
	add_child(frame)

	_panel_material = StandardMaterial3D.new()
	_panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(WIDTH, HEIGHT, 0.06)
	panel_mesh.material = _panel_material
	_panel = MeshInstance3D.new()
	_panel.name = "Panel"
	_panel.mesh = panel_mesh
	_panel.position = Vector3(0.0, HEIGHT * 0.5, 0.15)
	add_child(_panel)

	_label = Label3D.new()
	_label.name = "Label"
	_label.font_size = sign_font
	_label.outline_size = 16
	_label.outline_modulate = Color.BLACK
	_label.pixel_size = SIGN_PIXEL
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.width = sign_width / SIGN_PIXEL
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = sign_spot
	add_child(_label)

	_scout = Label3D.new()
	_scout.name = "Scout"
	_scout.font_size = SCOUT_FONT_SIZE
	_scout.outline_size = 12
	_scout.outline_modulate = Color.BLACK
	_scout.modulate = COLOR_SCOUT
	_scout.pixel_size = SIGN_PIXEL
	_scout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_scout.no_depth_test = true
	_scout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scout.width = SCOUT_WIDTH / SIGN_PIXEL
	_scout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scout.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_scout.position = _label.position
	_scout.visible = false
	add_child(_scout)

	_trigger = Area3D.new()
	_trigger.name = "Trigger"
	_trigger.collision_layer = Layers.PICKUP
	_trigger.collision_mask = Layers.PLAYER_BODY
	_trigger.monitorable = false
	_trigger.monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.0, DEPTH)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, 1.0, DEPTH * 0.5)
	_trigger.add_child(collider)
	add_child(_trigger)


func _process(_delta: float) -> void:
	if _open:
		_fade_under_room_line()


## The sign's alpha by where its top is on the screen (§10.9): 0 at the room
## line, 1 from SIGN_FADE_PX below it.
func _fade_under_room_line() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var alpha := 1.0
	if camera != null:
		var top := _label.global_position + camera.global_basis.y * _half_height
		if not camera.is_position_behind(top):
			var line := get_viewport().get_visible_rect().size.y * ROOM_LINE_SHARE
			alpha = clampf((camera.unproject_position(top).y - line) / SIGN_FADE_PX, 0.0, 1.0)
	if not is_equal_approx(_label.modulate.a, alpha):
		_label.modulate.a = alpha
		_label.outline_modulate.a = alpha
	# §8ям.2: the decrees' signs right under the hint on the screen, side by side
	# (the camera's up and right), as faded as it - over it they fell under the
	# room line's band at the top (the lead's frames of 31.10).
	var signs_drop := 0.0
	if not _decree_signs.is_empty():
		var up := camera.global_basis.y if camera != null else Vector3.UP
		var right := camera.global_basis.x if camera != null else Vector3.RIGHT
		signs_drop = DECREE_SIZE + DECREE_GAP
		var over := _label.global_position - up * (_half_height + DECREE_GAP + DECREE_SIZE * 0.5)
		var count := _decree_signs.size()
		for index in count:
			var plate := _decree_signs[index]
			plate.global_position = over + right * (float(index) - float(count - 1) * 0.5) * (DECREE_SIZE + DECREE_GAP)
			plate.modulate.a = alpha
	if _scout.visible:
		# §8л: right under the hint on the screen (the camera's up), as faded as it.
		var down := camera.global_basis.y if camera != null else Vector3.UP
		_scout.global_position = _label.global_position - down * (_half_height + SCOUT_GAP + signs_drop)
		_scout.modulate.a = alpha
		_scout.outline_modulate.a = alpha


## The sign's alpha now (§10.9: 0 while it would stand under the room line).
func get_sign_alpha() -> float:
	return _label.modulate.a if _open else 0.0


func _physics_process(delta: float) -> void:
	if not _open:
		return
	if _player_pushes_in():
		_pushed += delta
	else:
		_pushed = 0.0
	if _pushed >= PUSH_SEC - 0.0001:
		# One doorway, one exit: whoever listens changes the room.
		_open = false
		_pushed = 0.0
		_show()
		entered.emit(kind)


## True while a player stands in the doorway and steers into the wall. A player
## without control (stunned, dead, behind a screen) asks for no walk at all.
func _player_pushes_in() -> bool:
	if not _trigger.monitoring:
		return false
	var into := -global_basis.z
	var edge := cos(deg_to_rad(PUSH_DEG)) - PUSH_EDGE
	for body: Node3D in _trigger.get_overlapping_bodies():
		var player := body as Player
		if player == null:
			continue
		var wanted := player.get_move_input()
		if wanted.length() < PUSH_MIN_INPUT:
			continue
		if wanted.normalized().dot(into) >= edge:
			return true
	return false

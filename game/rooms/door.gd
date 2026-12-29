## A doorway in the far wall of a room (§8б.19): closed while the room is fought; open(kind, label) paints its
## sign on the floor (DoorStencil) and shows its ochre line near it; the player leaves by pushing into it for
## PUSH_SEC (walking past is not walking in): `entered(kind)` once, the door open till the next room. Whoever lets him
## go sees him out through it (see_out). +Z points into the room.
class_name Door
extends Node3D

## The player walked in. `kind` is what open() was given.
signal entered(kind: StringName)
## Held shut (hold), the hero came up to it: once each time he comes.
signal called

## Every door of the room is in this group.
const GROUP := &"doors"
## §8ям.2: the decrees' names and signs (the room's, below the run).
const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const KIND_NEXT := &"next"
const KIND_FIGHT := &"fight"
const KIND_REST := &"rest"
## The forks of the tier (§8а.5): the ways up by the building. Such a doorway opens dark: what is beyond is
## drawn as a part of the building (DoorLook), the hint over it.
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
## A run pushing in from this far off the wall or farther is through as he reaches it, and so is a dash: a faster one
## than PUSH_SEC never stops against the wall.
const RUN_IN := 1.0
## A run or a dash begun before it opened is no way out yet: open this long (a dash's time) it takes them.
const RUN_IN_AFTER := 0.2
## Where the way out ends, past the wall's face: in the passage beyond a doorway cut through it, before the first
## step of its stairs, else inside the wall - out of sight behind the dark of the doorway.
const WAY_THROUGH := 3.0
const WAY_STAIRS := 0.9
const WAY_WALL := 0.5
## He goes through this far off the sides of the opening.
const WAY_SLACK := 0.2
## The move input counts as pushing into the door within this many degrees of straight into the wall, the
## edge included (§8.3): a keyboard diagonal (45 degrees) runs along the wall.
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
## §10.9: no sign under the room line at the top of the screen. The line (GameHud) ends at about this share
## of the screen's height; a sign whose top comes within SIGN_FADE_PX of it fades out, gone at the line.
const ROOM_LINE_SHARE := 0.065
const SIGN_FADE_PX := 24.0
## §8яп.2: a room's own signs - the layout's meta, per door in order: [its spot (x, up, out of the doorway),
## its width (m), its font size] (EventRoom: the small room's two signs apart, off the resident's name).
const SIGNS_META := &"door_signs"

## This door's sign: where, how wide, how large (a room's own: SIGNS_META).
var sign_spot := Vector3(0.0, SIGN_HEIGHT, SIGN_OUT)
var sign_width: float = SIGN_WIDTH
var sign_font: int = SIGN_FONT_SIZE
## The no-break space a dash on a sign keeps to its word with.
const NBSP := "\u00a0"
const COLOR_FRAME := Color(0.3, 0.32, 0.4)
## §8л («Разведка путей»): under a fork's hint the rooms of its way in order, «стычка · бой · элитка» -
## smaller, in ochre, the camera's up from the sign; wrapped to about a doorway's spacing so a fork's three
## lines never run into each other.
const SCOUT_FONT_SIZE := 44
const SCOUT_WIDTH := 3.4
const SCOUT_GAP := 0.08
const SCOUT_SEPARATOR := " · "
const COLOR_SCOUT := Palette.ALLY
## §8ям.2: a decree's sign under the door's hint - its size, the gap to the
## hint's foot and between two of them, m.
const DECREE_SIZE := 0.62
const DECREE_GAP := 0.1
## The interface's muted ochre (Palette.UI_HEAD, §8н.3, §8б.19): the line says where a door leads; the rest
## is told by green, never by a signal colour.
const COLORS: Dictionary[StringName, Color] = {
	KIND_NEXT: Palette.UI_HEAD,
	KIND_FIGHT: Palette.UI_HEAD,
	KIND_REST: Palette.GREEN,
	KIND_STAIRS: Palette.UI_HEAD,
	KIND_VENT: Palette.UI_HEAD,
	KIND_FLATS: Palette.UI_HEAD,
}
## §8б.19: the line shows while the hero is this near the door's entry point, coming
## in over the HINT_FADE metres before it.
const HINT_NEAR := 2.2
const HINT_FADE := 0.4
## The sign of a way shut for maintenance (§8ц.7): its pictogram crossed.
const SIGN_LOCKED := &"locked"
## Tier 2's ways by the paths' kinds, and the boss's door: their own pictograms.
const SIGN_WORKSHOP := &"workshop"
const SIGN_STORE := &"store"
const SIGN_BOSS := &"boss"
const STENCIL := preload("res://rooms/door_stencil.gd")

var kind: StringName = &""
## §8б.19: the pictogram painted before it (open()'s `sign`, else its kind).
var _sign: StringName = &""
var _stencil: STENCIL
## §8б.19: its doorway is cut through the wall (Arena, before it is built) - its frame round the opening,
## what is beyond shown when open (DoorLook).
var through: bool = false
## How wide its opening is (Arena: a resident's room's way on is narrower).
var opening: float = WIDTH

var _open: bool = false
## §8ц.7: shut with its sign shown («НА ПРОФИЛАКТИКЕ»).
var _locked: bool = false
## §8б.13а: shut as in the fight till the room's rewards are taken (hold); the hero at it, told of already.
var _held: bool = false
var _called: bool = false
## The seconds it stands open.
var _open_sec: float = 0.0
var _pushed: float = 0.0
## How far off the wall the push began.
var _pushed_from: float = 0.0
## The hero it took (entered told of): it takes nobody more; null - none yet.
var _taken: Hero
## A push on it shut heard already (_rattle).
var _rattled: bool = false
var _panel: MeshInstance3D
var _panel_material: StandardMaterial3D
var _label: Label3D
## The sign's words as open() got them (the label shows them with no-break spaces).
var _text: String = ""
## The text its stencil's head is of (open).
var _word: String = ""
## §8л: the scouting's line under a fork's hint; "" for none.
var _scout: Label3D
var _scout_text: String = ""
## §8ям.2: the decrees of the way behind it - their signs under its hint, the Housekeeper's amber, side by
## side (set_decrees).
var _decree_ids: Array[StringName] = []
## Half the sign's height, m: its text laid out by its font, wrapped to its width
## (open() measures it; the fade of §10.9 takes its top from it).
var _half_height: float = 0.0
## The hero, for the sign (engineering §11.2: no search of the tree in a tick); made at the first read.
var _heroes: GroupList


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	_show()


## Opens the doorway: `p_kind` says where it leads, `label` is its line; `sign` the
## pictogram painted before it (§8б.19; its kind's by default).
## `word` - the head of the stencil painted before it, the house's own (Strings.world: Russian in every language);
## with none the label's.
func open(p_kind: StringName, label: String, sign: StringName = &"", word: String = "") -> void:
	kind = p_kind
	_sign = sign if sign != &"" else p_kind
	_open = true
	_locked = false
	_held = false
	_taken = null
	_open_sec = 0.0
	_pushed = 0.0
	_text = label
	_word = word if not word.is_empty() else label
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
	_taken = null
	_locked = false
	_held = false
	_sign = &""
	_scout_text = ""
	set_decrees([])
	_show()


## §8ц.7: shut, its sign `label` shown grey - the way of `p_kind` closed for maintenance; `word` its stencil's (open).
func lock(p_kind: StringName, label: String, word: String = "") -> void:
	open(p_kind, label, &"", word)
	_open = false
	_locked = true
	_paint()
	_label.modulate = COLOR_LOCKED
	_show()
	_label.modulate = COLOR_LOCKED


## Rules §8б.13а: the room done, its reward still lying - shut as in the fight, `called` as the hero comes up.
func hold() -> void:
	if _held:
		return
	close()
	_held = true
	_called = false


func is_held() -> bool:
	return _held


## The hero it took is let go: out through the opening, never through the wall by it.
func see_out() -> void:
	if not is_instance_valid(_taken):
		return
	var here := to_local(_taken.global_position)
	var side := maxf(opening * 0.5 - Hero.BODY_RADIUS - WAY_SLACK, 0.0)
	var x := clampf(here.x, -side, side)
	var points := PackedVector3Array()
	if not is_equal_approx(x, here.x):
		points.append(to_global(Vector3(x, 0.0, minf(here.z, Hero.BODY_RADIUS))))
	var deep := WAY_WALL
	if through:
		deep = WAY_STAIRS if kind == KIND_STAIRS else WAY_THROUGH
	points.append(to_global(Vector3(x, 0.0, -deep)))
	_taken.way_out.begin(points)


func is_locked() -> bool:
	return _locked


## §8л («Разведка путей»): the rooms of this way under its hint, in order -
## `types` TierPlan's room types; empty clears the line.
## Rules §8ям.2: `decrees` (the rooms' decrees, &"" none; as many as `types`)
## name theirs - «стычка · бой (Капремонт) · элитка».
func set_scout(types: Array, decrees: Array = []) -> void:
	var words := PackedStringArray()
	for index: int in types.size():
		var type: StringName = types[index]
		var word := Tiers.title_of(type) if Tiers.TITLES.has(type) else String(type)
		var decree: StringName = decrees[index] if index < decrees.size() else &""
		if decree != &"":
			word += " (%s)" % DECREE_LOOK.name_of(decree)
		words.append(word)
	_scout_text = SCOUT_SEPARATOR.join(words)
	_show()


## Rules §8ям.2: the decrees of the way behind it, their signs painted beside its
## pictogram (§8б.19; none: no sign). Cleared by open() and close().
func set_decrees(ids: Array) -> void:
	_decree_ids.clear()
	for id: StringName in ids:
		if DECREE_LOOK.icon(id) != null:
			_decree_ids.append(id)
	if is_inside_tree():
		_show()


## §8б.19: the pictogram the floor before it is painted with - its way's (stairs,
## vent, flats, tier 2's workshop and store), next, rest, fight, boss; SIGN_LOCKED
## shut for maintenance; &"" none.
func get_sign() -> StringName:
	if _locked:
		return SIGN_LOCKED
	return _sign if _open else &""


## §8б.19: true while its line shows (open or shut for maintenance, the hero at it).
func is_hint_shown() -> bool:
	return _label.visible and _label.modulate.a > 0.01


## The painted sign: its pictogram, its word (the line's head: «Лестница» of
## «Лестница: …», «БОСС» of the boss's), the decrees; hidden with none.
func _paint() -> void:
	if not (_open or _locked) or _sign == &"":
		_stencil.visible = false
		return
	var head := _word.split("\n")[0].split(":")[0].strip_edges().to_upper()
	var small := not sign_spot.is_equal_approx(Vector3(0.0, SIGN_HEIGHT, SIGN_OUT))
	var aside := STENCIL.LEAF_SIDE if _sign == KIND_FLATS and not through else 0.0
	_stencil.paint(String(_sign if not _locked else kind), head, _decree_ids, STENCIL.SMALL if small else STENCIL.SIZE, _locked, aside)


## The decrees whose signs are over it now (an open door's).
func get_decrees() -> Array[StringName]:
	return _decree_ids.duplicate() if _open else ([] as Array[StringName])


## The scouting's line under the hint, "" when there is none.
func get_scout() -> String:
	return _scout_text if _open else ""


## The floor its painted sign takes, in the room's plane: the pictogram and its word, painted by now or not (a word
## moved off a neighbour's is not told of: a boss's room opens one door alone).
func sign_floor() -> Rect2:
	var icon := Vector3(0.0, 0.0, STENCIL.FROM_WALL + STENCIL.SIZE * 0.5)
	var far := STENCIL.WORDS.under(icon, STENCIL.SIZE).z + STENCIL.WORDS.HIGH * 0.5
	var a := transform * Vector3(-STENCIL.SIZE * 0.5, 0.0, STENCIL.FROM_WALL)
	var b := transform * Vector3(STENCIL.SIZE * 0.5, 0.0, far)
	return Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z))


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
	_label.visible = (_open or _locked) and _near() > 0.0
	_label.modulate = color
	_label.outline_modulate = Color.BLACK
	_scout.text = _scout_text
	_scout.visible = _open and not _scout_text.is_empty()
	_paint()
	if _open or _locked:
		_fade_under_room_line()


## Its frame: round the opening (a doorway cut through the wall, §8б.19) or a
## plain block behind the panel.
func _build_frame() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = COLOR_FRAME
	var frame: Node3D
	if through:
		# Round the opening: its two jambs and its head, the way beyond seen between them.
		frame = Node3D.new()
		for part: Array in [[Vector3(0.2, HEIGHT + 0.2, 0.12), Vector3(-(WIDTH + 0.2) * 0.5, (HEIGHT + 0.2) * 0.5, 0.06)],
				[Vector3(0.2, HEIGHT + 0.2, 0.12), Vector3((WIDTH + 0.2) * 0.5, (HEIGHT + 0.2) * 0.5, 0.06)],
				[Vector3(WIDTH, 0.2, 0.12), Vector3(0.0, HEIGHT + 0.1, 0.06)]]:
			var bar_mesh := BoxMesh.new()
			bar_mesh.size = part[0]
			bar_mesh.material = frame_material
			var bar := MeshInstance3D.new()
			bar.mesh = bar_mesh
			bar.position = part[1]
			frame.add_child(bar)
	else:
		var frame_mesh := BoxMesh.new()
		frame_mesh.size = Vector3(WIDTH + 0.4, HEIGHT + 0.2, 0.12)
		frame_mesh.material = frame_material
		frame = MeshInstance3D.new()
		(frame as MeshInstance3D).mesh = frame_mesh
		frame.position = Vector3(0.0, (HEIGHT + 0.2) * 0.5, 0.06)
	frame.name = "Frame"
	add_child(frame)


func _build() -> void:
	_build_frame()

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

	_stencil = STENCIL.new()
	_stencil.name = STENCIL.NAME
	_stencil.visible = false
	add_child(_stencil)


func _process(_delta: float) -> void:
	if _open or _locked:
		_label.visible = _near() > 0.0
		_fade_under_room_line()


## §8б.19: 1 with the hero within HINT_NEAR of the entry point, 0 past HINT_FADE more.
func _near() -> float:
	var hero := _hero()
	if hero == null:
		return 0.0
	var away := get_entry_point() - hero.global_position
	away.y = 0.0
	return clampf((HINT_NEAR + HINT_FADE - away.length()) / HINT_FADE, 0.0, 1.0)


func _hero() -> Hero:
	if not is_inside_tree():
		return null
	if _heroes == null:
		_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	return _heroes.first() as Hero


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
	var line_alpha := alpha * _near()
	if not is_equal_approx(_label.modulate.a, line_alpha):
		_label.modulate.a = line_alpha
		_label.outline_modulate.a = line_alpha
	if _scout.visible:
		# §8л: right under the line on the screen (the camera's up), as faded as the room line asks.
		var down := camera.global_basis.y if camera != null else Vector3.UP
		_scout.global_position = _label.global_position - down * (_half_height + SCOUT_GAP)
		_scout.modulate.a = alpha
		_scout.outline_modulate.a = alpha


func _physics_process(delta: float) -> void:
	if _locked:
		_rattle()
		return
	if _held:
		_tell_called()
		return
	if not _open or _taken != null:
		return
	_open_sec += delta
	var hero := _pushing_in()
	if hero == null:
		_pushed = 0.0
		return
	if _pushed <= 0.0:
		_pushed_from = to_local(hero.global_position).z
	_pushed += delta
	if _pushed >= PUSH_SEC - 0.0001 or _runs_in(hero, delta):
		# One doorway, one exit: whoever listens changes the room, the door open till then.
		_taken = hero
		_pushed = 0.0
		entered.emit(kind)


## The hero at a run (RUN_IN) or a dash is at the wall within this step.
func _runs_in(hero: Hero, delta: float) -> bool:
	if _open_sec < RUN_IN_AFTER or (_pushed_from < RUN_IN and not hero.is_dashing()):
		return false
	var step := hero.velocity.dot(-global_basis.z) * delta
	return step > 0.0 and to_local(hero.global_position).z - step <= Hero.BODY_RADIUS


## The hero within the reach of its line while it is held: told as he comes, not while he stays.
func _tell_called() -> void:
	var near := _near() > 0.0
	var comes := near and not _called
	_called = near
	if comes:
		called.emit()


## The hero pushing a door shut for maintenance: it rattles, once a push.
func _rattle() -> void:
	var pushing := _pushing_in() != null
	if pushing and not _rattled:
		Events.sfx.emit(&"door_locked", global_position)
	_rattled = pushing


## The player who stands in the doorway (WIDTH by DEPTH before it, his body over its edge) and steers into the wall;
## null none. By his place, not by an area: a dash takes his body off its layer (rules §8г.9) and an area loses him.
## A player without control (stunned, dead, behind a screen) asks for no walk at all.
func _pushing_in() -> Hero:
	var hero := _hero()
	if hero == null:
		return null
	var here := to_local(hero.global_position)
	var nearest := Vector2(clampf(here.x, -WIDTH * 0.5, WIDTH * 0.5), clampf(here.z, 0.0, DEPTH))
	if nearest.distance_to(Vector2(here.x, here.z)) > Hero.BODY_RADIUS:
		return null
	var wanted := hero.get_move_input()
	if wanted.length() < PUSH_MIN_INPUT:
		return null
	var into := -global_basis.z
	return hero if wanted.normalized().dot(into) >= cos(deg_to_rad(PUSH_DEG)) - PUSH_EDGE else null

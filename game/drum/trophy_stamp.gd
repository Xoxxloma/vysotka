## Rules §8яф.22 (task 101): «Штемпель»'s plate - the hero's stamp, the Kadrovik's paw in
## his hand. On the spot of a slam: for `delay` s its thin cold white outline on the floor
## and the steel head coming down on it; then the blow - `damage` (the hero's, PlayerDamage,
## tagged Trophies.RUBBER_STAMP) and a stun of `stun` to every enemy standing on the plate
## (a boss's own body never: Trophies.boss_body), no push - and the print «ИСПОЛНЕНО»
## (strings.csv TROPHY_STAMP_WORD) for PRINT_SEC, fading, doing nothing.
## Nothing of it is the Kadrovik's red «ОТКАЗАНО» (the lead, task 101; the critic's
## finding 2): no red outline, no filled plate - a thin cold white line over a dark ink,
## a light steel head, white letters. Its materials kept for the game (warm()).
## No class_name: TrophiesKadr's PLATE.
extends Node3D

const WORD_KEY := &"TROPHY_STAMP_WORD"
## The head over the plate as it begins (m), its thickness, its share of the plate.
const HEAD_REST := 2.6
const HEAD_THICK := 0.3
const HEAD_SHARE := 0.62
## After the blow the head rises in this long and is gone.
const RISE_SEC := 0.3
## The print lies this long, its last FADE_SEC fading.
const PRINT_SEC := 2.0
const FADE_SEC := 0.6
## The outline: cold white over a wider dark ink, just over the floor (m).
const LINE := Color(0.86, 0.92, 1.0)
const INK := Color(0.04, 0.045, 0.06, 0.85)
const LINE_WIDTH := 0.06
const INK_WIDTH := 0.14
const LINE_Y := 0.035
## The outline's opacity while the head comes down (it grows), at the print.
const WARN_ALPHA := Vector2(0.25, 0.7)
const PRINT_ALPHA := 0.9
const STEEL := Color(0.46, 0.49, 0.54)
## The word: cold white letters, a dark outline, a slight tilt the other way from his.
const WORD_COLOR := Color(0.9, 0.95, 1.0)
const WORD_FONT := 72
const WORD_OUTLINE := 12
const WORD_TILT := 8.0
const WORD_MARGIN := 0.07
const SPARKS := 12

enum Phase { FALLING, PRINT, GONE }

var hero: Node
## The plate in the world's XZ.
var rect: Rect2 = Rect2()
var delay: float = 0.3
var damage: float = 0.0
var stun: float = 0.5
## The record (tests): the enemies its blow struck.
var struck: Array[Node3D] = []

var phase: Phase = Phase.FALLING
var _time: float = 0.0
var _head: MeshInstance3D
var _outline: Node3D
var _word: Label3D

static var _line_look: StandardMaterial3D
static var _ink_look: StandardMaterial3D
static var _head_look: StandardMaterial3D
static var _warmed: bool = false


## Call before add_child(): a plate of `size` centred on `centre` (the floor's), its blow
## `p_damage` and `p_stun` after `p_delay` s.
func setup(p_hero: Node, centre: Vector3, size: Vector2, p_delay: float, p_damage: float, p_stun: float) -> Node3D:
	hero = p_hero
	rect = Rect2(Vector2(centre.x, centre.z) - size * 0.5, size)
	delay = maxf(p_delay, 0.0)
	damage = maxf(p_damage, 0.0)
	stun = maxf(p_stun, 0.0)
	return self


func _ready() -> void:
	name = "TrophyStamp"
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, Vector3(rect.get_center().x, 0.0, rect.get_center().y))
	_outline = outline(rect.size)
	add_child(_outline)
	_head = head(rect.size)
	_head.position.y = HEAD_REST
	add_child(_head)
	_set_outline(WARN_ALPHA.x)
	if delay <= 0.0:
		_blow()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	_time += delta
	match phase:
		Phase.FALLING:
			var share := clampf(_time / maxf(delay, 0.001), 0.0, 1.0)
			# Coming down faster and faster, a stamp's fall.
			_head.position.y = lerpf(HEAD_REST, HEAD_THICK * 0.5, share * share)
			_set_outline(lerpf(WARN_ALPHA.x, WARN_ALPHA.y, share))
			if _time >= delay:
				_blow()
		Phase.PRINT:
			_head.position.y = lerpf(HEAD_THICK * 0.5, HEAD_REST, clampf(_time / RISE_SEC, 0.0, 1.0))
			_head.visible = _time < RISE_SEC
			var fade := clampf((_time - (PRINT_SEC - FADE_SEC)) / FADE_SEC, 0.0, 1.0)
			_set_outline(PRINT_ALPHA * (1.0 - fade))
			if _word != null:
				_word.transparency = fade
			if _time >= PRINT_SEC:
				phase = Phase.GONE
				queue_free()


func covers(world_point: Vector3) -> bool:
	return rect.has_point(Vector2(world_point.x, world_point.z))


## The enemies standing on the plate now (alive, out of their spawn, not a boss's own body).
func standing() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := TrophyDesync.alive_of(node.get_instance_id())
		if enemy == null or Trophies.boss_body(enemy) or not covers(enemy.global_position):
			continue
		if enemy is Enemy and not (enemy as Enemy).is_active():
			continue
		out.append(enemy)
	return out


## The head down: every enemy on the plate struck and stunned; the print.
func _blow() -> void:
	phase = Phase.PRINT
	_time = 0.0
	_head.position.y = HEAD_THICK * 0.5
	var centre := global_position
	for enemy in standing():
		var away := Vector3(enemy.global_position.x - centre.x, 0.0, enemy.global_position.z - centre.z)
		if damage > 0.0 and Trophies.blow(hero, enemy, damage, away.normalized() if away.length() > 0.01 else Vector3.BACK, 0.0, Trophies.RUBBER_STAMP):
			struck.append(enemy)
		if stun > 0.0 and TrophyDesync.alive_of(enemy.get_instance_id()) != null and enemy.has_method(&"stun"):
			enemy.call(&"stun", stun)
	Events.sfx.emit(&"press_slam", centre)
	if is_inside_tree() and get_parent() != null:
		ChamberFx.sparks_burst(get_parent(), centre + Vector3(0.0, 0.1, 0.0), SPARKS, 3.0, 0.35)
	_word = word(rect.size)
	add_child(_word)
	_set_outline(PRINT_ALPHA)


func _set_outline(alpha: float) -> void:
	if _outline == null:
		return
	for part in _outline.get_children():
		(part as GeometryInstance3D).transparency = 1.0 - clampf(alpha, 0.0, 1.0)


## The plate's thin outline: four strips of cold white over four wider of dark ink.
static func outline(size: Vector2) -> Node3D:
	_make_looks()
	var holder := Node3D.new()
	holder.name = "Outline"
	for part: Array in [[_ink_look, INK_WIDTH, "Ink", 0.0], [_line_look, LINE_WIDTH, "Line", 0.002]]:
		var width: float = part[1]
		for side in 4:
			var along_x := side < 2
			var strip := MeshInstance3D.new()
			strip.name = "%s%d" % [part[2], side]
			var box := BoxMesh.new()
			box.size = Vector3(size.x + width if along_x else width, 0.005, width if along_x else size.y + width)
			strip.mesh = box
			strip.material_override = part[0]
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sign_of := -1.0 if side % 2 == 0 else 1.0
			strip.position = Vector3(0.0 if along_x else sign_of * size.x * 0.5, LINE_Y + float(part[3]), sign_of * size.y * 0.5 if along_x else 0.0)
			holder.add_child(strip)
	return holder


## The steel head coming down.
static func head(size: Vector2) -> MeshInstance3D:
	_make_looks()
	var mesh := MeshInstance3D.new()
	mesh.name = "Head"
	var box := BoxMesh.new()
	box.size = Vector3(size.x * HEAD_SHARE, HEAD_THICK, size.y * HEAD_SHARE)
	mesh.mesh = box
	mesh.material_override = _head_look
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


## «ИСПОЛНЕНО» flat on the floor, its letters inside the plate.
static func word(size: Vector2) -> Label3D:
	var label := Label3D.new()
	label.name = "Word"
	label.text = text()
	label.font_size = WORD_FONT
	label.outline_size = WORD_OUTLINE
	label.modulate = WORD_COLOR
	label.outline_modulate = INK
	label.rotation_degrees = Vector3(-90.0, 0.0, WORD_TILT)
	label.position.y = LINE_Y + 0.01
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.pixel_size = word_pixel_size(size, label.font)
	return label


## The print's word (strings.csv: one line to change it).
static func text() -> String:
	return Strings.of(WORD_KEY)


## The word's pixel_size for a plate of `size`: its letters, turned WORD_TILT, inside the
## plate less WORD_MARGIN a side (as the Kadrovik's stamp measures its own).
static func word_pixel_size(size: Vector2, font: Font = null) -> float:
	var used: Font = font if font != null else ThemeDB.fallback_font
	var line := used.get_string_size(text(), HORIZONTAL_ALIGNMENT_CENTER, -1, WORD_FONT)
	var letters := Vector2(line.x, used.get_height(WORD_FONT)) + Vector2.ONE * WORD_OUTLINE
	var c := absf(cos(deg_to_rad(WORD_TILT)))
	var s := absf(sin(deg_to_rad(WORD_TILT)))
	var turned := Vector2(letters.x * c + letters.y * s, letters.x * s + letters.y * c)
	var room := size * (1.0 - 2.0 * WORD_MARGIN)
	return maxf(minf(room.x / maxf(turned.x, 1.0), room.y / maxf(turned.y, 1.0)), 0.0)


static func _make_looks() -> void:
	if _line_look != null:
		return
	_line_look = ChamberFx._unshaded(LINE)
	_line_look.render_priority = 1
	_ink_look = ChamberFx._unshaded(INK)
	_head_look = StandardMaterial3D.new()
	_head_look.albedo_color = STEEL
	_head_look.metallic = 0.6
	_head_look.roughness = 0.35


## Engineering §7: the outline, the head and the word drawn once a game under the floor
## at `at` under `parent` (a fighting room's build).
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.name = "StampWarmup"
	holder.top_level = true
	parent.add_child(holder)
	holder.global_position = at + Vector3(0.0, -4.0, 0.0)
	var lines := outline(Vector2.ONE)
	holder.add_child(lines)
	for part in lines.get_children():
		(part as GeometryInstance3D).transparency = 0.5
	holder.add_child(head(Vector2.ONE))
	var letters := word(Vector2.ONE)
	letters.transparency = 0.5
	holder.add_child(letters)
	parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(holder.queue_free)

## Rules §8яд (the author's task 25, section 10) with §8яд.5-5б: an enemy's
## health bar over its head, turned to the camera, thin. Its length by the
## enemy's kind: short - the creep, the shock-worker, the jumper, the kamikaze;
## middle - the shooter, the healer, the welder, the inspector, the fixer, the
## fused, a roof antenna (any other); long - the brute, the loader, every
## elite. The bosses (the Trio, the Brigade and its five, the core) have none
## over them: their big bar is the HUD's (GameHud.set_boss_bar).
##
## Red (the enemies'); a phantom's violet while it glows (in a breakdown it
## looks as the real ones - its bar red too, else it would give it away). Full -
## its fill dim (`bars/dim` 0.35) on its dark back (the back whole, or a full bar
## is lost on the floor - frames of a run), hurt - bright (§8яд.5б). What a blow took flashes
## white, holds `bars/trail_hold` 0.4 s and slides away in `bars/trail_slide`.
## The armour of the brute and the loader (BruteArmor): a steel row of its 10
## cells over the bar, a cell out with every blow counted (§8яд.5, the same
## count), all at once when a shot or a hazard breaks it; a cell going out
## flashes white as the bar's trail does. An elite's shield: a steel-white
## shield at the bar's left end while it holds (not amber: ochre is the
## allies'). A wound that bleeds (Actor.bleeding): one pale drop at the right
## end while there is any, whatever left it (no red: it would read as more health).
##
## It never covers the hero's chamber mark or his caption (ChamberMark,
## HeroCaption): drawn under them (render priority), and faded to
## `bars/cover_alpha` while it stands over either on the screen.
## Settings.health_bars(): always (the default), after a hit - shown
## `bars/hurt_sec` 3 s after its last (§8яд.5а), fading out over FADE_SEC - or off.
## Hidden while the enemy spawns and once it is dead.
##
## A child of its enemy (its colour is the enemy's to QA's colour test), group
## GROUP; top_level - it follows the enemy's position, its basis the camera's.
## Every part a quad of its own StandardMaterial3D (unshaded, no depth test);
## the dim and the fades by GeometryInstance3D.transparency.
class_name EnemyHealthBar
extends Node3D

const GROUP := &"enemy_health_bars"
const NODE_NAME := "HealthBar"
const TUNING: Dictionary[StringName, float] = {
	## §8яд.5б: a full bar this bright; a hurt one whole.
	&"bars/dim": 0.35,
	## Section 10: the part a blow took - white this long, then sliding away.
	&"bars/trail_hold": 0.4,
	&"bars/trail_slide": 0.2,
	## §8яд.5а: «после урона» - shown this long after the last hit.
	&"bars/hurt_sec": 3.0,
	## Over the top of its hurtbox this far, metres.
	&"bars/above": 0.35,
	## The lengths, metres, and the bar's thickness.
	&"bars/short": 0.7,
	&"bars/middle": 1.0,
	&"bars/long": 1.4,
	&"bars/thick": 0.08,
	## Over the hero's mark or caption it is this visible.
	&"bars/cover_alpha": 0.15,
}
const SHORT_ROLES: Array[StringName] = [&"creep", &"shock", &"jumper", &"kamikaze"]
## Rules §8яе.3: the Host's copy a long one, as an elite's.
const LONG_ROLES: Array[StringName] = [&"brute", &"loader", &"host_copy", &"orchestra"]
const KIND_SHORT := &"short"
const KIND_MIDDLE := &"middle"
const KIND_LONG := &"long"
const RED := Palette.DANGER
const VIOLET := Palette.GLITCH
const TRAIL := Color(1.0, 1.0, 1.0)
const BACK := Color(0.04, 0.04, 0.05, 0.8)
## The armour's cells: lit steel, out dark; the shield steel white.
const STEEL := Color(0.78, 0.8, 0.84)
const STEEL_OUT := Color(0.16, 0.17, 0.19, 0.85)
const SHIELD_COLOR := Guards.WORD_COLOR
## The back's margin round the fill, metres.
const BORDER := 0.015
## The armour's row: this thick, this far over the bar, this gap between cells.
const CELL_THICK := 0.05
const CELL_GAP_Y := 0.02
const CELL_GAP_X := 0.018
## The shield's mark: this big, left of the bar.
const SHIELD_SIZE := 0.17
const SHIELD_PX := 48
## The wound's drop: this big, right of the bar; its picture's side, its dark rim's width (px).
const DROP_SIZE := 0.24
const DROP_PX := 64
const DROP_RIM := 6.0
const DROP_COLOR := Guards.WORD_COLOR
## The hurt mode's fade, and a fade's pace on and off (alpha a second).
const FADE_SEC := 0.3
const FADE_RATE := 6.0
## Under the hero's labels (theirs 0).
const PRIORITY := -2
## The hero's mark and caption on the screen, metres round their points.
const MARK_HALF := Vector2(0.45, 0.22)
const CAPTION_SIZE := Vector2(2.2, 0.4)
## Its height is looked at again this often (an elite grows, a model comes).
const HEIGHT_EVERY := 0.5
## Without a hurtbox's shape: this high over its feet.
const HEIGHT_DEFAULT := 2.2

static var _shield_texture: ImageTexture
## One paint of the bars' kind, held for good (engineering §11.1): their shader goes with the last bar's
## paint, and the next enemy to come in had it compiled anew, some 8 ms of that frame.
static var _paint_kept: StandardMaterial3D
## The drop's paint, one for every bar: made with the kept one, none in a fight.
static var _drop_paint: StandardMaterial3D

var enemy: Enemy
var kind: StringName = KIND_MIDDLE
var _back: MeshInstance3D
var _fill: MeshInstance3D
var _trail: MeshInstance3D
var _fill_material: StandardMaterial3D
var _cells: Array[MeshInstance3D] = []
var _cell_materials: Array[StandardMaterial3D] = []
var _cell_flash: Array[float] = []
var _shield: MeshInstance3D
var _drop: MeshInstance3D
var _length: float = 1.0
var _height: float = HEIGHT_DEFAULT
var _height_left: float = 0.0
## The hp share shown, the trail's end, its hold left, its slide's pace.
var _share: float = 1.0
var _trail_share: float = 1.0
var _trail_hold: float = 0.0
var _slide_pace: float = 0.0
## Seconds since its last hit (the hurt mode).
var _since_hit: float = INF
## The fill's brightness (dim when full) and the whole bar's being seen (the
## mode, the hero's labels).
var _alpha: float = 1.0
var _fade: float = 1.0
var _cells_lit: int = -1
var _violet: bool = false
## The hero whose labels it fades under: the group read once and again on a change (§11.2).
var _heroes: GroupList


## A bar over `enemy` (made once; none for a boss). Called by EnemyBars when
## the enemy is ready (its Health there).
static func attach(target: Enemy) -> EnemyHealthBar:
	if target == null or not wants_bar(target) or target.health == null:
		return null
	var had := target.get_node_or_null(NODE_NAME) as EnemyHealthBar
	if had != null:
		return had
	var bar := EnemyHealthBar.new()
	bar.name = NODE_NAME
	bar.enemy = target
	target.add_child(bar)
	return bar


## The bars' shader built and held, before the first enemy (EnemyBars, as the HUD comes); the paint that holds it.
static func warm() -> StandardMaterial3D:
	if _paint_kept == null:
		_paint_kept = _material(RED)
		_paint_kept.get_rid()  # asked for its RID, a material builds its shader at once
		_drop_paint = _material(DROP_COLOR)
		_drop_paint.albedo_texture = _drop_texture()
	return _paint_kept


## The bar of `target`, null when none.
static func of(target: Node) -> EnemyHealthBar:
	return target.get_node_or_null(NODE_NAME) as EnemyHealthBar if target != null else null


## Every enemy has one but a boss's own body (its big bar is the HUD's) and a harmless one (red is danger).
static func wants_bar(target: Enemy) -> bool:
	return not target.has_trait(Traits.BOSS_BODY) and not target.has_trait(Traits.HARMLESS)


## The length's kind of `target` (section 10).
static func kind_of(target: Enemy) -> StringName:
	if target.is_elite or LONG_ROLES.has(target.role):
		return KIND_LONG
	if SHORT_ROLES.has(target.role):
		return KIND_SHORT
	return KIND_MIDDLE


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The height over `target`'s feet of the top of its bar - the armour's row
## included.
static func top_over(target: Enemy) -> float:
	return _top_of(target) + tuned(&"bars/above") + tuned(&"bars/thick") * 0.5 + BORDER + CELL_GAP_Y + CELL_THICK


func _ready() -> void:
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	for key: StringName in TUNING:
		tuned(key)
	add_to_group(GROUP)
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	kind = kind_of(enemy)
	_length = tuned(StringName("bars/" + String(kind)))
	var thick := tuned(&"bars/thick")
	_back = _quad("Back", BACK, Vector2(_length + BORDER * 2.0, thick + BORDER * 2.0), true)
	# The fill and the trail a metre wide, scaled to their shares (_span).
	_trail = _quad("Trail", TRAIL, Vector2(1.0, thick))
	_fill_material = _material(RED)
	_fill = _quad("Fill", RED, Vector2(1.0, thick), false, _fill_material)
	_share = _hp_share()
	_trail_share = _share
	if enemy.health != null:
		enemy.health.damaged.connect(_on_damaged)
		enemy.health.died.connect(_on_died)
	_build_armor()
	_build_shield()
	_build_drop()
	_height = _top_of(enemy) + tuned(&"bars/above")
	_place()
	_draw()
	_fade = _wanted_fade()
	_alpha = _wanted_alpha()
	visible = enemy.is_active() and _fade > 0.001
	_apply_alpha()


## The bar's length, metres (tests).
func length() -> float:
	return _length


## How far off its middle the marks at its ends reach, metres.
func reach() -> float:
	return _length * 0.5 + BORDER + DROP_SIZE


## What it shows now (tests, the probe): {share, trail, color, alpha, cells, cells_lit, shield, shown}.
func shown() -> Dictionary:
	return {
		"share": _share, "trail": _trail_share, "color": _fill_material.albedo_color,
		"alpha": _alpha if visible else 0.0, "fade": _fade if visible else 0.0,
		"cells": _cells.size(), "cells_lit": maxi(_cells_lit, 0),
		"shield": _shield != null and _shield.visible, "shown": visible and _fade > 0.001,
	}


func _on_damaged(_hit: HitInfo) -> void:
	_since_hit = 0.0


func _on_died(_hit: HitInfo) -> void:
	visible = false


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		return
	_since_hit += delta
	_height_left -= delta
	if _height_left <= 0.0:
		_height_left = HEIGHT_EVERY
		_height = _top_of(enemy) + tuned(&"bars/above")
	_follow_share(delta)
	_follow_armor(delta)
	_place()
	_draw()
	_fade = move_toward(_fade, _wanted_fade(), FADE_RATE * delta)
	_alpha = move_toward(_alpha, _wanted_alpha(), FADE_RATE * delta)
	if _mode() == Settings.BARS_OFF:
		_fade = 0.0
		_alpha = 0.0
	visible = enemy.is_active() and _fade > 0.001
	_apply_alpha()


## The share of its health now.
func _hp_share() -> float:
	return clampf(enemy.health.hp / maxf(enemy.health.max_hp, 0.001), 0.0, 1.0)


## The share follows its health: a loss leaves the white trail (held, then
## sliding); a gain moves both.
func _follow_share(delta: float) -> void:
	var now := _hp_share()
	if now < _share - 0.0001:
		_trail_share = maxf(_trail_share, _share)
		_trail_hold = tuned(&"bars/trail_hold")
		_slide_pace = 0.0
	_share = now
	if _trail_share < _share:
		_trail_share = _share
	if _trail_hold > 0.0:
		_trail_hold -= delta
		return
	if _trail_share > _share:
		if _slide_pace <= 0.0:
			_slide_pace = (_trail_share - _share) / maxf(tuned(&"bars/trail_slide"), 0.001)
		_trail_share = move_toward(_trail_share, _share, _slide_pace * delta)


## How much of the whole bar is seen (its back, the armour's cells, the
## shield's mark): the mode - none when off, after a hit for its seconds - and
## faded over the hero's labels.
func _wanted_fade() -> float:
	var mode := _mode()
	if mode == Settings.BARS_OFF:
		return 0.0
	var fade := 1.0
	if mode == Settings.BARS_HURT:
		var hurt := tuned(&"bars/hurt_sec")
		if _since_hit > hurt + FADE_SEC:
			return 0.0
		if _since_hit > hurt:
			fade = 1.0 - (_since_hit - hurt) / FADE_SEC
	if _over_hero_labels():
		fade = minf(fade, clampf(tuned(&"bars/cover_alpha"), 0.0, 1.0))
	return fade


## How bright its fill is: dim (`bars/dim`) while full, whole once hurt - never
## more than the bar is seen (§8яд.5б: the full ones dim, the hurt ones bright).
func _wanted_alpha() -> float:
	var hurt_now := _share < 0.9999 or _trail_share > _share + 0.0001 or (_cells.size() > 0 and _cells_lit < _cells.size())
	var alpha := 1.0 if hurt_now else clampf(tuned(&"bars/dim"), 0.0, 1.0)
	return minf(alpha, _wanted_fade())


func _mode() -> int:
	return Settings.health_bars()


## Over its enemy's head, its basis the camera's (the camera does not turn).
func _place() -> void:
	var at := enemy.global_position + Vector3.UP * _height
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	var basis := camera.global_basis.orthonormalized() if camera != null else Basis.IDENTITY
	global_transform = Transform3D(basis, at)


## The fill and the trail as the shares stand, the colour (a glowing phantom's violet).
func _draw() -> void:
	_violet = _glowing_phantom()
	var color := VIOLET if _violet else RED
	if _fill_material.albedo_color != color:
		_fill_material.albedo_color = color
	_span(_fill, 0.0, _share)
	_span(_trail, _share, _trail_share)


## `mesh` from `from` to `to` of the bar's length (shares), left to right.
func _span(mesh: MeshInstance3D, from: float, to: float) -> void:
	var width := maxf(to - from, 0.0) * _length
	mesh.visible = width > 0.0005
	mesh.scale = Vector3(maxf(width, 0.0001), 1.0, 1.0)
	mesh.position = Vector3(-_length * 0.5 + (from * _length) + width * 0.5, 0.0, mesh.position.z)


func _glowing_phantom() -> bool:
	return enemy.bar_glitch.is_valid() and enemy.bar_glitch.call() == true


## The armour's row (Enemy.armor_row), its cells left to right.
func _build_armor() -> void:
	var count := enemy.armor_row().y
	if count <= 0:
		return
	var thick := tuned(&"bars/thick")
	var cell := (_length - CELL_GAP_X * float(count - 1)) / float(count)
	var y := thick * 0.5 + BORDER + CELL_GAP_Y + CELL_THICK * 0.5
	for i in count:
		var material := _material(STEEL)
		var quad := _quad("Cell%d" % (i + 1), STEEL, Vector2(cell, CELL_THICK), false, material)
		quad.position = Vector3(-_length * 0.5 + cell * 0.5 + float(i) * (cell + CELL_GAP_X), y, 0.0)
		_cells.append(quad)
		_cell_materials.append(material)
		_cell_flash.append(0.0)
	_cells_lit = count


## The cells as the armour's count stands: one going out flashes white, then
## goes dark; broken - all of them, then the row is gone.
func _follow_armor(delta: float) -> void:
	if _cells.is_empty():
		return
	var row := enemy.armor_row()
	var lit := row.x
	var hold := tuned(&"bars/trail_hold")
	if lit < _cells_lit:
		for i: int in range(lit, _cells_lit):
			_cell_flash[i] = hold
		_cells_lit = lit
	var flashing := false
	for i: int in _cells.size():
		_cell_flash[i] = maxf(_cell_flash[i] - delta, 0.0)
		var color := STEEL if i < _cells_lit else (TRAIL if _cell_flash[i] > 0.0 else STEEL_OUT)
		if _cell_materials[i].albedo_color != color:
			_cell_materials[i].albedo_color = color
		flashing = flashing or _cell_flash[i] > 0.0
	# Broken: the row goes once its flash is over.
	if row.y <= 0 and not flashing:
		for quad: MeshInstance3D in _cells:
			quad.queue_free()
		_cells.clear()
		_cell_materials.clear()
		_cell_flash.clear()
		_cells_lit = 0


## The shield's mark at the bar's left end while an elite's shield holds.
func _build_shield() -> void:
	if enemy.guard_of(EliteShield) == null:
		return
	_shield = _quad("Shield", SHIELD_COLOR, Vector2(SHIELD_SIZE, SHIELD_SIZE))
	var material := _shield.material_override as StandardMaterial3D
	material.albedo_texture = shield_texture()
	_shield.position = Vector3(-_length * 0.5 - BORDER - SHIELD_SIZE * 0.6, 0.0, 0.0)


func _shield_holds() -> bool:
	var shield := enemy.guard_of(EliteShield) as EliteShield
	return shield != null and shield.is_intact()


## The wound's drop at the bar's right end, the shield's mark across from it (_apply_alpha shows it).
func _build_drop() -> void:
	warm()
	_drop = _quad("Drop", DROP_COLOR, Vector2(DROP_SIZE, DROP_SIZE), false, _drop_paint)
	_drop.position = Vector3(_length * 0.5 + BORDER + DROP_SIZE * 0.5, 0.0, 0.0)


## The fill and the trail as bright as `_alpha`; the back, the cells, the
## shield's mark and the drop as seen as `_fade`.
func _apply_alpha() -> void:
	if _shield != null:
		_shield.visible = _shield_holds()
	_drop.visible = enemy.bleeding
	var signal_through := 1.0 - clampf(_alpha, 0.0, 1.0)
	var frame_through := 1.0 - clampf(_fade, 0.0, 1.0)
	for part in [_trail, _fill]:
		(part as GeometryInstance3D).transparency = signal_through
	for part in [_back, _shield, _drop] + _cells:
		if part != null and is_instance_valid(part):
			(part as GeometryInstance3D).transparency = frame_through


## True while it stands over the hero's chamber mark or his caption on the screen.
func _over_hero_labels() -> bool:
	if not visible and _alpha <= 0.0:
		return false
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	var hero := _heroes.first() as Node3D if is_inside_tree() else null
	if camera == null or hero == null:
		return false
	var mine := _screen_rect(camera, global_position, Vector2(reach(), tuned(&"bars/thick") + CELL_THICK * 2.0))
	var mark := hero.get_node_or_null(^"ChamberMark") as Node3D
	if mark != null and mark.visible and mark.is_inside_tree():
		if mine.intersects(_screen_rect(camera, mark.global_position, MARK_HALF)):
			return true
	var caption := hero.get_node_or_null(^"HeroCaption") as Node3D
	if caption != null and caption.visible and caption.is_inside_tree():
		var right := camera.global_basis.x * CAPTION_SIZE.x * 0.5
		if mine.intersects(_screen_rect(camera, caption.global_position + right, CAPTION_SIZE * 0.5)):
			return true
	return false


## The screen's rectangle round `at`, `half` metres along the camera's right and up.
static func _screen_rect(camera: Camera3D, at: Vector3, half: Vector2) -> Rect2:
	var right := camera.global_basis.x * half.x
	var up := camera.global_basis.y * half.y
	var a := camera.unproject_position(at - right - up)
	var b := camera.unproject_position(at + right + up)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs())


## The top of `target`'s hurtbox over its feet, metres (its shapes as they are grown).
static func _top_of(target: Enemy) -> float:
	var top := -INF
	var box := target.hurtbox if target.hurtbox != null else null
	if box != null:
		for child in box.get_children():
			var shape_node := child as CollisionShape3D
			if shape_node == null or shape_node.shape == null:
				continue
			var half := 0.0
			var capsule := shape_node.shape as CapsuleShape3D
			var cylinder := shape_node.shape as CylinderShape3D
			var sphere := shape_node.shape as SphereShape3D
			var cube := shape_node.shape as BoxShape3D
			if capsule != null:
				half = capsule.height * 0.5
			elif cylinder != null:
				half = cylinder.height * 0.5
			elif sphere != null:
				half = sphere.radius
			elif cube != null:
				half = cube.size.y * 0.5
			var point := shape_node.global_transform * Vector3(0.0, half, 0.0)
			top = maxf(top, point.y - target.global_position.y)
	return top if top > 0.0 else HEIGHT_DEFAULT


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = PRIORITY
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


## A quad of `size` in the bar's plane (its +Z the camera's back): its own
## material of `color` (or `material`), behind (`back`) or before the rest.
func _quad(part_name: String, color: Color, size: Vector2, back: bool = false, material: StandardMaterial3D = null) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.name = part_name
	var mesh := QuadMesh.new()
	mesh.size = size
	quad.mesh = mesh
	var own := material if material != null else _material(color)
	# Within the bar the parts sort by their order: the back first.
	own.render_priority = PRIORITY - 1 if back else PRIORITY
	quad.material_override = own
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = Vector3(0.0, 0.0, -0.001 if back else 0.0)
	quad.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(quad)
	return quad


## The shield's mark: a heater shield, white, SHIELD_PX square (made once).
static func shield_texture() -> ImageTexture:
	if _shield_texture != null:
		return _shield_texture
	var image := Image.create(SHIELD_PX, SHIELD_PX, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var half := float(SHIELD_PX) * 0.5
	for y: int in SHIELD_PX:
		var v := float(y) / float(SHIELD_PX - 1)
		# Straight sides down to 55 %, then narrowing to the point.
		var width := 0.42 if v < 0.55 else 0.42 * (1.0 - (v - 0.55) / 0.45)
		var edge := width * float(SHIELD_PX)
		for x: int in SHIELD_PX:
			var off := absf(float(x) + 0.5 - half)
			if v > 0.06 and off <= edge:
				# A dark rim one px inside its edge, so it reads on a light floor.
				var rim := off > edge - 2.0 or v < 0.11 or (v > 0.55 and off > edge - 2.5)
				image.set_pixel(x, y, Color(0.08, 0.08, 0.1, 1.0) if rim else Color(1.0, 1.0, 1.0, 1.0))
	_shield_texture = ImageTexture.create_from_image(image)
	return _shield_texture


## The drop's picture, white in a dark rim: a point over a round belly, by the distance to its edge.
static func _drop_texture() -> ImageTexture:
	var image := Image.create(DROP_PX, DROP_PX, false, Image.FORMAT_RGBA8)
	var tip := Vector2(0.5, 0.02) * DROP_PX
	var belly := Vector2(0.5, 0.65) * DROP_PX
	var radius := 0.33 * DROP_PX
	var side := asin(radius / tip.distance_to(belly))
	for y: int in DROP_PX:
		for x: int in DROP_PX:
			var at := Vector2(x + 0.5, y + 0.5)
			var off := Vector2(absf(at.x - tip.x), at.y - tip.y).rotated(side)
			# Over the points where the sides touch the belly - the sides, under them - the belly.
			var out := off.x if off.y < tip.distance_to(belly) * cos(side) else at.distance_to(belly) - radius
			var lit := clampf(0.5 - DROP_RIM - out, 0.0, 1.0)
			image.set_pixel(x, y, Color(Color(0.08, 0.08, 0.1).lerp(Color.WHITE, lit), clampf(0.5 - out, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

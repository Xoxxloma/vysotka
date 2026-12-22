## Rules §8яв.1 (the author's task 24, D-075) with the critic's §8яв.3а: the
## inspector of quality control (контролёр ОТК) - tier 2's support, in the
## healer's place. It heals nobody. Rules §8ял.3 (the author after task 30:
## «что делает длинный высокий крип, вообще непонятно»; his answer «метка + сам
## бьёт»): it keeps `inspector/keep_min` 5 - `inspector/keep_max` 6 m from the
## hero (was 8-10). Every `inspector/period` 4 s, stamp to stamp (was 6; the
## first `inspector/first` after it comes), it raises its stamp `inspector/warn`
## 0.5 s (inside the period), then, if it sees him (a clear line,
## `inspector/reach` 12 m), the stamp flies at him - a seal seen in the air,
## `inspector/seal_flight` 0.3 s; a cover on its way stops it (it saves him, as
## ever). The mark lasts `inspector/mark_sec` 5 s; a second stamp renews it,
## never doubles it. While it lasts every enemy's blow on the hero from within
## `inspector/near` 8 m of him does ×(1 + `inspector/boost` 0.25) - not a
## hazard's, the pit's, a phantom's or a boss's - and those enemies pulse red
## (Inspector.boosted, CharacterVisual): who hits harder is seen. Over his head,
## above the chamber's mark (§8яд.5б), the red seal «БРАК» with its ring of the
## seconds left; GameHud's red frame and «БРАК +25 %» (STAMP_DEFECT: a danger) as
## before; the run's first mark - a hint (FirstHints, HINT_INSPECTOR). A blow of
## the hero's on the inspector takes the mark off. His teal stays.
## Its own blow, close: the hero within `inspector/blow_reach` 2.2 m - a red arc
## of `inspector/blow_arc` 90° on the floor `inspector/blow_warn` 0.6 s, then the
## stamp swung: `inspector/blow_damage` 15 and a push; `inspector/blow_rest` 2 s
## to the next. §8ял.1: it never waits behind a cover - without a line to the
## hero ai/no_sight_sec it presses (Enemy.press_for_sight).
## Health `inspector/hp` - the healer's 35 (tier 2 scales it). Task 28, §5: its
## look its own model (InspectorLook: 2.7 m, the stamp in its right hand, the
## clipboard in its left, the goggles), its body a capsule 2.7 m, radius 0.35;
## without the model (the capsules asked for, a clone without LFS) the old
## primitives - a clipboard stamp, loupe goggles - on the capsule.
class_name Inspector
extends Support

const ROLE := &"inspector"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"inspector/hp": 35.0,
	&"inspector/speed": 4.9,
	&"inspector/keep_min": 5.0,
	&"inspector/keep_max": 6.0,
	&"inspector/first": 3.0,
	&"inspector/period": 4.0,
	&"inspector/warn": 0.5,
	&"inspector/seal_flight": 0.3,
	&"inspector/reach": 12.0,
	&"inspector/mark_sec": 5.0,
	&"inspector/near": 8.0,
	&"inspector/boost": 0.25,
	&"inspector/blow_warn": 0.6,
	&"inspector/blow_arc": 90.0,
	&"inspector/blow_reach": 2.2,
	&"inspector/blow_damage": 15.0,
	&"inspector/blow_knockback": 10.0,
	&"inspector/blow_rest": 2.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"inspector/blow_damage"]
## The healer's keys its machinery reads, read as its own.
const KEYS: Dictionary[StringName, StringName] = {
	&"support/hp": &"inspector/hp", &"support/speed": &"inspector/speed",
	&"support/keep_min": &"inspector/keep_min", &"support/keep_max": &"inspector/keep_max",
}
## The word of the stamp (the strings table).
const STAMP_KEY := &"STAMP_DEFECT"
## A blow of the hero's that takes the mark off.
const HEROS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## Its look's parts: the stamp's board, the goggles (no signal colour).
const BOARD := Color(0.62, 0.6, 0.55)
const GOGGLES := Color(0.18, 0.19, 0.21)
## The capsule without the model (2.7 m): the primitives' heights the healer's
## 1.8 m ones times this.
const TALL := 1.5
## The board raised this much in the stamp's windup.
const RAISED := 0.45
## §8ял.3: the seal in flight - its radius, where it leaves the raised hand,
## where on the hero it lands, how high its arc goes.
const SEAL_RADIUS := 0.2
const SEAL_HAND := Vector3(0.0, 2.1, 0.0)
const SEAL_HAND_OUT := 0.45
const SEAL_CHEST := 1.2
const SEAL_ARC := 0.5
## The tag of its own blow (the run log).
const BLOW_TAG := &"stamp_blow"
## §8ял.3: the pulse of the enemies the mark makes harder - faster and stronger
## than the healer's aura's rim (AuraLook.GLOW_SHADER's): who hits harder.
const BOOST_PERIOD := 0.5
const BOOST_GLOW := Vector2(0.25, 0.95)


## The mark «БРАК» on the hero: a node beside him (in the room, not in his
## tree: his teal stays his own), following him, his health's pre_hit while it
## lasts (the one there before asked first). One at a time: a second stamp renews it.
## §8ял.3: seen over his head - the red seal «БРАК» (WORD_NAME) above the
## chamber's mark, its ring (RING_NAME) the seconds left going round.
class Mark:
	extends Node3D

	const GROUP := &"defect_marks"
	const WORD_NAME := "Word"
	const RING_NAME := "TimerRing"
	## Over his head, above the chamber's mark (Drum.MARK_HEIGHT 2.55, its icon).
	const HEIGHT := 3.5
	const FONT := 40
	const OUTLINE := 12
	const PIXEL := 0.008
	## The ring round the word: its radius and width (m), its segments.
	const RING_RADIUS := 0.62
	const RING_WIDTH := 0.07
	const RING_SEGMENTS := 48
	## A stamp (a new mark or a renewed one): the word lands from this big in POP_SEC.
	const POP_SCALE := 1.7
	const POP_SEC := 0.15
	const OUTLINE_COLOR := Color(0.08, 0.02, 0.02)

	## The mark on the hero now (one at a time), for the look's per-frame asks.
	static var current: Mark

	var hero: Player
	var left: float = 0.0
	## True from its stamp until the HUD is told it is gone (inspector_mark_changed).
	var told_on: bool = false
	var word: Label3D
	var ring: MeshInstance3D
	var _previous: Callable = Callable()
	var _ring_mesh: ImmediateMesh
	var _pop: float = 0.0

	func _ready() -> void:
		add_to_group(GROUP)
		top_level = true
		current = self
		_build()
		_follow()

	func hook() -> void:
		if hero == null or hero.health == null:
			return
		_previous = hero.health.pre_hit
		hero.health.pre_hit = _boost
		# His room gone (a test's cleanup, the run's end): the mark with him at
		# once - never left alone out of his tree (it hangs beside him, not in him).
		if not hero.tree_exiting.is_connected(take_off):
			hero.tree_exiting.connect(take_off, CONNECT_ONE_SHOT)

	## A stamp landed: the word lands again (a new mark or a renewed one).
	func stamped() -> void:
		_pop = POP_SEC

	func _physics_process(delta: float) -> void:
		left -= delta
		if left <= 0.0 or hero == null or not is_instance_valid(hero) or hero.health.is_dead():
			take_off()
			return
		_follow()

	func _process(delta: float) -> void:
		_follow()
		if word != null:
			_pop = maxf(_pop - delta, 0.0)
			var grown := lerpf(1.0, POP_SCALE, _pop / POP_SEC)
			word.scale = Vector3.ONE * grown
		_draw_ring()

	func _follow() -> void:
		# (Out of his tree - his room gone - he has no place to follow: take_off
		# is on its way, tree_exiting.)
		if hero != null and is_instance_valid(hero) and hero.is_inside_tree() and is_inside_tree():
			global_position = hero.global_position

	## The share of the mark still to last (1 a fresh one).
	func share_left() -> float:
		return clampf(left / maxf(Inspector.tuned(&"inspector/mark_sec"), 0.001), 0.0, 1.0)

	## The mark gone: his health's pre_hit back as it was.
	func take_off() -> void:
		if hero != null and is_instance_valid(hero) and hero.tree_exiting.is_connected(take_off):
			hero.tree_exiting.disconnect(take_off)
		if hero != null and is_instance_valid(hero) and hero.health != null and hero.health.pre_hit == _boost:
			hero.health.pre_hit = _previous
		left = 0.0
		if current == self:
			current = null
		_tell_off()
		# Taken off: no frame more of following him (freed at the frame's end).
		set_process(false)
		set_physics_process(false)
		if not is_queued_for_deletion():
			queue_free()

	## Gone with its room, never taken off: the HUD's red frame with it.
	func _exit_tree() -> void:
		_tell_off()

	## The HUD told the mark is gone (once), unless a newer mark is on him already.
	func _tell_off() -> void:
		if told_on and (current == self or current == null):
			Events.inspector_mark_changed.emit(false)
		told_on = false

	## Its word (at the health bar, GameHud; over his head).
	func text() -> String:
		return Strings.of(STAMP_KEY)

	func _boost(hit: HitInfo) -> bool:
		if _previous.is_valid():
			var passed: Variant = _previous.call(hit)
			if passed is bool and not passed:
				return false
		if Inspector.boosts(hit, hero):
			hit.amount *= 1.0 + Inspector.tuned(&"inspector/boost")
		return true

	func _build() -> void:
		word = Label3D.new()
		word.name = WORD_NAME
		word.text = text()
		word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		word.no_depth_test = true
		word.fixed_size = false
		word.pixel_size = PIXEL
		word.font_size = FONT
		word.outline_size = OUTLINE
		word.modulate = Palette.DANGER
		word.outline_modulate = OUTLINE_COLOR
		word.render_priority = 2
		word.outline_render_priority = 1
		word.position = Vector3(0.0, HEIGHT, 0.0)
		add_child(word)
		ring = MeshInstance3D.new()
		ring.name = RING_NAME
		_ring_mesh = ImmediateMesh.new()
		ring.mesh = _ring_mesh
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Palette.DANGER
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		paint.no_depth_test = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.render_priority = 2
		ring.material_override = paint
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(0.0, HEIGHT, 0.0)
		add_child(ring)
		_draw_ring()

	## The ring: from the top, clockwise, the share of the mark still to last.
	func _draw_ring() -> void:
		if _ring_mesh == null:
			return
		_ring_mesh.clear_surfaces()
		var share := share_left()
		var steps := maxi(ceili(RING_SEGMENTS * share), 1)
		if share <= 0.0:
			return
		_ring_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in steps + 1:
			var angle := PI * 0.5 - TAU * share * float(i) / float(steps)
			var along := Vector3(cos(angle), sin(angle), 0.0)
			_ring_mesh.surface_add_vertex(along * (RING_RADIUS + RING_WIDTH * 0.5))
			_ring_mesh.surface_add_vertex(along * (RING_RADIUS - RING_WIDTH * 0.5))
		_ring_mesh.surface_end()


var stamps: int = 0
var marks_taken_off: int = 0
## §8ял.3: seals flown and stopped by a cover; its own blows swung.
var seals: int = 0
var seals_stopped: int = 0
var blows: int = 0
var telegraph: Telegraph
var _period_left: float = 0.0
var _warn_left: float = 0.0
var _board: MeshInstance3D
var _board_at: Vector3 = Vector3.ZERO
## The seal in the air (null none): its node, where it left, how far it flew (0-1).
var _seal: MeshInstance3D
var _seal_from: Vector3 = Vector3.ZERO
var _seal_t: float = -1.0
## Its blow: the telegraph's seconds left (-1 none), the rest to the next, its way and sector.
var _blow_warn: float = -1.0
var _blow_rest: float = 0.0
var _blow_aim: Vector3 = Vector3.FORWARD
var _blow_zone: PackedVector2Array = PackedVector2Array()

static var _boost_glow: ShaderMaterial
## Stamps landed on the hero all in all (FirstHints: the hint of the first mark only).
static var stamps_landed: int = 0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	_period_left = tune(&"inspector/first")
	telegraph = make_telegraph()
	_dress()


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_OWN[key])


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Support.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = KEYS.get(key, key)
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"inspector/hp")


## Rules §8як.18: the aura is the tier-1 healer's; its own mechanic the stamp
## (and a hit stuns it, as the healer's beam once did).
func has_aura() -> bool:
	return false


## True while its stamp is raised.
func is_stamping() -> bool:
	return _warn_left > 0.0


## §8ял.3: true while its seal flies at the hero; where it is.
func is_seal_flying() -> bool:
	return _seal_t >= 0.0


func seal_position() -> Vector3:
	return _seal.global_position if _seal != null else Vector3.INF


## §8ял.3: true while its blow's arc is on the floor; seconds of it left.
func is_winding_up() -> bool:
	return _blow_warn >= 0.0


func is_winding() -> bool:
	return is_winding_up()


## Its blow's sector now (world XZ points), as the telegraph draws it.
func blow_zone() -> PackedVector2Array:
	return _blow_zone


## The mark on `hero` now; null with none.
static func mark_of(hero: Node) -> Mark:
	if hero == null or not hero.is_inside_tree():
		return null
	for node in hero.get_tree().get_nodes_in_group(Mark.GROUP):
		var mark := node as Mark
		if mark != null and mark.hero == hero and mark.left > 0.0 and not mark.is_queued_for_deletion():
			return mark
	return null


## True while `hero` wears the mark.
static func is_marked(hero: Node) -> bool:
	return mark_of(hero) != null


## The share the mark adds to an enemy's blow (inspector/boost).
static func boost_share() -> float:
	return tuned(&"inspector/boost")


## True when `hit` on `hero` is a blow the mark makes harder: an enemy's (no
## phantom, no boss, the Brigade's men too), from within inspector/near of him.
static func boosts(hit: HitInfo, hero: Node3D) -> bool:
	var enemy := hit.source as Enemy
	if enemy == null or not is_instance_valid(enemy) or hero == null:
		return false
	return _boostable(enemy) and Flat.distance(enemy.global_position, hero.global_position) <= tuned(&"inspector/near")


static func _boostable(enemy: Enemy) -> bool:
	return not (Phantom.is_phantom(enemy) or enemy is Boss or enemy is BrigadeWorker or enemy is HouseCore)


## §8ял.3: true while a mark is on the hero and `enemy`'s blow on him would be
## harder now (boosts' rule: within inspector/near of him, on its feet) - it
## pulses red (CharacterVisual) - the inspector too (its blow), never a healer
## (it hits nobody).
static func boosted(enemy: Enemy) -> bool:
	var mark := Mark.current
	if mark == null or not is_instance_valid(mark) or mark.left <= 0.0 or mark.hero == null or not is_instance_valid(mark.hero):
		return false
	if (enemy is Support and (enemy as Support).has_aura()) or not _boostable(enemy) or enemy.health == null or enemy.health.is_dead():
		return false
	return Flat.distance(enemy.global_position, mark.hero.global_position) <= tuned(&"inspector/near")


## The pulse of the boosted (one for all: they pulse together) - AuraLook's rim
## faster and stronger.
static func boost_glow() -> ShaderMaterial:
	if _boost_glow == null:
		var shader := Shader.new()
		shader.code = AuraLook.GLOW_SHADER
		_boost_glow = ShaderMaterial.new()
		_boost_glow.shader = shader
		_boost_glow.set_shader_parameter(&"glow_color", Palette.DANGER)
		_boost_glow.set_shader_parameter(&"strength", BOOST_GLOW)
		_boost_glow.set_shader_parameter(&"period", BOOST_PERIOD)
	return _boost_glow


## Stamps `hero`: a new mark, or the one he wears renewed.
static func stamp(hero: Player) -> Mark:
	var mark := mark_of(hero)
	if mark == null:
		mark = Mark.new()
		mark.name = "DefectMark"
		mark.hero = hero
		var room := hero.get_parent() if hero.get_parent() != null else hero.get_tree().current_scene
		room.add_child(mark)
		mark.hook()
	mark.left = tuned(&"inspector/mark_sec")
	mark.stamped()
	mark.told_on = true
	Events.inspector_mark_changed.emit(true)
	stamps_landed += 1
	return mark


func _tick(delta: float) -> void:
	if not has_live_target():
		_drop_attacks()
		stop()
		return
	_stamp_tick(delta)
	_fly_seal(delta)
	_blow_rest = maxf(_blow_rest - delta, 0.0)
	if _blow_warn >= 0.0:
		stop()
		face(_blow_aim)
		_blow_warn -= delta
		if _blow_warn < 0.0:
			_swing()
		return
	if _warn_left > 0.0:
		stop()
		face(direction_to_target())
		return
	# §8ял.3: the hero close - its own blow.
	if _blow_rest <= 0.0 and distance_to_target() <= tune(&"inspector/blow_reach"):
		_begin_blow()
		return
	var speed := tune(&"support/speed") * pace()
	# §8ял.1: no waiting behind a cover - its stamp needs the line.
	var sees := _sees_from(global_position)
	if press_for_sight(sees, true, delta) and not sees:
		var spot := sight_spot(tune(&"inspector/keep_min"), tune(&"inspector/keep_max"), _sees_from, delta)
		walk_to(spot if spot != Vector3.INF else Flat.of(target.global_position), speed, delta)
		_face_the_way()
		return
	# §8яз (the night bot's seed 50): the healer's rule its _tick had lost - the
	# last enemy of the room keeps no distance; it stands and stamps on. §8ял.1:
	# pressing and seen again, it stays out there till its stamp.
	if is_last_in_room() or is_pressing():
		stop()
		face(direction_to_target())
		return
	var spot := cover_point()
	if Flat.distance(spot, global_position) > ARRIVED:
		walk_to(spot, speed, delta)
		_face_the_way()
	else:
		stop()
		face(direction_to_target())


## True when its stamp, from `spot`, sees the hero: within inspector/reach, no
## world body between.
func _sees_from(spot: Vector3) -> bool:
	if not has_live_target() or Flat.distance(spot, target.global_position) > tune(&"inspector/reach"):
		return false
	return _world_hit(spot, target.global_position).is_empty()


## Its clock, stamp to stamp inspector/period (the windup inside it, §8ял.3):
## the windup with the stamp raised, then the seal flies if it sees him still.
## Its time come and no line to him, it raises the stamp once it has one.
func _stamp_tick(delta: float) -> void:
	_period_left -= delta
	if _warn_left > 0.0:
		_warn_left -= delta
		_raise(true)
		if _warn_left <= 0.0:
			_raise(false)
			if target is Player and _sees_from(global_position):
				_launch_seal()
		return
	if _period_left > 0.0:
		return
	# Its stamp needs the line: blind, it waits for one (and presses, §8ял.1).
	if _blow_warn >= 0.0 or not _sees_from(global_position):
		_period_left = 0.0
		return
	_period_left = maxf(_period_left + tune(&"inspector/period"), 0.0)
	_warn_left = tune(&"inspector/warn")
	end_press()


## §8ял.3: the seal leaves its raised hand for the hero.
func _launch_seal() -> void:
	Events.sfx.emit(&"inspector_seal_fly", global_position)  # Task 47.7, No. 67.
	if _seal == null:
		_seal = MeshInstance3D.new()
		_seal.name = "Seal"
		var disc := CylinderMesh.new()
		disc.top_radius = SEAL_RADIUS
		disc.bottom_radius = SEAL_RADIUS
		disc.height = 0.06
		disc.radial_segments = 20
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Palette.DANGER
		disc.material = paint
		_seal.mesh = disc
		_seal.top_level = true
		_seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_seal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_seal)
	_seal_from = Flat.of(global_position) + direction_to_target() * SEAL_HAND_OUT + SEAL_HAND * _grown_height()
	_seal_t = 0.0
	_seal.global_position = _seal_from
	_seal.visible = true
	seals += 1


## The seal on its way: at the hero (where he is now) in inspector/seal_flight
## along a low arc; a world body on its way stops it (a cover saves him).
func _fly_seal(delta: float) -> void:
	if _seal_t < 0.0 or _seal == null:
		return
	var before := _seal.global_position
	_seal_t = minf(_seal_t + delta / maxf(tune(&"inspector/seal_flight"), 0.01), 1.0)
	var to := Flat.of(target.global_position) + Vector3(0.0, SEAL_CHEST, 0.0)
	var at := _seal_from.lerp(to, _seal_t) + Vector3(0.0, SEAL_ARC * 4.0 * _seal_t * (1.0 - _seal_t), 0.0)
	_seal.global_position = at
	_seal.rotation = Vector3(0.0, 0.0, 0.0)
	if not _world_hit(before, at).is_empty():
		seals_stopped += 1
		_end_seal()
		return
	if _seal_t >= 1.0:
		_end_seal()
		var hero := target as Player
		if hero != null and not hero.health.is_dead():
			stamp(hero)
			stamps += 1


func _end_seal() -> void:
	if _seal_t >= 0.0 and _seal != null:
		Events.sfx.emit(&"inspector_seal", _seal.global_position)  # Task 47.7, No. 68.
	_seal_t = -1.0
	if _seal != null:
		_seal.visible = false


## How tall it stands (the elite grown): its hand's height times this.
func _grown_height() -> float:
	return visual.scale.y if visual != null else 1.0


## §8ял.3: its blow's telegraph - the red arc of inspector/blow_arc, reach
## inspector/blow_reach, inspector/blow_warn on the floor.
func _begin_blow() -> void:
	end_press()
	stop()
	_blow_aim = direction_to_target()
	face(_blow_aim)
	var outline := Telegraph.sweep_outline(global_position, _blow_aim, tune(&"inspector/blow_reach"), deg_to_rad(tune(&"inspector/blow_arc")) * 0.5, 0.0)
	_blow_zone = PackedVector2Array()
	for point in outline:
		_blow_zone.append(Vector2(point.x, point.z))
	telegraph.show_polygon(outline)
	_blow_warn = tune(&"inspector/blow_warn")
	_raise(true)


## The stamp swung: inspector/blow_damage and a push to the hero in its sector.
func _swing() -> void:
	Events.sfx.emit(&"inspector_blow", global_position)  # Task 47.7, No. 69.
	_blow_warn = -1.0
	_raise(false)
	telegraph.clear()
	blows += 1
	_blow_rest = tune(&"inspector/blow_rest")
	for found in player_hurtboxes_near(global_position, tune(&"inspector/blow_reach")):
		if not Geometry2D.is_point_in_polygon(Vector2(found.global_position.x, found.global_position.z), _blow_zone):
			continue
		found.take_hit(HitInfo.make(tune(&"inspector/blow_damage"), HitInfo.KIND_CONTACT, self, _blow_aim, tune(&"inspector/blow_knockback"), BLOW_TAG))


## Any hit: the healer's stun (its windups dropped); a blow of the hero's takes his mark off too.
func _on_hit(hit: HitInfo) -> void:
	super._on_hit(hit)
	_drop_attacks()
	if HEROS.has(hit.kind):
		var mark := mark_of(target)
		if mark != null:
			mark.take_off()
			marks_taken_off += 1


func _interrupt() -> void:
	_drop_attacks()


## Its stamp's windup and its blow's telegraph dropped (a seal in the air flies on).
func _drop_attacks() -> void:
	_warn_left = 0.0
	if _blow_warn >= 0.0:
		_blow_warn = -1.0
		_blow_rest = tune(&"inspector/blow_rest")
	if telegraph != null:
		telegraph.clear()
	_raise(false)


func _raise(up: bool) -> void:
	if up:
		Events.sfx.emit(&"inspector_raise", global_position)  # Task 47.7, No. 66.
	if _board != null:
		_board.position = _board_at + (Vector3(0.0, RAISED, 0.0) if up else Vector3.ZERO)


## Without its model only: the clipboard stamp in its hand, the loupe goggles on
## the capsule (the model has its own stamp, clipboard and goggles).
func _dress() -> void:
	if visual == null:
		return
	var look := visual.get_node_or_null(^"Look") as CharacterVisual
	if look != null and look.has_model():
		return
	# The capsule faces -Z (Enemy.face).
	_board_at = Vector3(0.3, 1.15 * TALL, -0.3)
	_board = _box("StampBoard", Vector3(0.26, 0.34, 0.03), _board_at, BOARD)
	visual.add_child(_board)
	for x: float in [-0.07, 0.07]:
		var lens := MeshInstance3D.new()
		lens.name = "Loupe"
		var tube := CylinderMesh.new()
		tube.top_radius = 0.045
		tube.bottom_radius = 0.045
		tube.height = 0.12
		var material := StandardMaterial3D.new()
		material.albedo_color = GOGGLES
		tube.material = material
		lens.mesh = tube
		lens.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		lens.position = Vector3(x, 1.62 * TALL, -0.16)
		visual.add_child(lens)


static func _box(part_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	box.material = material
	part.mesh = box
	part.position = at
	return part

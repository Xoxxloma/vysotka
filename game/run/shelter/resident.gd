## A resident of an event room (§8ш.2, §8ш.6, §8ш.7): his own model in his own colours (NeighbourLook; an enemy's
## model in a neutral grey where he has none), his thing and those with him by him. Not an enemy: a blow makes him
## flinch and step back. «E — поговорить» over him while the hero is near; E asks for the talk (talk_asked), had or not.
class_name Resident
extends Node3D

signal talk_asked

## §8э.3: the device of an input event (the keys' line follows it).
const GROUP := &"residents"
## The hero this near: the hint and E (as the shelter's allies, ≤ 1.9 m).
const TALK_REACH := 1.9
const HINT_HEIGHT := 2.3
const HINT_FONT := 40
const COLOR_HINT := Color(0.86, 0.89, 0.93)
## A swing this near and in front of the hero: he flinches, steps back this far.
const FLINCH_REACH := 2.2
const FLINCH_STEP := 0.5
const FLINCH_SEC := 0.25
## §8ш.7: he goes back to his spot this long after a flinch.
const BACK_SEC := 2.0
## §8ш.7: his name and the hint seen from this far (E at TALK_REACH).
const SEEN_REACH := 4.5
## His name over the hint.
const NAME_OVER := 0.3
## §8ш.7: his grey (a toon one, under the figures' key, lighter than the enemies).
const GREY := 0.65
## §8ш.7: the stray thing's faint cold light.
const COLOR_COLD := Color(0.75, 0.85, 1.0)
const BODY_RADIUS := 0.4
## The thing by his side, this far to his right.
const THING_SIDE := 0.9
## Those with him stand this far apart, by his side first.
const COMPANION_STEP := 0.85
## §8яр.1, each neighbour a room of his own: his room's say in its layout's meta, in the room's floor (Vector2): the point he faces
## (none: the hero's way in), his thing's spot and turn (degrees, a kit's yaw turned
## by its minus as ObstacleLook's: 0 faces +Z, -90 east; Vector2.INF - the room's
## own, none of his), the second thing's, those
## with him (in line to the point he faces, each facing it). None: as before.
const FACE_META := &"resident_face"
const THING_META := &"thing_spot"
const THING_YAW_META := &"thing_yaw"
const BESIDE_META := &"beside_spot"
const BESIDE_YAW_META := &"beside_yaw"
const COMPANIONS_META := &"companion_spots"
## The radio ham's table's top in his room (metres; RadioHamLook.desk_top, his set on it).
const DESK_META := &"desk_top"
## The room's own seat he sits in (Vector3: the room's x and z, his lift onto it): his figure there, his body and his
## talk at his spot before it; a blow moves him no step off it.
const SEAT_META := &"seat_spot"
## What he stands on, a body with him (Vector2, x by z round his spot): nobody runs through it.
const FOOT_META := &"body_foot"
## His things (against the wall, the room's body under them).
const THINGS_GROUP := &"neighbour_things"
## A thing lying in the hero's reach answers E before him (the stray
## thing's note at its foot: E takes it and opens no talk) - its hint alone.
const PICKUP_HINTS := preload("res://pickups/pickup_hints.gd")
const NEIGHBOUR_LOOK := preload("res://art/neighbour_look.gd")
## The models' walk and run (their enemies' scenes'; the brute's are the defaults).
const CLIPS: Dictionary[String, Array] = {
	"creep_blades": ["Sneaky_Walk", "Lean_Forward_Sprint"],
	"shooter": ["Unsteady_Walk", "RunFast"],
}

var id: StringName = &""
var model: String = "creep_blades"
var thing: Array = []
var hero: Node3D
## The talk had in this room, a choice made («Уйти» too) - the bot's mark of him
## done; the hint and E stay.
var talked: bool = false
## The deal he gave (its choice; &"" none, «Уйти» none) - never twice;
## E after it his short line again, no deals.
var deal: StringName = &""
## No hint, no E while true (the foreman's competition on).
var quiet: bool = false
var flinches: int = 0
var _look: CharacterVisual
## His row (ResidentEvents.def(id)): who and what stands by him.
var _def: ResidentDef
## Those with him (silent figures).
var _companions: Array[CharacterVisual] = []
var _hint: Label3D
var _name: Label3D
var _thing: Node3D
## The second thing by his first (ResidentDef.beside).
var _beside: Node3D
var _step_left: float = 0.0
var _step: Vector3 = Vector3.ZERO
## §8ш.7: his spot, the layout his steps keep to free floor of, the time to go back.
var _home: Vector3 = Vector3.ZERO
var _back_left: float = -1.0
var layout: RoomLayout
## His name over him (set by the director).
var title: String = ""


func setup(p_id: StringName, p_model: String, p_thing: Array, p_hero: Node3D) -> Resident:
	id = p_id
	_def = ResidentEvents.def(id)
	model = p_model
	thing = p_thing
	hero = p_hero
	return self


func _ready() -> void:
	add_to_group(GROUP)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(shape)
	var foot: Vector2 = _room_meta(FOOT_META, Vector2.ZERO)
	if foot != Vector2.ZERO:
		body.add_child(_foot_body(foot))
	add_child(body)
	_home = position
	# §8ш.3: the stray thing - the thing alone, no one by it; §8ш.7 a faint cold light.
	if model.is_empty():
		_add_thing(Vector3.ZERO)
		_add_hint()
		var cold := OmniLight3D.new()
		cold.name = "ColdLight"
		cold.light_color = COLOR_COLD
		cold.light_energy = 0.6
		cold.omni_range = 2.4
		cold.shadow_enabled = false
		cold.position = Vector3(0.0, 1.7, 0.0)
		add_child(cold)
		return
	if NEIGHBOUR_LOOK.is_neighbour(model):
		_look = NEIGHBOUR_LOOK.make(model)
		if DESK_META in _look and layout != null and layout.has_meta(DESK_META):
			_look.set(DESK_META, float(layout.get_meta(DESK_META)))
	else:
		_look = CharacterVisual.new()
		_look.model_name = StringName(model)
		_look.height = 2.3 if model == "brute" else 1.8
		# Not an enemy: no spot under him (§10.8: the spot's decal is the enemies' red, even at strength 0).
		_look.spot_kind = CharacterVisual.SpotKind.NONE
		_look.turn_self = true
		if CLIPS.has(model):
			_look.walk_animation = CLIPS[model][0]
			_look.run_animation = CLIPS[model][1]
		_grey.call_deferred()
	_look.name = "Look"
	var seat: Vector3 = _room_meta(SEAT_META, Vector3.INF)
	if seat.is_finite():
		_look.position = Vector3(seat.x - position.x, seat.y, seat.z - position.z)
	add_child(_look)
	for other in _def.companions:
		var with_him := NEIGHBOUR_LOOK.make(other)
		with_him.name = "With_%s" % other
		add_child(with_him)
		_companions.append(with_him)
	_add_thing(Vector3(THING_SIDE, 0.0, 0.0))
	_add_hint()
	Events.player_swung.connect(_on_player_swung)


## The body of what he stands on, as high as his own.
static func _foot_body(foot: Vector2) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = Vector3(foot.x, 1.8, foot.y)
	var shape := CollisionShape3D.new()
	shape.name = "Foot"
	shape.shape = box
	shape.position = Vector3(0.0, 0.9, 0.0)
	return shape


## His thing - beside him, not his child (§8ш.7: it stays put as he flinches).
func _add_thing(at: Vector3) -> void:
	if thing.size() < 2:
		return
	_thing = FindLook.goods(_def.goods) if _def.goods != &"" else null
	if _thing == null:
		_thing = EnvTarget._model(String(thing[0]), thing[1] as Vector3)
	if _thing == null:
		return
	_thing.name = "Thing"
	_thing.add_to_group(THINGS_GROUP)
	if model.is_empty():
		add_child(_thing)
		return
	# His room's spot for it (Vector2.INF: the room's own thing, none of his).
	var spot: Vector2 = _room_meta(THING_META, Vector2(position.x + at.x, position.z + at.z))
	if not spot.is_finite():
		_thing.free()
		_thing = null
		return
	_thing.position = Vector3(spot.x, position.y, spot.y)
	_thing.rotation.y = deg_to_rad(-float(_room_meta(THING_YAW_META, 0.0)))
	add_sibling.call_deferred(_thing)
	# The epoch's overlays on it; a second thing beyond it.
	Overlays.dress_thing(_thing, _def.overlays, hash([id, &"overlays"]), 2)
	var beside := _def.beside
	var beside_spot: Vector2 = _room_meta(BESIDE_META, spot + Vector2(THING_SIDE, 0.0))
	if beside.size() >= 2 and beside_spot.is_finite():
		_beside = EnvTarget._model(String(beside[0]), beside[1] as Vector3)
		if _beside != null:
			_beside.name = "Beside"
			_beside.add_to_group(THINGS_GROUP)
			_beside.position = Vector3(beside_spot.x, position.y, beside_spot.y)
			_beside.rotation.y = deg_to_rad(-float(_room_meta(BESIDE_YAW_META, 0.0)))
			add_sibling.call_deferred(_beside)


## His room's `key` in its layout's meta; `default` with none.
func _room_meta(key: StringName, default: Variant) -> Variant:
	return layout.get_meta(key) if layout != null and layout.has_meta(key) else default


func thing_node() -> Node3D:
	return _thing if is_instance_valid(_thing) else null


func _exit_tree() -> void:
	if is_instance_valid(_thing) and _thing.get_parent() != self:
		_thing.queue_free()
	if is_instance_valid(_beside):
		_beside.queue_free()


static func _hint_height(of_model: String) -> float:
	return NEIGHBOUR_LOOK.HINT_HEIGHTS.get(of_model, HINT_HEIGHT)


func _add_hint() -> void:
	_hint = Label3D.new()
	_hint.name = "Hint"
	_hint.font_size = HINT_FONT
	_hint.outline_size = 12
	_hint.modulate = COLOR_HINT
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.position = Vector3(0.0, _hint_height(model), 0.0)
	_hint.visible = false
	add_child(_hint)
	_name = Label3D.new()
	_name.name = "Name"
	_name.font_size = HINT_FONT
	_name.outline_size = 12
	_name.modulate = COLOR_HINT
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.no_depth_test = true
	_name.position = Vector3(0.0, _hint_height(model) + NAME_OVER, 0.0)
	_name.visible = false
	add_child(_name)


## Looks at `direction` (flat); those with him in line by his side toward his
## thing (a queue: each faces it), on free floor off the doorways; his room's point
## to face and spots for those with him, where it has them.
func face(direction: Vector3) -> void:
	var point: Vector2 = _room_meta(FACE_META, Vector2.INF)
	if point.is_finite() and Vector2(point.x - position.x, point.y - position.z).length() > 0.05:
		direction = Vector3(point.x - position.x, 0.0, point.y - position.z)
	if _look == null or direction.length_squared() <= 0.0001:
		return
	var ahead := direction.normalized()
	_look.face(ahead)
	var spots: Array = _room_meta(COMPANIONS_META, [])
	if not spots.is_empty():
		_line_up(spots, point if point.is_finite() else Vector2(position.x + ahead.x, position.z + ahead.z))
		return
	var side := ahead.cross(Vector3.UP).normalized()
	var thing_at := Vector3(THING_SIDE, 0.0, 0.0)
	var taken: Array[Vector3] = [Vector3.ZERO, thing_at]
	var doorways: Array[AABB] = PlaceKit.doorways(layout) if layout != null else []
	for k in _companions.size():
		var with_him := _companions[k]
		var step := COMPANION_STEP
		var spot := -ahead * step * float(k + 1)
		for at: Vector3 in [side * step, side * step - ahead * step, -ahead * step, side * step * 2.0, side * step * 2.0 - ahead * step, -ahead * step * 2.0, side * step + ahead * step]:
			if _free_for(at, taken, doorways):
				spot = at
				break
		taken.append(spot)
		with_him.position = spot
		var toward := thing_at - spot
		with_him.face(toward.normalized() if toward.length() > 0.05 else ahead)
		# The event's name over the companion it is (ResidentDef.named).
		if _name != null and String(with_him.name) == "With_%s" % _def.named:
			_name.position = spot + Vector3(0.0, _hint_height(_def.named) + NAME_OVER, 0.0)


## Those with him at his room's `spots` (the room's floor), each facing
## `toward` (the issue window); the event's name over the one it is (ResidentDef.named).
func _line_up(spots: Array, toward: Vector2) -> void:
	for k in _companions.size():
		var with_him := _companions[k]
		var at: Vector2 = spots[k] if k < spots.size() else spots[-1] + Vector2(0.0, COMPANION_STEP * float(k - spots.size() + 1))
		with_him.position = Vector3(at.x - position.x, 0.0, at.y - position.z)
		var look := Vector3(toward.x - at.x, 0.0, toward.y - at.y)
		if look.length() > 0.05:
			with_him.face(look.normalized())
		if _name != null and String(with_him.name) == "With_%s" % _def.named:
			_name.position = with_him.position + Vector3(0.0, _hint_height(_def.named) + NAME_OVER, 0.0)


## `at` (his own space) free floor a body wide, off the others' spots and the doorways.
func _free_for(at: Vector3, taken: Array[Vector3], doorways: Array[AABB]) -> bool:
	for other in taken:
		if _flat(at - other).length() < BODY_RADIUS * 1.6:
			return false
	var world := position + at
	for way in doorways:
		if way.grow(BODY_RADIUS).has_point(Vector3(world.x, 0.5, world.z)):
			return false
	return layout == null or layout.is_free(Vector2(world.x, world.z), BODY_RADIUS)


## True while the hero may talk to him (near; talked to or not).
func can_talk() -> bool:
	return not quiet and is_instance_valid(hero) and _flat(hero.global_position - global_position).length() <= TALK_REACH


## §8ш.7: the hero near enough to see his name and the hint.
func seen() -> bool:
	return not quiet and is_instance_valid(hero) and _flat(hero.global_position - global_position).length() <= SEEN_REACH


func _process(delta: float) -> void:
	if _step_left > 0.0:
		var share := minf(delta, _step_left) / FLINCH_SEC
		position += _step * share
		_step_left = maxf(_step_left - delta, 0.0)
	elif _back_left >= 0.0:
		# §8ш.7: back to his spot.
		_back_left -= delta
		if _back_left < 0.0:
			_step = _home - position
			_step_left = FLINCH_SEC
	var near := can_talk()
	var shown := seen()
	var yields := (near or shown) and PICKUP_HINTS.any_lit(get_tree())
	if _hint != null:
		_hint.visible = shown and not yields
		if shown:
			# §8ш.7: the stray thing is looked at, a resident talked to.
			_hint.text = Settings.hint(Strings.of(&"HINT_EXAMINE" if model.is_empty() else BasementTalk.TALK_HINT), Settings.is_gamepad())
	if _name != null:
		_name.visible = shown and not title.is_empty()
		_name.text = title
	if near and not yields and Input.is_action_just_pressed(&"interact"):
		talk_asked.emit()


## §8ш.6: a swing of the hero's at him - no harm; he flinches and steps back.
func _on_player_swung() -> void:
	if not is_instance_valid(hero):
		return
	var offset := _flat(global_position - hero.global_position)
	if offset.length() > FLINCH_REACH:
		return
	var facing := _flat(-hero.global_basis.z)
	if facing.length_squared() > 0.0001 and offset.length() > 0.05 and facing.normalized().dot(offset.normalized()) < 0.2:
		return
	flinch(offset.normalized() if offset.length() > 0.05 else Vector3.BACK)


## He flinches away along `away` and steps back FLINCH_STEP - onto free floor
## only (§8ш.7), back to his spot BACK_SEC later.
func flinch(away: Vector3) -> void:
	flinches += 1
	if _look != null:
		_look.flinch(away)
	if layout != null and layout.has_meta(SEAT_META):
		return
	var to := position + away * FLINCH_STEP
	if layout != null and not layout.is_free(Vector2(to.x, to.z), BODY_RADIUS):
		return
	_step = away * FLINCH_STEP
	_step_left = FLINCH_SEC
	_back_left = BACK_SEC


## His model grey, its eyes out: every mesh of it one grey toon material
## (§8ш.7: under the figures' key as the enemies, lighter than they are).
func _grey() -> void:
	if _look == null:
		return
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(GREY, GREY, GREY + 0.02)
	# The grey as the meshes' own material: ArtToon makes it toon now and keeps
	# it through the scene's mode switches.
	for node in _look.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.material_override = plain
		mesh.set_meta(ArtToon.META_OVERRIDE, plain)
	ArtToon.apply(_look, ArtToon.mode)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

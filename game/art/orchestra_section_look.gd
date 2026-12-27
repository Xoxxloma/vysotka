## A section of the Conductor's orchestra (docs/tasks/121_conductor_rework.md): its stepped riser, its musicians on the
## enemies' models, their stands, its lights. They play all the time; a warning shows on them - instruments thrown up,
## the riser's lamps filling red - and at the blow they strike; broken - instruments down, the light off them.
## Child of the section's body: a blow at it flashes and jerks them, its red line is on them (CharacterVisual's host).
## The fight calls: build, play, warn, strike, silence, revive, collapse. No class_name: preload it.
extends Node3D

const POSES := preload("res://art/orchestra_poses.gd")
const VIOLINIST := preload("res://art/violinist_look.gd")
const TRUMPETER := preload("res://art/trumpeter_look.gd")
const PIANIST := preload("res://art/pianist_look.gd")
const KETTLE := preload("res://art/orchestra_kettle.gd")
const AUDITORIUM := preload("res://art/auditorium_look.gd")
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const RINGS := preload("res://art/sound_rings.gd")

const STRINGS := &"strings"
const BRASS := &"brass"
const DRUMS := &"drums"
## The attacks its musicians show each in its own way; an unknown one - all together.
const GLISSANDO := &"glissando"
const TUSH := &"tush"
const VOLLEY := &"volley"
const TIMPANI := &"timpani"
const CYMBALS := &"cymbals"
## The piano's alone: the kettledrums beside it stand still.
const PIANO := &"keyboard"

enum State { PLAYING, WARNING, STRIKING, SILENT, DOWN }

## The strings' floor (m; the brass's its mirror): the step at the back and the one before it, over the stage.
const SIDE_SIZE := Vector2(2.4, 5.2)
const DRUMS_SIZE := Vector2(6.8, 2.2)
const BACK_HIGH := 0.5
const FRONT_HIGH := 0.25
## Where the strings' and the brass's musicians stand (the brass's x the other way round) and look.
const VIOLINS: Array[Vector2] = [Vector2(-0.75, -1.75), Vector2(-0.75, 1.15), Vector2(0.15, -0.35)]
const TRUMPETS: Array[Vector2] = [Vector2(-0.65, -1.35), Vector2(0.15, 0.75)]
const SIDE_WAY := Vector2(1.0, 0.5)
## The pianist at his keys, in profile to the hall; the kettledrums on the other side.
const PIANO_AT := Vector2(-2.95, 0.1)
const KETTLES: Array[Vector2] = [Vector2(1.15, 0.25), Vector2(2.05, -0.3), Vector2(2.85, 0.3)]
const HEIGHTS: Dictionary[StringName, float] = {VIOLINIST.MODEL: 2.1, TRUMPETER.MODEL: 2.2, PIANIST.MODEL: 1.9}
## A musician's stand: the kit, how far before him, its share of the kit's size, where its fall leaves it.
const STAND := "palace_music_stands"
const STAND_AHEAD := 0.85
const STAND_SHARE := 0.6
const STAND_FALLEN := 1.35
## They take their instruments up in this share of the warning, no longer than so many seconds; one after another.
const RAISE_SHARE := 0.45
const RAISE_MOST := 0.4
const ONE_BY_ONE := 0.14
## How quickly they turn on the hero with a volley and back to the hall after it (rad/s).
const TURN_RATE := 7.0
const STRIKE_SEC := 0.5
const DROP_SEC := 0.45
const FALL_SEC := 1.1
## The lamps along the riser's edges, on them (the camera looks from above): one every so many metres; dim amber as
## they play, red as they warn, out broken.
const LAMP_EVERY := 0.26
const LAMP_SIZE := Vector3(0.13, 0.05, 0.07)
const LAMP_IN := 0.07
## The carpet leaves so much of the step bare, both sides together.
const CARPET_IN := 0.34
const LAMP_PLAY := Color(0.62, 0.38, 0.19)
const LAMP_OUT := Color(0.06, 0.06, 0.065)
const LAMP_RED := Color(1.0, 0.09, 0.06)
## Its own light over it: high, cold as it plays, red as it warns; it goes out in SPOT_SEC.
const SPOT_HIGH := 6.5
const SPOT_PLAY := 5.0
const SPOT_WARN := 10.0
const COLOR_WARN := Color(1.0, 0.24, 0.18)
const SPOT_SEC := 0.35
## The lid over the waltz: half way up, clapping on each beat; wide open as it warns, shut as it is broken.
const LID_PLAY := Vector2(0.55, 0.3)
const BEAT := RINGS.BEAT

## One of its musicians: his look, his stand, the seconds before his turn to raise his instrument (below 0 - done).
class Musician:
	var look: Tier4Look
	var stand: Node3D
	var plays: String
	## The way he looks as he plays (rad); the pianist never leaves his keys.
	var faces: float = 0.0
	var wait: float = -1.0

var kind: StringName
var state: State = State.PLAYING
var musicians: Array[Musician] = []
var kettles: Array[KETTLE] = []
var spot: SpotLight3D

## The waltz they play: what they show goes by its seconds.
var _lead := MusicLead.new()
var _attack: StringName
## Whom they play at, in this node's space; INF - the hall.
var _aim: Vector3 = Vector3.INF
var _left: float = 0.0
var _total: float = 1.0
var _clock: float = 0.0
var _lamps: MultiMesh
var _lamps_red: float = -1.0
var _lamps_lit: bool = true

static var _lamp_paint: StandardMaterial3D


## The section `p_kind` (STRINGS, BRASS, DRUMS) round this node, the middle of its floor; in the tree.
func build(p_kind: StringName) -> void:
	kind = p_kind
	match kind:
		STRINGS:
			_side(VIOLINS, VIOLINIST, VIOLINIST.MODEL, 1.0)
		BRASS:
			_side(TRUMPETS, TRUMPETER, TRUMPETER.MODEL, -1.0)
		DRUMS:
			_drums()
	_light()
	play()


# --- the fight's calls -----------------------------------------------------------

func hear(lead: MusicLead) -> void:
	_lead = lead
	for kettle in kettles:
		kettle.lead = lead


## They play on; after a blow - by themselves.
func play() -> void:
	state = State.PLAYING
	_aim = Vector3.INF
	_show_lamps(0.0)
	for each in musicians:
		_stand_on(each, each.plays, DROP_SEC)
	for kettle in kettles:
		kettle.play()


## The warning of `attack`, its blow in `seconds` of the waltz: instruments up, the lamps filling red; `at` (the world) -
## they turn there with them.
func warn(attack: StringName, seconds: float, at: Vector3 = Vector3.INF) -> void:
	if state == State.SILENT or state == State.DOWN:
		return
	state = State.WARNING
	_attack = attack
	_aim = to_local(at) if at.is_finite() else Vector3.INF
	_total = maxf(seconds, 0.01)
	_left = _total
	for index in musicians.size():
		musicians[index].wait = ONE_BY_ONE * index if attack in [GLISSANDO, TUSH] else 0.0
	for kettle: KETTLE in kettles if attack != PIANO else []:
		kettle.lift(minf(_total * RAISE_SHARE, RAISE_MOST), attack != CYMBALS)


## The blow of `attack`; they go on playing after it.
func strike(attack: StringName) -> void:
	if state == State.SILENT or state == State.DOWN:
		return
	state = State.STRIKING
	_left = STRIKE_SEC
	_show_lamps(1.0)
	for each in musicians:
		each.wait = -1.0
		if each.look is PIANIST:
			_stand_on(each, each.plays, 0.08)
		elif each.look.has_model():
			each.look.blend_next(0.06)
			each.look.strike(STRIKE_SEC)
	for kettle: KETTLE in kettles if attack != PIANO else []:
		kettle.strike()


## Broken: instruments down, heads down, no light on them, no danger - no red line.
func silence() -> void:
	if state == State.SILENT or state == State.DOWN:
		return
	state = State.SILENT
	_aim = Vector3.INF
	_lamps_out()
	for each in musicians:
		each.wait = -1.0
		_stand_on(each, POSES.named(POSES.REST), DROP_SEC)
		_mark(each, false)
	for kettle in kettles:
		kettle.drop()


## Whole again: they raise their heads and play.
func revive() -> void:
	if state != State.SILENT and state != State.DOWN:
		return
	for each in musicians:
		_mark(each, true)
		if each.stand != null:
			each.stand.rotation.x = 0.0
	play()


## They fall onto their stands and lie there.
func collapse() -> void:
	silence()
	state = State.DOWN
	for index in musicians.size():
		var each := musicians[index]
		if not each.look.has_model():
			continue
		var seated := each.look is PIANIST
		var window := CharacterVisual.DEATH_WINDOWS["death_knee"]
		each.look.blend_next(0.35 if seated else 0.15)
		each.look.play_action(POSES.named(POSES.FALL), FALL_SEC + index * 0.12, 0.0 if seated else window.x, -1.0 if seated else window.y, INF)
		if each.stand != null:
			var fall := each.stand.create_tween()
			fall.tween_interval(FALL_SEC * 0.55 + index * 0.12)
			fall.tween_property(each.stand, ^"rotation:x", -STAND_FALLEN, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# --- its musicians -----------------------------------------------------------------

func _side(places: Array[Vector2], look: GDScript, model: StringName, inward: float) -> void:
	var step := Vector2(SIDE_SIZE.x * 0.5, SIDE_SIZE.y)
	_riser(Rect2(Vector2(-step.x if inward > 0.0 else 0.0, -step.y * 0.5), step), BACK_HIGH, inward)
	_riser(Rect2(Vector2(0.0 if inward > 0.0 else -step.x, -step.y * 0.5), step), FRONT_HIGH, inward)
	for at in places:
		var high := BACK_HIGH if at.x < 0.0 else FRONT_HIGH
		_seat(look, model, Vector3(at.x * inward, high, at.y), Vector2(SIDE_WAY.x * inward, SIDE_WAY.y), inward)
	var edge := (step.x - LAMP_IN) * inward
	var ends := step.y * 0.5 - LAMP_IN
	# From the far end to the hall's, along the hall's.
	_edge_lamps([
		[Vector3(edge, FRONT_HIGH, -ends), Vector3(edge, FRONT_HIGH, ends)],
		[Vector3(edge, FRONT_HIGH, ends), Vector3(0.0, FRONT_HIGH, ends)],
		[Vector3(-LAMP_IN * inward, BACK_HIGH, ends), Vector3(-edge, BACK_HIGH, ends)],
	])


func _drums() -> void:
	_riser(Rect2(-DRUMS_SIZE * 0.5, DRUMS_SIZE), FRONT_HIGH, 0.0)
	_seat(PIANIST, PIANIST.MODEL, Vector3(PIANO_AT.x, FRONT_HIGH, PIANO_AT.y), Vector2(1.0, 0.12), 0.0)
	for index in KETTLES.size():
		var kettle := KETTLE.new()
		kettle.name = "Kettle%d" % index
		kettle.phase = float(index) / KETTLES.size()
		kettle.position = Vector3(KETTLES[index].x, FRONT_HIGH, KETTLES[index].y)
		add_child(kettle)
		kettles.append(kettle)
	var front := DRUMS_SIZE.y * 0.5 - LAMP_IN
	_edge_lamps([[Vector3(-DRUMS_SIZE.x * 0.5, FRONT_HIGH, front), Vector3(DRUMS_SIZE.x * 0.5, FRONT_HIGH, front)]])


## A musician of `model` at `at` looking along `way`; his stand before him but the pianist's.
func _seat(look: GDScript, model: StringName, at: Vector3, way: Vector2, inward: float) -> void:
	var each := Musician.new()
	each.look = look.new() as Tier4Look
	each.look.name = "Musician%d" % musicians.size()
	each.look.model_name = model
	each.look.height = HEIGHTS[model]
	each.look.position = at
	each.faces = atan2(-way.x, -way.y)
	each.look.rotation.y = each.faces
	add_child(each.look)
	musicians.append(each)
	each.plays = each.look.idle_animation
	if POSES.give(each.look) and each.look.animation_player.has_animation(POSES.named(POSES.PLAY)):
		each.plays = POSES.named(POSES.PLAY)
	if inward == 0.0:
		return
	var ahead := at + Vector3(way.x, 0.0, way.y).normalized() * STAND_AHEAD
	each.stand = Kit.make(STAND, musicians.size(), STAND_SHARE)
	if each.stand == null:
		return
	each.stand.position = Vector3(ahead.x, BACK_HIGH if ahead.x * inward < 0.0 else FRONT_HIGH, ahead.z)
	each.stand.rotation.y = atan2(-way.x, -way.y)
	add_child(each.stand)


## `each` moves on `clip` from now, blended in over `seconds`.
func _stand_on(each: Musician, clip: String, seconds: float) -> void:
	var look := each.look
	if not look.has_model():
		return
	look.idle_animation = clip
	look.blend_next(seconds)
	if look.is_attacking():
		look.stop_attack()
	elif not look.current_action().is_empty():
		look.end_action()
	else:
		look.replay_movement()


func _raise(each: Musician) -> void:
	if not each.look.has_model():
		return
	each.look.blend_next(maxf(minf(_total * RAISE_SHARE, RAISE_MOST), 0.05))
	each.look.play_action(POSES.named(POSES.RAISE), 1.0, 0.0, -1.0, INF)


## What tells a dangerous one - the red spot under him, the line his body puts on (Actor.dress_model): on or off.
func _mark(each: Musician, on: bool) -> void:
	if each.look.spot != null:
		each.look.spot.visible = on
	var body := each.look.host as Actor
	if body == null or not each.look.has_model():
		return
	if on:
		body.dress_model(each.look.model)
	else:
		SeeThrough.drop_body_copies(each.look.model)
		body.undress_model(each.look.model)


# --- its riser and its lights --------------------------------------------------------

## A step of dark wood under a velvet carpet, a gilt strip along its top on the stage's side.
func _riser(rect: Rect2, high: float, inward: float) -> void:
	var middle := rect.get_center()
	add_child(STAND_INS.box("Riser%d" % get_child_count(), Vector3(rect.size.x, high, rect.size.y), Vector3(middle.x, high * 0.5, middle.y), STAND_INS.COLOR_WOOD))
	var carpet := STAND_INS.box("Carpet%d" % get_child_count(), Vector3(rect.size.x - CARPET_IN, 0.01, rect.size.y - CARPET_IN), Vector3(middle.x, high + 0.005, middle.y), STAND_INS.COLOR_WOOD)
	carpet.material_override = AUDITORIUM.velvet()
	add_child(carpet)
	var strip := Vector3(0.05, 0.04, rect.size.y) if inward != 0.0 else Vector3(rect.size.x, 0.04, 0.05)
	var at := Vector3(rect.end.x if inward > 0.0 else rect.position.x, high, middle.y) if inward != 0.0 else Vector3(middle.x, high, rect.end.y)
	add_child(STAND_INS.box("Strip%d" % get_child_count(), strip, at, STAND_INS.COLOR_GILT))


## The lamps along `edges` ([from, to] each).
func _edge_lamps(edges: Array[Array]) -> void:
	var places: Array[Transform3D] = []
	for edge in edges:
		var from: Vector3 = edge[0]
		var to: Vector3 = edge[1]
		var count := maxi(floori(from.distance_to(to) / LAMP_EVERY), 1)
		for index in count:
			places.append(Transform3D(Basis(Vector3.UP, atan2(from.z - to.z, to.x - from.x)), from.lerp(to, (index + 0.5) / count) + Vector3(0.0, LAMP_SIZE.y * 0.5, 0.0)))
	if _lamp_paint == null:
		_lamp_paint = StandardMaterial3D.new()
		_lamp_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_lamp_paint.vertex_color_use_as_albedo = true
	var lamp := BoxMesh.new()
	lamp.size = LAMP_SIZE
	lamp.material = _lamp_paint
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_colors = true
	_lamps.mesh = lamp
	_lamps.instance_count = places.size()
	for index in places.size():
		_lamps.set_instance_transform(index, places[index])
	var row := MultiMeshInstance3D.new()
	row.name = "Lamps"
	row.multimesh = _lamps
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(row)


## The lamps with `red` of them red, one after another; the rest as they play.
func _show_lamps(red: float) -> void:
	_lamps_lit = true
	if is_equal_approx(red, _lamps_red) or _lamps == null:
		return
	_lamps_red = red
	var count := _lamps.instance_count
	for index in count:
		_lamps.set_instance_color(index, LAMP_RED if index < red * count else LAMP_PLAY)


func _lamps_out() -> void:
	_lamps_red = -1.0
	_lamps_lit = false
	for index in _lamps.instance_count if _lamps != null else 0:
		_lamps.set_instance_color(index, LAMP_OUT)


func _light() -> void:
	spot = SpotLight3D.new()
	spot.name = "SectionSpot"
	spot.light_color = STAND_INS.COLOR_COLD
	spot.light_energy = SPOT_PLAY
	spot.spot_range = SPOT_HIGH + 2.5
	spot.spot_angle = 27.0
	spot.spot_angle_attenuation = 0.7
	spot.shadow_enabled = false
	add_child(spot)
	spot.position = Vector3(0.0, SPOT_HIGH, 1.6)
	spot.basis = Basis.looking_at(Vector3(0.0, 0.6, 0.0) - spot.position, Vector3.FORWARD)


func _process(delta: float) -> void:
	delta *= WorldTime.of(get_parent()) * _lead.pace_now()
	_clock += delta
	var wanted := SPOT_WARN if state == State.WARNING or state == State.STRIKING else SPOT_PLAY if _lamps_lit else 0.0
	spot.light_energy = move_toward(spot.light_energy, wanted, SPOT_WARN * delta / SPOT_SEC)
	var red := 1.0 - _left / _total if state == State.WARNING else 1.0 if state == State.STRIKING else 0.0
	spot.light_color = STAND_INS.COLOR_COLD.lerp(COLOR_WARN, sqrt(red))
	spot.visible = spot.light_energy > 0.0
	if state == State.WARNING:
		_left = maxf(_left - delta, 0.0)
		_show_lamps(clampf(1.0 - _left / _total, 0.02, 1.0))
		for each in musicians:
			if each.wait >= 0.0:
				each.wait -= delta
				if each.wait < 0.0:
					_raise(each)
	elif state == State.STRIKING:
		_left -= delta
		if _left <= 0.0:
			play()
	_move_lid(delta)
	_turn(delta)


func _turn(delta: float) -> void:
	for each in musicians:
		if each.look is PIANIST:
			continue
		var off := _aim - each.look.position
		var wanted := atan2(-off.x, -off.z) if _aim.is_finite() else each.faces
		each.look.rotation.y = rotate_toward(each.look.rotation.y, wanted, TURN_RATE * delta)


func _move_lid(delta: float) -> void:
	for each in musicians:
		var pianist := each.look as PIANIST
		if pianist == null:
			continue
		var beat := absf(sin(PI * _clock / BEAT))
		var open := LID_PLAY.x + LID_PLAY.y * beat
		match state:
			State.WARNING:
				open = 1.15 if _attack in [CYMBALS, VOLLEY] else 1.0
			State.STRIKING:
				open = 0.0 if _left > STRIKE_SEC * 0.6 else LID_PLAY.x
			State.SILENT, State.DOWN:
				open = 0.0
		pianist.open_lid(move_toward(pianist.lid_open(), open, delta * (14.0 if state == State.STRIKING else 5.0)))

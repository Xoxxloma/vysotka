## The holographic hall (docs/levels/tier4.md §1.0): cold white spectators in evening dress beyond the floor's edge (the
## boxes, the arena); its people (assets/characters/holo_people), each a MultiMesh of its seats. Built facing +Z, the
## front row on z 0, centred on x 0; set its size or its `spots` before it enters the tree, `seed` lays out who sits where.
class_name HoloAudience
extends Node3D

const GROUP := &"holo_audience"
## Its people of unlike outlines - a tailcoat, bare shoulders and hair put up, a stout bald elder, a bob and wide
## shoulders, a sash - and what each holds while the hall is still.
const PEOPLE: Dictionary[String, HoloPeople.Held] = {
	"spectator_man": HoloPeople.Held.NONE,
	"spectator_woman": HoloPeople.Held.GLASSES,
	"spectator_elder": HoloPeople.Held.PROGRAMME,
	"ad_host_woman": HoloPeople.Held.PROGRAMME,
	"toastmaster": HoloPeople.Held.NONE,
}
const STILL_CLIP := "sitting_still"
const CLAP_CLIP := "sitting_clap"
## Whose hands say when the clap is apart and together: everybody's clip is one.
const CLAPPER := "spectator_man"
## A MultiMesh plays no skeleton: each person is baked in still poses (HoloPeople.baked), in order: still, hands apart,
## hands together; a clap swaps them CLAP_RATE times a second for CLAP_SEC.
const STILL := 0
const APART := 1
const TOGETHER := 2
## Seats this far apart; each row ROW_STEP further back on -Z and ROW_RISE higher; GAPS of the seats empty.
const SEAT_STEP := 0.7
const ROW_STEP := 0.95
const ROW_RISE := 0.4
const GAPS := 0.12
## One is no copy of another: his size and his turn this much either way.
const GROWTH := 0.05
const TURNED := 0.16
## They sit back (radians).
const LEANT := 0.12
const CLAP_SEC := 1.8
const CLAP_RATE := 4.5
## A spectator's triangles at most, what he holds aside: the models' own of the most of them.
const MOST_TRIANGLES := 5400
## Between the hall's claps somebody (one of its people, wherever he sits) claps alone: after this long (s, from - to),
## this long.
const ALONE_AFTER := Vector2(5.0, 9.0)
const ALONE_SEC := 1.4

@export var rows: int = 3
@export var seats: int = 10
@export var seed: int = 0
## Its seats one by one (its own space: the front to +Z); empty - `rows` of `seats` with GAPS.
var spots: Array[Vector3] = []

## How much of its people's light is left (0..1): the hall goes dark with its lamps.
var lit: float = 1.0:
	set(value):
		lit = value
		for hall in halls:
			hall.set_instance_shader_parameter(&"lit", lit)

## Each person's MultiMeshInstance3D, and his three poses.
var halls: Array[MultiMeshInstance3D] = []
var poses: Array = []
## Seats taken.
var taken: int = 0
var _clap_left: float = 0.0
var _flip: float = 0.0
var _pose: int = STILL
## Who claps alone (of `halls`; -1 nobody), and how long he still does or is still quiet.
var _alone: int = -1
var _alone_left: float = 0.0
## His dice: a look, no stream of the run.
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group(GROUP)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"holo_audience"])
	_dice.seed = rng.seed
	_alone_left = _dice.randf_range(ALONE_AFTER.x, ALONE_AFTER.y)
	var people := PEOPLE.keys()
	var places: Array[Array] = []
	for person: String in people:
		places.append([])
	# Neighbours are never two of one person: the next of a shuffled round each time.
	var at_person := rng.randi_range(0, people.size() - 1)
	for spot in spots if not spots.is_empty() else _rows(rng):
		at_person = posmod(at_person + rng.randi_range(1, people.size() - 2), people.size())
		var turned := (Basis(Vector3.UP, rng.randf_range(-TURNED, TURNED)) * Basis(Vector3.RIGHT, -LEANT)).scaled(Vector3.ONE * rng.randf_range(1.0 - GROWTH, 1.0 + GROWTH))
		places[at_person].append(Transform3D(turned, spot))
	var apart := HoloPeople.hands_second(CLAPPER, CLAP_CLIP, true, self)
	var together := HoloPeople.hands_second(CLAPPER, CLAP_CLIP, false, self)
	for index in people.size():
		var who: String = people[index]
		if places[index].is_empty():
			continue
		var takes: Array[HoloPeople.Take] = [
			HoloPeople.Take.new(STILL_CLIP, 0.0, PEOPLE[who]),
			HoloPeople.Take.new(CLAP_CLIP, apart),
			HoloPeople.Take.new(CLAP_CLIP, together),
		]
		var baked := HoloPeople.baked(who, takes, MOST_TRIANGLES, self)
		if not baked.is_empty():
			_seat(who, baked, places[index])
	set_process(not halls.is_empty())


## The seats of `rows` x `seats`, some of them empty.
func _rows(rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for row in rows:
		for seat in seats:
			if rng.randf() < GAPS:
				continue
			out.append(Vector3((float(seat) - float(seats - 1) * 0.5) * SEAT_STEP + rng.randf_range(-0.05, 0.05), row * ROW_RISE, -row * ROW_STEP))
	return out


## Person `who` in his poses `baked` at each of `at` (Transform3D).
func _seat(who: String, baked: Array[HoloPeople.Pose], at: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = baked[STILL].mesh
	multimesh.instance_count = at.size()
	for i in at.size():
		var place: Transform3D = at[i]
		multimesh.set_instance_transform(i, place)
	var hall := MultiMeshInstance3D.new()
	hall.name = "Hall_" + who
	hall.multimesh = multimesh
	hall.material_override = HoloPeople.seated(who, baked[STILL].neck)
	hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hall)
	halls.append(hall)
	poses.append(baked.map(func(made: HoloPeople.Pose) -> ArrayMesh: return made.mesh))
	taken += at.size()


## Every hall claps at once (a blow at the hero or at an enemy).
func clap() -> void:
	_clap_left = CLAP_SEC
	_flip = 0.0
	_hush()
	_show(APART)


static func clap_all(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(GROUP):
		(node as HoloAudience).clap()


func is_clapping() -> bool:
	return _clap_left > 0.0


## The pose the whole hall is in now (STILL, APART, TOGETHER).
func pose() -> int:
	return _pose


func _process(delta: float) -> void:
	_flip += delta * CLAP_RATE * 2.0
	var hands := APART if int(_flip) % 2 == 0 else TOGETHER
	if is_clapping():
		_clap_left -= delta
		_show(hands if is_clapping() else STILL)
		return
	_alone_left -= delta
	if _alone_left <= 0.0 and _alone >= 0:
		_hush()
	elif _alone_left <= 0.0:
		_alone = _dice.randi_range(0, halls.size() - 1)
		_alone_left = ALONE_SEC
	if _alone >= 0:
		_set_pose(_alone, hands)


## Nobody claps alone any more, till the next time.
func _hush() -> void:
	if _alone >= 0:
		_set_pose(_alone, _pose)
	_alone = -1
	_alone_left = _dice.randf_range(ALONE_AFTER.x, ALONE_AFTER.y)


func _show(which: int) -> void:
	if which == _pose:
		return
	_pose = which
	for index in halls.size():
		_set_pose(index, which)


func _set_pose(index: int, which: int) -> void:
	var mesh: ArrayMesh = (poses[index] as Array)[which]
	if halls[index].multimesh.mesh != mesh:
		halls[index].multimesh.mesh = mesh

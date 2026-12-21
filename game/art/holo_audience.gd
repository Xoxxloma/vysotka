## Task 105.2 (docs/levels/tier4.md §1.0 «Люди и голограммы»; the critic: one seated
## spectator, many times, MultiMesh): the holographic hall - rows of spectators of
## cold white beyond the floor's edge (behind the boxes' parapets, under the footlights),
## for a room to set (the hall, the presidium, the arena). Three people (a man in tails,
## a woman, an old man: assets/characters/holo_people), each a MultiMesh of its seats.
## MultiMesh plays no skeleton: each person baked in three still poses (HoloPeople.
## baked) - sitting still, hands apart, hands together - and on clap() all of them
## clap at once, one gesture, the poses swapped CLAP_RATE times a second for CLAP_SEC,
## then still again. The room calls clap() on a blow at the hero as on a blow at an
## enemy (HoloAudience.clap_all: every hall of the tree). The record has holes: GAPS of
## the seats empty, where it spoiled.
##
## Built facing +Z (the spectators look along +Z): the front row on z 0, each row
## further back ROW_STEP on -Z and ROW_RISE higher; the rows centred on x 0. Set its
## size before it enters the tree; `seed` lays out who sits where and the holes.
class_name HoloAudience
extends Node3D

const GROUP := &"holo_audience"
const PEOPLE: Array[String] = ["spectator_man", "spectator_woman", "spectator_elder"]
const STILL_CLIP := "sitting_still"
const CLAP_CLIP := "sitting_clap"
## The poses, in order: still, hands apart, hands together.
const STILL := 0
const APART := 1
const TOGETHER := 2
## A seated spectator's height (m) - his file's height brought to this.
const SEATED_HEIGHT := 1.3
const SEAT_STEP := 0.7
const ROW_STEP := 0.95
const ROW_RISE := 0.4
const GAPS := 0.12
const CLAP_SEC := 1.8
const CLAP_RATE := 4.5
## A spectator's triangles at most (the critic's plan §7: 1200-1500 - a hall of 130
## about 0.2 M; HoloPeople.thinned).
const MOST_TRIANGLES := 1400

@export var rows: int = 3
@export var seats: int = 10
@export var seed: int = 0
## The runs of local x the seats are in (a box's opening each, [from, to]); empty:
## every seat. A seat outside them is left out (nobody draws what a wall hides).
var runs: Array[Vector2] = []

## Each person's MultiMeshInstance3D, and his three poses.
var halls: Array[MultiMeshInstance3D] = []
var poses: Array = []
## Seats taken (of rows x seats).
var taken: int = 0
var _clap_left: float = 0.0
var _flip: float = 0.0
var _pose: int = STILL


func _ready() -> void:
	add_to_group(GROUP)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, &"holo_audience"])
	var places: Array = []
	for person in PEOPLE:
		places.append([])
	for row in rows:
		for seat in seats:
			if rng.randf() < GAPS:
				continue
			var x := (float(seat) - float(seats - 1) * 0.5) * SEAT_STEP + rng.randf_range(-0.05, 0.05)
			if not runs.is_empty() and not runs.any(func(run: Vector2) -> bool: return x >= run.x and x <= run.y):
				continue
			var at := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(x, row * ROW_RISE, -row * ROW_STEP))
			(places[rng.randi_range(0, PEOPLE.size() - 1)] as Array).append(at)
	for index in PEOPLE.size():
		var who := PEOPLE[index]
		var apart := HoloPeople.hands_second(who, CLAP_CLIP, true, self)
		var together := HoloPeople.hands_second(who, CLAP_CLIP, false, self)
		var still := HoloPeople.baked(who, STILL_CLIP, [0.0] as Array[float], self)
		var claps := HoloPeople.baked(who, CLAP_CLIP, [apart, together] as Array[float], self)
		if still.is_empty() or claps.size() < 2:
			continue
		var person_poses: Array[ArrayMesh] = HoloPeople.thinned([still[0], claps[0], claps[1]] as Array[ArrayMesh], MOST_TRIANGLES)
		var tall := maxf(person_poses[0].get_aabb().size.y, 0.01)
		var scale := SEATED_HEIGHT / tall
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = person_poses[STILL]
		var at: Array = places[index]
		multimesh.instance_count = at.size()
		for i in at.size():
			var place: Transform3D = at[i]
			multimesh.set_instance_transform(i, place.scaled_local(Vector3.ONE * scale))
		var hall := MultiMeshInstance3D.new()
		hall.name = "Hall_" + who
		hall.multimesh = multimesh
		hall.material_override = HoloPeople.material()
		hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hall)
		halls.append(hall)
		poses.append(person_poses)
		taken += at.size()
	set_process(false)


## Every hall claps at once (a blow at the hero or at an enemy).
func clap() -> void:
	_clap_left = CLAP_SEC
	_flip = 0.0
	_show(APART)
	set_process(true)


static func clap_all(tree: SceneTree) -> void:
	for node in tree.get_nodes_in_group(GROUP):
		(node as HoloAudience).clap()


func is_clapping() -> bool:
	return _clap_left > 0.0


## The pose shown now (STILL, APART, TOGETHER).
func pose() -> int:
	return _pose


func _process(delta: float) -> void:
	_clap_left -= delta
	if _clap_left <= 0.0:
		_show(STILL)
		set_process(false)
		return
	_flip += delta * CLAP_RATE * 2.0
	_show(APART if int(_flip) % 2 == 0 else TOGETHER)


func _show(which: int) -> void:
	if which == _pose:
		return
	_pose = which
	for index in halls.size():
		halls[index].multimesh.mesh = (poses[index] as Array)[which]

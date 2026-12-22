## Task 71: the shredder (tier 3's close control; design.md §8ям, п. 8: 2 s he
## draws the hero and the papers in, then the «chew») on his own model
## (assets/characters/shredder: the shredder on his chest is a mouth - its top on
## SlotTop gapes, the toothed rollers spin; his face's jaw). His attack is the
## model's Shredder_Draw: the pull 0-2 s (the slot open, the rollers turning), the
## chew's peak at 2.16 s (frame 54 at 25 fps, tools/models/shredder.py), back by
## 3 s. windup() is the pull up to the chew, strike() the chew. He talks and shouts
## (Shredder_Talk, Shredder_Shout: the face's jaw and the slot).
##
## The papers (the lead, task 71; his enemy's pull_started / pull_ended): while he
## pulls, sheets of paper rise off the floor round him (PAPER_FROM of his reach)
## and fly to the slot on his chest, swirling and turning, swallowed as they reach
## it - one every PAPER_EVERY s; on the chew the slot spits a spray of shreds.
## Paper white with grey typed lines (no signal colour). Engineering §7: one
## static material, drawn once in his EnemyWarmup build.
class_name ShredderLook
extends Tier3Look

const DRAW_CLIP := "Shredder_Draw"
const CHEW_SEC := 2.16
const SLOT_BONE := "SlotTop"
## The slot's mouth along SlotTop from its head (m at scale 1; the bone is 0.3 long).
const SLOT_ALONG := 0.22
## A sheet every this many seconds of the pull; its flight (s, min-max).
const PAPER_EVERY := 0.06
const PAPER_FLIGHT := Vector2(0.65, 1.05)
## Where sheets rise from: this share of his reach (shredder/reach) round him, this high.
const PAPER_FROM := Vector2(0.45, 0.9)
const PAPER_HEIGHT := Vector2(0.05, 0.7)
## A sheet (m), its swirl aside (m at mid-flight), its turns a second.
const SHEET := Vector2(0.21, 0.29)
const SWIRL := 0.7
const SPIN := Vector2(1.5, 3.5)
const SHREDS := 26
const PAPER := Color(0.89, 0.89, 0.87)
## The papers in flight (tests).
const PAPER_GROUP := &"shredder_papers"

static var _paper: StandardMaterial3D
static var _sheet: QuadMesh
static var _shred: BoxMesh

## True while he pulls (as his enemy says).
var pulling: bool = false
var _papers: Node3D
var _flying: Array[Dictionary] = []
var _next_sheet: float = 0.0
var _rng := RandomNumberGenerator.new()


func _run_path() -> String:
	return RUN_WARDEN


func _own_attack() -> String:
	return DRAW_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(CHEW_SEC, clip.length) if clip != null else 0.0


func _mouth_prefix() -> String:
	return "Shredder"


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or host == null:
		return
	_papers = Node3D.new()
	_papers.name = "Papers"
	_papers.top_level = true
	add_child(_papers)
	_rng.seed = host.get_instance_id()
	if host.has_signal(&"pull_started") and not host.is_connected(&"pull_started", _on_pull_started):
		host.connect(&"pull_started", _on_pull_started)
		host.connect(&"pull_ended", _on_pull_ended)
	(func() -> void:
		if is_instance_valid(host) and EnemyWarmup.is_warmup(host):
			_warm()).call_deferred()


func strike(seconds: float = -1.0) -> void:
	super.strike(seconds)
	_spit()


func _on_pull_started() -> void:
	pulling = true
	_next_sheet = 0.0


func _on_pull_ended() -> void:
	pulling = false


func _drive(delta: float) -> void:
	super._drive(delta)
	if _papers == null:
		return
	if pulling and _dead():
		pulling = false
	if pulling:
		_next_sheet -= delta
		while _next_sheet <= 0.0:
			_next_sheet += PAPER_EVERY
			_launch()
	_fly(delta)


func _dead() -> bool:
	var enemy := host as Enemy
	return enemy != null and enemy.health != null and enemy.health.is_dead()


## The slot's mouth in the world now.
func slot_point() -> Vector3:
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + SLOT_BONE) if skeleton != null else -1
	if bone < 0:
		return global_position + Vector3(0.0, 1.3, 0.0)
	return skeleton.global_transform * (skeleton.get_bone_global_pose(bone) * Vector3(0.0, SLOT_ALONG, 0.0))


## A sheet off the floor somewhere round him, on its way to the slot.
func _launch() -> void:
	var enemy := host as Enemy
	var reach := enemy.tune(&"shredder/reach") if enemy != null else 5.0
	var angle := _rng.randf() * TAU
	var far := reach * _rng.randf_range(PAPER_FROM.x, PAPER_FROM.y)
	var from := Vector3(host.global_position.x + sin(angle) * far, _rng.randf_range(PAPER_HEIGHT.x, PAPER_HEIGHT.y), host.global_position.z + cos(angle) * far)
	var sheet := sheet_model()
	sheet.add_to_group(PAPER_GROUP)
	_papers.add_child(sheet)
	sheet.global_position = from
	sheet.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0.0)
	var axis := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
	_flying.append({
		"node": sheet, "from": from, "t": 0.0,
		"sec": _rng.randf_range(PAPER_FLIGHT.x, PAPER_FLIGHT.y),
		"axis": axis.normalized() if axis.length() > 0.01 else Vector3.UP,
		"spin": TAU * _rng.randf_range(SPIN.x, SPIN.y),
	})


## The sheets on their way: faster as they near the slot, swirling round him one way,
## turning, shrunk into it at the end.
func _fly(delta: float) -> void:
	if _flying.is_empty():
		return
	var slot := slot_point()
	for index in range(_flying.size() - 1, -1, -1):
		var paper: Dictionary = _flying[index]
		var sheet := paper["node"] as Node3D
		paper["t"] = float(paper["t"]) + delta / float(paper["sec"])
		var t := float(paper["t"])
		if t >= 1.0 or not is_instance_valid(sheet):
			if is_instance_valid(sheet):
				sheet.queue_free()
			_flying.remove_at(index)
			continue
		var from: Vector3 = paper["from"]
		var way := slot - from
		var aside := way.cross(Vector3.UP).normalized() * SWIRL * sin(PI * t) * minf(way.length() / 3.0, 1.0)
		sheet.global_position = from + way * (t * t) + aside
		sheet.global_basis = Basis(paper["axis"], float(paper["spin"]) * delta) * sheet.global_basis.orthonormalized()
		sheet.scale = Vector3.ONE * (1.0 - smoothstep(0.75, 1.0, t) * 0.8)


## The chew: shreds sprayed out of the slot, falling.
func _spit() -> void:
	if _papers == null or not is_inside_tree():
		return
	var shreds := shreds_model()
	_papers.add_child(shreds)
	shreds.global_position = slot_point()
	var front := -global_basis.z
	shreds.direction = (front + Vector3.DOWN * 0.4).normalized()
	shreds.emitting = true
	get_tree().create_timer(shreds.lifetime + 0.2, false).timeout.connect(shreds.queue_free)


## A sheet and the shreds drawn once under the floor with his warm-up build.
func _warm() -> void:
	var sheet := sheet_model()
	_papers.add_child(sheet)
	sheet.global_position = global_position + Vector3(0.0, 0.5, 0.0)
	get_tree().create_timer(0.3, false).timeout.connect(sheet.queue_free)
	_spit()


static func sheet_model() -> MeshInstance3D:
	_make()
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = _sheet
	sheet.material_override = _paper
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sheet


static func shreds_model() -> CPUParticles3D:
	_make()
	var shreds := CPUParticles3D.new()
	shreds.name = "Shreds"
	shreds.emitting = false
	shreds.one_shot = true
	shreds.explosiveness = 0.85
	shreds.amount = SHREDS
	shreds.lifetime = 0.9
	shreds.spread = 40.0
	shreds.initial_velocity_min = 1.5
	shreds.initial_velocity_max = 3.5
	shreds.gravity = Vector3(0.0, -6.0, 0.0)
	shreds.angle_max = 180.0
	shreds.angular_velocity_min = -600.0
	shreds.angular_velocity_max = 600.0
	shreds.mesh = _shred
	shreds.material_override = _paper
	shreds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shreds


static func _make() -> void:
	if _paper != null:
		return
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = PAPER
	_paper.albedo_texture = _typed()
	_paper.roughness = 0.9
	_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Never black edge-on to the lamps: a sheet is paper, not a hole.
	_paper.emission_enabled = true
	_paper.emission = Color(0.28, 0.28, 0.28)
	_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sheet = QuadMesh.new()
	_sheet.size = SHEET
	_shred = BoxMesh.new()
	_shred.size = Vector3(0.018, 0.005, 0.13)


## A typed sheet: white, grey lines of text with a margin.
static func _typed() -> ImageTexture:
	var image := Image.create(24, 32, true, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1971
	for row in range(4, 29, 3):
		var end := rng.randi_range(12, 20)
		for x in range(3, end):
			image.set_pixel(x, row, Color(0.45, 0.45, 0.47))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

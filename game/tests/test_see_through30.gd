## Task 30.2 (the author, 8 Dec: «красного у врагов слишком много — когда они
## наслаиваются друг на друга, появляется вторая подсветка, будто они за
## препятствием»). The red seen through a column (§8як.11) is drawn by an
## enemy's see-through copies (SeeThrough.add_body_copies: its meshes again on
## the same skeleton, drawn only on a column's mark). A shock worker's growing
## red (Shock._show_growth: an overlay on every mesh of it) went on the copies
## too: an overlay is a pass of its own, no mark asked - the body drawn red a
## second time over itself, the crowd of grown shock workers in the red of the
## see-through (the frames of 6c73c37, the foundry: 11 955 red pixels round the
## crowd from the copies alone, none with them hidden). A phantom's rim
## (SkinShell.over) was built over the copies the same way. Now neither touches
## a copy (SeeThrough.is_copy); the copies' own red only behind a column.
extends TestCase

const SOURCE := &"test_see_through30"
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOCK_SCENE := preload("res://enemies/shock.tscn")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> void:
	Tuning.add_modifier(SOURCE, &"player/max_hp", Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"see_through30_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(0.0, 10.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 10.0)
	add_node(_player)


## A grown shock worker (at its cap): its body red, its copies as they were -
## no overlay on any of them.
func test_a_grown_shock_workers_red_never_on_its_copies() -> bool:
	_begin()
	var shock := SHOCK_SCENE.instantiate() as Shock
	shock.setup(_player, _arena.nav)
	shock.position = Vector3(0.0, 0.0, -6.0)
	add_node(shock)
	await frames(2)
	var look := shock.get_node_or_null(^"Visual/Look") as CharacterVisual
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(&"shock")), "the model's file is there: it loads")
		return true
	var copies := look.model.find_children("*" + SeeThrough.COPY_SUFFIX, "MeshInstance3D", true, false)
	check(not copies.is_empty(), "control: its see-through copies")
	shock.lived = 100.0
	await physics_frames(2)
	check(shock.growth_share() >= 1.0, "control: at its cap")
	var red := 0
	for node in look.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if String(mesh.name).ends_with("Xray"):
			check(mesh.material_overlay == null, "30.2 its copy %s: no red laid over it (%s)" % [mesh.name, mesh.material_overlay])
			check(mesh.material_override == SeeThrough.body_pass(), "its copy %s drawn by the see-through pass only" % mesh.name)
		elif mesh.material_overlay != null:
			red += 1
	check(red > 0, "§8т.3 its body red at the cap (an overlay on its own meshes)")
	return true


## A phantom's rim (SkinShell.over) over a model with its see-through copies: a
## shell for the model's own meshes only.
func test_a_shell_never_over_a_see_through_copy() -> bool:
	var model := Node3D.new()
	add_node(model)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = BoxMesh.new()
	model.add_child(body)
	var copies := SeeThrough.add_body_copies(model)
	check_eq(copies.size(), 1, "control: its copy")
	var rim := StandardMaterial3D.new()
	var shells := SkinShell.over(model, rim, &"test_rim", "Rim")
	check_eq(shells.size(), 1, "30.2 one shell: the body's, none over its copy")
	for shell in shells:
		check(not String(shell.name).contains(SeeThrough.COPY_SUFFIX), "not over the copy: %s" % shell.name)
	return true

## «Рассинхрон» (rules §8яф.18, task 58): the look of an enemy out of sync - torn
## bands of static over its body in its silhouette's steady white line
## (StaticLook.desync_material; task 57's look of the glitch, as the Trio's noise
## in her change), as long as Trophies.desynced_left() says, fading over its last
## second (FADE_SEC). A shell of its model's meshes (SkinShell), as a phantom's;
## an enemy with no model a capsule's shell. The enemy's red outline, eyes and
## spot stay its own over it: the shell draws on its body, never round it.
##
## DrumLoop puts it beside itself; it reads the trophies' node (Trophies.of) each
## frame - nothing while «Рассинхрон» is not held. Its sign's sound is Trophies'.
## No class_name: preload("res://drum/desync_look.gd").
extends Node

const SELF := preload("res://drum/desync_look.gd")
const NODE_NAME := "DesyncLook"
const META := &"desync_shell"
const SUFFIX := "Desync"
const FADE_SEC := 1.0
const SHELL_GROW := 0.05
const SHELL_HEIGHT := 1.9
const SHELL_Y := 0.95
const STATIC := preload("res://art/static_look.gd")

var _controller: DrumController
## enemy's instance id -> {enemy, shells}.
var _marked: Dictionary[int, Dictionary] = {}


## The look under `parent` for `controller`'s trophies (made once).
static func attach(parent: Node, controller: DrumController) -> Node:
	if parent == null:
		return null
	var look := parent.get_node_or_null(NODE_NAME) as SELF
	if look == null:
		look = SELF.new()
		look.name = NODE_NAME
		parent.add_child(look)
	look._controller = controller
	return look


func _process(_delta: float) -> void:
	var trophies: Trophies = Trophies.of(_controller) if is_instance_valid(_controller) else null
	var now: Array = trophies.desynced() if trophies != null else []
	var seen: Dictionary[int, bool] = {}
	for item in now:
		if not is_instance_valid(item) or not (item as Node3D).is_inside_tree():
			continue
		var enemy := item as Node3D
		var id := enemy.get_instance_id()
		seen[id] = true
		if not _marked.has(id):
			_marked[id] = {"enemy": enemy, "shells": _dress(enemy)}
		var fade := clampf(trophies.desynced_left(enemy) / FADE_SEC, 0.0, 1.0)
		for shell in _marked[id]["shells"]:
			if is_instance_valid(shell):
				(shell as MeshInstance3D).visible = fade > 0.0
				(shell as MeshInstance3D).set_instance_shader_parameter(&"left", fade)
	for id: int in _marked.keys():
		if not seen.has(id):
			_undress(id)


## The enemies it marks now (tests).
func marked() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for row: Dictionary in _marked.values():
		if is_instance_valid(row["enemy"]):
			out.append(row["enemy"] as Node3D)
	return out


## The shells over `enemy` now (tests).
func shells_of(enemy: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if enemy == null or not _marked.has(enemy.get_instance_id()):
		return out
	for shell in _marked[enemy.get_instance_id()]["shells"]:
		if is_instance_valid(shell):
			out.append(shell as MeshInstance3D)
	return out


func _dress(enemy: Node3D) -> Array[MeshInstance3D]:
	var look := SkinShell.look_of(enemy)
	if look != null and look.has_model():
		var shells := SkinShell.over(look.model, STATIC.desync_material(), META, SUFFIX)
		if not shells.is_empty():
			return shells
	var radius := 0.4
	if enemy is Enemy:
		radius = (enemy as Enemy).body_radius
	var capsule := CapsuleMesh.new()
	capsule.radius = radius + SHELL_GROW
	capsule.height = SHELL_HEIGHT
	var shell := MeshInstance3D.new()
	shell.name = "Shell" + SUFFIX
	shell.set_meta(SkinShell.META, true)
	shell.set_meta(META, true)
	shell.mesh = capsule
	shell.material_override = STATIC.desync_material()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.position = Vector3(0.0, SHELL_Y, 0.0)
	enemy.add_child(shell)
	var out: Array[MeshInstance3D] = [shell]
	return out


func _undress(id: int) -> void:
	for shell in _marked[id]["shells"]:
		if is_instance_valid(shell):
			(shell as Node).queue_free()
	_marked.erase(id)


func _exit_tree() -> void:
	for id: int in _marked.keys():
		_undress(id)

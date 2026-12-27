## What of the Kadrovik goes with him, and when (§8яэ.4, the finale): put_out() stills then frees all his attacks
## and his «По вызову» clerks at his last blow; slump() plays his death clip in his seat; vanish shrinks him in
## his seat and all his desks into their spots, then frees him. No class_name: preload("res://enemies/kadr_fall.gd").
extends RefCounted

const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
## Where his attacks are (each has `source`: his, or a clerk's shot).
const GROUPS: Array[StringName] = [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, FallingChunk.GROUP, Rivet.GROUP]
## His figure at the end of his fall (a share of its size: then freed).
const SMALLEST := 0.02
## A corpse this near his seat at his fall is his model's (m).
const CORPSE_NEAR := 1.2

var k: Kadrovik
## His death's clip, taken off his look at his last blow (no corpse of it); played by slump().
var clip: String = ""
## His fall's seconds and how far in it is (-1: not begun).
var vanish_sec: float = 0.0
var _vanished: float = -1.0


func _init(kadrovik: Kadrovik) -> void:
	k = kadrovik


## His last blow: his clerks gone, his attacks out - nothing of his hurts the hero from now on.
func put_out() -> void:
	var clerks: Array[Node] = []
	for node in k.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if (node is Department or node is Courier) and not node.is_queued_for_deletion():
			clerks.append(node)
	for group in GROUPS:
		for node in k.get_tree().get_nodes_in_group(group):
			var from: Variant = _source_of(node)
			# A shot whose shooter is gone is of the hall's last fight - his or his clerks'.
			var his: bool = (from == k or clerks.has(from)) if is_instance_valid(from) else node is Rivet
			if his and not node.is_queued_for_deletion():
				_still(node)
	for clerk in clerks:
		_still(clerk)
	_keep_figure()


## Whose shot `node` of GROUPS is (each has its `source`); a Variant: the shooter may be freed.
static func _source_of(node: Node) -> Variant:
	if node is Rivet:
		return (node as Rivet).source
	if node is FallingChunk:
		return (node as FallingChunk).source
	if node is STAMP:
		return (node as STAMP).source
	if node is RESOLUTION:
		return (node as RESOLUTION).source
	if node is CIRCULAR:
		return (node as CIRCULAR).source
	return null


## His look (CharacterVisual) under his figure; null with the stand-in.
func figure() -> CharacterVisual:
	if k.visual == null:
		return null
	for child in k.visual.get_children():
		if child is CharacterVisual:
			return child as CharacterVisual
	return null


## His death's clip off his look: his model stays in his seat at his death (no corpse to lie and sink).
func _keep_figure() -> void:
	var look := figure()
	if look != null and look.death_animation != "":
		clip = look.death_animation
		look.death_animation = ""


## His last line: his death's clip in his seat, in `seconds`, its last pose held to his fall.
func slump(seconds: float) -> void:
	var look := figure()
	if look == null or clip == "" or not look.has_model():
		return
	var window := look.death_window
	if window.is_finite():
		look.play_action(clip, maxf(seconds, 0.1), window.x, window.y, INF)
	else:
		look.play_action(clip, maxf(seconds, 0.1), look.death_from, -1.0, INF)


static func _still(node: Node) -> void:
	node.set_physics_process(false)
	node.set_process(false)
	node.queue_free()


## His fall begins: his glass out, `seconds` to shrink away. Killed with no finale (a test's, F1's
## kill), his look may have left a corpse by him already: it goes too.
func begin(seconds: float) -> void:
	vanish_sec = maxf(seconds, 0.0)
	_vanished = 0.0
	k.look.set_glass(false)
	k.desks.let_go()
	_keep_figure()
	var place := k.get_parent()
	if place == null:
		return
	for node in place.get_children():
		if node.is_in_group(CharacterVisual.CORPSES_GROUP) and node is Node3D and Flat.distance((node as Node3D).global_position, k.global_position) < CORPSE_NEAR:
			node.queue_free()


## A tick of his fall: his figure and his desks shrink; at its end he is freed.
func tick(delta: float) -> void:
	if _vanished < 0.0 or k.is_queued_for_deletion():
		return
	_vanished += delta
	var share := clampf(_vanished / maxf(vanish_sec, 0.001), 0.0, 1.0)
	var left := lerpf(1.0, SMALLEST, share * share)
	if k.visual != null:
		k.visual.scale = Vector3.ONE * left
	k.desks.shrink(left)
	if share >= 1.0:
		k.queue_free()

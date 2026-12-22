## Task 91 (the author on the Kadrovik: «его стол и все остальное должно исчезать с ним + у него
## ОЧЕНЬ долгая анимация смерти»; «стол провалился в следующий уровень на крышу»): what of his
## goes with him, and when (design.md §8яэ.4, the finale).
## - His last blow (put_out): every attack of his in the hall goes at once, as the Trio's wet
##   zones and the Brigade's billets go at theirs - his stamps' plates and their «ОТКАЗАНО»,
##   the sheets in the air, the lines, the rings, the archive's files: stilled first (no blow,
##   no touch, no burn later in this very tick), then freed. His clerks of «По вызову» go as the
##   Trio's creeps go (BossDeath.dismiss_creeps: freed, no death of theirs) and their shots with them.
## - His last line (slump): his death's clip in his seat (the seated flyback, CharacterVisual's) to
##   the finale's end, held there; no corpse of his model is left at his death - it stays in his seat.
## - His fall (vanish): his figure with his seat, his desk, his file and the paw over it shrink into
##   the spot he sat on in kadr/vanish_sec, his glass and its sign out; then he is freed. Before, he
##   was only taken out of the enemies: the wave's director (his parent, not the room's) kept him,
##   and his desk stood on in every room after his hall - on the roof's stairs, on the roof; his
##   model went into a corpse that played his death, lay and sank - 2.4 s more after his 5 s finale.
## No class_name: preload("res://enemies/kadr_fall.gd").
extends RefCounted

const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
## Where his attacks are (each has `source`: his, or a clerk's shot).
const GROUPS: Array[StringName] = [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, BossChunk.GROUP, Rivet.GROUP]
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
	if node is BossChunk:
		return (node as BossChunk).source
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
	_keep_figure()
	var place := k.get_parent()
	if place == null:
		return
	for node in place.get_children():
		if node.is_in_group(CharacterVisual.CORPSES_GROUP) and node is Node3D and Flat.distance((node as Node3D).global_position, k.global_position) < CORPSE_NEAR:
			node.queue_free()


## A tick of his fall: his figure and his desk shrink; at its end he is freed.
func tick(delta: float) -> void:
	if _vanished < 0.0 or k.is_queued_for_deletion():
		return
	_vanished += delta
	var share := clampf(_vanished / maxf(vanish_sec, 0.001), 0.0, 1.0)
	if k.visual != null:
		k.visual.scale = Vector3.ONE * lerpf(1.0, SMALLEST, share * share)
	if share >= 1.0:
		k.queue_free()

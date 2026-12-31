## The Kadrovik's fall (§8яэ.4, the finale), all of it at his last blow: his attacks and his «По вызову» clerks go, his
## desks lose their paws, he slumps in his seat (NomenklaturaLook.slump), then goes under the floor as any corpse of the
## game (CharacterVisual's); his desks stay, the hall's furniture. No class_name: preload("res://enemies/kadr_fall.gd").
extends RefCounted

const STAMP := preload("res://enemies/kadr_stamp.gd")
const SHEET := preload("res://enemies/kadr_sheet.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const CIRCULAR := preload("res://enemies/kadr_circular.gd")
## Where his attacks are (each has `source`: his, or a clerk's shot).
const GROUPS: Array[StringName] = [STAMP.GROUP, SHEET.SHEET_GROUP, RESOLUTION.GROUP, CIRCULAR.GROUP, FallingChunk.GROUP, Rivet.GROUP]

var k: Kadrovik


## Of `kadrovik`, his look built: it leaves no corpse - he dies in his seat.
func _init(kadrovik: Kadrovik) -> void:
	k = kadrovik
	var look := _figure()
	if look != null:
		look.will_slump()


## His last blow: nothing of his hurts the hero from now on, his death plays in `seconds`, he sits dead `lying` more and
## is gone.
func begin(seconds: float, lying: float) -> void:
	_put_out_attacks()
	k.desks.put_out()
	var look := _figure()
	if look != null:
		look.slump(seconds)
	# In a corpse's time, but whole under the floor: he sits, a corpse's depth would leave his head and chair to blink out.
	var depth := look.height if look != null else CharacterVisual.CORPSE_SINK
	var sink := k.create_tween()
	sink.tween_interval(seconds + lying)
	sink.tween_property(k.visual, ^"position:y", k.visual.position.y - depth, CharacterVisual.CORPSE_SINK_SEC)
	sink.tween_callback(_gone)


## Under the floor: nothing of him is seen or stops a walk any more.
func _gone() -> void:
	k.visual.hide()
	k.visual.process_mode = Node.PROCESS_MODE_DISABLED
	k.collision_layer = 0


func _put_out_attacks() -> void:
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


## His look under his figure; null with the stand-in.
func _figure() -> NomenklaturaLook:
	return k.visual.get_node_or_null(^"Look") as NomenklaturaLook if k.visual != null else null


static func _still(node: Node) -> void:
	node.set_physics_process(false)
	node.set_process(false)
	node.queue_free()

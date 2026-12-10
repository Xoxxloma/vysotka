## game-developer2's find on build task-34 (seed 990099, room 3: a wave walking in
## cost the director 20-26 ms a frame, in a window) - the lead's task to dev3: the
## first enemy of a kind in a launch builds what every later one takes from the
## caches - its model's toon (ArtToon.attach, 30-38 ms), its clips' lift off the
## floor (CharacterVisual._lifts, 23-31 ms), its look's own clips (a creep's run
## 10 ms, a shooter's 26 ms, a brute's 75 ms): 190 / 67 / 160 ms the frames the
## first creeps, shooters, brutes stepped in; later ones of a kind 3-10 ms.
## warm() makes one of each kind of a fighting room's waves not made yet in this
## launch while the room is built (behind the door's turn, not in the fight): into
## the tree under the director, hidden and far below - its _ready fills those
## caches - and freed at once, in the same call (no frame passes: no group, no
## signal, no draw sees it). The bosses never (the director's call: fighting rooms
## only). None headless (the tests, the gate, the bots) but with `force`.
## No class_name (load it by its path).
extends RefCounted

## The scenes made once in this launch (their paths).
static var _made: Dictionary[String, bool] = {}


## One of each kind of `waves` (WaveDef) not made yet, under `parent`, freed at
## once: the kinds made now.
static func warm(waves: Array, parent: Node, force: bool = false) -> int:
	if parent == null or not parent.is_inside_tree():
		return 0
	if DisplayServer.get_name() == "headless" and not force:
		return 0
	var made := 0
	for wave: Variant in waves:
		var def := wave as WaveDef
		if def == null:
			continue
		for entry: WaveEntry in def.entries:
			if entry == null or entry.scene == null or entry.scene.resource_path.is_empty() or _made.has(entry.scene.resource_path):
				continue
			_made[entry.scene.resource_path] = true
			var node := entry.scene.instantiate()
			var body := node as Node3D
			if body == null:
				node.free()
				continue
			body.visible = false
			body.position = Vector3(0.0, -1000.0, 0.0)
			body.process_mode = Node.PROCESS_MODE_DISABLED
			parent.add_child(body)
			parent.remove_child(body)
			body.free()
			made += 1
	return made


## Whether `scene`'s kind has been made in this launch (tests).
static func is_warm(scene: PackedScene) -> bool:
	return scene != null and _made.has(scene.resource_path)


## Forgets the kinds made (tests).
static func forget() -> void:
	_made.clear()

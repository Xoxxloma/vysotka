## One wave of a floor: which enemies come together. A floor is an Array[WaveDef].
class_name WaveDef
extends Resource

@export var entries: Array[WaveEntry] = []


## Builder for waves made in code: WaveDef.new().add(RAIDER, 2).add(SHOOTER, 2).
func add(scene: PackedScene, count: int = 1) -> WaveDef:
	var entry := WaveEntry.new()
	entry.scene = scene
	entry.count = count
	entries.append(entry)
	return self


func enemy_count() -> int:
	return expand().size()


## One scene per enemy, in entry order. Entries without a scene are skipped.
func expand() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for entry in entries:
		if entry == null or entry.scene == null:
			continue
		for i in maxi(entry.count, 0):
			scenes.append(entry.scene)
	return scenes

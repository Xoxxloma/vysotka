## One wave of a room: which enemies come together. A room is an Array[WaveDef].
class_name WaveDef
extends Resource

@export var entries: Array[WaveEntry] = []


## Builder for waves made in code: WaveDef.new().add(CREEP, 3, 1).add(BRUTE).
## `elite`: how many of these enemies are elites. `scaled` false: `wave/count_scale`
## leaves the line as it is.
func add(scene: PackedScene, count: int = 1, elite: int = 0, scaled: bool = true) -> WaveDef:
	var entry := WaveEntry.new()
	entry.scene = scene
	entry.count = count
	entry.elite = elite
	entry.scaled = scaled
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


## For every enemy of expand(), in the same order: is it an elite.
func expand_elites() -> Array[bool]:
	var flags: Array[bool] = []
	for entry in entries:
		if entry == null or entry.scene == null:
			continue
		for i in maxi(entry.count, 0):
			flags.append(i < entry.elite)
	return flags

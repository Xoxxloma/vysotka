## One wave of a room: which enemies come together. A room is an Array[WaveDef].
class_name WaveDef
extends Resource

@export var entries: Array[WaveEntry] = []
## When the next wave comes (task 2, rules §8); the knobs decide when unset.
## next_share >= 0: at that share of this wave alive (in place of
## `wave/next_at_alive_share`). next_alive_max >= 0: once no more than that many
## of this wave are alive, none of them of a scene in `next_without`.
@export var next_share: float = -1.0
## The enemies come in from the world (task 2, rules §8): through the room's ways
## in (Arena.entry_points), not from marks on the floor.
@export var from_world: bool = false
## Task 6 (rules §8а.6, the vents): an ambush - of the ways in far enough from
## the target, the nearest ones are taken first, not a random order.
@export var ambush: bool = false
## R-105 (task 68.2, the tier's ambush, `tier/ambush_doors`): an ambush comes
## out of that many of its nearest ways in only; 0 - all of them in turn.
@export var ambush_ways: int = 0
@export var next_alive_max: int = -1
@export var next_without: Array[PackedScene] = []
## Task 10 (rules §8в.15, `tier/wave_timeout`): seconds after this wave came the
## next one comes whatever is alive; -1: `wave/timeout`.
@export var timeout: float = -1.0


## Builder for waves made in code: WaveDef.new().add(CREEP, 3, 1).add(BRUTE).
## `elite`: how many of these enemies are elites. `scaled` false: `wave/count_scale`
## leaves the line as it is.
func add(
	scene: PackedScene, count: int = 1, elite: int = 0, scaled: bool = true, delay: float = 0.0, apart: bool = false
) -> WaveDef:
	var entry := WaveEntry.new()
	entry.scene = scene
	entry.count = count
	entry.elite = elite
	entry.scaled = scaled
	entry.delay = delay
	entry.apart = apart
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

## One wave of a floor: which enemies come together. A floor is an Array[WaveDef].
##
## A wave with a `zone` is a garrison: its enemies stand in their hall from the
## start of the floor and sleep until the player walks in or one of them is hurt.
class_name WaveDef
extends Resource

@export var entries: Array[WaveEntry] = []
## Has an area: this wave is a garrison. World XZ rectangle (x = world X, y = world Z) of its hall.
@export var zone: Rect2
## World positions the garrison stands at (inside the zone). More enemies than posts: spread around them as for a wave.
@export var posts: PackedVector3Array
## Garrison only. True: its enemies appear with the usual spawn telegraph and fight at once (the hall the player starts in).
@export var awake_at_start: bool
## Garrison only. True: the posts are taken in the order given, enemy i of the wave on post i
## (a hall arranged by hand). False: in a seeded random order.
@export var keep_post_order: bool


func is_garrison() -> bool:
	return zone.has_area()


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

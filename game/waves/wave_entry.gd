## One line of a wave: `count` enemies of one scene; the first `elite` of them are elites.
class_name WaveEntry
extends Resource

@export var scene: PackedScene
@export var count: int = 1
@export var elite: int = 0
## False: `wave/count_scale` does not multiply this line (the thrower, rules §8:
## no more than one in a wave).
@export var scaled: bool = true

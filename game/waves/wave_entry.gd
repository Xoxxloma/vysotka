## One line of a wave: `count` enemies of one scene; the first `elite` of them are elites.
class_name WaveEntry
extends Resource

@export var scene: PackedScene
@export var count: int = 1
@export var elite: int = 0
## False: `wave/count_scale` does not multiply this line (the shooters, rules §8;
## every line of the task 2 set).
@export var scaled: bool = true
## Seconds after the wave began that these come (task 2: a second brute 5 s later).
@export var delay: float = 0.0
## These come from places as far apart as the room has (task 2: two shooters
## from opposite sides).
@export var apart: bool = false

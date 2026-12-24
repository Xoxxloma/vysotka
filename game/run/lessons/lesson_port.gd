## What a lesson of the class reaches of the run (docs/engineering.md §14 П1): the room's things, filled by the class
## (run/director/lessons.gd) before the lesson begins; a lesson names no director.
## No class_name: preload("res://run/lessons/lesson_port.gd").
extends RefCounted

var arena: Arena
var hero: Hero
var waves: WaveDirector
## Null - a run with no drum.
var drum: DrumController

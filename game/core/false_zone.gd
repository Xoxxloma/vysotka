## A false zone of «Ложь» (rules §8яу.40) as its look reads it: its edge on the floor and its time. LieZone
## (drum/lie_zone.gd) is one; LieLook (art/lie_look.gd) draws the static contour round any of them.
## No class_name: preload("res://core/false_zone.gd").
extends Node3D

## Its edge, world points round it (3 or more); empty: a circle of `radius`.
var outline: PackedVector3Array = PackedVector3Array()
## Its radius on the floor, m (with no outline).
var radius: float = 0.0
## How long it stands and how long it has stood, s; INF: it never fades.
var life: float = INF
var age: float = 0.0

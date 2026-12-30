## A piece on its way to the floor or lying flat on it (a plate off a broken armour, a shard of a shield's glass): where
## it is comes of its age alone, so it lands on the floor at any frame's step. No class_name:
## preload("res://art/fallen_piece.gd").
extends RefCounted

const GRAVITY := 30.0
## It shrinks away over its last FADE_SEC of `gone` seconds.
const FADE_SEC := 0.5

var from: Transform3D
var size := Vector3.ONE
## Lying flat: its turn, its middle's height.
var flat: Quaternion
var rest: float
## Flat, m/s; up at first, m/s; seconds till it lies.
var way: Vector3
var rise: float
var air: float
var gone: float
var age: float = 0.0


## Thrown up at `up` m/s, it lies at `floor_y`: its time in the air.
func fall(up: float, floor_y: float) -> void:
	rise = up
	rest = floor_y
	var deep := from.origin.y - rest
	air = maxf((rise + sqrt(maxf(rise * rise + 2.0 * GRAVITY * deep, 0.0))) / GRAVITY, 0.05)


## `axis` of it (its own, its thinnest side's) lies up or down, whichever is the shorter turn.
func lay(axis: Vector3) -> void:
	var turn := from.basis.get_rotation_quaternion()
	var up := turn * axis
	flat = Quaternion(up, Vector3.UP if up.y >= 0.0 else Vector3.DOWN) * turn


func pose() -> Transform3D:
	var t := minf(age, air)
	var at := from.origin + way * t + Vector3.UP * (rise * t - GRAVITY * t * t * 0.5)
	if age >= air:
		at.y = rest
	var turn := from.basis.get_rotation_quaternion().slerp(flat, t / air)
	var shown := clampf((gone - age) / FADE_SEC, 0.01, 1.0)
	return Transform3D(Basis(turn) * Basis.from_scale(size * shown), at)


func is_gone() -> bool:
	return age >= gone

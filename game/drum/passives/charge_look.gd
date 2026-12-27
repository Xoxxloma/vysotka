## A recharge given back, seen on the hero (rules §8яяг): the drum on his right arm flashes white and spits a few
## sparks. No class_name: preload("res://drum/passives/charge_look.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const HIGH := 1.15
const OUT := 0.4
const SIZE := 1.9
const FLASH_SEC := 0.3
const SPARKS := 18
const SPARK_SPEED := 4.5
const LIFE := 0.45


static func flash(hero: Hero) -> void:
	var holder := Node3D.new()
	holder.name = "ChargeFlash"
	holder.position = Vector3(OUT, HIGH, 0.0)
	hero.add_child(holder)
	REACH_FX.flare(holder, holder.global_position, SIZE, Color.WHITE, FLASH_SEC)
	REACH_FX.burst(holder, holder.global_position, SPARKS, SPARK_SPEED, LIFE)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(LIFE)

## Rules §8яе.5 (the author's plan 26, step 11): a broadcast antenna of the Host's
## studio - the roof's mast and dish (RoofAntenna's look, its wreck). Three of
## them; while one stands the copies' icons may lie (§8яе.4). Broken by a copy
## flung into it (as fast as goes over the shaft's edge, or thrown) - the copy
## stunned host/antenna_stun 1.5 s, as by a barrel or a panel - or by
## host/antenna_hits 3 of the hero's strong strikes; nothing else breaks it (the
## drum's shots, his fists). Broken, it does not rise. No part of the room's
## count, no target of the drum's choices (out of the enemies' group).
class_name HostAntenna
extends RoofAntenna

const SCENE_HOST := "res://enemies/host_antenna.tscn"
const ROLE_HOST := &"host_antenna"
const BREAK_TAG := &"antenna_break"

## The hero's strong strikes taken so far.
var strikes: int = 0
## How it was broken: "thrown", "strikes" ("" standing).
var broken_by: String = ""


func _init() -> void:
	role = ROLE_HOST


func _ready() -> void:
	super._ready()
	# §8яе.5: no target of the drum's choices, the grab, the scans - its breaking is its own.
	remove_from_group(Groups.ENEMIES)
	if health != null:
		health.pre_hit = _host_pre_hit


func _tuning() -> Dictionary[StringName, float]:
	return Host.TUNING


## Its health is the strong strikes it still takes (its bar counts them down).
func _max_hp() -> float:
	return maxf(Host.tuned(&"host/antenna_hits"), 1.0)


## Only its two ways break it: a thrown copy (KIND_THROW), the hero's strong strikes.
func _host_pre_hit(hit: HitInfo) -> bool:
	if broken or hit == null:
		return false
	if hit.tag == BREAK_TAG:
		return true
	if hit.kind == HitInfo.KIND_THROW and hit.tag != RAM_TAG:
		_break("thrown", hit)
		return false
	if hit.tag == Strike.TAG:
		strikes += 1
		if strikes >= roundi(Host.tuned(&"host/antenna_hits")):
			_break("strikes", hit)
		else:
			var dent := HitInfo.make(1.0, HitInfo.KIND_AREA, hit.source, hit.direction, 0.0, BREAK_TAG)
			dent.true_damage = true
			health.apply_hit(dent)
	return false


## A copy flung into it: it breaks, the copy stunned (§8яе.5); none of the others.
func _rams() -> void:
	if broken:
		return
	var speed := Tuning.f(&"shaft/min_speed", 6.0)
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node is not HostCopy:
			continue
		var copy: HostCopy = node
		if copy.knockback_velocity().length() < speed:
			continue
		if flat_distance(copy.global_position, global_position) > body_radius + copy.body_radius + RAM_MARGIN:
			continue
		var at_it := Enemy.flat(global_position - copy.global_position).normalized()
		if copy.knockback_velocity().normalized().dot(at_it) < RAM_AIM:
			continue
		copy.clear_knockback()
		copy.stun(Host.tuned(&"host/antenna_stun"))
		_break("thrown", HitInfo.make(0.0, HitInfo.KIND_THROW, copy, at_it, 0.0, RAM_TAG))
		return


func _break(how: String, hit: HitInfo) -> void:
	if broken:
		return
	broken_by = how
	var down := HitInfo.make(health.hp + 1.0, HitInfo.KIND_AREA, hit.source if hit != null else null, hit.direction if hit != null else Vector3.ZERO, 0.0, BREAK_TAG)
	down.true_damage = true
	health.apply_hit(down)


## A thrown copy that strikes it (Enemy's thrown body): it breaks, the copy stunned.
func stops_thrown() -> bool:
	return not broken

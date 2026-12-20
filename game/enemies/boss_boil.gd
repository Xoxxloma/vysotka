## Rules §7а.12 (task 44.3, the author: «кипяток прямо вокруг неё не даёт
## подойти... нужно расплёскивать по карте»): the cook's boiling water thrown at
## the hero, not swung round her. Its puddles' spots are picked at her throw
## (spots): the first where he is, the rest along his way (a dash's way in a dash)
## every `boss/cook/boil_lead_step`, round him at `boss/cook/boil_ring` when he
## stands - on free floor of the room, not over a pit, apart. Each falls as a
## BoilDrop: a red circle on the floor `boss/cook/boil_warn`, then
## `boss/cook/boil_damage` to whoever is in it, then a puddle of
## `boil_puddle_radius` that burns for `boil_puddle_sec` (steam, no red: §7а.2).
## No more than `boss/cook/boil_puddle_cap` of hers on the floor (the oldest go),
## none after her change (clear). No class_name: preload("res://enemies/boss_boil.gd").
extends RefCounted

## Task 85.3 (the author on task-83c: «первый босс тяжелее бригады за счет мелкого количества перков»): every blow
## of the Trio x0.8 (here, boss.gd, boss_cook.gd, boss_concierge.gd; her damage in his logs -19..-22 %,
## .logs/critic/t85/trio_cut.py); her health, windows, telegraphs and combos as they were.
const TUNING: Dictionary[StringName, float] = {
	&"boss/cook/boil_windup": 0.5,
	&"boss/cook/boil_damage": 10.0,  # Task 85.3: x0.8 (was 12.0)
	## A single boil's pause after it (§7а.12: none inside a combo).
	&"boss/cook/boil_recover": 0.6,
	&"boss/cook/boil_puddles_min": 3.0,
	&"boss/cook/boil_puddles_max": 4.0,
	&"boss/cook/boil_puddle_radius": 1.5,  # §8ян.8 (33.10): was 1.0
	&"boss/cook/boil_puddle_sec": 6.0,  # §7а.12: was 3
	&"boss/cook/boil_puddle_damage": 6.0,  # Task 85.3: x0.8 (was 8.0)
	&"boss/cook/boil_puddle_every": 0.5,
	&"boss/cook/boil_lead_step": 2.0,
	&"boss/cook/boil_ring": 2.5,
	&"boss/cook/boil_warn": 0.6,
	&"boss/cook/boil_puddle_cap": 8.0,
}
## The hero walks (m/s) over this: his way leads the spots; under it he stands.
const MOVING := 0.5
## Two spots no closer than this many puddle radii (as the wet zones).
const APART := 1.6
## Tries for a spot along his way, each a step shorter.
const SHORTER := [1.0, 0.75, 0.5]
const DROP_GROUP := &"boss_boil_drops"


## The spots of a throw of `boss`'s at her target (see the top): 3-4, fewer where
## the floor has no room.
static func spots(boss: Boss, rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not boss.has_live_target():
		return out
	var wanted := rng.randi_range(roundi(boss.tune(&"boss/cook/boil_puddles_min")), roundi(boss.tune(&"boss/cook/boil_puddles_max")))
	var radius := boss.tune(&"boss/cook/boil_puddle_radius")
	var hero := Enemy.flat(boss.target.global_position)
	var way := Vector3.ZERO
	if boss.target is CharacterBody3D:
		var moving := (boss.target as CharacterBody3D).velocity
		way = Vector3(moving.x, 0.0, moving.z)
	_add(boss, out, hero, radius)
	if way.length() > MOVING:
		var step := boss.tune(&"boss/cook/boil_lead_step")
		for k in range(1, wanted + 2):
			if out.size() >= wanted:
				break
			for share: float in SHORTER:
				if _add(boss, out, hero + way.normalized() * step * float(k) * share, radius):
					break
	var start := rng.randf() * TAU
	var ring := boss.tune(&"boss/cook/boil_ring")
	for tries in 16:
		if out.size() >= wanted:
			break
		var angle := start + TAU * float(tries) / maxf(float(wanted - 1), 1.0) + rng.randf_range(-0.3, 0.3)
		_add(boss, out, hero + Vector3(cos(angle), 0.0, sin(angle)) * ring, radius)
	return out


## `spot` taken into `out` when the floor is free there and it is apart from the rest.
static func _add(boss: Boss, out: Array[Vector3], spot: Vector3, radius: float) -> bool:
	var arena := boss.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if arena != null:
		if arena.over_pit(spot, radius * 0.5):
			return false
		if arena.layout != null:
			var local := arena.to_local(spot)
			if not arena.layout.is_free(Vector2(local.x, local.z), radius * 0.5):
				return false
	for other in out:
		if other.distance_to(spot) < radius * APART:
			return false
	out.append(spot)
	return true


## Her throw at `at`: a BoilDrop on each, in her room.
static func throw(boss: Boss, at: Array[Vector3]) -> void:
	var room := Rivet.room_of(boss)
	for spot in at:
		var drop := BoilDrop.new()
		drop.boss = boss
		drop.spot = spot
		drop.left = boss.tune(&"boss/cook/boil_warn")
		drop.add_to_group(DROP_GROUP)
		(room if room != null else boss.get_parent()).add_child(drop)


## Her boiling puddles (burning, not wet) and her drops still to fall.
static func puddles(boss: Boss) -> Array[WaterPuddle]:
	return BoilDrop.mine(boss)


## None of her boiling water left: at her change (§7а.5) and her fall.
static func clear(boss: Boss) -> void:
	for puddle in puddles(boss):
		puddle.queue_free()
	for node in boss.get_tree().get_nodes_in_group(DROP_GROUP):
		if (node as BoilDrop).boss == boss:
			node.queue_free()


## One throw's puddle on its way down: a red circle, then the splash and its puddle.
class BoilDrop extends Node3D:
	var boss: Boss
	var spot: Vector3 = Vector3.ZERO
	var left: float = 0.6
	var _ring: Telegraph

	## `boss`'s boiling puddles on the floor (burning, not wet), the oldest first.
	static func mine(boss: Boss) -> Array[WaterPuddle]:
		var out: Array[WaterPuddle] = []
		for puddle in WaterPuddle.all(boss):
			if puddle.source == boss and not puddle.is_wet():
				out.append(puddle)
		return out

	func _ready() -> void:
		_ring = Telegraph.new()
		_ring.name = "Telegraph"
		_ring.ring_width = Boss.RING_WIDTH
		add_child(_ring)
		_ring.show_circle(spot, boss.tune(&"boss/cook/boil_puddle_radius"), 0.0)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		left -= delta
		var warn := maxf(boss.tune(&"boss/cook/boil_warn"), 0.01)
		_ring.show_circle(spot, boss.tune(&"boss/cook/boil_puddle_radius"), clampf(1.0 - left / warn, 0.0, 1.0))
		if left <= 0.0:
			_splash()
			queue_free()

	## Its boiling water on whoever is in its circle, then its puddle; the oldest
	## of hers past the cap go.
	func _splash() -> void:
		Events.sfx.emit(&"boil_splash", spot)  # Task 47.7, No. 91.
		var radius := boss.tune(&"boss/cook/boil_puddle_radius")
		var damage := boss.tune(&"boss/cook/boil_damage")
		for found in boss.player_hurtboxes_near(spot, radius):
			var to := Enemy.flat(found.global_position) - spot
			found.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, boss, to.normalized() if to.length() > 0.01 else Vector3.FORWARD, 0.0, Boss.BOIL_TAG))
		for other in boss.enemies_in(Telegraph.circle_points(spot, radius), spot + Vector3(0.0, Enemy.EYE_HEIGHT, 0.0)):
			other.hurtbox.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, boss, Vector3.FORWARD, 0.0, Boss.BOIL_TAG))
		var hers := mine(boss)
		for i in maxi(hers.size() + 1 - roundi(boss.tune(&"boss/cook/boil_puddle_cap")), 0):
			hers[i].queue_free()
		var puddle := WaterPuddle.new().setup(boss, spot, radius, boss.tune(&"boss/cook/boil_puddle_sec"))
		puddle.burns(boss.tune(&"boss/cook/boil_puddle_damage"), boss.tune(&"boss/cook/boil_puddle_every"), Boss.BOIL_PUDDLE_TAG)
		get_parent().add_child(puddle)

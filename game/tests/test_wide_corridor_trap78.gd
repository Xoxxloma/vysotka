## Task 78.9 (task 78's soak bot on 99dea5a1 and before: the hero stuck inside Obstacle8
## or WallNorth at (±7.3, -4.8) of the wide corridor, plain and mirrored, 60 s once):
## rules §8г.9 / §8ял.4 - a dash passes every prop but the walls and the columns, and a
## dash that ended inside a prop puts him on the nearest free point ahead along it,
## none there - on the nearest free point at all. The corridor's large place (the pump
## room, 5.6 x 3.12 against the far wall between two columns) is the deepest prop a dash
## at the wall ends in: from its middle the nearest free floor is 3.1-3.2 m off, past
## the old reach of the step out (3 m) - he stayed inside, and his walk (the prop in his
## mask) pushed him into the wall. In the real scene of tiers 1 and 2 (the wide corridor
## and the cable one, plain and mirrored): a dash at a wall through every prop standing
## against it never leaves him inside a body; and the bot's spot itself.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_wide_corridor_trap78"
const HARMLESS := {&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"decree/force": 0.0}
## [tier, the place, its path].
const PLACES: Array = [
	[1, &"wide_corridor", Tiers.STAIRS],
	[2, &"t2_cable_corridor", Tiers.FLATS],
]
## Rules §8г: a dash is 3.5 m; it starts this far from the wall (it ends at the wall).
const DASH_FROM := 3.6
## Across a prop against the wall, a dash every this much.
const ACROSS_STEP := 0.5
## The bot's spot (task 78's soak, seed 1, place 1.9 and 1.11: (-7.4, -4.8)) at the far
## wall: x mirrored with the room.
const BOT_SPOT := Vector2(-7.4, -5.0)
const TICKS := 60

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_drop_scene()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _drop_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on `tier`: its first fighting room is `template` (`mirrored`).
func _into(tier: int, template: StringName, path: StringName, mirrored: bool) -> bool:
	for key: StringName in HARMLESS:
		_knob(key, HARMLESS[key])
	_knob(&"run/tiers", float(maxi(tier, 2)))
	_knob(&"run/start_tier", float(tier))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7890 + tier)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	_director.run.path = path
	for any_path: StringName in Tiers.PATHS:
		for other in TierPlan.pool(any_path, tier):
			for flip: bool in [false, true]:
				_director.run.tier_used[TierPlan.room_key(other, flip)] = true
	_director.run.tier_used.erase(TierPlan.room_key(template, mirrored))
	var room := 0
	for index in range(2, _director.run.tier.size() + 1):
		if room == 0 and _director.run.tier.type_of(index) == Tiers.FIGHT:
			room = index
	check(room > 0, "control: tier %d has a fight room" % tier)
	_director.run.room = room
	_director.call(&"_start_tier_room")
	await physics_frames(3)
	var layout: RoomLayout = _director.ctx.arena.layout
	var label := "%s%s" % [template, " (mirrored)" if mirrored else ""]
	check_eq(String(layout.id), String(template) + ("_mirrored" if mirrored else ""), "control: %s's room" % label)
	return _director.ctx.arena != null


## Every enemy in the room falls: nobody stands in the way of a dash.
func _clear_enemies() -> void:
	for enemy: Node3D in _director.ctx.waves.get_enemies():
		var health := enemy.get_node_or_null(^"Health") as Health
		if health != null and not health.is_dead():
			var hit := HitInfo.new()
			hit.amount = 100000.0
			hit.true_damage = true
			health.apply_hit(hit)


## A dash from `from` (the room's flat point) along `direction`; what his body is inside
## of once it ended ("" none), or "no dash".
func _dash(hero: Player, from: Vector2, direction: Vector2) -> String:
	_clear_enemies()
	hero.teleport(_director.ctx.arena.to_global(Vector3(from.x, 0.0, from.y)))
	hero.reset_physics_interpolation()
	var started := false
	for i in TICKS:
		await physics_frames(1)
		if hero.dash_toward(Vector3(direction.x, 0.0, direction.y)):
			started = true
			break
	if not started:
		return "no dash"
	for i in TICKS:
		await physics_frames(1)
		if not hero.is_dashing():
			break
	await physics_frames(3)
	var inside := hero._body_part.blocking_body(hero.global_position)
	if inside == null:
		return ""
	var at := _director.ctx.arena.to_local(hero.global_position)
	return "%s at (%.2f, %.2f)" % [inside.name, at.x, at.z]


## The props a dash passes that stand against the far or the near wall: [rect, the
## normal into the room].
static func _at_walls(layout: RoomLayout) -> Array:
	var out: Array = []
	var half := layout.size * 0.5
	for index in layout.obstacles.size():
		if not Player.BODY.passes(layout, index, true):
			continue
		var rect := layout.obstacles[index]
		if rect.position.y <= -half.y + 0.05:
			out.append([rect, Vector2(0.0, 1.0)])
		elif rect.end.y >= half.y - 0.05:
			out.append([rect, Vector2(0.0, -1.0)])
	return out


func test_a_dash_at_the_wall_through_a_prop_never_leaves_him_inside() -> bool:
	for place: Array in PLACES:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [place[1], " (mirrored)" if mirrored else ""]
			if not await _into(place[0], place[1], place[2], mirrored):
				_drop_scene()
				continue
			var hero: Player = _director.ctx.hero
			(hero.get_node(^"Health") as Health).invulnerable = true
			var layout: RoomLayout = _director.ctx.arena.layout
			var props := _at_walls(layout)
			check(props.size() >= 2, "control %s: props against the walls: %d" % [label, props.size()])
			var dashes := 0
			var inside: Array[String] = []
			for prop: Array in props:
				var rect: Rect2 = prop[0]
				var inward: Vector2 = prop[1]
				var wall_z := rect.position.y if inward.y > 0.0 else rect.end.y
				var x := rect.position.x + ACROSS_STEP * 0.5
				while x < rect.end.x:
					var from := Vector2(x, wall_z + inward.y * DASH_FROM)
					x += ACROSS_STEP
					if hero._body_part.body_blocked_at(_director.ctx.arena.to_global(Vector3(from.x, 0.0, from.y))):
						continue
					var found := await _dash(hero, from, -inward)
					if found == "no dash":
						continue
					dashes += 1
					if not found.is_empty():
						inside.append("from (%.1f, %.1f): %s" % [from.x, from.y, found])
			print("      %s: %d dashes at the walls through %d props" % [label, dashes, props.size()])
			check(dashes >= 10, "control %s: dashes at the walls: %d" % [label, dashes])
			check(inside.is_empty(), "%s: §8г.9 a dash at the wall never leaves him inside a body: %s" % [label, "; ".join(inside)])
			# The bot's spot: a dash from before it straight at the far wall.
			var spot := Vector2(-BOT_SPOT.x if mirrored else BOT_SPOT.x, BOT_SPOT.y)
			var bot := await _dash(hero, spot + Vector2(0.0, DASH_FROM), Vector2(0.0, -1.0))
			check(bot != "no dash", "control %s: the dash at the bot's spot" % label)
			check(bot.is_empty(), "%s: the bot's spot (%.1f, %.1f) - not inside: %s" % [label, spot.x, spot.y, bot])
			_drop_scene()
			Tuning.remove_modifiers(SOURCE)
	return true

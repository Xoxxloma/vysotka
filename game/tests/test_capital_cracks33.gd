## Task 33.11c (dev1's bot on build task-34, 77988616, seed 32, room 2.3,
## «Капремонт»: six enemies on a cracked section put back by the walls' guard -
## UNSTUCK middle, one of them stunned): a cracked section is floor one stands on
## (off the nav and the ways, RoomLayout.cracks), no wall - Enemy's guard puts
## nobody off it. One stunned stays and falls with it (§8ям.6); one free walks
## off by its own feet. Both tiers, «Капремонт» forced.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_capital_cracks33"

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _capital(tier: int) -> Decree:
	_knob(&"decree/force", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"player/max_hp", 100000.0)
	# No fall of its own by the clock while the test cracks one.
	_knob(&"decree/capital_period", 1000.0)
	_knob(&"decree/capital_first", -1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 32)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	for index in _director.plan().size():
		if Decree.fits(_director.plan().type_of(index + 1)):
			_director.run.room = index + 1
			_director.start_room()
			await physics_frames(3)
			var decree := _director.decree()
			return decree if decree != null and decree.id == Decree.CAPITAL else null
	return null


## Two of the room's enemies in (walked in), the hero far off them.
func _two(decree: Decree) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for frame in 600:
		out.clear()
		for node in decree.waves.get_enemies():
			var enemy := node as Enemy
			if enemy != null and not enemy.is_entering() and enemy.health != null and not enemy.health.is_dead() and not enemy.rooted:
				out.append(enemy)
		if out.size() >= 2:
			return out
		await physics_frames(1)
	return out


## A section that may fall, not under the hero.
static func _section(decree: Decree, hero: Vector3) -> int:
	var sections: Array = decree.get(&"sections")
	var can_fall: Array = decree.get(&"can_fall")
	var fallen: Array = decree.get(&"fallen")
	var at := decree.arena.to_local(hero)
	for k in sections.size():
		if can_fall[k] and not fallen[k] and not (sections[k] as Rect2).grow(1.5).has_point(Vector2(at.x, at.z)):
			return k
	return -1


func test_the_guard_puts_nobody_off_a_cracked_section() -> bool:
	for tier in [1, 2]:
		var decree := await _capital(tier)
		check(decree != null, "control: «Капремонт» on tier %d" % tier)
		if decree == null:
			_close()
			continue
		var place := String(decree.layout.id)
		var hero := _scene.get(&"player") as Node3D
		var pair := await _two(decree)
		var k := _section(decree, hero.global_position)
		check(pair.size() >= 2 and k >= 0, "control: %s - two enemies in and a section to crack" % place)
		if pair.size() < 2 or k < 0:
			_close()
			continue
		var rect: Rect2 = (decree.get(&"sections") as Array)[k]
		# Both on the section, one stunned through the warning and its fall.
		var stunned := pair[0]
		var free := pair[1]
		for n in 2:
			var spot := rect.get_center() + Vector2(-0.8 + 1.6 * n, 0.0)
			pair[n].global_position = decree.arena.to_global(Vector3(spot.x, 0.0, spot.y))
			pair[n].velocity = Vector3.ZERO
		stunned.stun(30.0)
		var stunned_id := stunned.get_instance_id()
		var free_id := free.get_instance_id()
		var unstuck: Array[int] = []
		var on_unstuck := func(enemy: Node, _info: Dictionary) -> void: unstuck.append(enemy.get_instance_id())
		Events.enemy_unstuck.connect(on_unstuck)
		var cracked: Array[int] = [k]
		decree.call(&"warn_group", cracked)
		var marked := decree.layout.has_method(&"on_crack") and bool(decree.layout.call(&"on_crack", rect.get_center()))
		var fell := false
		for frame in roundi((decree.knob(&"decree/capital_warn") + 0.5) * 60.0):
			await physics_frames(1)
			if not is_instance_valid(stunned) or stunned.health.is_dead():
				fell = true
				break
		Events.enemy_unstuck.disconnect(on_unstuck)
		check(not unstuck.has(stunned_id), "33.11c %s: the stunned one never put off the crack by the guard" % place)
		check(fell, "33.11c %s: it fell with the section" % place)
		check(not unstuck.has(free_id), "33.11c %s: the free one walked off, not put off" % place)
		check(marked, "33.11c %s: the cracked section on the layout's cracks" % place)
		check(decree.layout.has_method(&"on_crack") and not bool(decree.layout.call(&"on_crack", rect.get_center())), "33.11c %s: fallen, no crack there" % place)
		_close()
	return true

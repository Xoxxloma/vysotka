## Rules §8яо.3 [АВТОР] (task 38.3, the author's question 7: «T2 — три колючки»):
## «Колючка»'s answer has a sign of its own - three thorns of the hero's teal shoot
## from him through the striker, a short teal light on it - at the blow back only:
## his fists' punch, a rivet's hit, a blow from afar or one with no «Колючка» in
## the drum show none. Engineering §7: a blow back makes no material, mesh or node
## (all laid before, the materials compiled then), a room's start draws the sign
## once, clear, and its frame costs next to nothing.
## Red on the old code: no sign under the hero's effects (_sign() null).
extends TestCase

const SOURCE := &"test_thorns_sign38"
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
## The sign's life (grown 0.06 s, faded 0.2 s) and a margin, in physics frames at 60.
const LIFE_FRAMES := 20
## A blow back's sign and its frame: the cost bounds (headless, generous).
const SHOTS := 100
const SHOTS_MOST_MS := 20.0
const FRAMES_MOST_MS := 10.0

var _player: Player
var _rig: Stage.DrumRig


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	super()


func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_rig.drum.setup(rng)
	_rig.drum.combat_active = true
	for i in ids.size():
		_rig.drum.install(i + 1, ids[i])


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(1000.0)
	return enemy


## The thorns' sign under the hero's effects (none on the old code).
func _sign() -> Node:
	return _rig.effects.get_node_or_null(^"ThornsLook")


## The sets of thorns seen now (shown, not clear).
func _seen() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var look := _sign()
	if look == null:
		return out
	for row: Dictionary in look.call(&"shown"):
		if row["shown"] and float(row["alpha"]) > 0.0:
			out.append(row)
	return out


func _shots() -> int:
	var look := _sign()
	return int(look.call(&"shots")) if sign != null else 0


## The hero hit by `source` for 10: what the striker lost.
func _blow(source: Enemy, kind: StringName, tag: StringName = &"") -> float:
	var its := source.health.hp
	_player.health.apply_hit(HitInfo.make(10.0, kind, source, Vector3.FORWARD, 0.0, tag))
	return its - source.health.hp


## One swing of the fists, waited till it lands.
func _swing(fists: Fists) -> void:
	var waited := 0
	while not fists.is_ready_to_swing() and waited < 120:
		await physics_frames(1)
		waited += 1
	fists.try_swing()
	var resolved := [false]
	var mark := func(_hits: int, _kills: int) -> void: resolved[0] = true
	fists.swing_resolved.connect(mark)
	waited = 0
	while not resolved[0] and waited < 120:
		await physics_frames(1)
		waited += 1
	fists.swing_resolved.disconnect(mark)


func test_three_teal_thorns_from_the_hero_through_its_striker() -> bool:
	_stage([&"thorns"])
	var creep := _creep(Vector3(1.4, 0.0, 0.0))
	await physics_frames(2)
	_player.health.set_max_hp(1000.0)
	check(_sign() != null, "§8яо.3 (38.3) the thorns' sign under the hero's effects")
	if _sign() == null:
		return true
	check(_seen().is_empty(), "control: no thorns before the blow")
	var back := _blow(creep, HitInfo.KIND_CONTACT)
	check(back > 0.0, "control: «Колючка» answered: %.2f back" % back)
	var seen := _seen()
	check_eq(seen.size(), 1, "§8яо.3 the blow back: one set of thorns")
	if seen.size() != 1:
		return true
	var row := seen[0]
	var hero := _player.global_position
	var line := Vector3(creep.global_position.x - hero.x, 0.0, creep.global_position.z - hero.z)
	var gap := line.length()
	var way := line.normalized()
	var ends: Array = row["ends"]
	check_eq(ends.size(), 3, "§8яо.3 three thorns")
	var from: Vector3 = row["from"]
	check(Vector2(from.x - hero.x, from.z - hero.z).length() < 0.01 and from.y > hero.y + 0.5, "§8яо.3 out of the hero's chest: %s" % from)
	# Grown in 0.06 s from a quarter: their full length once grown.
	await physics_frames(5)
	ends = (_sign().call(&"shown") as Array[Dictionary]).filter(func(r: Dictionary) -> bool: return r["shown"])[0]["ends"]
	for at in ends.size():
		var tip: Vector3 = ends[at]
		var out := Vector3(tip.x - hero.x, 0.0, tip.z - hero.z)
		check(out.normalized().dot(way) > 0.95, "§8яо.3 thorn %d from the hero to the striker: %s" % [at, out])
		check(out.dot(way) > gap, "§8яо.3 thorn %d through the striker, its tip past its centre: %.2f m along, the striker %.2f m off" % [at, out.dot(way), gap])
	# The middle one out of its body's far side (a tip inside the body is lost in it).
	var middle: Vector3 = ends[0]
	var along := Vector3(middle.x - hero.x, 0.0, middle.z - hero.z).dot(way)
	check(along > gap + creep.body_radius, "§8яо.3 the middle thorn out of the striker's far side: %.2f m along, its body to %.2f m" % [along, gap + creep.body_radius])
	var color: Color = row["color"]
	check(Color(color, 1.0).is_equal_approx(Color(Palette.HERO, 1.0)), "§8яо.3 the hero's teal (Palette.HERO): %s" % color)
	check(bool(row["light"]), "§8яо.3 a short teal light on the striker")
	await physics_frames(LIFE_FRAMES)
	check(_seen().is_empty(), "§8яо.3 gone in a quarter of a second")
	check(not (_sign().call(&"shown") as Array[Dictionary]).any(func(r: Dictionary) -> bool: return r["light"]), "the light out")
	return true


func test_none_for_his_fists_a_rivet_a_blow_from_afar() -> bool:
	_stage([&"thorns"])
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	var far := _creep(Vector3(9.0, 0.0, 0.0))
	await physics_frames(2)
	_player.health.set_max_hp(1000.0)
	check(_sign() != null, "§8яо.3 (38.3) the thorns' sign under the hero's effects")
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	for i in 3:
		creep.global_position = Vector3(0.0, 0.0, -1.2)
		creep.clear_knockback()
		await physics_frames(1)
		var hp := creep.health.hp
		await _swing(fists)
		check(creep.health.hp < hp, "control: swing %d landed" % i)
		check(_seen().is_empty(), "§8яо.3 his fists' blow %d: no thorns" % i)
	check(_blow(creep, HitInfo.KIND_CONTACT, Rivet.TAG) == 0.0 and _seen().is_empty(), "§8яо.3 a rivet's hit: nothing back, no thorns")
	check(_blow(far, HitInfo.KIND_CONTACT) == 0.0 and _seen().is_empty(), "§8яо.3 a blow 9 m off: no thorns")
	check_eq(_shots(), 0, "§8яо.3 no blow back - no sign")
	return true


func test_without_it_none() -> bool:
	_stage([&"kinetic"])
	var creep := _creep(Vector3(1.4, 0.0, 0.0))
	await physics_frames(2)
	_player.health.set_max_hp(1000.0)
	check(_blow(creep, HitInfo.KIND_CONTACT) == 0.0, "control: nothing back without «Колючка»")
	check(_seen().is_empty() and _shots() == 0, "§8яо.3 no «Колючка» in the drum: no thorns")
	return true


## Engineering §7: drawn once, clear, as a room starts; a blow back makes nothing
## new (the same materials, alive; no node); a blow's sign and a frame of four
## sets cost next to nothing; a crowd's blows take the oldest set.
func test_warm_at_the_room_nothing_made_at_a_blow() -> bool:
	_stage([&"thorns"])
	var creeps: Array[Enemy] = []
	for i in 6:
		var angle := TAU * float(i) / 6.0
		creeps.append(_creep(Vector3(cos(angle), 0.0, sin(angle)) * 1.3))
	await physics_frames(2)
	_player.health.set_max_hp(100000.0)
	var look := _sign()
	check(look != null, "§8яо.3 (38.3) the thorns' sign under the hero's effects")
	if look == null:
		return true
	Events.tier_room_started.emit({})
	await tree.process_frame
	var warm: Array[Dictionary] = look.call(&"shown")
	check(warm.all(func(r: Dictionary) -> bool: return r["shown"] and is_zero_approx(float(r["alpha"])) and not r["light"]),
		"engineering §7: a room's start draws every set, clear, no light")
	await physics_frames(4)
	check(not (look.call(&"shown") as Array[Dictionary]).any(func(r: Dictionary) -> bool: return r["shown"]), "then hidden")
	var materials: Array = warm.map(func(r: Dictionary) -> Material: return r["material"])
	var kept: Array[WeakRef] = []
	for material: Material in materials:
		kept.append(weakref(material))
	var nodes: int = _count(look)
	var children: int = _rig.effects.get_child_count()
	for turn in 2:
		for creep in creeps:
			_blow(creep, HitInfo.KIND_CONTACT)
			await physics_frames(1)
	check_eq(_shots(), 12, "control: twelve blows back")
	var now: Array = (look.call(&"shown") as Array[Dictionary]).map(func(r: Dictionary) -> Material: return r["material"])
	check(now == materials, "engineering §7: a blow back makes no material (the sets' own, laid before)")
	check(kept.all(func(w: WeakRef) -> bool: return w.get_ref() != null), "the materials alive")
	check_eq(_count(look), nodes, "engineering §7: a blow back makes no node in the sign")
	check_eq(_rig.effects.get_child_count(), children, "nor under the hero's effects")
	check_eq(_seen().size(), 4, "a crowd's blows: every set shown, the oldest taken again")
	# The cost: a blow's sign, and a frame of four sets alive (delta 0: they stay).
	var hero := _player.global_position
	var started := Time.get_ticks_usec()
	for i in SHOTS:
		look.call(&"shoot", hero, hero + Vector3(1.3, 0.0, 0.0), 0.45)
	var shots_ms := float(Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	for i in SHOTS:
		look.call(&"_process", 0.0)
	var frames_ms := float(Time.get_ticks_usec() - started) / 1000.0
	check(shots_ms < SHOTS_MOST_MS, "engineering §7: %d signs in %.2f ms (under %.0f)" % [SHOTS, shots_ms, SHOTS_MOST_MS])
	check(frames_ms < FRAMES_MOST_MS, "engineering §7: %d frames of four sets in %.2f ms (under %.0f)" % [SHOTS, frames_ms, FRAMES_MOST_MS])
	return true


func _count(node: Node) -> int:
	var out := 1
	for child in node.get_children():
		out += _count(child)
	return out

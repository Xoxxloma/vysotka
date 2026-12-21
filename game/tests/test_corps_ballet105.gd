extends TestCase
## Task 105.5 (docs/tasks/84_tier4_palace.md 84.1; the critic's plan .logs/critic/t105/plan.md
## §2.2-2.3, slice 105.5): the corps de ballet - it hops back after its own lunge only, a
## punch in the first half of its windup catches it (down 1.2 s by the hero, no hop), a
## slowed one does not hop; never an elite; its numbers ×t4/* on tier 4. PalaceForce: the
## shares, the caps, the first meetings, «Колокол» not before room 3, the piano never in a
## corridor; the roles not in the game yet as the corps.

const SCENE := preload("res://enemies/corps_ballet.tscn")
const SOURCE := &"test_corps_ballet105"
## The plan's numbers (§2.2-2.3).
const HOP_M := 2.5
const HOP_SEC := 0.3
const CAUGHT_SEC := 1.2
const SHARE := 0.5
const CORPS_MAX := 9
const VIOLIN_MAX := 4
const PIANO_MAX := 2
const BELL_FROM := 3


## Stand-in for the player: a body with Health and a Hurtbox the creep attacks.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		hurtbox.add_child(collider)
		add_child(hurtbox)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A dancer that keeps attacking a target 1.6 m away, does not die of punches, never turns hard.
func _dancer() -> CorpsBallet:
	_knob(&"corps/hp", 100000.0)
	_knob(&"creep/poise_staggers", 0.0)
	_knob(&"creep/cut_share", SHARE)
	var target := TargetStub.new()
	target.position = Vector3(0.0, 0.0, -1.6)
	add_node(target)
	var dancer := SCENE.instantiate() as CorpsBallet
	dancer.setup(target, null)
	add_node(dancer)
	return dancer


func _hit(dancer: CorpsBallet) -> void:
	dancer.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0))


func _until(dancer: CorpsBallet, wanted: Creep.State, frames: int = 300) -> bool:
	for i in frames:
		if dancer.state == wanted and not dancer.is_stunned():
			return true
		await physics_frames(1)
	return false


func test_the_knobs_and_the_tier() -> bool:
	var dancer := _dancer()
	await physics_frames(1)
	check_near(Tuning.default_of(&"corps/hp"), 62.0, "§2.2 corps/hp 62")
	check_near(Tuning.default_of(&"corps/damage"), 19.0, "corps/damage 19")
	check_near(Tuning.default_of(&"corps/caught"), CAUGHT_SEC, "corps/caught 1.2")
	check_near(Tuning.default_of(&"corps/hop_m"), HOP_M, "corps/hop_m 2.5")
	check_near(Tuning.default_of(&"corps/hop_sec"), HOP_SEC, "corps/hop_sec 0.3")
	check_eq(dancer.role, PalaceForce.CORPS, "its role the palace's corps")
	var look := dancer.get_node_or_null(^"Visual/Look") as Tier4Look
	check(look != null and look.model_name == &"corps_ballet", "105.2's look on its model")
	dancer.make_elite()
	check(not dancer.is_elite, "never an elite")
	check(Tiers.ROLE_SCRIPTS.has("res://enemies/corps_ballet.gd"), "a tier's numbers reach it")
	check(RunDirector.DEFAULT_SCENE_PATHS.has(PalaceForce.CORPS), "its scene by default")
	# Its own numbers back (the dancer's pins off), tier 4's on.
	Tuning.remove_modifiers(SOURCE)
	_knob(&"run/tiers", 4.0)
	Tiers.apply_numbers(4)
	check_near(Tuning.f(&"corps/hp", 62.0), 62.0 * 1.8, "×t4/enemy_hp: 111.6 on tier 4")
	check_near(Tuning.f(&"corps/damage", 19.0), 19.0 * 1.5, "×t4/enemy_dmg: 28.5")
	return true


## 84.1: it springs back after its own lunge only - 2.5 m in 0.3 s, away from the hero.
func test_it_hops_back_after_its_own_lunge_only() -> bool:
	var dancer := _dancer()
	check(await _until(dancer, Creep.State.WINDUP), "control: a windup")
	check_eq(dancer.hops, 0, "no hop before its lunge")
	check(await _until(dancer, Creep.State.LUNGE), "a lunge")
	# Where the lunge ended: the last frame before its pause (the hop moves it in the pause's first).
	var from := dancer.global_position
	for i in 60:
		if dancer.state == Creep.State.RECOVERY:
			break
		from = dancer.global_position
		await physics_frames(1)
	check_eq(dancer.state, Creep.State.RECOVERY, "its pause after the blow")
	check_eq(dancer.hops, 1, "a hop after its own lunge")
	check(dancer.is_hopping(), "springing back")
	var frames := 0
	var landed := dancer.global_position
	while dancer.is_hopping() and frames < 60:
		landed = dancer.global_position
		await physics_frames(1)
		frames += 1
	landed = dancer.global_position if dancer.state == Creep.State.RECOVERY else landed
	check_near(float(frames) / 60.0, HOP_SEC, "0.3 s: %d frames" % frames, 0.04)
	var hopped := Enemy.flat_distance(landed, from)
	check_near(hopped, HOP_M, "2.5 m back: %.2f" % hopped, 0.35)
	var target := dancer.target.global_position
	check(Enemy.flat_distance(landed, target) > Enemy.flat_distance(from, target), "away from the hero")
	check(not dancer.is_hopping(), "the hop over")
	# A stun (a punch late, a heavy one) out of a chase: no lunge of its own, no hop.
	var hops := dancer.hops
	dancer.stun(0.3)
	for i in 30:
		await physics_frames(1)
		if dancer.state == Creep.State.WINDUP:
			break
	check_eq(dancer.hops, hops, "a stun gives no hop")
	return true


## 84.1: a punch in the first half of its windup catches it - down 1.2 s, no hop; a punch late
## in the windup (a plain one) does not cut it (the creep's rule, task 78.1).
func test_a_punch_in_the_first_half_catches_it() -> bool:
	var dancer := _dancer()
	check(await _until(dancer, Creep.State.WINDUP), "control: a windup")
	_hit(dancer)
	check(dancer.is_stunned(), "caught")
	check_eq(dancer.caught_count, 1, "counted")
	var frames := 0
	while dancer.is_stunned() and frames < 200:
		await physics_frames(1)
		frames += 1
	check_near(float(frames) / 60.0, CAUGHT_SEC, "down 1.2 s: %d frames" % frames, 0.05)
	check_eq(dancer.hops, 0, "no hop")
	check(await _until(dancer, Creep.State.WINDUP), "a windup again")
	var total := dancer.tune(&"creep/windup")
	while dancer.state == Creep.State.WINDUP and total - dancer.windup_left() < 0.75 * total:
		await physics_frames(1)
	_hit(dancer)
	check(not dancer.is_stunned(), "a plain punch late in the windup: not caught")
	check_eq(dancer.caught_count, 1, "no second fall")
	return true


## 84.1: a slowed one has no time to hop.
func test_a_slowed_one_does_not_hop() -> bool:
	var dancer := _dancer()
	await physics_frames(1)
	dancer.slow(30.0, 0.5)
	check(dancer.is_slowed(), "control: slowed")
	check(await _until(dancer, Creep.State.LUNGE, 600), "a lunge")
	check(await _until(dancer, Creep.State.RECOVERY), "its pause")
	await physics_frames(3)
	check_eq(dancer.hops, 0, "no hop when slowed")
	check(not dancer.is_hopping(), "not springing")
	return true


# --- PalaceForce ------------------------------------------------------------------

## A palace's room's rows (the table, tier 2's workers) composed for room `ordinal`.
func _compose(type: StringName, ordinal: int, layout: RoomLayout, seed_value: int, second: bool = true) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows := TierPlan.waves_of(type, second, true, TierPlan.STAIRS, TierPlan.elite_role(true, rng), [], 4)
	rows = Workforce.swap(rows)
	return PalaceForce.compose(rows, ordinal, second, layout, seed_value)


## The whole plan before its stand-ins (every role live) - PalaceForce's draws themselves.
func _compose_all(type: StringName, ordinal: int, layout: RoomLayout, seed_value: int, second: bool = true) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows := Workforce.swap(TierPlan.waves_of(type, second, true, TierPlan.STAIRS, TierPlan.elite_role(true, rng), [], 4))
	var room := PalaceForce.Composing.new(ordinal, second, layout, PalaceForce.room_kind(layout), rng)
	PalaceForce._give_out(rows, room)
	PalaceForce._bell(rows, room)
	for wave: Array in rows:
		PalaceForce._cap_corps(wave)
	return rows


static func _count(rows: Array, role: StringName) -> int:
	var out := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			out += 1 if enemy["role"] == role else 0
	return out


func test_palace_force_shares_and_caps() -> bool:
	_knob(&"run/tiers", 4.0)
	var hall := RoomTemplates.make(&"t4_pillar_hall_v2")
	var corridor := RoomTemplates.make(&"t4_corridor_t")
	check(PalaceForce.open_floor(hall, PalaceForce.BELL_FLOOR), "control: the hall's floor is open 10 x 10")
	var corps := 0
	var all := 0
	var bells := 0
	for n in 40:
		var ordinal := 1 + n % 8
		var type: StringName = [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE][n % 4]
		var rows := _compose_all(type, ordinal, hall, 10500 + n)
		for wave: Array in rows:
			var in_wave := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == PalaceForce.CORPS).size()
			check(in_wave <= CORPS_MAX, "seed %d: the corps %d a wave, no more than 9" % [n, in_wave])
			var violins := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == PalaceForce.VIOLIN and not enemy.get("elite", false)).size()
			check(violins <= VIOLIN_MAX, "seed %d: violinists %d a wave, no more than 4" % [n, violins])
			for enemy: Dictionary in wave:
				check(PalaceForce.ROLES.has(enemy["role"]), "seed %d: a palace's role: %s" % [n, enemy["role"]])
				if enemy.get("elite", false):
					check(PalaceForce.ELITES.has(enemy["role"]), "seed %d: an elite only a violinist, a trumpeter, a piano: %s" % [n, enemy["role"]])
		check(_count(rows, PalaceForce.PIANO) <= (1 if ordinal <= 2 else PIANO_MAX), "seed %d room %d: pianos %d" % [n, ordinal, _count(rows, PalaceForce.PIANO)])
		if ordinal < 2:
			check_eq(_count(rows, PalaceForce.PIANO), 0, "seed %d: no piano in room 1" % n)
		var singers := _count(rows, PalaceForce.BELL)
		check(singers == 0 or singers == 3, "seed %d: «Колокол» a three: %d" % [n, singers])
		if ordinal < BELL_FROM:
			check_eq(singers, 0, "seed %d: no «Колокол» before room 3" % n)
		elif singers == 3:
			bells += 1
			var second: Array = rows[mini(1, rows.size() - 1)]
			check_eq(second.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == PalaceForce.BELL).size(), 3, "seed %d: in the second wave" % n)
		corps += _count(rows, PalaceForce.CORPS)
		for wave: Array in rows:
			all += wave.size()
	var share := float(corps) / float(all)
	check(share >= 0.3 and share <= 0.6, "the corps the room's mass (the plan ~0.45): %.2f" % share)
	check(bells > 0, "«Колокол» met from room 3")
	for n in 30:
		var rows := _compose_all(TierPlan.FIGHT, 3 + n % 6, corridor, 10600 + n)
		check_eq(_count(rows, PalaceForce.PIANO), 0, "seed %d: no piano in a corridor" % n)
		check_eq(_count(rows, PalaceForce.BELL), 0, "seed %d: no «Колокол» in a corridor" % n)
	return true


## The roles whose slices are not in yet come as the corps (an elite as the institution's
## elite of its kind); the director's palace rooms (TierForce) on «Театр» and «Парадные».
func test_the_roles_not_in_yet_as_the_corps() -> bool:
	_knob(&"run/tiers", 4.0)
	var hall := RoomTemplates.make(&"t4_pillar_hall_v2")
	for n in 30:
		var rows := _compose([TierPlan.FIGHT, TierPlan.ELITE, TierPlan.HORDE][n % 3], 1 + n % 8, hall, 10700 + n)
		for wave: Array in rows:
			for enemy: Dictionary in wave:
				var role: StringName = enemy["role"]
				if enemy.get("elite", false):
					check(PalaceForce.LIVE.has(role) or PalaceForce.STAND_INS_ELITE.values().has(role), "seed %d: an elite live or the institution's: %s" % [n, role])
				else:
					check(PalaceForce.LIVE.has(role), "seed %d: a role in the game: %s" % [n, role])
	var plain := Workforce.swap(TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.STAIRS, &"", [], 4))
	var composed := TierForce.compose(plain, 4, TierPlan.STAIRS, 3, true, hall)
	check(PalaceForce.roles_of(composed).has(PalaceForce.CORPS), "«Театр»: the palace's corps")
	var vent := Workforce.swap(TierPlan.waves_of(TierPlan.FIGHT, true, true, TierPlan.VENT, &"", [], 4))
	var residents := TierForce.compose(vent, 4, TierPlan.VENT, 3, true, hall)
	check(not PalaceForce.roles_of(residents).has(PalaceForce.CORPS), "«Изнанка»: the institution's residents")
	check_eq(TierForce.mass(4), PalaceForce.CORPS, "Уплотнение's tenants on tier 4 the corps")
	return true


## The rehearsal hall: the corps' share twice.
func test_the_rehearsal_hall_doubles_the_corps() -> bool:
	var hall := RoomTemplates.make(&"t4_pillar_hall_v2")
	var plain := 0
	var rehearsal := 0
	for n in 20:
		plain += _count(_compose_all(TierPlan.FIGHT, 4, hall, 10800 + n), PalaceForce.CORPS)
		hall.id = &"t4_rehearsal_hall"
		rehearsal += _count(_compose_all(TierPlan.FIGHT, 4, hall, 10800 + n), PalaceForce.CORPS)
		hall.id = &"t4_pillar_hall_v2"
	check(float(rehearsal) > float(plain) * 1.3, "more corps in the rehearsal hall: %d against %d" % [rehearsal, plain])
	return true

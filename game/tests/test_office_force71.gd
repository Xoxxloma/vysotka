## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - tier 1's and tier 2's roles swapped for tier 3's, «Отдел» in threes,
## the first meetings by the room, the elites, the limits of a room, no
## Nomenklatura man or courier in a corridor (the author's 70.1), the bundles,
## «Архив»'s typists and couriers.
extends TestCase


static func _wave(roles: Array) -> Array:
	var out: Array = []
	for role in roles:
		out.append({"role": StringName(role), "elite": false})
	return out


static func _count(rows: Array, role: StringName) -> int:
	var count := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role:
				count += 1
	return count


static func _layout(id: StringName, size: Vector2) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	return layout


func test_the_roles_swapped_clerks_in_threes() -> bool:
	var rows := [
		_wave(["creep", "creep", "creep", "creep", "shooter", "brute"]),
		_wave(["shock", "shock", "support", "jumper", "kamikaze"]),
	]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			check(OfficeForce.ROLES.has(enemy["role"]), "a tier 3 role: %s" % enemy["role"])
		var clerks := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size()
		check(clerks % 3 == 0, "«Отдел» in threes: %d" % clerks)
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 1, "the brute's slot the Nomenklatura man")
	check_eq(_count(rows, OfficeForce.COPIER), 1, "the healer's the copier")
	check_eq(_count(rows, OfficeForce.COURIER), 1, "the jumper's the courier")
	check_eq(_count(rows, OfficeForce.SHREDDER), 1, "the kamikaze's the shredder")
	return true


func test_the_first_meetings() -> bool:
	var rows := [_wave(["creep", "creep", "creep", "shooter", "brute", "support", "jumper", "kamikaze"])]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	for role: StringName in [OfficeForce.NOMENKLATURA, OfficeForce.COPIER, OfficeForce.COURIER, OfficeForce.SHREDDER]:
		check_eq(_count(rows, role), 0, "room 1: no %s yet" % role)
	check_eq(_count(rows, OfficeForce.TYPIST), 1, "room 1: the typist")
	rows = [_wave(["creep", "creep", "creep", "brute", "jumper", "kamikaze"])]
	OfficeForce.compose(rows, 3, false, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.COURIER), 1, "room 3: the courier")
	check_eq(_count(rows, OfficeForce.SHREDDER), 1, "room 3: the shredder")
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 0, "the first half: no Nomenklatura man (the chief shows him)")
	return true


func test_no_nomenklatura_or_courier_in_a_corridor() -> bool:
	var rows := [_wave(["creep", "creep", "creep", "brute", "jumper"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, _layout(&"corridor_t", Vector2(18.0, 18.0)))
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 0, "70.1: no Nomenklatura man in a corridor")
	check_eq(_count(rows, OfficeForce.COURIER), 0, "no courier without a ring")
	rows = [_wave(["creep", "creep", "creep", "brute"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, _layout(&"t3_narrow", Vector2(20.0, 6.0)))
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 0, "nor on a floor under 10 x 8 m")
	return true


func test_the_limits_of_a_room() -> bool:
	var rows := [_wave(["brute", "brute", "support", "support"]), _wave(["jumper", "jumper", "jumper", "kamikaze", "kamikaze", "kamikaze"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 1, "one Nomenklatura man")
	check_eq(_count(rows, OfficeForce.COPIER), 1, "one copier")
	check_eq(_count(rows, OfficeForce.COURIER), 2, "two couriers")
	check(_count(rows, OfficeForce.SHREDDER) + _count(rows, OfficeForce.NOMENKLATURA) <= 3, "t3/red_max 3 heavy and shredders")
	return true


func test_the_bundles() -> bool:
	var rows := [_wave(["brute", "creep", "creep", "creep"]), _wave(["support", "jumper", "creep", "creep", "creep"]), _wave(["kamikaze"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	var heavy_wave: Array = rows[0]
	check(heavy_wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.COPIER), "the copier behind the heavy one")
	var courier_wave: Array = rows[1]
	check(courier_wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST), "the courier with a typist")
	var shredder_wave: Array = rows[2]
	check(shredder_wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size() >= 3, "the shredder with a three")
	return true


func test_the_archive_typists_and_couriers() -> bool:
	var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 4, false, TierPlan.FLATS, _layout(&"t3_archive", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "a three of six")
	check_eq(_count(rows, OfficeForce.TYPIST), 1, "a typist")
	check_eq(_count(rows, OfficeForce.COURIER), 1, "a courier")
	return true


## §8ях.3: an elite only the typist, the shredder, the Nomenklatura man.
func test_elites_only_of_three_roles() -> bool:
	var rows := [[{"role": &"jumper", "elite": true}, {"role": &"creep", "elite": true}, {"role": &"loader", "elite": true}]]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	for enemy: Dictionary in rows[0]:
		if enemy.get("elite", false):
			check(OfficeForce.ELITES.has(enemy["role"]), "an elite %s" % enemy["role"])
	for role: StringName in [OfficeForce.COURIER, OfficeForce.DEPARTMENT, OfficeForce.COPIER]:
		check(not OfficeForce.ELITES.has(role), "%s never an elite" % role)
	return true

## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - tier 3's roles, «Отдел» by its share, the first meetings by the room, the
## elites, the limits of a room, no Nomenklatura man or courier in a corridor (the
## author's 70.1), the bundles, «Архив»'s typists and couriers.
## Task 75.1 (the author on task-74: «у нас пиздец какой перекос в сторону машинисток
## и отсутствуют вообще практически другие враги … ты можешь нормальный баланс
## сделать?»; the lead: typists no more than ~25 %, «Отдел» ~30 %, the other four
## ~45 %, each met in rooms 1-2, from room 3 three kinds of them a room): a room's
## roles by shares - «Отдел» `t3/dept_share` 0.2, the typists
## `t3/typist_share` 0.2 (`t3/typist_max` 4 a wave), the rest the specials by
## weight, a new kind first until `t3/kinds_min` 3; the limits `t3/*_max`,
## `t3/red_max` 6; the typists' room rare (`t3/typist_room` 0.08); the dense room
## (`t3/dense_room` 0.2, ×`t3/dense_count` 1.5, never with a decree).
## Task 94 (the author: «тройку разобьем на одиночек»): «Отдел» singles - no
## threes, no more than `t3/dept_max` 9 clerks a wave (was `t3/dept_alive` 3 threes).
extends TestCase

const SOURCE := &"test_office_force71"
const SPECIALS: Array[StringName] = [&"nomenklatura", &"shredder", &"courier", &"copier"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## A plain room: no typists' room, no dense room.
func _plain() -> void:
	_pin(&"t3/typist_room", 0.0)
	_pin(&"t3/dense_room", 0.0)


func _pin(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


static func _wave(roles: Array) -> Array:
	var out: Array = []
	for role in roles:
		out.append({"role": StringName(role), "elite": false})
	return out


static func _mixed(count: int) -> Array:
	var tier1: Array = ["creep", "shooter", "brute", "creep", "jumper", "kamikaze", "support", "creep", "shooter", "shock"]
	var out: Array = []
	for i in count:
		out.append(tier1[i % tier1.size()])
	return _wave(out)


static func _count(rows: Array, role: StringName) -> int:
	var count := 0
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			if enemy["role"] == role:
				count += 1
	return count


static func _size(rows: Array) -> int:
	var count := 0
	for wave: Array in rows:
		count += wave.size()
	return count


static func _kinds(rows: Array) -> int:
	var kinds := 0
	for role in SPECIALS:
		kinds += 1 if _count(rows, role) > 0 else 0
	return kinds


static func _hall() -> RoomLayout:
	return _layout(&"t3_hall", Vector2(20.0, 16.0))


static func _layout(id: StringName, size: Vector2) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	return layout


func test_the_numbers() -> bool:
	check_near(OfficeForce.TUNING[&"t3/dept_share"], 0.2, "75.1: «Отдел» a fifth of the slots (~30 % with the shredders' clerks and spare slots)")
	check_near(OfficeForce.TUNING[&"t3/typist_share"], 0.2, "75.1: the typists a fifth (~25 % with the bundles)")
	check_near(OfficeForce.TUNING[&"t3/typist_max"], 4.0, "75.1: four typists a wave")
	check_near(OfficeForce.TUNING[&"t3/typist_room"], 0.08, "75.1: a typists' room rare")
	check_near(OfficeForce.TUNING[&"t3/typist_room_max"], 10.0, "73.2б: ten in the typists' room")
	check_near(OfficeForce.TUNING[&"t3/kinds_min"], 3.0, "75.1: three kinds of specials a room")
	check_near(Tiers.TUNING[&"t3/red_max"], 6.0, "75.1: t3/red_max 6")
	check_eq(OfficeForce.most(OfficeForce.NOMENKLATURA, 2), 1, "73.2б: room 2 one Nomenklatura man")
	check_eq(OfficeForce.most(OfficeForce.NOMENKLATURA, 3), 3, "from room 3 three")
	check_eq(OfficeForce.most(OfficeForce.SHREDDER, 3), 4, "75.1: four shredders")
	check_eq(OfficeForce.most(OfficeForce.COURIER, 3), 4, "75.1: four couriers")
	check_eq(OfficeForce.most(OfficeForce.COPIER, 3), 3, "75.1: three copiers")
	check_near(OfficeForce.TUNING[&"t3/dept_max"], 9.0, "task 94: nine clerks a wave at most")
	check(not OfficeForce.TUNING.has(&"t3/dept_alive"), "task 94: no threes, no t3/dept_alive")
	check_near(Tiers.TUNING[&"t3/density"], 0.9, "task 94 (B1): tier 3's waves x0.9")
	return true


## 75.1: 20 slots - «Отдел» 4 (20 x 0.2, task 94: singles), the typists 4, the specials 12 of three kinds at least.
func test_the_shares_of_a_room() -> bool:
	_plain()
	var rows := [_mixed(20)]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _hall(), 11)
	check_eq(_size(rows), 20, "the room's count as it was")
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 4, "20 x 0.2: four clerks")
	check_eq(_count(rows, OfficeForce.TYPIST), 4, "20 x 0.2: four typists")
	var specials := 0
	for role in SPECIALS:
		specials += _count(rows, role)
	check_eq(specials, 12, "the other twelve the specials")
	check(_kinds(rows) >= 3, "three kinds of them at least: %d" % _kinds(rows))
	for wave: Array in rows:
		for enemy: Dictionary in wave:
			check(OfficeForce.ROLES.has(enemy["role"]), "a tier 3 role: %s" % enemy["role"])
		var clerks := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size()
		check(clerks <= 9, "«Отдел» no more than t3/dept_max 9 a wave: %d" % clerks)
	return true


## 75.1: from room 3 every room on open floor has three kinds of specials.
func test_three_kinds_from_room_3() -> bool:
	_plain()
	var fewest := 4
	for seed_value in 30:
		var rows := [_mixed(6), _mixed(6)]
		OfficeForce.compose(rows, 3, false, TierPlan.STAIRS, _hall(), seed_value)
		fewest = mini(fewest, _kinds(rows))
	check(fewest >= 3, "30 rooms: three kinds each (fewest %d)" % fewest)
	return true


## 75.1: rooms 1-2 meet every role - the shredder and the courier from room 1,
## the Nomenklatura man (one) and the copier from room 2.
func test_the_first_meetings() -> bool:
	_plain()
	var seen := {}
	for seed_value in 20:
		var rows := [_mixed(8), _mixed(8)]
		OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null, seed_value)
		for role in OfficeForce.roles_of(rows):
			seen[role] = true
	check(seen.has(OfficeForce.SHREDDER) and seen.has(OfficeForce.COURIER), "room 1: the shredder and the courier: %s" % [seen.keys()])
	check(not seen.has(OfficeForce.NOMENKLATURA) and not seen.has(OfficeForce.COPIER), "room 1: no Nomenklatura man, no copier yet: %s" % [seen.keys()])
	seen.clear()
	var most_heavy := 0
	for seed_value in 20:
		var rows := [_mixed(8), _mixed(8)]
		OfficeForce.compose(rows, 2, false, TierPlan.STAIRS, _hall(), seed_value)
		most_heavy = maxi(most_heavy, _count(rows, OfficeForce.NOMENKLATURA))
		for role in OfficeForce.roles_of(rows):
			seen[role] = true
	check(seen.has(OfficeForce.NOMENKLATURA) and seen.has(OfficeForce.COPIER), "room 2: the Nomenklatura man and the copier: %s" % [seen.keys()])
	check_eq(most_heavy, 1, "room 2: one Nomenklatura man at most")
	return true


## 75.1: the typists' room - a quarter of the slots clerks, the rest typists (ten a wave at most).
func test_the_typists_room() -> bool:
	_pin(&"t3/typist_room", 1.0)
	var rows := [_mixed(12)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall())
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "12 slots x t3/typist_room_dept 0.25: three clerks")
	check_eq(_count(rows, OfficeForce.TYPIST), 9, "the other nine typists")
	check(OfficeForce.crowd_room, "the typists' cap of the crowded room")
	rows = [_mixed(12)]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	check(_count(rows, OfficeForce.TYPIST) <= 4, "not in room 1: a plain room")
	check(not OfficeForce.crowd_room, "room 1 plain")
	return true


## 75.1: the dense room - each wave 1.5 times as many, its own roles (the clerks too, task 94), no elite more; none with a decree.
func test_the_dense_room() -> bool:
	_pin(&"t3/typist_room", 0.0)
	_pin(&"t3/dense_room", 1.0)
	var rows := [_mixed(10), _mixed(8)]
	rows[0].append({"role": &"brute", "elite": true})
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall())
	check(_size(rows) >= 25, "19 slots x 1.5: %d" % _size(rows))
	check(OfficeForce.crowd_room, "the crowded room's typist cap")
	var elites := 0
	for wave: Array in rows:
		elites += wave.filter(func(enemy: Dictionary) -> bool: return enemy.get("elite", false)).size()
	check_eq(elites, 1, "the elite not copied")
	check(_count(rows, OfficeForce.COPIER) <= 3, "the copiers within their limit")
	rows = [_mixed(10), _mixed(8)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall(), 5, true)
	var decreed := _size(rows)
	rows = [_mixed(10)]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, _hall(), 5)
	var first := _size(rows)
	_pin(&"t3/dense_room", 0.0)
	rows = [_mixed(10), _mixed(8)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall(), 5)
	check_eq(decreed, _size(rows), "a decree's room: never dense (as a plain room of the same draw)")
	rows = [_mixed(10)]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, _hall(), 5)
	check_eq(first, _size(rows), "room 1: never dense")
	# Task 94: its clerks thickened too, one by one (the same draw plain and dense).
	rows = [_mixed(10), _mixed(8)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall(), 7)
	var plain := _count(rows, OfficeForce.DEPARTMENT)
	_pin(&"t3/dense_room", 1.0)
	rows = [_mixed(10), _mixed(8)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _hall(), 7)
	check(plain > 0 and _count(rows, OfficeForce.DEPARTMENT) > plain, "the dense room's clerks more: %d against %d" % [_count(rows, OfficeForce.DEPARTMENT), plain])
	return true


func test_no_nomenklatura_or_courier_in_a_corridor() -> bool:
	_plain()
	var rows := [_mixed(10), _mixed(10)]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, _layout(&"corridor_t", Vector2(18.0, 18.0)))
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 0, "70.1: no Nomenklatura man in a corridor")
	check_eq(_count(rows, OfficeForce.COURIER), 0, "no courier without a ring")
	for wave: Array in rows:
		check(wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST).size() <= 4, "the refused ones within four typists a wave")
		var clerks := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size()
		check(clerks <= 9, "the rest «Отдел», no more than t3/dept_max 9: %d" % clerks)
	# 20 x 0.2: two typists a wave by share; a spare slot «Отдел» first, a typist only past t3/dept_max.
	for wave: Array in rows:
		var typists := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST).size()
		var clerks := wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size()
		check(typists <= 2 or clerks == 9, "75.1: the refused ones «Отдел» first (%d typists, %d clerks)" % [typists, clerks])
	rows = [_mixed(10)]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, _layout(&"t3_narrow", Vector2(20.0, 6.0)))
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 0, "nor on a floor under 10 x 8 m")
	return true


func test_the_limits_of_a_room() -> bool:
	_plain()
	_pin(&"t3/dept_share", 0.0)
	_pin(&"t3/typist_share", 0.0)
	var rows := [_mixed(15), _mixed(15)]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 3, "three Nomenklatura men")
	check(_count(rows, OfficeForce.SHREDDER) <= 4, "four shredders at most")
	check(_count(rows, OfficeForce.SHREDDER) + _count(rows, OfficeForce.NOMENKLATURA) <= 6, "t3/red_max 6")
	check_eq(_count(rows, OfficeForce.COURIER), 4, "four couriers")
	check_eq(_count(rows, OfficeForce.COPIER), 3, "three copiers")
	return true


## 75.1: no more than t3/typist_max 4 typists a wave.
func test_four_typists_a_wave() -> bool:
	_plain()
	_pin(&"t3/typist_share", 1.0)
	var rows := [_mixed(15), _mixed(15)]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _hall())
	for wave: Array in rows:
		check(wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST).size() <= 4, "four a wave at most")
	return true


func test_the_bundles() -> bool:
	_plain()
	var rows := [_wave(["brute", "creep", "creep", "creep"]), _wave(["support", "jumper", "creep", "creep", "creep"]), _wave(["kamikaze"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null, 5)
	var heavy := -1
	for index in rows.size():
		if (rows[index] as Array).any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.NOMENKLATURA):
			heavy = index
			break
	for index in rows.size():
		var wave: Array = rows[index]
		if heavy >= 0 and index != heavy:
			check(not wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.COPIER), "the copier behind the heavy one")
		if wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.COURIER):
			check(wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST), "the courier with a typist")
		if wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.SHREDDER):
			check(wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size() >= 3, "the shredder with three clerks")
	return true


## «Архив»: three of every six clerks a typist and a courier.
func test_the_archive_typists_and_couriers() -> bool:
	_plain()
	_pin(&"t3/dept_share", 1.0)
	# Task 94: twelve clerks in the wave before «Архив» (over t3/dept_max 9, the cap is not the subject).
	_pin(&"t3/dept_max", 12.0)
	var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 4, false, TierPlan.FLATS, _layout(&"t3_archive", Vector2(20.0, 16.0)), 3)
	check_eq(_count(rows, OfficeForce.COURIER), 2, "twice three swapped: two couriers")
	check_eq(_count(rows, OfficeForce.TYPIST), 2, "and two typists")
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 6, "six clerks left")
	return true


## §8ях.3: an elite only the typist, the shredder, the Nomenklatura man.
func test_elites_only_of_three_roles() -> bool:
	_plain()
	var rows := [[{"role": &"jumper", "elite": true}, {"role": &"creep", "elite": true}, {"role": &"loader", "elite": true}, {"role": &"shooter", "elite": true}]]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	for enemy: Dictionary in rows[0]:
		if enemy.get("elite", false):
			check(OfficeForce.ELITES.has(enemy["role"]), "an elite %s" % enemy["role"])
	check_eq((rows[0] as Array)[2]["role"], OfficeForce.NOMENKLATURA, "the loader's elite the Nomenklatura man")
	check_eq((rows[0] as Array)[3]["role"], OfficeForce.TYPIST, "the shooter's elite a typist")
	for role: StringName in [OfficeForce.COURIER, OfficeForce.DEPARTMENT, OfficeForce.COPIER]:
		check(not OfficeForce.ELITES.has(role), "%s never an elite" % role)
	return true

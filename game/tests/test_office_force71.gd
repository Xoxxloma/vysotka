## Task 71, S10 (rules §8ях.3; the plan of task 71, S10; the lead's 71): tier 3's
## waves - tier 1's and tier 2's roles swapped for tier 3's, «Отдел» in threes,
## the first meetings by the room, the elites, the limits of a room, no
## Nomenklatura man or courier in a corridor (the author's 70.1), the bundles,
## «Архив»'s typists and couriers. Task 73.2 (the author after task 72: «очень
## странный баланс врагов, сильных я вообще увидел только перед боссом, шредеров
## либо не заметил либо не было вообще»; «в некоторых комнатах их прям МНОГО»):
## half the clerks' slots stay «Отдел» (`t3/dept_share` 0.5), the rest and every
## refused role drawn from the typist, the shredder, the courier, the Nomenklatura
## man - never «Отдел»; the shredder and the courier from room 2, the
## Nomenklatura man from 3; a typists' room now and then (`t3/typist_room` 0.22).
## Task 73.2б (the author: «30 машинисток в орде это очень много - невозможно
## будет увернуться / нужно понизить их количество и поднять номенклатурщиков»):
## the typists a wave `t3/typist_max` 6 (the typists' room `t3/typist_room_max`
## 10); the Nomenklatura man from room 2 (one), from room 3 three a room, weight 2
## in the mix; a slot nothing fits - «Отдел» in threes.
extends TestCase

const SOURCE := &"test_office_force71"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


## No typists' room (the draw of a plain room).
func _plain() -> void:
	Tuning.add_modifier(SOURCE, &"t3/typist_room", Tuning.Op.SET, 0.0)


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


func test_the_numbers() -> bool:
	check_near(OfficeForce.TUNING[&"t3/dept_share"], 0.5, "73.2: «Отдел» about half")
	check_near(OfficeForce.TUNING[&"t3/typist_max"], 6.0, "73.2б: six typists a wave")
	check_near(OfficeForce.TUNING[&"t3/typist_room_max"], 10.0, "73.2б: ten in the typists' room")
	for role: StringName in OfficeForce.MIX:
		check_near(OfficeForce.MIX[role], 2.0 if role == OfficeForce.NOMENKLATURA else 1.0, "73.2б: the mix - %s" % role)
	check_eq(OfficeForce.most(OfficeForce.NOMENKLATURA, 2), 1, "73.2б: room 2 one Nomenklatura man")
	check_eq(OfficeForce.most(OfficeForce.NOMENKLATURA, 3), 3, "73.2б: from room 3 three")
	check_near(OfficeForce.TUNING[&"t3/typist_room"], 0.22, "73.2: a typists' room one in 4-5")
	check_near(OfficeForce.TUNING[&"t3/dept_alive"], 2.0, "§8ях.3 two threes a wave")
	return true


func test_the_roles_swapped_clerks_in_threes() -> bool:
	_plain()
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
	check(_count(rows, OfficeForce.NOMENKLATURA) >= 1, "the brute's slot the Nomenklatura man")
	check_eq(_count(rows, OfficeForce.COPIER), 1, "the healer's the copier")
	check(_count(rows, OfficeForce.COURIER) >= 1, "the jumper's the courier")
	var red := _count(rows, OfficeForce.SHREDDER) + _count(rows, OfficeForce.NOMENKLATURA)
	check(_count(rows, OfficeForce.SHREDDER) >= 1 or red >= 3, "the kamikaze's the shredder (but t3/red_max 3 full of Nomenklatura men, 73.2б): %d" % red)
	check(red <= 3, "t3/red_max 3")
	return true


## 73.2: of a wave's clerks' slots half stay «Отдел», the rest are other roles.
func test_half_the_clerks_slots_stay_department() -> bool:
	_plain()
	var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep", "shock", "shock", "shock", "shock", "shock", "shock"])]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)), 7)
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 6, "12 slots: 6 clerks")
	check_eq((rows[0] as Array).size(), 12, "the wave's count as it was")
	for enemy: Dictionary in rows[0]:
		check(OfficeForce.ROLES.has(enemy["role"]), "a tier 3 role: %s" % enemy["role"])
	return true


## 73.2 (the critic's t71: every refusal had turned into «Отдел»): a role not met
## yet or over its limit is another role of the mix while one fits.
func test_a_refused_role_is_never_department() -> bool:
	var rows := [_wave(["creep", "creep", "creep", "brute", "jumper", "kamikaze", "support", "fixer"])]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "room 1: the three clerks' slots only")
	check_eq(_count(rows, OfficeForce.TYPIST), 5, "the refused five: typists (room 1 meets no other)")
	_plain()
	rows = [_wave(["creep", "creep", "creep", "brute", "brute", "brute", "kamikaze", "kamikaze", "kamikaze"])]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "over the limits: still the three clerks only")
	check(_count(rows, OfficeForce.SHREDDER) + _count(rows, OfficeForce.NOMENKLATURA) <= 3, "t3/red_max 3")
	return true


## 73.2: «Шредеры, Номенклатурщики и Курьеры встречаются с первых комнат».
func test_the_first_meetings() -> bool:
	_plain()
	var rows := [_wave(["creep", "creep", "creep", "shooter", "brute", "support", "jumper", "kamikaze"])]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	for role: StringName in [OfficeForce.NOMENKLATURA, OfficeForce.COPIER, OfficeForce.COURIER, OfficeForce.SHREDDER]:
		check_eq(_count(rows, role), 0, "room 1: no %s yet" % role)
	check(_count(rows, OfficeForce.TYPIST) >= 1, "room 1: the typist")
	rows = [_wave(["creep", "creep", "creep", "brute", "jumper", "kamikaze", "support"])]
	OfficeForce.compose(rows, 2, false, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	check(_count(rows, OfficeForce.COURIER) >= 1, "room 2: the courier")
	check(_count(rows, OfficeForce.SHREDDER) >= 1, "room 2: the shredder")
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 1, "room 2: one Nomenklatura man (73.2б)")
	check_eq(_count(rows, OfficeForce.COPIER), 0, "room 2: no copier yet")
	rows = [_wave(["creep", "creep", "creep", "brute", "support"])]
	OfficeForce.compose(rows, 3, false, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.NOMENKLATURA), 1, "room 3: the Nomenklatura man's slot")
	check_eq(_count(rows, OfficeForce.COPIER), 1, "room 3: the copier")
	return true


## 73.2: rooms of clerks' slots only bring the shredder and the courier from room 2 on (the freed slots' draw).
func test_the_freed_slots_bring_the_strong_ones_early() -> bool:
	_plain()
	var seen := {}
	for seed_value in 20:
		var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep"]), _wave(["creep", "creep", "creep", "creep", "creep", "creep"])]
		OfficeForce.compose(rows, 2, false, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)), seed_value)
		for role in OfficeForce.roles_of(rows):
			seen[role] = int(seen.get(role, 0)) + 1
	check(int(seen.get(OfficeForce.SHREDDER, 0)) >= 5, "room 2: shredders in many rooms: %s" % [seen])
	check(int(seen.get(OfficeForce.COURIER, 0)) >= 5, "room 2: couriers in many rooms: %s" % [seen])
	check(int(seen.get(OfficeForce.NOMENKLATURA, 0)) >= 5, "room 2: Nomenklatura men in many rooms (73.2б): %s" % [seen])
	return true


## 73.2: a typists' room - every freed slot a typist, a quarter of the clerks' slots clerks.
func test_the_typists_room() -> bool:
	Tuning.add_modifier(SOURCE, &"t3/typist_room", Tuning.Op.SET, 1.0)
	var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "12 slots x t3/typist_room_dept 0.25: a three")
	check_eq(_count(rows, OfficeForce.TYPIST), 9, "the other nine typists")
	rows = [_wave(["creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "not in room 1 (the typist met first): a plain room")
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
	_plain()
	var rows := [_wave(["brute", "brute", "brute", "brute", "support", "support"]), _wave(["jumper", "jumper", "jumper", "kamikaze", "kamikaze", "kamikaze"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	check(_count(rows, OfficeForce.NOMENKLATURA) <= 3, "three Nomenklatura men at most (73.2б)")
	check(_count(rows, OfficeForce.NOMENKLATURA) >= 2, "the brutes' slots: more than one (73.2б)")
	check_eq(_count(rows, OfficeForce.COPIER), 1, "one copier")
	check_eq(_count(rows, OfficeForce.COURIER), 2, "two couriers")
	check(_count(rows, OfficeForce.SHREDDER) + _count(rows, OfficeForce.NOMENKLATURA) <= 3, "t3/red_max 3 heavy and shredders")
	return true


## 73.2б: no more than t3/typist_max 6 typists a wave; a slot nothing fits - «Отдел» in threes, not a typist.
func test_six_typists_a_wave_the_rest_department() -> bool:
	_plain()
	var shooters: Array = []
	for i in 15:
		shooters.append("shooter")
	var rows := [_wave(shooters)]
	OfficeForce.compose(rows, 1, false, TierPlan.STAIRS, null)
	check_eq(_count(rows, OfficeForce.TYPIST), 6, "room 1: six typists of fifteen slots")
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 6, "the nine left: «Отдел», two threes at most (t3/dept_alive)")
	rows = [_wave(shooters), _wave(shooters)]
	OfficeForce.compose(rows, 5, true, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	for wave: Array in rows:
		check(wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST).size() <= 6, "six a wave at most")
	Tuning.add_modifier(SOURCE, &"t3/typist_room", Tuning.Op.SET, 1.0)
	rows = [_wave(shooters)]
	OfficeForce.compose(rows, 4, false, TierPlan.STAIRS, _layout(&"t3_hall", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.TYPIST), 10, "the typists' room: ten a wave")
	return true


func test_the_bundles() -> bool:
	_plain()
	var rows := [_wave(["brute", "creep", "creep", "creep"]), _wave(["support", "jumper", "creep", "creep", "creep"]), _wave(["kamikaze"])]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	var heavy_wave: Array = rows[0]
	check(heavy_wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.COPIER), "the copier behind the heavy one")
	var courier_wave: Array = rows[1]
	check(courier_wave.any(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.TYPIST), "the courier with a typist")
	var shredder_wave: Array = rows[2]
	check(shredder_wave.filter(func(enemy: Dictionary) -> bool: return enemy["role"] == OfficeForce.DEPARTMENT).size() >= 3, "the shredder with a three")
	return true


## «Архив»: its freed slots from the whole mix (the lead's 73.2: the shredders
## from the first rooms on any path); a three of every six clerks still a typist
## and a courier.
func test_the_archive_typists_and_couriers() -> bool:
	_plain()
	var rows := [_wave(["creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 4, false, TierPlan.FLATS, _layout(&"t3_archive", Vector2(20.0, 16.0)))
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "a three of six")
	check(_count(rows, OfficeForce.COURIER) <= 2, "two couriers at most")
	var seen := {}
	for seed_value in 20:
		rows = [_wave(["creep", "creep", "creep", "creep", "creep", "creep"])]
		OfficeForce.compose(rows, 2, false, TierPlan.FLATS, _layout(&"t3_archive", Vector2(20.0, 16.0)), seed_value)
		for role in OfficeForce.roles_of(rows):
			seen[role] = true
	check(seen.has(OfficeForce.SHREDDER), "«Архив» room 2: shredders too: %s" % [seen])
	rows = [_wave(["creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep", "creep"])]
	OfficeForce.compose(rows, 4, false, TierPlan.FLATS, _layout(&"t3_archive", Vector2(20.0, 16.0)), 3)
	check_eq(_count(rows, OfficeForce.DEPARTMENT), 3, "12 slots: 6 clerks, a three of them the archive's typist and courier")
	return true


## §8ях.3: an elite only the typist, the shredder, the Nomenklatura man.
func test_elites_only_of_three_roles() -> bool:
	_plain()
	var rows := [[{"role": &"jumper", "elite": true}, {"role": &"creep", "elite": true}, {"role": &"loader", "elite": true}]]
	OfficeForce.compose(rows, 6, true, TierPlan.STAIRS, null)
	for enemy: Dictionary in rows[0]:
		if enemy.get("elite", false):
			check(OfficeForce.ELITES.has(enemy["role"]), "an elite %s" % enemy["role"])
	for role: StringName in [OfficeForce.COURIER, OfficeForce.DEPARTMENT, OfficeForce.COPIER]:
		check(not OfficeForce.ELITES.has(role), "%s never an elite" % role)
	return true

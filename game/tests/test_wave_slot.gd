## A wave's slots as typed objects (WaveSlot, docs/engineering.md §3.5): read from the waves' rows and written back
## in place - the same rows with their own keys, a slot's role, a slot made anew as a new row.
extends TestCase


func test_slots_go_back_into_the_same_rows() -> bool:
	var first := {"role": Roles.CREEP, "elite": false, "way": 2}
	var second := {"role": Roles.BRUTE, "elite": true}
	var wave: Array = [first, second]
	var rows: Array = [wave, []]
	var waves := WaveSlot.of_rows(rows)
	check_eq(waves.size(), 2, "a wave of slots a wave of rows")
	var slot: WaveSlot = waves[0][0]
	check_eq(slot.role, Roles.CREEP, "the row's role")
	check(not slot.elite and (waves[0][1] as WaveSlot).elite, "the rows' elites")
	slot.role = Roles.DEPARTMENT
	check_eq(slot.as_row(), {"role": Roles.DEPARTMENT, "elite": false, "way": 2}, "it reads as its row with its role")
	check_eq(first["role"], Roles.CREEP, "... the row untouched till written back")
	waves[1].append(WaveSlot.new(Roles.TYPIST))
	waves[0].reverse()
	WaveSlot.into_rows(waves, rows)
	check(is_same(rows[0], wave), "the same wave arrays")
	check(is_same(wave[1], first) and is_same(wave[0], second), "the same rows in the slots' order")
	check_eq(first["role"], Roles.DEPARTMENT, "the slot's role written back")
	check_eq(first["way"], 2, "the row's own keys kept")
	check_eq((rows[1] as Array).size(), 1, "a slot made anew comes as a row")
	check_eq(rows[1][0], {"role": Roles.TYPIST, "elite": false}, "... with its role, not an elite")
	return true

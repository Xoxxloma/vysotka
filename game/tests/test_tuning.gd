extends TestCase

const SOURCE_A := &"test_implant_a"
const SOURCE_B := &"test_implant_b"


func _clean() -> void:
	Tuning.remove_modifiers(SOURCE_A)
	Tuning.remove_modifiers(SOURCE_B)


func test_add_and_mul_combine_as_base_plus_add_times_mul() -> bool:
	var key := &"tuningtest/combine"
	Tuning.set_value(key, 10.0)
	Tuning.add_modifier(SOURCE_A, key, Tuning.Op.ADD, 2.0)
	Tuning.add_modifier(SOURCE_B, key, Tuning.Op.MUL, 1.5)
	check_near(Tuning.f(key, 10.0), 18.0, "(10 + 2) * 1.5")
	check_near(Tuning.base(key, 10.0), 10.0, "base is untouched by modifiers")
	_clean()
	check_near(Tuning.f(key, 10.0), 10.0, "removing the sources restores the base")
	return true


func test_set_overrides_and_hud_edit_still_changes_base() -> bool:
	var key := &"tuningtest/set"
	Tuning.set_value(key, 1.0)
	Tuning.add_modifier(SOURCE_A, key, Tuning.Op.SET, 2.0)
	check_near(Tuning.f(key, 1.0), 2.0, "SET wins")
	Tuning.set_value(key, 5.0)
	check_near(Tuning.f(key, 1.0), 2.0, "SET still wins after a base edit")
	check_near(Tuning.base(key, 1.0), 5.0, "the base edit is kept")
	_clean()
	check_near(Tuning.f(key, 1.0), 5.0, "base edit shows once the modifier is gone")
	Tuning.set_value(key, 1.0)
	return true


func test_modifier_added_before_first_read_applies() -> bool:
	var key := &"tuningtest/late_%d" % Time.get_ticks_usec()
	Tuning.add_modifier(SOURCE_A, key, Tuning.Op.ADD, 3.0)
	check_near(Tuning.f(key, 4.0), 7.0, "modifier waits for the key to be registered")
	_clean()
	check_near(Tuning.f(key, 4.0), 4.0, "and is removed cleanly")
	return true


func test_value_changed_reports_effective_value() -> bool:
	var key := &"tuningtest/signal"
	Tuning.set_value(key, 2.0)
	check_near(Tuning.f(key, 2.0), 2.0, "registered")
	var seen: Array[float] = []
	var listener := func(changed_key: StringName, value: float) -> void:
		if changed_key == key:
			seen.append(value)
	Tuning.value_changed.connect(listener)
	Tuning.add_modifier(SOURCE_A, key, Tuning.Op.MUL, 3.0)
	Tuning.add_modifier(SOURCE_B, key, Tuning.Op.MUL, 1.0)
	Tuning.remove_modifiers(SOURCE_A)
	Tuning.value_changed.disconnect(listener)
	_clean()
	check_eq(seen.size(), 2, "one signal per real change, none for a no-op modifier")
	if seen.size() == 2:
		check_near(seen[0], 6.0, "after the modifier")
		check_near(seen[1], 2.0, "after removing it")
	return true


func test_clear_modifiers_keeps_hud_edits() -> bool:
	var key := &"tuningtest/clear"
	Tuning.set_value(key, 3.0)
	Tuning.set_value(key, 4.0)
	Tuning.add_modifier(SOURCE_A, key, Tuning.Op.ADD, 10.0)
	check(Tuning.has_modifiers(key), "modifier registered")
	Tuning.clear_modifiers()
	check(not Tuning.has_modifiers(key), "modifiers cleared")
	check_near(Tuning.f(key, 3.0), 4.0, "the tuned base survives a new run")
	Tuning.set_value(key, 3.0)
	return true

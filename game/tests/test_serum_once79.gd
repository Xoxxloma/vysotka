## With «Сыворотка» taken, a later card must not re-lay the upgrades so that player/max_hp falls and comes back
## and the hero (Player._apply_max_hp heals by a gain) is healed by the serum again: a card taken changes the
## hero's health only by what it gives.
extends TestCase

const KEY := &"player/max_hp"


func test_a_card_after_the_serum_does_not_heal() -> bool:
	Upgrades.clear()
	var base := Tuning.f(KEY, 100.0)
	var health := Health.new()
	health.max_hp = base
	health.hp = base * 0.5
	var seen: Array[float] = []
	var follow := func(key: StringName, value: float) -> void:
		if key == KEY:
			seen.append(value)
			health.set_max_hp(value, true)
	Tuning.value_changed.connect(follow)
	Upgrades.apply({&"serum": 1})
	var gain := Tuning.f(KEY, 100.0) - base
	check(gain > 0.0, "the serum raises the maximum (+%.0f)" % gain)
	check_near(health.hp, base * 0.5 + gain, "the serum heals by its gain once, as it is taken")
	var hp_after_serum := health.hp
	seen.clear()
	Upgrades.apply({&"serum": 1, &"karepin": 1})
	Upgrades.apply({&"serum": 1, &"karepin": 1, &"servo": 1})
	Tuning.value_changed.disconnect(follow)
	check_eq(seen.size(), 0, "no dip of player/max_hp at the next cards: %s" % [seen])
	check_near(health.hp, hp_after_serum, "the next cards heal nothing")
	health.free()
	Upgrades.clear()
	return true


func test_held_changes_send_only_the_net_change() -> bool:
	var key := &"tuningtest/held79"
	Tuning.set_value(key, 10.0)
	check_near(Tuning.f(key, 10.0), 10.0, "registered")
	var seen: Array[float] = []
	var listener := func(changed_key: StringName, value: float) -> void:
		if changed_key == key:
			seen.append(value)
	Tuning.value_changed.connect(listener)
	Tuning.add_modifier(&"test79_a", key, Tuning.Op.ADD, 5.0)
	Tuning.hold_changes()
	Tuning.remove_modifiers(&"test79_a")
	check_near(Tuning.f(key, 10.0), 10.0, "reads stay live while held")
	Tuning.add_modifier(&"test79_a", key, Tuning.Op.ADD, 5.0)
	Tuning.release_changes()
	Tuning.hold_changes()
	Tuning.remove_modifiers(&"test79_a")
	Tuning.release_changes()
	Tuning.value_changed.disconnect(listener)
	check_eq(seen, [15.0, 10.0] as Array[float], "the swap sends nothing, the real removal once")
	return true

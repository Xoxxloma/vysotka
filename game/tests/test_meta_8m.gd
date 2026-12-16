## Rules §8м (task 18): «Броня» in the core - Health takes the armour first,
## after pre_hit, true damage too; a hit all into it still a hit; healing never
## fills it; the hero's bar full as he leaves the shelter and as a rest starts (59.6) -
## the effects of «Броня», «Сервопривод», «Пневмоудар», «Серия» on their knobs,
## «Подпитка» every 15th enemy down a run (phantoms not counted).
extends TestCase

const SOURCE := &"test_meta_8m"
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")

var _director: RunDirector
var _player: Player
var _healed: Array[float] = []


func cleanup() -> void:
	for signal_name: StringName in [&"armor_changed", &"player_hit", &"player_healed"]:
		for connection: Dictionary in Events.get_signal_connection_list(signal_name):
			if connection["callable"].get_object() == self:
				Events.disconnect(signal_name, connection["callable"])
	super.cleanup()
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	# The knobs' own defaults: default_of() of a key nobody has read yet is 0.
	Tuning.set_value(&"meta/perks", MetaPerks.TUNING[&"meta/perks"])
	Tuning.set_value(&"meta/enabled", MetaPerks.TUNING[&"meta/enabled"])


func _hit(amount: float, true_damage: bool = false) -> HitInfo:
	var hit := HitInfo.make(amount, HitInfo.KIND_CONTACT, null, Vector3.FORWARD, 4.0)
	hit.true_damage = true_damage
	return hit


## §8м.2: the scale (pre_hit) first, then the armour, the rest into hp; true
## damage past the scale but into the armour; a hit all into it lands; healing
## goes into hp alone; a lower maximum cuts it, a higher one waits for the refill.
func test_the_armour_in_health() -> bool:
	var health := Health.new()
	health.max_hp = 100.0
	health.max_armor = 20.0
	add_node(health)
	check_eq([health.hp, health.armor], [100.0, 20.0], "full hp and armour")
	health.pre_hit = func(hit: HitInfo) -> bool:
		hit.amount *= 0.5
		return true
	var seen: Array = []
	health.armor_changed.connect(func(value: float, most: float) -> void: seen.append([value, most]))
	var landed: Array = []
	health.damaged.connect(func(hit: HitInfo) -> void: landed.append(hit))
	var first := _hit(30.0)
	check(health.apply_hit(first), "the hit lands")
	check_near(first.amount, 15.0, "the scale first: 30 × 0.5")
	check_near(first.armor_taken, 15.0, "all of it into the armour")
	check_eq([health.hp, health.armor], [100.0, 5.0], "hp whole, armour 5")
	check_eq(landed.size(), 1, "a hit all into the armour still lands: damaged")
	check_eq(seen.back() if not seen.is_empty() else [], [5.0, 20.0], "armor_changed")
	var second := _hit(30.0)
	health.apply_hit(second)
	check_near(second.armor_taken, 5.0, "the armour's last 5")
	check_eq([health.hp, health.armor], [90.0, 0.0], "the other 10 into hp")
	health.refill_armor()
	var shock := _hit(30.0, true)
	check(health.apply_hit(shock), "true damage lands")
	check_near(shock.amount, 30.0, "past the scale")
	check_near(shock.armor_taken, 20.0, "but into the armour first")
	check_near(health.hp, 80.0, "the rest into hp")
	health.heal(50.0)
	check_eq([health.hp, health.armor], [100.0, 0.0], "healing into hp alone")
	health.refill_armor()
	health.set_max_armor(10.0)
	check_eq([health.armor, health.max_armor], [10.0, 10.0], "a lower maximum cuts it")
	health.set_max_armor(30.0)
	check_eq([health.armor, health.max_armor], [10.0, 30.0], "a higher one waits for the refill")
	return true


## A non-lethal hit at the floor of hp: the armour takes it; with none, nothing.
func test_a_non_lethal_hit_and_the_armour() -> bool:
	var health := Health.new()
	health.max_hp = 10.0
	health.max_armor = 5.0
	add_node(health)
	health.hp = 1.0
	var tap := _hit(3.0)
	tap.non_lethal = true
	check(health.apply_hit(tap), "at the floor with armour: it lands")
	check_eq([health.hp, health.armor], [1.0, 2.0], "into the armour")
	var again := _hit(3.0)
	again.non_lethal = true
	check(health.apply_hit(again), "the armour's last 2")
	check_eq([health.hp, health.armor], [1.0, 0.0], "hp at the floor")
	var none := _hit(3.0)
	none.non_lethal = true
	check(not health.apply_hit(none), "no armour: nothing")
	return true


## §8м.2 on the hero: «Панцирь» takes the hit whole (the armour untouched), the
## scale before the armour, a hit all into it Events.player_hit; the maximum
## follows player/max_armor; Events.armor_changed.
func test_the_hero_s_armour() -> bool:
	var relayed: Array = []
	Events.armor_changed.connect(_on_armor.bind(relayed))
	var hits: Array = []
	Events.player_hit.connect(_on_player_hit.bind(hits))
	Tuning.add_modifier(SOURCE, &"player/casing_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	await physics_frames(2)
	check_eq([_player.armor(), _player.max_armor()], [0.0, 0.0], "none bought: no armour")
	Tuning.add_modifier(SOURCE, &"player/max_armor", Tuning.Op.ADD, 25.0)
	check_eq([_player.armor(), _player.max_armor()], [0.0, 25.0], "the maximum follows the knob, the armour waits")
	_player.refill_armor()
	check_eq(relayed.back() if not relayed.is_empty() else [], [25.0, 25.0], "Events.armor_changed")
	Tuning.add_modifier(SOURCE, &"player/damage_taken_scale", Tuning.Op.MUL, 0.5)
	_player.set_casing(1)
	check(not _player.hurtbox.take_hit(_hit(20.0)), "the casing takes the hit whole")
	check_near(_player.armor(), 25.0, "the armour untouched")
	var before := _player.health.hp
	var hit := _hit(20.0)
	check(_player.hurtbox.take_hit(hit), "a hit into the armour lands")
	check_near(_player.armor(), 15.0, "20 × 0.5 off the armour")
	check_near(_player.health.hp, before, "the health whole")
	check(hits.has(hit), "Events.player_hit for it")
	return true


func _on_armor(value: float, most: float, into: Array) -> void:
	into.append([value, most])


func _on_player_hit(hit: HitInfo, into: Array) -> void:
	into.append(hit)


## §8м: the knobs of what is bought; meta/enabled 0 none of it.
func test_the_effects_of_8m() -> bool:
	MetaStore.set_steps(&"armor", 4)
	MetaStore.set_steps(&"servo", 3)
	MetaStore.set_steps(&"pneumo", 2)
	MetaStore.set_steps(&"series", 1)
	MetaPerks.apply()
	check_near(Tuning.f(&"player/max_armor", 0.0), 20.0, "§8яц.5 «Броня» 4: 8 + 4 + 4 + 4")
	var interval := Fists.TUNING[&"fists/interval"]
	var recovery := Fists.TUNING[&"fists/finisher_recovery"]
	check_near(Tuning.f(&"fists/interval", interval), interval / 1.18, "«Сервопривод» 3: the interval ÷ 1.18")
	check_near(Tuning.f(&"fists/finisher_recovery", recovery), recovery / 1.18, "and the finisher's recovery")
	Tuning.add_modifier(SOURCE, &"fists/interval", Tuning.Op.MUL, 1.0 / 1.2)
	check_near(Tuning.f(&"fists/interval", interval), interval / 1.18 / 1.2, "times «Палов»'s knob")
	check_near(Tuning.f(&"strike/solo_cooldown", Strike.TUNING[&"strike/solo_cooldown"]), 0.7, "65 «Пневмоудар» 2: the strike's pause 1 → 0.7")
	check_near(Tuning.f(&"strike/solo_damage", Strike.TUNING[&"strike/solo_damage"]), 36.0, "65 its damage +20 %: 30 → 36")
	check_near(Tuning.f(&"strike/uncharged_cooldown", Strike.TUNING[&"strike/uncharged_cooldown"]), 1.2, "65 the strike outside the loop as it was")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 110.0), 180.0, "«Серия»: the third punch 180°")
	check_near(Tuning.f(&"fists/arc_deg", 110.0), 110.0, "the others 110°")
	var factors := MetaPerks.fists_factors()
	check_near(float(factors["damage"]), 1.0, "§8м.8 the meta's damage: no «Кулаки»")
	check_near(float(factors["tempo"]), 1.18, "its tempo: «Сервопривод» 3")
	MetaStore.set_steps(&"fists", 3)
	check_near(float(MetaPerks.fists_factors()["product"]), 1.2 * 1.18, "with «Кулаки» 3: 1.2 × 1.18")
	Tuning.set_value(&"meta/enabled", 0.0)
	MetaPerks.apply()
	check_near(Tuning.f(&"player/max_armor", 0.0), 0.0, "meta/enabled 0: no armour")
	check_near(Tuning.f(&"fists/finisher_arc_deg", 110.0), 110.0, "nor the arc")
	check_near(Tuning.f(&"strike/solo_damage", Strike.TUNING[&"strike/solo_damage"]), 30.0, "nor the strike")
	check_near(Tuning.f(&"strike/solo_cooldown", Strike.TUNING[&"strike/solo_cooldown"]), 1.0, "nor its pause")
	return true


## A run with the real hero: the armour full at the shelter's door (lay_meta)
## and as a rest starts (59.6); «Подпитка» heals every 15th enemy down, phantoms not counted.
func _run(steps: Dictionary) -> void:
	for id: StringName in steps:
		MetaStore.set_steps(id, int(steps[id]))
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	var arena := Arena.new()
	add_node(arena)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(arena, _player, waves, scenes)
	_healed.clear()
	Events.player_healed.connect(_on_healed)
	_director.begin(4242)
	await physics_frames(2)


func _on_healed(amount: float) -> void:
	_healed.append(amount)


## Task 59.6 (the author on build task-58: «восстанавливается в каждой комнате и дает
## СЛИШКОМ МНОГО, наверное надо восстанавливать только в комнатах отдыха»): full at
## the shelter's door and as a rest starts; a fighting room, the event, the boss's
## take it as it is. Red on 4376aab2: rooms.gd's _start_room refilled every room.
func test_the_armour_full_as_a_rest_starts_only() -> bool:
	await _run({&"armor": 1})
	check_eq([_player.armor(), _player.max_armor()], [8.0, 8.0], "«Броня» 1 (§8яц.5: 8): full at the shelter's door")
	_player.health.apply_hit(_hit(5.0, true))
	check_near(_player.armor(), 3.0, "5 off it")
	await physics_frames(2)
	check_near(_player.armor(), 3.0, "it does not grow in the room")
	var tier := _director.run.tier
	check(tier != null, "control: a run of tiers")
	if tier == null:
		return true
	var rooms := {}
	for index in tier.size():
		var type := tier.type_of(index + 1)
		if not rooms.has(type):
			rooms[type] = index + 1
	for type: StringName in [TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.HORDE, TierPlan.ELITE, TierPlan.EVENT, TierPlan.BOSS]:
		if not rooms.has(type):
			continue
		_director.run.room = rooms[type]
		_director.call(&"_start_room", true)
		await physics_frames(2)
		check_near(_player.armor(), 3.0, "59.6 not refilled as a room «%s» starts" % type)
	check(rooms.has(TierPlan.REST) and rooms.has(TierPlan.REST_BOSS), "control: the tier's rest and the one before the boss: %s" % [rooms.keys()])
	for type: StringName in [TierPlan.REST, TierPlan.REST_BOSS]:
		if not rooms.has(type):
			continue
		_player.health.armor = 3.0
		_director.run.room = rooms[type]
		_director.call(&"_start_room", true)
		await physics_frames(2)
		check_near(_player.armor(), 8.0, "59.6 full as a rest «%s» starts" % type)
	return true


func test_the_feed_every_15th_enemy() -> bool:
	await _run({&"feed": 1})
	_player.health.hp = 50.0
	var phantom := Node3D.new()
	phantom.set_meta(Phantom.META, true)
	add_node(phantom)
	var enemy := Node3D.new()
	add_node(enemy)
	for i in 14:
		Events.enemy_died.emit(enemy, _hit(1.0))
		Events.enemy_died.emit(phantom, _hit(1.0))
	check_eq(_director.feed_kills(), 14, "14 counted, the phantoms not")
	check_near(_player.health.hp, 50.0, "no heal yet")
	_healed.clear()
	Events.enemy_died.emit(enemy, _hit(1.0))
	check_near(_player.health.hp, 53.0, "the 15th: +3")
	check_eq(_healed, [3.0] as Array[float], "with the flash of healing")
	check_near(_director.run.feed_healed, 3.0, "the run's record")
	MetaStore.set_steps(&"feed", 2)
	for i in 15:
		Events.enemy_died.emit(enemy, _hit(1.0))
	check_near(_player.health.hp, 59.0, "two steps: +6 at the 30th")
	return true

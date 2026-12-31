extends TestCase
## Rules §8яф.14, 18, 22, 24: a wound a shot left counts for a trophy as the burning on of «Керогаз» does - «Встречный
## план», «Рассинхрон», «Взыскание», «Метка» - whichever chamber's it is («Стриж» with «Бритва», «Гарпун» with
## «Зазубрины»). Any other blow of a passive counts as before: not at all. The real drum, F pressed, the game's defaults.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const SOURCE := &"test_trophies_wounds"
const LUNGE := &"lunge"
const HARPOON := &"harpoon"
## A chamber -> the passive its shot wounds with.
const WOUNDING: Dictionary[StringName, StringName] = {LUNGE: &"lunge_bleed", HARPOON: &"harpoon_barbs"}
## By the way of either shot.
const AT := Vector3(0.0, 0.0, -4.0)
const TOUGH := 100000.0
## The shot's own blows are over, its wound bites.
const SHOT_SEC := 0.9
const MARGIN := 0.3

var _rig: Rig
var _worked: Dictionary[StringName, int] = {}


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if Events.trophy_worked.is_connected(_on_worked):
		Events.trophy_worked.disconnect(_on_worked)
	super()


func _on_worked(id: StringName, what: StringName, _amount: float) -> void:
	if what == Trophies.PROC:
		_worked[id] = _worked.get(id, 0) + 1


## `chamber` with `passive` and `trophy`, the hero at the origin, nobody else there.
func _stage(chamber: StringName, passive: StringName, trophy: StringName, flashed: int = 0) -> void:
	if _rig == null:
		_rig = Rig.new(self, chamber, [])
		Events.trophy_worked.connect(_on_worked)
		for key: StringName in [&"crit/chance", &"shot_crit/chance"]:
			Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, 0.0)
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(chamber, [])
	_rig.hold(chamber, [passive])
	LoopDrum.flash(_rig.rig.drum, flashed)
	if not _rig.rig.trophies.has(trophy):
		check(_rig.rig.drum.take_trophy(trophy) >= 0, "control: %s in its slot" % trophy)
	_worked = {trophy: 0}
	_rig.hero.teleport(Vector3.ZERO)
	_rig.hits.clear()
	await physics_frames(3)


## F at one who stands at AT: his, the shot's own blows over, the wound on him.
func _wounded(passive: StringName) -> Dummy:
	var foe := _rig.dummy(AT, TOUGH)
	await physics_frames(2)
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: F")
	await seconds(SHOT_SEC)
	var wounds := WOUNDS.on(foe)
	check(wounds != null and wounds.left(passive) > 0.0, "control: `%s` bleeds" % passive)
	return foe


## Dead, his body still there or gone (it is untyped: a freed one).
func _dead(foe: Variant) -> bool:
	return not is_instance_valid(foe) or (foe as Enemy).health.is_dead()


## The seconds the wound of `passive` has.
func _sec(passive: StringName) -> float:
	return PassiveEffect.of(passive).tuning[StringName("%s/sec" % passive)]


func test_one_dead_of_the_wound_is_the_plan_s() -> bool:
	var per_kill := Knob.default_of(&"trophy/counter_plan/per_kill")
	var kills := 0
	for chamber in WOUNDING:
		var passive := WOUNDING[chamber]
		await _stage(chamber, passive, Trophies.COUNTER_PLAN)
		var foe := await _wounded(passive)
		check_near(_rig.rig.trophies.plan(), kills * per_kill, "control: nobody dead of the shot itself")
		foe.health.hp = 1.0
		await seconds(WOUNDS.TICK_SEC + MARGIN)
		check(_dead(foe), "control: dead of the wound")
		kills += 1
		check_near(_rig.rig.trophies.plan(), kills * per_kill, "%s: the plan's, once" % chamber)
	return true


func test_every_third_bite_is_exacted() -> bool:
	for chamber in WOUNDING:
		var passive := WOUNDING[chamber]
		await _stage(chamber, passive, Trophies.PENALTY)
		var foe := await _wounded(passive)
		await seconds(_sec(passive))
		var bites := _rig.blows(foe, passive)
		var exacted := _rig.blows(foe, Trophies.PENALTY)
		var every := roundi(Knob.default_of(&"trophy/penalty/every"))
		check(bites.size() >= every * 2, "control: %d bites" % bites.size())
		check(exacted.size() >= floori(bites.size() / float(every)), "%s: %d bites, %d exacted" % [chamber, bites.size(), exacted.size()])
		check(exacted.has(bites[0]), "%s: a bite again, as hard: %s of %s" % [chamber, exacted, bites[0]])
	return true


func test_the_wound_keeps_the_mark_on() -> bool:
	var mark_sec := Knob.default_of(&"trophy/mark/sec")
	var crit := Knob.default_of(&"trophy/mark/crit")
	for chamber in WOUNDING:
		var passive := WOUNDING[chamber]
		await _stage(chamber, passive, &"mark")
		var foe := await _wounded(passive)
		check(_sec(passive) > mark_sec, "control: it bleeds longer than a mark holds")
		await seconds(_sec(passive) - SHOT_SEC + WOUNDS.TICK_SEC)
		check_near(Crit.chance(foe), crit, "%s: marked while it bleeds" % chamber)
		check_eq(_worked[&"mark"], 1, "%s: one mark, whatever keeps it" % chamber)
		await seconds(mark_sec + MARGIN)
		check_near(Crit.chance(foe), 0.0, "%s: the wound over, the mark goes by its own time" % chamber)
	return true


func test_the_wound_of_a_shot_keeps_him_out_of_sync() -> bool:
	var sec := Knob.default_of(&"trophy/desync/sec")
	for chamber in WOUNDING:
		var passive := WOUNDING[chamber]
		for flashed: int in [1, 0]:
			await _stage(chamber, passive, Trophies.DESYNC, flashed)
			var foe := await _wounded(passive)
			await seconds(_sec(passive) - SHOT_SEC)
			var left := _rig.rig.trophies.desynced_left(foe)
			if flashed > 0:
				check_near(left, sec, "%s: its time anew with each bite" % chamber, WOUNDS.TICK_SEC + MARGIN)
			else:
				check_near(left, 0.0, "%s: nothing flashed in the drum, nobody out" % chamber)
	return true


## A blow of a passive that is no wound: «Подушка безопасности»'s burst kills, no plan's; to the enemies' guards a bite is
## no shot, as it was.
func test_a_passive_s_own_blow_is_no_shot_s() -> bool:
	await _stage(LUNGE, &"lunge_guard", Trophies.COUNTER_PLAN)
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: F")
	await seconds(SHOT_SEC)
	var foe := _rig.dummy(_rig.hero.global_position + Vector3(1.5, 0.0, 0.0), 1.0)
	await physics_frames(2)
	_rig.hero.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	await seconds(MARGIN)
	check(_dead(foe), "control: dead of the burst")
	check_near(_rig.rig.trophies.plan(), 0.0, "no plan's")
	for chamber in WOUNDING:
		var passive := WOUNDING[chamber]
		await _stage(chamber, passive, Trophies.COUNTER_PLAN)
		var bled := await _wounded(passive)
		var bites := _rig.hits.filter(func(row: Array) -> bool: return row[0] == bled and (row[1] as HitInfo).tag == passive)
		check(not bites.is_empty(), "control: it bites")
		check(not bites.any(func(row: Array) -> bool: return Guards.is_drum_shot(row[1] as HitInfo)), "%s: a bite breaks no guard" % chamber)
		await seconds(Knob.default_of(&"drum/shot_gap"))
	return true

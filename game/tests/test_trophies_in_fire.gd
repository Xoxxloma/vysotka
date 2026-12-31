## Rules §8яф with §8яяг.11: each trophy beside «Керогаз» - its canister, its pool, what burns on after it. What the trophy
## gives comes once, by the fire's own numbers, and the fire on a body stays one: neither is counted into the other. The real
## drum, F pressed; one body that no shot kills, in the pool all its time unless the test says else.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_trophies_in_fire"
const ARSON := &"arson"
## Where the canister lands.
const POOL := Vector3(0.0, 0.0, -5.0)
const TOUGH := 100000.0
const FIST := 20.0
## The canister in the air and a margin.
const LANDED := 0.7
## The pool and what burns on after it are over.
const BURNT_OUT := 8.5
## The flashed takings of the drum in the tests of the trophies that count them.
const FLASHED := 3
## Two ticks a frame or two late.
const LATE := 0.05

var _rig: Rig
var _worked: Dictionary[StringName, int] = {}
## Every blow heard: [physics frame, body, tag, amount].
var _log: Array[Array] = []


func cleanup() -> void:
	_leave()
	super()


## The stage gone, its hero and `bodies` with it: a test sets the next one.
func _leave(bodies: Array[Enemy] = []) -> void:
	if _rig == null:
		return
	_rig.close()
	_rig.hero.queue_free()
	_rig.rig.drum.get_parent().queue_free()
	_rig = null
	for body in bodies:
		body.queue_free()
	Events.trophy_worked.disconnect(_on_worked)
	Events.enemy_hit.disconnect(_on_enemy_hit)
	_worked.clear()
	_log.clear()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	for group: StringName in [WetFloor.GROUP, WaterPuddle.GROUP, WatchResident.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.queue_free()


func _on_worked(id: StringName, what: StringName, _amount: float) -> void:
	if what == Trophies.PROC:
		_worked[id] = _worked.get(id, 0) + 1


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	_log.append([Engine.get_physics_frames(), enemy, hit.tag, hit.amount])


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


static func _number(key: StringName) -> float:
	return Knob.default_of(key)


## «Керогаз» in the drum, overclocked when `hot`, `trophies` in their slots; nobody crits unless the test says so.
func _stage(trophies: Array[StringName], hot: bool = false) -> void:
	_rig = Rig.new(self, ARSON, [])
	if hot:
		check(_rig.rig.drum.drum.overclock(ARSON), "control: overclocked")
	for id in trophies:
		check(_rig.rig.drum.take_trophy(id) >= 0, "control: %s in its slot" % id)
	_knob(&"crit/chance_max", 1.0)
	_knob(&"crit/chance", 0.0)
	_knob(&"shot_crit/chance", 0.0)
	Events.trophy_worked.connect(_on_worked)
	Events.enemy_hit.connect(_on_enemy_hit)
	await physics_frames(3)


func _foe(at: Vector3 = POOL, hp: float = TOUGH) -> Dummy:
	var foe := _rig.dummy(at, hp)
	await physics_frames(2)
	return foe


## F, the drum ready.
func _fire() -> void:
	_rig.rig.drum.cut_cooldown(_rig.rig.drum.cooldown_left())
	check(_rig.rig.drum.fire(), "control: fired")


## The amounts `foe` took tagged `tag`, in order.
func _blows(foe: Actor, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	for row in _log:
		if row[1] == foe and row[2] == tag:
			out.append(row[3])
	return out


func _took(foe: Actor, tag: StringName) -> float:
	return _blows(foe, tag).reduce(func(all: float, one: float) -> float: return all + one, 0.0)


## When `foe` took them, seconds from the first of all blows.
func _times(foe: Actor, tag: StringName) -> Array[float]:
	var out: Array[float] = []
	for row in _log:
		if row[1] == foe and row[2] == tag:
			out.append((row[0] - _log[0][0]) / float(Engine.physics_ticks_per_second))
	return out


func _tick() -> float:
	return _number(&"module/arson/tick_damage")


## All one shot's fire takes off a body that stands in it: the canister, the pool's ticks, the burning on.
func _whole_fire() -> float:
	var ticks := _number(&"module/arson/sec") / _number(&"module/arson/tick_sec")
	return _number(&"module/arson/hit") + ticks * _tick() + _number(&"module/arson/afterburn_dps") * _number(&"module/arson/afterburn_sec")


func _check_fire(foe: Actor, times: float = 1.0) -> void:
	check_near(_took(foe, ARSON), _whole_fire() * times, "the fire gives its own, once", 0.05)


## A blow of the hero's hand on `foe`, a crit when `sure`: what it took.
func _punch(foe: Enemy, sure: bool = false) -> float:
	_knob(&"crit/chance", 1.0 if sure else 0.0)
	var hit := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _rig.hero, Vector3.FORWARD, 0.0)
	Crit.apply(hit, foe.hurtbox)
	foe.hurtbox.take_hit(hit)
	_knob(&"crit/chance", 0.0)
	return hit.amount


# --- the Trio's ------------------------------------------------------------------------

func test_the_boiling_water_and_the_fire_on_one_spot() -> bool:
	await _stage([Trophies.THERMO_LOOP])
	var foe := await _foe()
	_fire()
	await seconds(LANDED)
	var crit := _punch(foe, true)
	await seconds(BURNT_OUT)
	_check_fire(foe)
	check_near(_took(foe, Trophies.THERMO_LOOP), crit * _number(&"trophy/thermo_loop/share"), "the water its share of the crit", 0.01)
	check_eq(_worked.get(Trophies.THERMO_LOOP, 0), 1, "the fire boils nothing")
	return true


## The strong strike throws one out of the pool: from there on he only burns on. «Таран-привод»'s wet floor is no worse for
## the fire than the strike without it.
func test_the_ram_throws_one_out_of_the_fire() -> bool:
	var left: Array[float] = []
	for trophies: Array[StringName] in [[] as Array[StringName], [Trophies.RAM_DRIVE] as Array[StringName]]:
		await _stage(trophies)
		var foe := CREEP_SCENE.instantiate() as Enemy
		foe.setup(null, null)
		foe.position = POOL
		add_node(foe)
		foe.health.set_max_hp(TOUGH)
		foe.health.reset()
		await physics_frames(2)
		_fire()
		await seconds(LANDED)
		_rig.hero.teleport(POOL + Vector3(0.0, 0.0, 1.6))
		check((_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike(), "control: the strike")
		await seconds(BURNT_OUT)
		check(Flat.distance(foe.global_position, POOL) > _number(&"mod/canister_radius"), "control: out of the pool")
		left.append(_took(foe, ARSON))
		_leave([foe])
	check(left[0] > _number(&"module/arson/hit"), "control: he burnt")
	check(left[0] < _whole_fire(), "the push costs the pool's ticks: %s" % [left])
	check_near(left[1], left[0], "the wet floor takes no more of them", _tick() + 0.01)
	return true


func test_a_resident_a_shot_and_none_for_the_doubler_s() -> bool:
	await _stage([Trophies.WATCH_CODE])
	_rig.run.upgrades = {ShooterEffects.DOUBLER: 1}
	Upgrades.apply(_rig.run.upgrades)
	var foe := await _foe()
	await seconds(ShooterEffects.FLAGS_SEC * 2.0)
	var shots := roundi(_number(&"doubler/every"))
	for _shot in shots:
		_fire()
		await seconds(_number(&"drum/shot_gap") + LATE)
	check(_rig.rig.trophies.residents().size() <= shots * roundi(_number(&"trophy/watch_code/count")), "no more of them than the shots")
	await seconds(_number(&"doubler/delay") + LANDED)
	var canisters := _blows(foe, ARSON).filter(func(one: float) -> bool: return one > _tick() * 2.0)
	check_eq(canisters.size(), shots + 1, "control: the doubler threw one more")
	check_eq(_worked.get(Trophies.WATCH_CODE, 0), shots, "a call a shot of F, none for the repeat")
	return true


## Each blow of the fire on a coupled one - the canister, a tick, a bite - gives the other its share, never back again.
func test_the_coupled_ones_in_the_fire() -> bool:
	for both: bool in [false, true]:
		await _stage([Trophies.COUPLING])
		var foe := await _foe(Vector3(0.0, 0.0, -1.6))
		var other := await _foe(Vector3(0.6, 0.0, -3.0))
		check(_rig.hero.dash_toward(Vector3.FORWARD), "control: his dash")
		await seconds(0.3)
		check_eq(_rig.rig.trophies.coupled().size(), 2, "control: both coupled")
		_rig.hero.teleport(Vector3.ZERO)
		foe.global_position = POOL
		other.global_position = POOL + Vector3(1.0 if both else 4.0, 0.0, 0.0)
		await physics_frames(3)
		_fire()
		await seconds(2.0)
		var share := _number(&"trophy/coupling/share")
		check(_took(foe, ARSON) > _number(&"module/arson/hit"), "control: he burns")
		check_near(_took(other, Trophies.COUPLING), _took(foe, ARSON) * share, "both in the fire %s: the other his share of it" % both, 0.01)
		check_near(_took(foe, Trophies.COUPLING), _took(other, ARSON) * share, "both in the fire %s: and he of the other's own" % both, 0.01)
		check_eq(_took(other, ARSON) > 0.0, both, "control: the other burns by himself")
		_leave([foe, other])
	return true


# --- the Brigade's ---------------------------------------------------------------------

## Killed by a tick of the pool, killed by what burns on after it.
func test_a_kill_of_the_fire_counts_once_to_the_plan() -> bool:
	await _stage([Trophies.COUNTER_PLAN])
	var after_pool := _whole_fire() - _tick() * 1.5
	var kills := 0
	for hp: float in [_number(&"module/arson/hit") + _tick() * 0.5, after_pool]:
		await _foe(POOL, hp)
		_fire()
		await seconds(LANDED + BURNT_OUT)
		kills += 1
		check_near(_rig.rig.trophies.plan(), kills * _number(&"trophy/counter_plan/per_kill"), "%.0f health: one more dead, once" % hp, 0.01)
	return true


func test_the_plan_s_shot_is_as_strong_to_its_last_bite() -> bool:
	await _stage([Trophies.COUNTER_PLAN])
	_knob(&"trophy/counter_plan/per_kill", Trophies.PLAN_FULL)
	await _foe(POOL, 1.0)
	_fire()
	await seconds(LANDED + BURNT_OUT)
	var foe := await _foe()
	_fire()
	await seconds(LANDED + BURNT_OUT)
	check_eq(_worked.get(Trophies.COUNTER_PLAN, 0), 1, "control: the plan's shot")
	_check_fire(foe, _number(&"trophy/counter_plan/scale"))
	check_near(_rig.rig.trophies.plan(), 0.0, "and the plan is spent", 0.01)
	return true


## What «Рассинхрон» adds to a blow, what one shot of «Шесть палочек» to his damage, with FLASHED in the drum.
static func _desync() -> float:
	return _number(&"trophy/desync/amp") * FLASHED


static func _batons() -> float:
	return _number(&"trophy/batons/step") * FLASHED


## Every blow after the one that put him out of sync has its share more: the pool's ticks, the bites.
func test_the_desync_on_the_fire() -> bool:
	await _stage([Trophies.DESYNC], true)
	LoopDrum.flash(_rig.rig.drum, FLASHED)
	var foe := await _foe()
	_fire()
	await seconds(LANDED + BURNT_OUT)
	var fire := _blows(foe, ARSON)
	check_near(_took(foe, ARSON), _whole_fire() * _number(&"overclock/damage"), "the fire as it is", 0.05)
	check_near(_took(foe, Trophies.DESYNC), (_took(foe, ARSON) - fire[0]) * _desync(), "its share of each blow but the first", 0.01)
	check_eq(_blows(foe, Trophies.DESYNC).size(), fire.size() - 1, "once a blow")
	return true


## Killed by a tick of the pool, killed by what burns on after it.
func test_the_fifth_dead_of_the_fire_throws_one_billet() -> bool:
	const PSYCHOSIS := 30.0
	for hp: float in [_number(&"module/arson/hit") + _tick() * 0.5, _whole_fire() - _tick() * 1.5]:
		await _stage([&"hot_shop"])
		_knob(&"trophy/hot_shop/every", 1.0)
		await _foe(POOL, hp)
		var other := await _foe(POOL + Vector3(5.0, 0.0, 0.0))
		_fire()
		_rig.rig.drum.set_psychosis_total(PSYCHOSIS)
		await seconds(LANDED + BURNT_OUT)
		check_near(_took(other, &"hot_shop"), PSYCHOSIS, "%.0f health: one billet" % hp, 0.01)
		_leave([other])
	return true


# --- the Kadrovik's ---------------------------------------------------------------------

func test_the_penalty_on_the_fire() -> bool:
	await _stage([Trophies.PENALTY])
	var foe := await _foe()
	_fire()
	await seconds(LANDED + BURNT_OUT)
	_check_fire(foe)
	var apart := _number(&"trophy/penalty/gap") * _number(&"trophy/penalty/every")
	var burnt := _number(&"module/arson/sec") + _number(&"module/arson/afterburn_sec")
	var times := _times(foe, Trophies.PENALTY)
	check(times.size() >= 3 and times.size() <= floori(burnt / apart), "in the pool and after it, no oftener than the gap lets: %s" % [times])
	for index in range(1, times.size()):
		check(times[index] - times[index - 1] >= apart - LATE, "%.2f s after the last" % (times[index] - times[index - 1]))
	check(_blows(foe, Trophies.PENALTY).all(func(one: float) -> bool: return is_equal_approx(one, _tick())), "each the tick it is for again")
	return true


func test_the_answer_the_plate_and_the_sheet_beside_the_fire() -> bool:
	await _stage([Trophies.FLOURISH])
	var foe := await _foe(POOL)
	_fire()
	await seconds(LANDED)
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: his dash")
	await physics_frames(1)
	_rig.hero.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT, foe))
	await seconds(BURNT_OUT)
	_check_fire(foe)
	check_near(_took(foe, Trophies.FLOURISH), _number(&"trophy/sign/blow") * _number(&"fists/finisher_damage"), "«Росчерк» once", 0.01)
	_leave([foe])
	await _stage([Trophies.RUBBER_STAMP])
	foe = await _foe()
	_fire()
	await seconds(LANDED)
	var slam := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _rig.hero, Vector3.RIGHT, 0.0, Enemy.WALL_TAG)
	foe.hurtbox.take_hit(slam)
	Events.wall_slammed.emit(foe, slam)
	await seconds(BURNT_OUT)
	_check_fire(foe)
	check_near(_took(foe, Trophies.RUBBER_STAMP), FIST * _number(&"trophy/stamp/share"), "«Штемпель» once", 0.01)
	_leave([foe])
	# The ampoule throws the sheets: a run of the game gives none.
	_knob(&"psychosis/ampoules", 1.0)
	await _stage([Trophies.PERSONAL_FILE], true)
	foe = await _foe()
	_fire()
	await seconds(LANDED)
	check_eq(_rig.rig.trophies.sheets(), 1, "an overclocked shot's psychosis - a sheet, its ticks none")
	check(_rig.rig.drum.use_ampoule(), "control: the ampoule")
	await seconds(BURNT_OUT)
	_check_fire(foe, _number(&"overclock/damage"))
	check_near(_took(foe, Trophies.PERSONAL_FILE), _number(&"trophy/case/damage"), "«Личное дело» its sheet", 0.01)
	return true


# --- the Conductor's --------------------------------------------------------------------

## A crit of the shot, burning on for seconds, calls no arm: the crit of the fist does.
func test_the_arm_and_the_ring_beside_the_fire() -> bool:
	await _stage([&"extra_arms"])
	var foe := await _foe()
	_knob(&"shot_crit/chance", 1.0)
	_fire()
	await seconds(LANDED)
	var crit := _punch(foe, true)
	await seconds(BURNT_OUT)
	_check_fire(foe, _number(&"crit/mult"))
	check_near(_took(foe, &"extra_arms"), crit * _number(&"trophy/arms/share"), "one arm, for the fist's crit", 0.01)
	_leave([foe])
	await _stage([&"kettledrums"])
	foe = await _foe()
	_fire()
	await seconds(LANDED)
	_rig.hero.teleport(POOL + Vector3(0.0, 0.0, 1.6))
	check((_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike(), "control: the strike")
	await seconds(BURNT_OUT)
	var strike := _took(foe, HitInfo.TAG_STRIKE)
	check(strike > 0.0, "control: it landed")
	check_near(_took(foe, &"kettledrums"), strike * _number(&"trophy/timpani/share"), "one ring, of the strike's blow", 0.01)
	return true


## The fire keeps the mark on; it is one mark, and the next shot's crit by it is the shot's whole.
func test_the_mark_of_the_fire() -> bool:
	await _stage([&"mark"])
	_knob(&"trophy/mark/crit", 1.0)
	var foe := await _foe()
	_fire()
	await seconds(LANDED + _number(&"module/arson/sec") - 0.5)
	check_near(_took(foe, ARSON), _blows(foe, ARSON).size() * _tick() + _number(&"module/arson/hit") - _tick(), "the shot that marks him is no crit by its own mark", 0.01)
	check_eq(_worked.get(&"mark", 0), 1, "marked once, whatever burns him")
	_log.clear()
	_fire()
	await seconds(LANDED)
	var hardest: float = _blows(foe, ARSON).max()
	check_near(hardest, _number(&"module/arson/hit") * _number(&"crit/mult"), "the next canister on the marked one is a crit", 0.01)
	return true


func test_the_batons_on_the_fire() -> bool:
	await _stage([&"six_batons"], true)
	LoopDrum.flash(_rig.rig.drum, FLASHED)
	var foe := await _foe()
	_fire()
	await seconds(LANDED + BURNT_OUT)
	_check_fire(foe, _number(&"overclock/damage") * (1.0 + _batons()))
	return true


# --- together ---------------------------------------------------------------------------

## One of each boss's, all that answer the fire: every one counts from the fire's own blow. «Взыскание» gives his blow
## again, so «Рассинхрон» has its share of it and «Сцепка» its share; neither has any of the other's.
func test_four_at_once() -> bool:
	await _stage([Trophies.DESYNC, Trophies.COUPLING, Trophies.PENALTY, &"six_batons"], true)
	LoopDrum.flash(_rig.rig.drum, FLASHED)
	var foe := await _foe(Vector3(0.0, 0.0, -1.6))
	var other := await _foe(Vector3(0.6, 0.0, -3.0))
	check(_rig.hero.dash_toward(Vector3.FORWARD), "control: his dash")
	await seconds(0.3)
	check_eq(_rig.rig.trophies.coupled().size(), 2, "control: both coupled")
	_rig.hero.teleport(Vector3.ZERO)
	foe.global_position = POOL
	other.global_position = POOL + Vector3(4.0, 0.0, 0.0)
	await physics_frames(3)
	_fire()
	await seconds(2.5)
	var tick := _tick() * _number(&"overclock/damage") * (1.0 + _batons())
	var fire := _blows(foe, ARSON)
	check(fire.size() >= 6, "control: he burns: %s" % [fire])
	check(fire.slice(1).all(func(one: float) -> bool: return is_equal_approx(one, tick)), "the ticks overclocked and by the batons, no more: %s" % [fire])
	check_eq(_blows(foe, Trophies.PENALTY), [tick] as Array[float], "«Взыскание»: the third again")
	check_near(_took(foe, Trophies.DESYNC), (_took(foe, ARSON) - fire[0] + tick) * _desync(), "«Рассинхрон»: its share of both", 0.01)
	check_near(_took(other, Trophies.COUPLING), (_took(foe, ARSON) + tick) * _number(&"trophy/coupling/share"), "«Сцепка»: its share of both", 0.01)
	check_eq(_took(foe, Trophies.COUPLING), 0.0, "and nothing comes back")
	return true

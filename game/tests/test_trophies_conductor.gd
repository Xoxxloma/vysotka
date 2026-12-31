## The Conductor's trophies by their rules (§8яф.24): «Лишние руки» - a crit of the fists answered by an arm; its share
## of that blow with the hero's gains laid once, on a dead one's neighbour, on nobody past `near`; no crit of its own
## and nothing set off by it; on any tier, given by whatever.
extends TestCase

const SOURCE := &"test_trophies_conductor"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const ARMS := &"extra_arms"
const TIMPANI := &"kettledrums"
const MARK := &"mark"
const BATONS := &"six_batons"
const TOUGH := 100000.0

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _shooter: ShooterEffects
var _run := RunState.new()
## Every blow landed [enemy, the hit].
var _hits: Array[Array] = []
var _crits: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
		Events.player_crit.disconnect(_on_crit)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit])


func _on_crit(_enemy: Node3D, _hit: HitInfo) -> void:
	_crits += 1


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero at the origin aiming -Z, his drum as the game rigs it in a fight, the wave in its first chamber, `ids` in
## their slots.
func _stage(ids: Array[StringName]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player, func() -> RunState: return _run)
	_controller = rig.drum
	_effects = rig.effects
	_shooter = rig.shooter
	LoopDrum.start(_controller, 1, [&"wave"])
	for id in ids:
		check(_controller.take_trophy(id) >= 0, "control: %s into its slot" % id)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.player_crit.connect(_on_crit)
	_hits.clear()
	_crits = 0
	await physics_frames(2)


func _dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = hp
	dummy.health.reset()
	return dummy


## A punch of `amount` on `enemy`, a crit when `sure`.
func _punch(enemy: Dummy, amount: float, sure: bool = true) -> void:
	_knob(&"crit/chance", 1.0 if sure else 0.0)
	_knob(&"crit/chance_max", 1.0)
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_MELEE, _player, AHEAD, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	enemy.hurtbox.take_hit(hit)


func _of(tag: StringName) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if hit.tag == tag:
			out.append(hit)
	return out


func _struck_by(tag: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if hit.tag == tag:
			out.append(pair[0])
	return out


# --- «Лишние руки» ---------------------------------------------------------------------

func test_an_arm_answers_a_crit() -> bool:
	await _stage([ARMS])
	_knob(&"player/damage_scale", 1.5)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_punch(foe, 20.0, false)
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a plain punch: no arm")
	_hits.clear()
	_punch(foe, 20.0)
	check_eq(_of(ARMS).size(), 0, "never from inside the enemy's own hit")
	await seconds(0.6)
	var crit: HitInfo = _hits[0][1]
	check_near(crit.amount, 20.0 * 1.5 * Crit.tuned(&"crit/mult"), "control: the crit with the hero's gain")
	check_eq(_of(ARMS).size(), 1, "§8яф.24 one arm a crit, once: its own blow calls none")
	for hit in _of(ARMS):
		check_near(hit.amount, crit.amount * Knob.default_of(&"trophy/arms/share"), "its share of the crit, the gain laid once")
		check(not hit.crit and hit.shot_crit == 1.0, "its blow no crit")
	check_eq(_crits, 1, "and says none: «Искра», «Термоконтур» hear the punch alone")
	return true


func test_a_crit_that_kills_leaves_it_to_a_neighbour() -> bool:
	await _stage([ARMS])
	var near := Knob.default_of(&"trophy/arms/near")
	var first := _dummy(Vector3(0.0, 0.0, -1.5), 5.0)
	var by := _dummy(Vector3(near - 0.4, 0.0, -1.5))
	_dummy(Vector3(-near + 0.2, 0.0, -1.5))
	_punch(first, 20.0)
	await seconds(0.6)
	check_eq(_struck_by(ARMS), [by] as Array[Node3D], "§8яф.24 the nearest to the fallen, one alone")
	_hits.clear()
	var alone := _dummy(Vector3(0.0, 0.0, 9.0), 5.0)
	_punch(alone, 20.0)
	await seconds(0.6)
	check(_of(ARMS).is_empty(), "nobody within %.0f m of the fallen: no blow" % near)
	return true


## Only the fists' crit: the shot's, sure or not, calls no arm; nor does the arm of a new run, of a trophy not held.
func test_no_arm_for_a_shot_s_crit_nor_past_a_door() -> bool:
	await _stage([ARMS])
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_knob(&"shot_crit/chance", 1.0)
	_knob(&"crit/chance_max", 1.0)
	_effects.cast(&"wave")
	await seconds(0.4)
	check(_of(&"wave").size() == 1 and _of(&"wave")[0].shot_crit > 1.0, "control: the shot a crit")
	check(_of(ARMS).is_empty(), "§8яф.24 the fists' crit alone calls it")
	_punch(foe, 20.0)
	Events.door_taken.emit(&"stairs")
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a door: an arm on its way is gone with the room")
	LoopDrum.start(_controller, 1, [&"wave"])
	_punch(foe, 20.0)
	await seconds(0.4)
	check(_of(ARMS).is_empty(), "a new run: its slot empty")
	return true


# --- «Литавры» -------------------------------------------------------------------------

func _strike() -> Strike:
	return _player.get_node(^"WeaponMount/Strike") as Strike


## The strike's blow out, its ring's time not over.
func _strike_out() -> void:
	check(_strike().try_strike(), "control: the strike starts")
	await seconds(0.35)


func test_a_ring_answers_a_strike_that_landed() -> bool:
	await _stage([TIMPANI])
	_knob(&"player/damage_scale", 1.5)
	_knob(&"crit/chance", 0.0)
	var radius := Knob.default_of(&"trophy/timpani/radius")
	var struck := _dummy(Vector3(0.0, 0.0, -1.5))
	var near := _dummy(Vector3(radius - 0.5, 0.0, -1.5))
	var behind := _dummy(Vector3(0.0, 0.0, 2.0))
	var far := _dummy(Vector3(-radius - 0.7, 0.0, -1.5))
	await _strike_out()
	var blows := _of(HitInfo.TAG_STRIKE)
	check_eq(blows.size(), 1, "control: the strike took one")
	check(_of(TIMPANI).is_empty(), "§8яф.24 not at once")
	await seconds(1.6)
	var taken := _struck_by(TIMPANI)
	check_eq(taken.size(), 3, "one ring, and it calls no second")
	check(taken.has(struck) and taken.has(near) and taken.has(behind) and not taken.has(far), "all within its radius of where the strike landed")
	var whole := 0.0
	for hit in _of(TIMPANI):
		whole += hit.amount
		check_near(hit.amount, _of(TIMPANI)[0].amount, "an equal part each")
		check(not hit.crit and hit.knockback > 0.0, "no crit, a push")
	check_near(whole, blows[0].amount * Knob.default_of(&"trophy/timpani/share"), "its share of the strike's damage, divided", 0.01)
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if hit.tag == TIMPANI and pair[0] == near:
			check(hit.direction.x > 0.9, "the push away from its middle")
	return true


## One alone takes it whole; «Молот» and «Торсион» hear nothing of it: the strike's own blow with them is as it was.
func test_a_ring_is_no_strike() -> bool:
	await _stage([TIMPANI])
	_knob(&"crit/chance", 0.0)
	_knob(&"strike/hammer", 0.5)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	await _strike_out()
	var before := _strike().blows
	var own := _hits.size()
	var blow := _of(HitInfo.TAG_STRIKE)[0].amount
	await seconds(1.6)
	check_eq(_hits.size(), own + 1, "the ring's one blow, no «Молот» round it")
	check_near(_of(TIMPANI)[0].amount, blow * Knob.default_of(&"trophy/timpani/share"), "§8яф.24 one alone - the whole of it")
	check_eq(_struck_by(TIMPANI), [foe] as Array[Node3D], "him")
	check_eq(_strike().blows, before, "no blow of the strike's")
	return true


func test_no_ring_for_the_air_nor_for_the_hammer_alone() -> bool:
	await _stage([TIMPANI])
	var far := _dummy(Vector3(0.0, 0.0, 4.0))
	await _strike_out()
	await seconds(0.9)
	check(_hits.is_empty() and far.health.hp == far.health.max_hp, "§8яф.24 a strike into the air: no ring")
	_knob(&"strike/hammer", 0.5)
	_dummy(Vector3(0.0, 0.0, 1.4))
	await _strike_out()
	var hammered := _hits.size()
	await seconds(0.9)
	check(hammered > 0 and _of(TIMPANI).is_empty(), "«Молот» behind his back alone: the arc hit nobody, no ring")
	return true


func test_a_door_takes_the_ring_with_the_room() -> bool:
	await _stage([TIMPANI])
	_dummy(Vector3(0.0, 0.0, -1.5))
	await _strike_out()
	Events.door_taken.emit(&"stairs")
	await seconds(1.0)
	check(_of(TIMPANI).is_empty(), "gone with the room")
	return true


# --- «Метка» ---------------------------------------------------------------------------

func test_a_shot_marks_for_a_time() -> bool:
	await _stage([MARK])
	var hit_one := _dummy(Vector3(0.0, 0.0, -1.5))
	var other := _dummy(Vector3(0.0, 0.0, 9.0))
	var least := Crit.chance(hit_one)
	_effects.cast(&"wave")
	await seconds(0.3)
	check(not _of(&"wave").is_empty(), "control: the wave hit him")
	var more := Knob.default_of(&"trophy/mark/crit")
	check_near(Crit.chance(hit_one) - least, more, "§8яф.24 the fists' chance on a marked one")
	check_near(Crit.on_target(other), 0.0, "nobody the shot missed")
	var long := Knob.default_of(&"trophy/mark/sec")
	await seconds(long - 0.6)
	_effects.cast(&"wave")
	await seconds(1.0)
	check_near(Crit.on_target(hit_one), more, "a new shot begins the time anew, and adds nothing to it")
	await seconds(long - 0.6)
	check_near(Crit.on_target(hit_one), 0.0, "and it goes out by its time")
	return true


## By the trophy alone a shot may crit: the first one no, the next on the marked yes; the general limit holds.
func test_the_mark_lets_a_shot_crit() -> bool:
	await _stage([MARK])
	_knob(&"trophy/mark/crit", 1.0)
	_knob(&"crit/chance_max", 1.0)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_effects.cast(&"wave")
	await seconds(0.8)
	_effects.cast(&"wave")
	await seconds(0.5)
	var waves := _of(&"wave")
	check_eq(waves.size(), 2, "control: two shots")
	check_near(waves[0].shot_crit, 1.0, "§8яф.24 the shot that marks is judged before its mark")
	check_near(waves[1].amount, waves[0].amount * ShotCrit.tuned(&"shot_crit/mult"), "the next one's crit")
	check_eq(_crits, 0, "no crit of the fists: «Искра» hears nothing")
	_knob(&"crit/chance_max", 0.6)
	check_near(Crit.chance(foe), 0.6, "never over the limit")
	return true


## What is no hit of a shot marks nobody: a punch, another trophy's blow, a module with no damage.
func test_only_a_shot_marks() -> bool:
	await _stage([MARK, &"penalty"])
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_punch(foe, 20.0)
	for tag: StringName in [&"penalty", &"watch_code", TIMPANI]:
		foe.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, _player, AHEAD, 0.0, tag))
	_effects.cast(&"casing")
	await seconds(0.3)
	check_near(Crit.on_target(foe), 0.0, "§8яф.24 none of them")
	foe.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_DRUM, _player, AHEAD, 0.0, ShooterEffects.RICOCHET_TAG))
	check(Crit.on_target(foe) > 0.0, "«Рикошет» is a shot's")
	Events.door_taken.emit(&"stairs")
	await physics_frames(2)
	check_near(Crit.on_target(foe), 0.0, "a door takes the marks")
	return true


# --- «Шесть палочек» -------------------------------------------------------------------

const BATONS_LOOK := preload("res://drum/trophies/six_batons_look.gd")


## The trophy in its slot, the drum flashed `flashed` times.
func _batons(flashed: int) -> void:
	await _stage([BATONS])
	LoopDrum.flash(_controller, flashed)


## The drum's shot as it is told (Events.drum_fired).
func _fired(outcome: StringName = Drum.OUT_MODULE) -> void:
	var result := ShotResult.new()
	result.outcome = outcome
	result.module = &"wave"
	Events.drum_fired.emit(result)


## What `shots` shots give with `flashed` takings in the drum.
func _due(shots: int, flashed: int) -> float:
	return minf(Knob.default_of(&"trophy/batons/step") * flashed * shots, Knob.default_of(&"trophy/batons/most"))


## The batons that burn behind him.
func _burning() -> int:
	var look := _effects.find_child("SixBatons", true, false)
	var batons := look.get_children().filter(func(part: Node) -> bool: return (part as MeshInstance3D).material_override == BATONS_LOOK.lit_look())
	return batons.size()


## The hero's damage over what it is with no baton.
func _more() -> float:
	return PlayerDamage.scale() - 1.0


func _hurt(source: Node, afar: bool = false) -> bool:
	var hit := HitInfo.make(1.0, HitInfo.KIND_CONTACT, source)
	return _player.health.apply_hit(hit.afar() if afar else hit)


func test_a_shot_adds_for_each_flashed_taking() -> bool:
	await _batons(3)
	check_near(_more(), 0.0, "nothing at first")
	_fired(Drum.OUT_MISFIRE)
	check_near(_more(), 0.0, "§8яф.24 a misfire adds nothing")
	_fired()
	check_near(_more(), _due(1, 3), "§8яф.24 a shot: its step for each of the three")
	_fired()
	check_near(_more(), _due(2, 3), "the next one as much again")
	for _shot in 8:
		_fired()
	check_near(_more(), Knob.default_of(&"trophy/batons/most"), "§8яф.24 never over the most")
	return true


func test_no_flashed_taking_no_baton_and_many_at_once_the_most() -> bool:
	await _batons(0)
	var worked: Array[StringName] = []
	var hear := func(id: StringName, _what: StringName, _amount: float) -> void: worked.append(id)
	Events.trophy_worked.connect(hear)
	check(_controller.drum.overclock(&"wave"), "control: overclocked, nothing flashed")
	_fired()
	_fired()
	check(_more() == 0.0 and worked.is_empty(), "§8яф.24 nothing flashed: the trophy does nothing")
	LoopDrum.flash(_controller, 20)
	_fired()
	check_near(_more(), Knob.default_of(&"trophy/batons/most"), "§8яф.24 twenty flashed: the most by the first shot, no more")
	check_eq(worked, [BATONS] as Array[StringName], "one shot told")
	Events.trophy_worked.disconnect(hear)
	return true


## The six behind him are a scale of the most: one burns from the first gain on, all of them at the most.
func test_the_batons_burn_by_how_much_he_has() -> bool:
	await _batons(1)
	check_eq(_burning(), 0, "none at first")
	_fired()
	check_eq(_burning(), 1, "§8яф.24 the first small gain: one")
	var last := 1
	while _more() < Knob.default_of(&"trophy/batons/most") - 0.001:
		_fired()
		check(_burning() >= last, "never fewer for more")
		last = _burning()
	check_eq(last, 6, "all six at the most")
	check(_hurt(_dummy(Vector3(0.0, 0.0, -1.5))), "control: an enemy's blow")
	check(_more() == 0.0 and _burning() == 0, "§8яф.24 out, all at once")
	return true


## An enemy's blow through to the health or the armour puts all out; what did not reach him and what no enemy dealt do not.
func test_a_blow_on_him_puts_them_out() -> bool:
	await _batons(3)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	var full := _more_after_two()
	_player.health.invulnerable = true
	check(not _hurt(foe), "control: the blow dodged")
	_player.health.invulnerable = false
	_player.set_casing(1)
	check(not _hurt(foe), "control: the casing took it")
	check_near(_more(), full, "§8яф.24 a blow that did not reach him")
	await seconds(1.5)
	check(_hurt(null), "control: a pit's or a machine's")
	await seconds(1.5)
	check(_hurt(_controller), "control: a room's anomaly, no actor's")
	_player.health.drain(3.0)
	check_near(_more(), full, "no enemy's blow: a pit, a price")
	await seconds(1.5)
	check(_hurt(foe), "control: the blow lands")
	check_near(_more(), 0.0, "all of them at once")
	_more_after_two()
	await seconds(1.5)
	_player.health.set_max_armor(20.0)
	_player.health.refill_armor()
	check(_hurt(foe) and _player.health.armor < 20.0, "control: into the armour")
	check_near(_more(), 0.0, "the armour's blow too")
	_more_after_two()
	await seconds(1.5)
	check(_hurt(null, true), "control: a rivet whose shooter is gone")
	check_near(_more(), 0.0, "an enemy's still")
	return true


func _more_after_two() -> float:
	_fired()
	_fired()
	check(_more() > 0.0, "control: they burn")
	return _more()


func test_they_burn_over_the_rooms_and_not_the_runs() -> bool:
	await _batons(3)
	var full := _more_after_two()
	Events.door_taken.emit(&"stairs")
	await physics_frames(2)
	check_near(_more(), full, "§8яф.24 a door puts none out")
	LoopDrum.start(_controller, 1, [&"wave"])
	await physics_frames(2)
	check_near(_more(), 0.0, "a new run begins with none")
	LoopDrum.flash(_controller, 3)
	_fired()
	check_near(_more(), 0.0, "and without the trophy lights none")
	return true


## Their share lies on every blow of his; an arm's share of a blow has it once.
func test_the_batons_are_on_all_he_deals() -> bool:
	await _batons(3)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_punch(foe, 20.0, false)
	var plain: HitInfo = _hits[0][1]
	var full := _more_after_two()
	_hits.clear()
	_punch(foe, 20.0, false)
	var stronger: HitInfo = _hits[0][1]
	check_near(stronger.amount, plain.amount * (1.0 + full), "§8яф.24 a punch")
	_hits.clear()
	_effects.cast(&"wave")
	await seconds(0.3)
	check(not _of(&"wave").is_empty(), "control: the shot hit")
	return true


# --- together --------------------------------------------------------------------------

## The worst company for `id`: sure crits of the fists and the shots, «Взыскание» on every hit, «Термоконтур» of the
## first boss, «Искра», «Молот», «Дублёр» and «Рикошет», enemies near that die of the first blow. A punch, a
## shot and a strike - and it runs out.
func _in_company(id: StringName) -> bool:
	await _stage([])
	_run.upgrades = {ShooterEffects.DOUBLER: 1, ShooterEffects.RICOCHET: 1}
	LoopDrum.flash(_controller, 3)
	for held: StringName in [id, &"penalty", &"thermo_loop"]:
		check(_controller.take_trophy(held) >= 0, "control: %s into its slot" % held)
	for key: StringName in [&"crit/chance", &"crit/chance_max", &"shot_crit/chance", &"trophy/penalty/every", &"doubler/every"]:
		_knob(key, 1.0)
	_knob(&"style/spark", 0.4)
	_knob(&"strike/hammer", 0.5)
	for place: Vector3 in [Vector3(0.0, 0.0, -1.5), Vector3(1.0, 0.0, -1.8), Vector3(-1.0, 0.0, -1.8), Vector3(0.0, 0.0, 1.6)]:
		_dummy(place)
	var weak := _dummy(Vector3(0.0, 0.0, -2.4), 5.0)
	_dummy(Vector3(1.8, 0.0, -2.6), 5.0)
	# They stay for all of it: the strike throws nobody out of the ring.
	_knob(&"strike/solo_knockback", 0.0)
	_punch(weak, 20.0)
	await _strike_out()
	await seconds(0.6)
	check(_controller.fire(), "control: the drum's shot")
	await seconds(6.0)
	var settled := _hits.size()
	await seconds(4.0)
	check([MARK, BATONS].has(id) or not _of(id).is_empty(), "control: %s went off" % id)
	check(not _of(&"penalty").is_empty() and not _of(HitInfo.TAG_STRIKE).is_empty(), "control: «Взыскание» and the strike among the blows")
	check_eq(_hits.size(), settled, "%s: §8яф.24 it runs out (%d blows)" % [id, settled])
	for hit in _of(&"penalty"):
		check(hit.shot_crit == 1.0 and not hit.crit, "«Взыскание»'s own blow no crit")
	return true


func test_the_arms_in_company_end() -> bool:
	return await _in_company(ARMS)


func test_the_ring_in_company_ends() -> bool:
	return await _in_company(TIMPANI)


func test_the_mark_in_company_ends() -> bool:
	return await _in_company(MARK)


func test_the_batons_in_company_end() -> bool:
	return await _in_company(BATONS)

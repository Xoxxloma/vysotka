## Rules §8яяг, §8яф: a blow made out of another - a trophy's that takes a share of the hero's - is a share of it as it was
## before what the struck body adds of its own: the marks on it («Подранок», «Клеймо», drum/exposed.gd) and its open guard.
## Whom the share lands on adds his own, once.
extends TestCase

const SOURCE := &"test_trophy_shares"
const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const FightRoom := preload("res://tests/stubs/fight_room.gd")
const EXPOSED := preload("res://drum/exposed.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const TOUGH := 100000.0
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const FIST := 20.0
const MARK := 0.3
## A mark outlasts the test's longest wait.
const LONG := 30.0

var _room: FightRoom
var _player: Player
var _trophies: Trophies
## Every blow landed [enemy, the hit].
var _hits: Array[Array] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _room != null:
		_room.close()
		_room = null
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	for number in tree.get_nodes_in_group(Crit.NUMBER_GROUP):
		number.queue_free()
	super()


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	_hits.append([enemy, hit])


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero (at the origin, else the room's) aiming ahead, `trophy` in its slot, his drum flashed once, no crit but the
## test's own.
func _stage(trophy: StringName) -> void:
	if _room != null:
		_player = _room.hero
	else:
		_player = PLAYER_SCENE.instantiate() as Player
		add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_trophies = rig.trophies
	rig.drum.setup(RandomNumberGenerator.new())
	rig.drum.combat_active = true
	LoopDrum.flash(rig.drum, 1)
	check(rig.drum.take_trophy(trophy) >= 0, "control: %s in its slot" % trophy)
	_knob(&"crit/chance", 0.0)
	_knob(&"crit/chance_max", 1.0)
	_hits.clear()
	if not Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.connect(_on_enemy_hit)
	await physics_frames(2)


func _dummy(at: Vector3, hp: float = TOUGH) -> Dummy:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = at
	add_node(dummy)
	dummy.health.max_hp = hp
	dummy.health.reset()
	return dummy


func _mark(enemy: Actor) -> void:
	EXPOSED.mark(enemy, &"seam", MARK, LONG, EXPOSED.LOOK.Kind.SEAM)


## A punch of FIST on `enemy`, a crit when `sure`; what it took unmarked.
func _punch(enemy: Enemy, sure: bool = false) -> float:
	_knob(&"crit/chance", 1.0 if sure else 0.0)
	var hit := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _player, AHEAD, 0.0)
	Crit.apply(hit, enemy.hurtbox)
	var whole := hit.amount
	enemy.hurtbox.take_hit(hit)
	_knob(&"crit/chance", 0.0)
	return whole


## What `enemy` took in blows tagged `tag`.
func _took(enemy: Node3D, tag: StringName) -> float:
	var all := 0.0
	for pair in _hits:
		var hit: HitInfo = pair[1]
		if pair[0] == enemy and hit.tag == tag:
			all += hit.amount
	return all


# --- one the mark is on, the share on himself -------------------------------------------

func test_the_boiling_water_under_a_marked_one() -> bool:
	await _stage(Trophies.THERMO_LOOP)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_mark(foe)
	var whole := _punch(foe, true)
	await seconds(3.5)
	var share := Knob.default_of(&"trophy/thermo_loop/share")
	check_near(_took(foe, Trophies.THERMO_LOOP), whole * share * (1.0 + MARK), "its share of the crit, the mark on it once", 0.01)
	return true


func test_the_arm_on_a_marked_one() -> bool:
	await _stage(&"extra_arms")
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_mark(foe)
	var whole := _punch(foe, true)
	await seconds(0.6)
	var share := Knob.default_of(&"trophy/arms/share")
	check_near(_took(foe, &"extra_arms"), whole * share * (1.0 + MARK), "its share of the crit, the mark on it once", 0.01)
	return true


## The marked one dies of the crit: the arm's blow on his neighbour, who has no mark, has nothing of it.
func test_the_arm_on_a_neighbour_of_a_marked_one() -> bool:
	await _stage(&"extra_arms")
	var foe := _dummy(Vector3(0.0, 0.0, -1.5), 5.0)
	var by := _dummy(Vector3(1.5, 0.0, -1.5))
	_mark(foe)
	var whole := _punch(foe, true)
	await seconds(0.6)
	check_near(_took(by, &"extra_arms"), whole * Knob.default_of(&"trophy/arms/share"), "no mark on him, none in the blow", 0.01)
	return true


func test_the_plate_on_a_marked_one() -> bool:
	await _stage(Trophies.RUBBER_STAMP)
	var slammed := _dummy(Vector3(5.0, 0.0, 0.0))
	var by := _dummy(Vector3(5.8, 0.0, 0.4))
	_mark(slammed)
	await physics_frames(2)
	# A wall's blow as EnemyFlight deals and tells it.
	var slam := PlayerDamage.hit(FIST, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 0.0, Enemy.WALL_TAG)
	slammed.hurtbox.take_hit(slam)
	Events.wall_slammed.emit(slammed, slam)
	await seconds(0.6)
	var due := FIST * Knob.default_of(&"trophy/stamp/share")
	check_near(_took(slammed, Trophies.RUBBER_STAMP), due * (1.0 + MARK), "the slammed one: his mark once", 0.01)
	check_near(_took(by, Trophies.RUBBER_STAMP), due, "one beside him with no mark: the plate as it is", 0.01)
	return true


# --- the share goes from one body to another --------------------------------------------

## Two coupled by his dash: the first one struck, the other takes the share.
func _couple() -> Array[Dummy]:
	await _stage(Trophies.COUPLING)
	var both: Array[Dummy] = [_dummy(Vector3(0.0, 0.0, -1.6)), _dummy(Vector3(0.6, 0.0, -3.0))]
	await physics_frames(3)
	check(_player.dash_toward(AHEAD), "control: his dash")
	await seconds(0.3)
	check_eq(_trophies.coupled().size(), 2, "control: both coupled")
	return both


func test_the_coupled_share_of_a_blow_on_a_marked_one() -> bool:
	var both := await _couple()
	_mark(both[0])
	var due := _punch(both[0]) * Knob.default_of(&"trophy/coupling/share")
	check_near(_took(both[1], Trophies.COUPLING), due, "the other has no mark: none in his share", 0.01)
	_hits.clear()
	_mark(both[1])
	_punch(both[0])
	check_near(_took(both[1], Trophies.COUPLING), due * (1.0 + MARK), "both marked: his own, once", 0.01)
	return true


func test_the_coupled_share_falls_on_a_marked_one() -> bool:
	var both := await _couple()
	_mark(both[1])
	var due := _punch(both[0]) * Knob.default_of(&"trophy/coupling/share")
	check_near(_took(both[1], Trophies.COUPLING), due * (1.0 + MARK), "his own mark raises it", 0.01)
	return true


## The ring is of the strike's heaviest blow as it was dealt: the mark of the one struck is his alone.
func test_the_ring_of_a_strike_on_a_marked_one() -> bool:
	await _stage(&"kettledrums")
	_knob(&"strike/solo_knockback", 0.0)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	var by := _dummy(Vector3(3.0, 0.0, 1.0))
	_mark(foe)
	check((_player.get_node(^"WeaponMount/Strike") as Strike).try_strike(), "control: the strike")
	await seconds(1.4)
	var strike := _took(foe, HitInfo.TAG_STRIKE) / (1.0 + MARK)
	var each := strike * Knob.default_of(&"trophy/timpani/share") / 2.0
	check(strike > 0.0, "control: it landed")
	check_near(_took(foe, &"kettledrums"), each * (1.0 + MARK), "the marked one: his mark once", 0.01)
	check_near(_took(by, &"kettledrums"), each, "the other: the ring's part as it is", 0.01)
	return true


## §8т.7: one thrown into the fused hits him `fused/throw_scale` times over, marked or not.
func test_a_body_thrown_into_a_marked_fused_one() -> bool:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var fused := FUSED_SCENE.instantiate() as Enemy
	fused.setup(null, null)
	fused.position = Vector3(0.0, 0.0, -4.0)
	add_node(fused)
	fused.health.set_max_hp(TOUGH)
	fused.health.reset()
	await physics_frames(3)
	var taken: Array[float] = []
	for marked: bool in [false, true]:
		if marked:
			_mark(fused)
		var before := fused.health.hp
		fused.hurtbox.take_hit(PlayerDamage.hit(FIST, HitInfo.KIND_THROW, _player, AHEAD, 0.0))
		taken.append(before - fused.health.hp)
	check(taken[0] > FIST, "control: a throw hits him the more")
	check_near(taken[1], taken[0] * (1.0 + MARK), "the mark on the whole of it once", 0.01)
	return true


func test_the_penalty_on_a_marked_one() -> bool:
	await _stage(Trophies.PENALTY)
	var foe := _dummy(Vector3(0.0, 0.0, -1.5))
	_mark(foe)
	for _hit in roundi(Knob.default_of(&"trophy/penalty/every")):
		foe.hurtbox.take_hit(PlayerDamage.hit(FIST, HitInfo.KIND_DRUM, _player, AHEAD, 0.0, &"wave"))
		await seconds(0.55)
	var due := FIST * Knob.default_of(&"trophy/penalty/more") * (1.0 + MARK)
	check_near(_took(foe, Trophies.PENALTY), due, "the third hit again, the mark on it once", 0.01)
	return true


# --- an open guard -----------------------------------------------------------------------

## A loader run into the wall, open: every blow on it is harder (§8яв.1).
func _open_loader(trophy: StringName) -> Loader:
	_room = FightRoom.new(self, Vector3(0.0, 0.0, -11.0), Vector2(24.0, 30.0))
	await _stage(trophy)
	var loader := _room.enemy(LOADER_SCENE, Vector3(0.0, 0.0, -4.5)) as Loader
	loader.health.set_max_hp(TOUGH)
	loader.health.reset()
	check(await _until(func() -> bool: return loader.aimed() > 0.45), "control: it aims")
	_player.teleport(Vector3(5.0, 0.0, -11.0))
	check(await _until(loader.is_open), "control: into the wall, open")
	return loader


## Three hits of an overclocked shot on `enemy`, as far apart as «Взыскание» counts them.
func _overclocked_shot(enemy: Enemy) -> void:
	var shot := ShotResult.new()
	shot.outcome = Drum.OUT_MODULE
	shot.module = &"wave"
	shot.overclocked = true
	Events.drum_fired.emit(shot)
	for _hit in 3:
		enemy.hurtbox.take_hit(PlayerDamage.hit(FIST, HitInfo.KIND_DRUM, _player, AHEAD, 0.0, &"wave"))
		await seconds(0.55)


## `trophy` gave `share` on the open `loader`, as much harder as any blow on it, once.
func _check_open(loader: Loader, trophy: StringName, share: float) -> void:
	check(loader.is_open(), "control: open still")
	check_near(_took(loader, trophy), share * loader.tune(&"loader/stun_taken"), "%s: its share, harder once" % trophy, 0.01)


func test_the_arm_on_an_open_loader() -> bool:
	var loader := await _open_loader(&"extra_arms")
	var whole := _punch(loader, true)
	await seconds(0.4)
	_check_open(loader, &"extra_arms", whole * Knob.default_of(&"trophy/arms/share"))
	return true


func test_the_penalty_on_an_open_loader() -> bool:
	var loader := await _open_loader(Trophies.PENALTY)
	await _overclocked_shot(loader)
	_check_open(loader, Trophies.PENALTY, FIST * Knob.default_of(&"trophy/penalty/more"))
	return true


## The blow that puts it out of sync is not raised by that, the two after it are.
func test_the_desync_on_an_open_loader() -> bool:
	var loader := await _open_loader(Trophies.DESYNC)
	await _overclocked_shot(loader)
	_check_open(loader, Trophies.DESYNC, FIST * Knob.default_of(&"trophy/desync/amp") * 2.0)
	return true


func _until(done: Callable) -> bool:
	for _step in 360:
		if done.call():
			return true
		await physics_frames(1)
	return false

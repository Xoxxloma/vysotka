## Rules §8яф.22: the Kadrovik's four trophies (tier 3's boss, the third slot) - «Росчерк», «Штемпель», «Взыскание», «Личное
## дело», one a style's branch, all passive. A child of Trophies: its knobs (Trophies.TUNING, tune()), has() and the record are
## the parent's. A trophy's things show a crit's «×N» but are no crit of the hero's (§8яф.7). No class_name: Trophies.KADR.
extends Node

const PLATE := preload("res://drum/trophy_stamp.gd")
const SHEET := preload("res://drum/trophy_sheet.gd")
## «Личное дело»: the sheets fly at the enemies within this of him (the screen's, m);
## one leaves his hand this long after the one before (s).
const CASE_REACH := 16.0
const CASE_STAGGER := 0.06
const NEAR := preload("res://drum/near.gd")

var _t: Trophies
var _controller: DrumController
var _effects: ModuleEffects
var _player: Hero
var _loop: PsychosisLoop
## «Взыскание»: the shots since the last stronger one.
var _shots: int = 0
## «Личное дело»: the sheets in the file, the psychosis gained towards the next one, the
## psychosis last heard.
var _sheets: int = 0
var _gained: float = 0.0
var _last_total: float = 0.0


func setup(trophies: Trophies, controller: DrumController, effects: ModuleEffects, player: Hero) -> void:
	_t = trophies
	_controller = controller
	_effects = effects
	_player = player
	if controller != null:
		controller.ampoule_used.connect(_throw_file)
	Events.player_dashed.connect(_on_dashed)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.drum_fired.connect(_on_drum_fired)
	Events.psychosis_changed.connect(_on_psychosis_changed)


func has(id: StringName) -> bool:
	return _t != null and _t.has(id)


func tune(key: StringName) -> float:
	return _t.tune(key) if _t != null else Trophies.TUNING[key]


## One step: the breakdown heard.
func advance(_delta: float) -> void:
	_hear_breakdown()


## A new run: the file empty, the shots counted anew.
func start_run() -> void:
	_shots = 0
	_sheets = 0
	_gained = 0.0
	_last_total = _controller.psychosis_total() if is_instance_valid(_controller) else 0.0


# --- «Росчерк» -------------------------------------------------------------------------

## His own dash begins, no chamber's flight: a blow of `sign/damage` × the fists' scale × his crit on the enemy nearest to
## him, within `sign/reach`.
func _on_dashed() -> void:
	if not has(Trophies.FLOURISH) or not is_instance_valid(_player) or _player.flying_as_dash:
		return
	var foe := NEAR.nearest(Shot.live_targets(get_tree()), _player.global_position, tune(&"trophy/sign/reach"))
	if foe == null:
		return
	var crit := Trophies.crit_roll()
	var amount := tune(&"trophy/sign/damage") * Trophies.fist_scale() * crit
	var at := Flat.of(foe.global_position)
	var way := (at - Flat.of(_player.global_position)).normalized()
	if Trophies.blow(_player, foe, amount, way, 0.0, Trophies.FLOURISH, crit):
		Events.sfx.emit(&"trophy_sign", at)
		Events.trophy_worked.emit(Trophies.FLOURISH, Trophies.PROC, 1.0)


# --- «Штемпель» ------------------------------------------------------------------------

## An enemy he sent into a wall or another: the plate on its spot, `stamp/share` of the
## slam's blow (its amount has the hero's damage scale in it: taken out, the plate's blow
## is his and lays it again).
func _on_wall_slammed(enemy: Actor, hit: HitInfo) -> void:
	if hit == null or not has(Trophies.RUBBER_STAMP) or not is_instance_valid(_player) or hit.source != _player:
		return
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	var scale := PlayerDamage.scale()
	if scale <= 0.0:
		return
	var amount := maxf(tune(&"trophy/stamp/share"), 0.0) * hit.dealt() / scale
	var size := maxf(tune(&"trophy/stamp/size"), 0.1)
	var plate: Node3D = PLATE.new().setup(_player, Flat.of(enemy.global_position), Vector2(size, size), tune(&"trophy/stamp/delay"), amount, tune(&"trophy/stamp/stun"))
	_t._room().add_child(plate)
	Events.trophy_worked.emit(Trophies.RUBBER_STAMP, Trophies.PROC, 1.0)


# --- «Взыскание» -----------------------------------------------------------------------

## The shots counted towards the stronger one; how many of them make the next one it.
func shots() -> int:
	return _shots


func shots_most() -> int:
	return maxi(roundi(tune(&"trophy/penalty/every")), 1) - 1


## A shot (before its module goes off; a misfire is none): past shots_most() of them this one is `more` stronger, whomever
## it strikes, with all it leaves on them. «Дублёр»'s repeat is no shot of its own (ModuleEffects.next_over).
func _on_drum_fired(result: ShotResult) -> void:
	if result.outcome != Drum.OUT_MODULE or not has(Trophies.PENALTY) or not is_instance_valid(_effects):
		return
	if _shots < shots_most():
		_shots += 1
		return
	_shots = 0
	_effects.next_over = 1.0 + maxf(tune(&"trophy/penalty/more"), 0.0)
	Events.trophy_worked.emit(Trophies.PENALTY, Trophies.PROC, 1.0)


# --- «Личное дело» ---------------------------------------------------------------------

func sheets() -> int:
	return _sheets


## The most the file holds now: (100 - the floor) / `case/per`.
func sheets_most() -> int:
	var per := maxf(tune(&"trophy/case/per"), 0.001)
	var floor_now := _controller.psychosis_floor() if is_instance_valid(_controller) else 0.0
	return maxi(floori((Psychosis.MAX - floor_now) / per + 0.001), 0)


## Psychosis moved: what it gained in a fight goes towards the next sheet.
func _on_psychosis_changed(total: float, _base: float, _accumulated: float) -> void:
	var gained := total - _last_total
	_last_total = total
	if gained <= 0.0 or not has(Trophies.PERSONAL_FILE) or not is_instance_valid(_controller) or not _controller.combat_active:
		return
	_gained += gained
	var per := maxf(tune(&"trophy/case/per"), 0.001)
	while _gained >= per - 0.001:
		_gained -= per
		_sheets = mini(_sheets + 1, sheets_most())


## The psychosis' loop's breakdown heard (it comes with the drum, after the trophies).
func _hear_breakdown() -> void:
	if _loop != null or not is_inside_tree():
		return
	_loop = PsychosisLoop.of(get_tree())
	if _loop != null:
		_loop.breakdown_started.connect(_throw_file)


## A breakdown or the ampoule: every sheet thrown - one each at the nearest enemies
## within CASE_REACH, round again while sheets are left. Nobody there: kept.
func _throw_file() -> void:
	if _sheets <= 0 or not has(Trophies.PERSONAL_FILE) or not is_instance_valid(_player) or not is_instance_valid(_effects):
		return
	var at := Flat.of(_player.global_position)
	var near: Array[Node3D] = []
	for enemy in _effects.targets():
		if Flat.distance(enemy.global_position, at) <= CASE_REACH:
			near.append(enemy)
	if near.is_empty():
		return
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return Flat.distance(a.global_position, at) < Flat.distance(b.global_position, at))
	var damage := maxf(tune(&"trophy/case/damage"), 0.0)
	for index in _sheets:
		var sheet: Node3D = SHEET.new().setup(_player, near[index % near.size()], damage, index, _sheets, CASE_STAGGER * index)
		_t._room().add_child(sheet)
		Events.trophy_worked.emit(Trophies.PERSONAL_FILE, Trophies.PROC, 1.0)
	Events.sfx.emit(&"trophy_case", at)
	_sheets = 0
	_last_total = _controller.psychosis_total() if is_instance_valid(_controller) else _last_total


## Engineering §11.1: the plate's, the print's and the sheet's materials, once a game.
static func warm(parent: Node, at: Vector3) -> void:
	PLATE.warm(parent, at)
	SHEET.warm(parent, at)

## Rules §8яф.22 (task 101; the author: «трофеи кадровика давай возьмем по рекомендации»;
## the critic's cards and numbers, .logs/critic/t97/report.md): the Kadrovik's four trophies,
## tier 3's boss - the third slot. One a style's branch; all passive. A child of Trophies:
## its knobs (Trophies.TUNING, tune()), has() and the record are the parent's.
## - «Росчерк» (flourish; the Sly: the dash) - a blow of an enemy's that his dash's
##   i-frames took (Health.dodged while Player.is_dash_invulnerable) is answered: at the
##   next step the one that struck, within `sign/reach`, takes `sign/blow` × the third
##   blow of a series × the fists' scale × a crit by the hero's chance (a boss `sign/boss`
##   of it) and a stun of `sign/stun`. One answer an attacker a dash. A boss behind his
##   glass takes nothing of it (his hurtbox refuses the blow, as every blow).
## - «Штемпель» (rubber_stamp; the Heavy: the slam) - an enemy the hero sent into a wall
##   or into another (Events.wall_slammed, his blow): `stamp/delay` s on, a plate of
##   `stamp/size` falls on the spot (TrophyStamp, trophy_stamp.gd) - `stamp/share` of the
##   slam's blow and a stun of `stamp/stun` to every enemy on it, no push (no new slam);
##   a boss's own body never under it. Cold white, the print «ИСПОЛНЕНО».
## - «Взыскание» (penalty; the Shooter: the shot) - every `penalty/every`-th hit of a shot
##   of the drum (a module's blow, «Дублёр»'s, «Рикошет»'s; not a resident's, not a
##   trophy's) on one enemy hits again `penalty/more` of itself, at the next step, a blow
##   of its own (no push, no crit, never added to, not under the shot's ×3 cap). The
##   count is the enemy's own, no time; its tally over it - one or two cold white strokes.
## - «Личное дело» (personal_file; the Chrome lover: psychosis) - every `case/per` of
##   psychosis gained in a fight (DrumController.combat_active) puts a sheet into the file;
##   no more than (100 - the floor) / `case/per` of them; kept from room to room. A
##   breakdown or the ampoule's prick throws them all (TrophySheet, trophy_sheet.gd) at
##   the enemies near him, one each on the nearest, round again if there are more: each
##   `case/damage` × the fists' scale. Nobody there: the file keeps them.
## Things of a trophy's show a crit's «×N» but are no crit of the hero's (§8яф.7).
## No class_name: Trophies.KADR.
extends Node

const PLATE := preload("res://drum/trophy_stamp.gd")
const SHEET := preload("res://drum/trophy_sheet.gd")
## «Личное дело»: the sheets fly at the enemies within this of him (the screen's, m);
## one leaves his hand this long after the one before (s).
const CASE_REACH := 16.0
const CASE_STAGGER := 0.06
## «Взыскание»'s tally over an enemy: its node's name, its height, its letters.
const MARKS := "PenaltyMarks"
const MARKS_HEIGHT := 2.5
const MARKS_FONT := 56
const MARKS_PIXEL := 0.006
const MARKS_INK := Color(0.04, 0.045, 0.06, 0.9)

var _t: Trophies
var _controller: DrumController
var _effects: ModuleEffects
var _player: Node3D
var _loop: PsychosisLoop
## «Росчерк»: those answered in this dash (instance id -> true); the answers waiting
## for the next step [{"id", "crit"}] - never dealt from inside the enemy's own strike.
var _answered: Dictionary[int, bool] = {}
var _answers: Array[Dictionary] = []
## «Взыскание»: each enemy's hits of a shot since its last penalty (instance id -> count);
## the blows waiting for the next step [{"id", "amount"}].
var _counts: Dictionary[int, int] = {}
var _penalties: Array[Dictionary] = []
## «Личное дело»: the sheets in the file, the psychosis gained towards the next one, the
## psychosis last heard.
var _sheets: int = 0
var _gained: float = 0.0
var _last_total: float = 0.0


func setup(trophies: Trophies, controller: DrumController, effects: ModuleEffects, player: Node3D) -> void:
	_t = trophies
	_controller = controller
	_effects = effects
	_player = player
	var health := player.get_node_or_null(^"Health") as Health if player != null else null
	if health != null:
		health.dodged.connect(_on_dodged)
	if controller != null:
		controller.ampoule_used.connect(_throw_file)
	Events.player_dashed.connect(_on_dashed)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.psychosis_changed.connect(_on_psychosis_changed)


func has(id: StringName) -> bool:
	return _t != null and _t.has(id)


func tune(key: StringName) -> float:
	return _t.tune(key) if _t != null else Trophies.TUNING[key]


## One step: the answers and the penalties dealt; the breakdown heard.
func advance(_delta: float) -> void:
	_hear_breakdown()
	var answers := _answers
	_answers = []
	for entry in answers:
		_answer(TrophyDesync.alive_of(int(entry["id"])), float(entry["crit"]))
	var penalties := _penalties
	_penalties = []
	for entry in penalties:
		var enemy := TrophyDesync.alive_of(int(entry["id"]))
		var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox if enemy != null else null
		# The hit's amount has the hero's damage scale in it already: not laid twice.
		if hurtbox != null:
			hurtbox.take_hit(HitInfo.make(float(entry["amount"]), HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, Trophies.PENALTY))


## A door: the answers, the counts and their tallies stay behind; the file goes with him.
func leave_room() -> void:
	_answers.clear()
	_answered.clear()
	_penalties.clear()
	_counts.clear()


## A new run: the file empty.
func start_run() -> void:
	leave_room()
	_sheets = 0
	_gained = 0.0
	_last_total = _controller.psychosis_total() if is_instance_valid(_controller) else 0.0


# --- «Росчерк» -------------------------------------------------------------------------

## A dash begins: anyone may be answered again.
func _on_dashed() -> void:
	_answered.clear()


## A blow his i-frames took: his dash's (not a hit's grace, not «Стриж»'s flight) - the
## one that struck answered at the next step, once this dash.
func _on_dodged(hit: HitInfo) -> void:
	if hit == null or not has(Trophies.FLOURISH) or not is_instance_valid(_player):
		return
	if not _player.has_method(&"is_dash_invulnerable") or not _player.call(&"is_dash_invulnerable"):
		return
	var foe := hit.source as Node3D
	if foe == null or foe == _player or TrophyDesync.alive_of(foe.get_instance_id()) == null:
		return
	if foe.get_node_or_null(^"Hurtbox") is not Hurtbox or _answered.has(foe.get_instance_id()):
		return
	if Enemy.flat_distance(foe.global_position, _player.global_position) > tune(&"trophy/sign/reach"):
		return
	_answered[foe.get_instance_id()] = true
	_answers.append({"id": foe.get_instance_id(), "crit": Trophies.crit_roll()})


## The blow back on `foe`: `sign/blow` × the third blow of a series × the fists' scale ×
## `crit` (a boss `sign/boss` of it), its stun.
func _answer(foe: Node3D, crit: float) -> void:
	if foe == null or not is_instance_valid(_player):
		return
	var amount := tune(&"trophy/sign/blow") * Tuning.f(&"fists/finisher_damage", Fists.TUNING[&"fists/finisher_damage"]) * Trophies.fist_scale() * crit
	if Trophies.boss_body(foe):
		amount *= maxf(tune(&"trophy/sign/boss"), 0.0)
	var way := Enemy.flat(foe.global_position) - Enemy.flat(_player.global_position)
	if not Trophies.blow(_player, foe, amount, way.normalized() if way.length() > 0.01 else Vector3.FORWARD, 0.0, Trophies.FLOURISH, crit):
		return
	if foe.has_method(&"stun") and TrophyDesync.alive_of(foe.get_instance_id()) != null:
		foe.call(&"stun", tune(&"trophy/sign/stun"))
	Events.sfx.emit(&"trophy_sign", Enemy.flat(foe.global_position))
	Events.trophy_worked.emit(Trophies.FLOURISH, Trophies.PROC, 1.0)


# --- «Штемпель» ------------------------------------------------------------------------

## An enemy he sent into a wall or another: the plate on its spot, `stamp/share` of the
## slam's blow (its amount has the hero's damage scale in it: taken out, the plate's blow
## is his and lays it again).
func _on_wall_slammed(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not has(Trophies.RUBBER_STAMP) or not is_instance_valid(_player) or hit.source != _player:
		return
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	var scale := PlayerDamage.scale()
	if scale <= 0.0:
		return
	var amount := maxf(tune(&"trophy/stamp/share"), 0.0) * hit.amount / scale
	var size := maxf(tune(&"trophy/stamp/size"), 0.1)
	var plate: Node3D = PLATE.new().setup(_player, Enemy.flat(enemy.global_position), Vector2(size, size), tune(&"trophy/stamp/delay"), amount, tune(&"trophy/stamp/stun"))
	_t._room().add_child(plate)
	Events.trophy_worked.emit(Trophies.RUBBER_STAMP, Trophies.PROC, 1.0)


# --- «Взыскание» -----------------------------------------------------------------------

## True for a hit of a shot of the drum that counts: a module's blow (its repeat by
## «Дублёр» is the module's own), «Рикошет»'s - his; not a resident's, not a trophy's.
func counts_as_shot(hit: HitInfo) -> bool:
	if hit == null or hit.kind != HitInfo.KIND_DRUM or not is_instance_valid(_player) or hit.source != _player:
		return false
	if hit.tag == ShooterEffects.RICOCHET_TAG:
		return true
	# A resident's blow is «Код вахты»'s - a trophy's tag.
	return ShooterEffects.is_module_tag(hit.tag) and not ModuleDb.is_trophy(hit.tag)


## A shot's hit on `enemy`: its count up; at `every`, `more` of the hit for the next step.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if not has(Trophies.PENALTY) or not counts_as_shot(hit) or not is_instance_valid(enemy):
		return
	var id := enemy.get_instance_id()
	var count := int(_counts.get(id, 0)) + 1
	if count >= maxi(roundi(tune(&"trophy/penalty/every")), 1):
		count = 0
		var more := maxf(tune(&"trophy/penalty/more"), 0.0) * hit.amount
		if more > 0.0:
			_penalties.append({"id": id, "amount": more})
			Events.trophy_worked.emit(Trophies.PENALTY, Trophies.PROC, 1.0)
	_counts[id] = count
	_tally(enemy, count)


## The hits of a shot `enemy` has had since its last penalty (0: none, or one just came).
func penalty_count(enemy: Node) -> int:
	return int(_counts.get(enemy.get_instance_id(), 0)) if is_instance_valid(enemy) else 0


func _on_enemy_died(enemy: Node3D, _hit: HitInfo) -> void:
	if is_instance_valid(enemy):
		_counts.erase(enemy.get_instance_id())
		_tally(enemy, 0)


## Its tally over `enemy`: `count` cold white strokes; none at 0.
static func _tally(enemy: Node3D, count: int) -> void:
	var marks := enemy.get_node_or_null(MARKS) as Label3D
	if count <= 0:
		if marks != null:
			# Out at once: a new count in this very step makes a new tally.
			enemy.remove_child(marks)
			marks.queue_free()
		return
	if marks == null:
		marks = Label3D.new()
		marks.name = MARKS
		marks.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marks.no_depth_test = true
		marks.fixed_size = false
		marks.font_size = MARKS_FONT
		marks.pixel_size = MARKS_PIXEL
		marks.outline_size = 12
		marks.modulate = ModuleDb.TROPHY_COLOR
		marks.outline_modulate = MARKS_INK
		marks.position = Vector3(0.0, MARKS_HEIGHT, 0.0)
		marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		enemy.add_child(marks)
	marks.text = "I".repeat(count)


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
	var at := Enemy.flat(_player.global_position)
	var near: Array[Node3D] = []
	for enemy in _effects.targets():
		if Enemy.flat_distance(enemy.global_position, at) <= CASE_REACH:
			near.append(enemy)
	if near.is_empty():
		return
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return Enemy.flat_distance(a.global_position, at) < Enemy.flat_distance(b.global_position, at))
	var damage := maxf(tune(&"trophy/case/damage"), 0.0)
	for index in _sheets:
		var sheet: Node3D = SHEET.new().setup(_player, near[index % near.size()], damage, index, _sheets, CASE_STAGGER * index)
		_t._room().add_child(sheet)
		Events.trophy_worked.emit(Trophies.PERSONAL_FILE, Trophies.PROC, 1.0)
	Events.sfx.emit(&"trophy_case", at)
	_sheets = 0
	_last_total = _controller.psychosis_total() if is_instance_valid(_controller) else _last_total


## Engineering §7: the plate's, the print's and the sheet's materials, once a game.
static func warm(parent: Node, at: Vector3) -> void:
	PLATE.warm(parent, at)
	SHEET.warm(parent, at)

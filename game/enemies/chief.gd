## Task 71, S8 (the author, journal 69: «мини-босс, который будет что-нибудь
## говорить, и драка с ним в середине уровня - да, это хорошо»; the plan of
## task 71, S8): «Начальник отдела» - a big Nomenklatura man in the elite room
## before tier 3's middle rest. His chair's ram as the Nomenklatura's, grown
## ×`chief/scale` 1.35, health `chief/hp` 900, up to `chief/bounces` 5 bounces.
## By his health:
## - from 100 %: the ram only;
## - from `chief/call_from` 60 %: «Вы на кого руку подняли?!», `chief/call_after`
##   1.5 s later a three of «Отдел» sent in by the room's ways, then every
##   `chief/call_sec` 12 s while none of his clerks lives;
## - from `chief/late_from` 30 %: «Ускоренная процедура!», the pause between
##   rams `chief/cooldown_late` 2 s.
## He stands `chief/intro_sec` 3.5 s as he comes, saying his opening; a bounce
## and a blow on the hero have a line each, `chief/say_gap` 8 s apart; the
## chair stood open - «Технический перерыв!»; his fall's line holds
## `chief/fall_sec` 3 s. His bar is the HUD's (CHIEF_BAR, marks at 60 and 30 %).
## Lines CHIEF_* by the scriptwriter (9b5fb372), checked by the critic and the lead.
## Never an elite: his numbers are his own.
class_name ChiefOfDepartment
extends Nomenklatura

const ROLE_C := &"chief"
const TUNING_C: Dictionary[StringName, float] = {
	&"chief/hp": 900.0,
	&"chief/scale": 1.35,
	&"chief/bounces": 5.0,
	&"chief/call_from": 0.6,
	&"chief/call_after": 1.5,
	&"chief/call_sec": 12.0,
	&"chief/call_count": 3.0,
	&"chief/late_from": 0.3,
	&"chief/cooldown_late": 2.0,
	&"chief/intro_sec": 3.5,
	&"chief/say_gap": 8.0,
	&"chief/line_sec": 2.0,
	&"chief/fall_sec": 3.0,
}
const CHIEF_MAP: Dictionary[StringName, StringName] = {
	&"nomen/hp": &"chief/hp",
	&"nomen/bounces": &"chief/bounces",
}
const BAR := &"CHIEF_BAR"
const DEPARTMENT_SCENE_PATH := "res://enemies/department.tscn"
## Where his line hangs over the floor (metres, his body's scale 1) and how it looks.
const LINE_HEIGHT := 3.4
const COLOR_LINE := Color(0.92, 0.93, 0.95)
## His clerks come round him this far when the room has no ways in (a test).
const CALL_RING := 4.0

## Lines said (tests, the record), clerks' calls made.
var lines: Array[StringName] = []
var calls: int = 0
var _line: Label3D
var _line_left: float = 0.0
var _intro_left: float = -1.0
var _gap_left: float = 0.0
var _call_from_on: bool = false
var _late_on: bool = false
var _call_in: float = -1.0
var _call_clock: float = 0.0
var _rng := RandomNumberGenerator.new()
var _hud: Node


func _init() -> void:
	role = ROLE_C


func _ready() -> void:
	super._ready()
	_rng.seed = hash([get_instance_id(), ROLE_C])
	_line = Label3D.new()
	_line.name = "ChiefLine"
	_line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_line.no_depth_test = true
	_line.font_size = 52
	_line.outline_size = 12
	_line.pixel_size = 0.01
	_line.modulate = COLOR_LINE
	_line.visible = false
	_line.top_level = true
	add_child(_line)
	_hud = get_tree().get_first_node_in_group(GameHud.GROUP) if is_inside_tree() else null
	health.damaged.connect(_on_chief_damaged)
	_tell_bar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = super._tuning()
	all.merge(TUNING_C, true)
	return all


func tune(key: StringName) -> float:
	var own: StringName = NOMEN_MAP.get(key, key)
	own = CHIEF_MAP.get(own, own)
	if own == &"nomen/cooldown" and _late_on:
		own = &"chief/cooldown_late"
	return super.tune(own)


func _grown_scale() -> float:
	return tune(&"chief/scale")


## His numbers are his own: never an elite.
func make_elite() -> void:
	pass


## His health's share.
func share() -> float:
	return health.hp / maxf(health.max_hp, 1.0) if health != null else 0.0


## His line now ("" none).
func line_text() -> String:
	return _line.text if _line != null and _line.visible else ""


func _physics_process(delta: float) -> void:
	var step := WorldTime.delta(self, delta)
	_tick_line(step)
	_gap_left = maxf(_gap_left - step, 0.0)
	if _intro_left > 0.0:
		_intro_left = maxf(_intro_left - step, 0.0)
	# Q-41: his calls count here past his intro - a stun (the blow that took
	# him to 60 % stuns him) never holds them; his phase line has its full
	# chief/call_after before the three.
	if _intro_left == 0.0 and _spawn_left <= 0.0 and health != null and not health.is_dead() and has_live_target():
		_tick_calls(step)
	super._physics_process(delta)


func _tick(delta: float) -> void:
	if not has_live_target():
		super._tick(delta)
		return
	if _intro_left < 0.0:
		_intro_left = tune(&"chief/intro_sec")
		_say_one("CHIEF_INTRO_%d", _intro_left, true)
	if _intro_left > 0.0:
		stop()
		face(direction_to_target())
		return
	super._tick(delta)


## The calls of «Отдел» from chief/call_from: the first chief/call_after after
## his line, then every chief/call_sec while none of his clerks lives. Counted
## in _physics_process, stunned too (Q-41).
func _tick_calls(delta: float) -> void:
	if not _call_from_on:
		return
	if _call_in >= 0.0:
		_call_in -= delta
		if _call_in <= 0.0:
			_call_in = -1.0
			_call()
		return
	_call_clock -= delta
	if _call_clock <= 0.0 and not _clerks_alive():
		_call()


func _call() -> void:
	_call_clock = tune(&"chief/call_sec")
	var scene := load(DEPARTMENT_SCENE_PATH) as PackedScene
	var scenes: Array[PackedScene] = []
	for i in roundi(tune(&"chief/call_count")):
		scenes.append(scene)
	calls += 1
	_say_one("CHIEF_CALL_%d", tune(&"chief/line_sec"), true)
	var waves := _waves()
	if waves != null:
		waves.send_in(scenes)
		return
	# No room's director (a test): they stand up round him.
	for i in scenes.size():
		var angle := TAU * float(i) / float(scenes.size())
		var at := flat(global_position) + Vector3(cos(angle), 0.0, sin(angle)) * CALL_RING
		if nav != null:
			var open := nav.nearest_open(Vector2(at.x, at.z))
			at = Vector3(open.x, 0.0, open.y)
		var clerk := scene.instantiate() as Enemy
		clerk.setup(target, room_nav)
		clerk.position = at
		get_parent().add_child(clerk)


## No more than one three of his alive (the plan's S8): a clerk of the room lives.
func _clerks_alive() -> bool:
	return not _room_clerks().is_empty()


## The live clerks of «Отдел» in the room.
func _room_clerks() -> Array[Node]:
	var out: Array[Node] = []
	if not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group(GROUP):
		var clerk := node as Department
		if clerk != null and clerk.health != null and not clerk.health.is_dead() and not clerk.is_queued_for_deletion():
			out.append(clerk)
	return out


## The room's running director (none in a test).
func _waves() -> WaveDirector:
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group(WaveDirector.GROUP):
		var director := node as WaveDirector
		if director != null and director.is_running():
			return director
	return null


func _on_chief_damaged(_hit: HitInfo) -> void:
	_tell_bar()
	if health == null or health.is_dead():
		return
	var now := share()
	if not _call_from_on and now <= tune(&"chief/call_from"):
		_call_from_on = true
		_call_in = tune(&"chief/call_after")
		_say_one("CHIEF_PHASE60_%d", tune(&"chief/line_sec"), true)
	if not _late_on and now <= tune(&"chief/late_from"):
		_late_on = true
		_say_one("CHIEF_PHASE30_%d", tune(&"chief/line_sec"), true)


func _bounced() -> void:
	if _gap_left <= 0.0:
		_say_one("CHIEF_BOUNCE_%d", tune(&"chief/line_sec"), false)


func _struck_hero() -> void:
	if _gap_left <= 0.0:
		_say_one("CHIEF_HIT_%d", tune(&"chief/line_sec"), false)


## A copier copied him (S9): his line, past the gap.
func copied() -> void:
	_say_one("CHIEF_COPY_%d", tune(&"chief/line_sec"), true)


func _stun_open() -> void:
	super._stun_open()
	_say_one("CHIEF_STUN_%d", tune(&"chief/line_sec"), true)


## His fall: the line stays chief/fall_sec where he fell, the bar goes.
func _die(hit: HitInfo) -> void:
	var keys := LedBoard.numbered("CHIEF_FALL_%d")
	if not keys.is_empty() and get_parent() != null:
		var key: StringName = keys[_rng.randi_range(0, keys.size() - 1)]
		lines.append(key)
		var left := _line.duplicate() as Label3D
		left.text = Strings.of(key)
		left.visible = true
		get_parent().add_child(left)
		left.global_position = global_position + Vector3(0.0, LINE_HEIGHT * body_size, 0.0)
		left.get_tree().create_timer(tune(&"chief/fall_sec"), false).timeout.connect(left.queue_free)
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)
	super._die(hit)


## One of the lines `pattern` % 1, 2... for `seconds`; `always` - past the gap
## (the phases, his calls); the others keep chief/say_gap between them.
func _say_one(pattern: String, seconds: float, always: bool) -> void:
	var keys := LedBoard.numbered(pattern)
	if keys.is_empty() or _line == null:
		return
	if not always and _gap_left > 0.0:
		return
	var key: StringName = keys[_rng.randi_range(0, keys.size() - 1)]
	lines.append(key)
	_line.text = Strings.of(key)
	_line.visible = true
	_line_left = seconds
	_gap_left = tune(&"chief/say_gap")
	var look := _look()
	if look != null:
		if pattern.contains("CALL") or pattern.contains("PHASE"):
			if look.has_method(&"shout"):
				look.call(&"shout")
		elif look.has_method(&"talk"):
			look.call(&"talk", seconds)


func _tick_line(delta: float) -> void:
	if _line == null:
		return
	if _line_left > 0.0:
		_line_left -= delta
		if _line_left <= 0.0:
			_line.visible = false
	_line.global_position = global_position + Vector3(0.0, LINE_HEIGHT * body_size, 0.0)


func _tell_bar() -> void:
	if not is_instance_valid(_hud) or health == null:
		return
	if health.is_dead():
		_hud.call(&"set_boss_bar", "", -1.0)
		return
	_hud.call(&"set_boss_bar", Strings.of(BAR), share(), false, PackedFloat32Array([tune(&"chief/call_from"), tune(&"chief/late_from")]))

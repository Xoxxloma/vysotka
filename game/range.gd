## The shooting range (autonomous run 1, item 3): try the drum modules with no run.
## A row of training dummies that come back, and every enemy on a key or a
## button: creep, brute, shooter, healer, a crowd. The drum always has somebody
## to work on (`combat_active` is always true); the preset is picked in F1 as in
## the run. Under the buttons: what the last shot of the drum did and the totals
## per module, counted from Events.
##   F6 in the run opens the range, F6 in the range goes back to the run.
##   godot --path game res://range.tscn
## Built like playground.gd, which stays as it was.
class_name ShootingRange
extends Node3D

const CAMERA_VIEW := preload("res://core/camera_view.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const MAIN_SCENE := "res://main.tscn"
const SCENE_PATH := "res://range.tscn"

## What a key or a button spawns: role -> scene, how many, caption.
const SPAWNS: Array[Dictionary] = [
	{"id": &"creep", "scene": preload("res://enemies/creep.tscn"), "count": 1, "title": "1  Крип"},
	{"id": &"brute", "scene": preload("res://enemies/brute.tscn"), "count": 1, "title": "2  Громила"},
	{"id": &"shooter", "scene": preload("res://enemies/shooter.tscn"), "count": 1, "title": "3  Стрелок"},
	{"id": &"support", "scene": preload("res://enemies/support.tscn"), "count": 1, "title": "4  Хилер"},
	{"id": &"crowd", "scene": preload("res://enemies/creep.tscn"), "count": 8, "title": "5  Толпа: 8 крипов"},
]
const SPAWN_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const CLEAR_KEY := KEY_0
const HUNT_KEY_PRESS := KEY_H
const HEAL_KEY := KEY_J
const RANGE_ACTION := &"range_toggle"

## The room: the grey room of the fights.
const LAYOUT := &"open"
const PANEL_WIDTH := 340.0
const DUMMY_COUNT := 5
const DUMMY_STEP := 1.8
## The dummies stand this far from the hero's spawn, toward the middle of the room.
const DUMMY_DISTANCE := 6.0
## A dead hero stands up again after this.
const REVIVE_SEC := 1.5
## Hits of a module this long after its shot still belong to that shot (arson burns 4 s).
const SHOT_WINDOW_SEC := 4.5
const HUNT_KEY := &"range/enemies_hunt"
const TUNING: Dictionary[StringName, float] = {
	## 1: spawned enemies chase and attack the hero; 0: they stand.
	HUNT_KEY: 1.0,
}
const SPAWN_MARK_KEY := &"wave/spawn_telegraph"

var arena: Arena
var player: Player
var camera_rig: CameraRig
var hud: DebugHud
var overlay: RunOverlay
var drum: DrumController
var effects: ModuleEffects

var _dummies: Array[Dummy] = []
var _spawned: Array[Enemy] = []
var _spawns: Array[Vector3] = []
var _next_spawn: int = 0
var _revive_left: float = -1.0
var _hunt_button: Button
var _last_label: Label
var _totals_label: Label
## The shot being counted: {module, t, hits, damage, targets (ids), kills}; empty before the first.
var _shot: Dictionary = {}
## Per module: {shots, hits, damage, kills}.
var _totals: Dictionary = {}
## Seconds since the scene started (game time).
var _time: float = 0.0
## The world's slow of this scene (WorldClock, П2): WorldTime's while the scene is in the tree.
var _clock := WorldClock.new()


func _enter_tree() -> void:
	_clock.enter()


func _exit_tree() -> void:
	_clock.leave()


func _ready() -> void:
	FightCursor.ensure(get_tree())  # §8яд.5г: the game's own cursor (made once, with a window).
	Stage.add_lighting(self)
	for key in TUNING:
		Tuning.f(key, TUNING[key])

	hud = DebugHud.new()
	hud.name = "DebugHud"
	add_child(hud)
	overlay = RunOverlay.new()
	overlay.name = "RunOverlay"
	add_child(overlay)
	var pause := PauseOverlay.new()
	pause.name = "PauseOverlay"
	add_child(pause)

	arena = Arena.new()
	arena.name = "Arena"
	arena.layout = RoomTemplates.make(LAYOUT)
	add_child(arena)

	player = PLAYER_SCENE.instantiate()
	player.position = arena.get_player_spawn()
	add_child(player)
	player.health.died.connect(_on_player_died)

	camera_rig = CAMERA_SCENE.instantiate()
	camera_rig.target = player
	add_child(camera_rig)
	camera_rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
	camera_rig.snap_to_target()

	var feel := FeelDirector.new()
	feel.name = "FeelDirector"
	add_child(feel)
	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)

	var rig := Stage.add_drum(self, player)
	drum = rig.drum
	effects = rig.effects
	drum.setup(RunState.start(RunState.random_seed()).rng(RunState.STREAM_DRUM))
	drum.combat_active = true
	overlay.bind_player(player)
	overlay.bind_drum(drum)

	_spawns = arena.get_enemy_spawns()
	_place_dummies()
	_build_ui()
	Events.drum_fired.connect(_on_drum_fired)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)


func _physics_process(delta: float) -> void:
	_time += delta
	drum.input_enabled = player.has_control()
	var hunt := _hunting()
	for enemy in _spawned:
		if is_instance_valid(enemy):
			enemy.target = player if hunt else null
	if _revive_left >= 0.0:
		_revive_left -= delta
		if _revive_left < 0.0:
			_revive()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RANGE_ACTION):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(MAIN_SCENE)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index := SPAWN_KEYS.find(key.keycode)
	if index >= 0:
		spawn(index)
	elif key.keycode == CLEAR_KEY:
		clear_enemies()
	elif key.keycode == HUNT_KEY_PRESS:
		_toggle_hunt()
	elif key.keycode == HEAL_KEY:
		player.health.reset()
	else:
		return
	get_viewport().set_input_as_handled()


## Spawns the entry `index` of SPAWNS at the next enemy spawn points of the room.
func spawn(index: int) -> void:
	var entry: Dictionary = SPAWNS[index]
	var scene: PackedScene = entry["scene"]
	for i in int(entry["count"]):
		var enemy: Enemy = scene.instantiate()
		enemy.setup(player, arena.nav)
		var at := _spawns[_next_spawn % _spawns.size()]
		_next_spawn += 1
		# A crowd stands in a loose cluster, not on one point.
		if int(entry["count"]) > 1:
			at += Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
		enemy.position = at
		add_child(enemy)
		enemy.spawn_in(Tuning.f(SPAWN_MARK_KEY, WaveDirector.TUNING_DEFAULTS[SPAWN_MARK_KEY]))
		_spawned.append(enemy)


## Removes every spawned enemy; the dummies stay.
func clear_enemies() -> void:
	for enemy in _spawned:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_spawned.clear()
	AttackTokens.clear()


## The spawned enemies still standing.
func get_spawned() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy in _spawned:
		if is_instance_valid(enemy) and not enemy.health.is_dead():
			out.append(enemy)
	return out


func get_dummies() -> Array[Dummy]:
	return _dummies


## Totals per module: {module id: {shots, hits, damage, kills}}.
func get_totals() -> Dictionary:
	return _totals


func _hunting() -> bool:
	return Tuning.f(HUNT_KEY, TUNING[HUNT_KEY]) > 0.5


func _toggle_hunt() -> void:
	Tuning.set_value(HUNT_KEY, 0.0 if _hunting() else 1.0)
	_refresh_hunt_button()


func _place_dummies() -> void:
	var from := arena.get_player_spawn()
	var middle := arena.get_view_bounds().get_center()
	var toward := Vector3(middle.x - from.x, 0.0, middle.y - from.z)
	if toward.length() < 0.1:
		toward = Vector3.FORWARD
	toward = toward.normalized()
	var across := Vector3(-toward.z, 0.0, toward.x)
	for i in DUMMY_COUNT:
		var dummy: Dummy = DUMMY_SCENE.instantiate()
		var offset := (float(i) - float(DUMMY_COUNT - 1) / 2.0) * DUMMY_STEP
		dummy.position = from + toward * DUMMY_DISTANCE + across * offset
		add_child(dummy)
		_dummies.append(dummy)


func _on_player_died(_hit: HitInfo) -> void:
	_revive_left = REVIVE_SEC


func _revive() -> void:
	_revive_left = -1.0
	player.teleport(arena.get_player_spawn())
	player.health.reset()
	player.control_enabled = true


func _on_drum_fired(result: Dictionary) -> void:
	var module: StringName = result.get("module", ModuleDb.NONE)
	var outcome: StringName = result.get("outcome", &"")
	var name := String(module) if outcome == Drum.OUT_MODULE else String(outcome)
	_shot = {"module": name, "t": _time, "hits": 0, "damage": 0.0, "targets": {}, "kills": 0}
	_total(name)["shots"] += 1
	_refresh_stats()


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.kind != HitInfo.KIND_DRUM:
		return
	var name := String(hit.tag)
	var row := _total(name)
	row["hits"] += 1
	row["damage"] += hit.amount
	if _counts_for_shot(name):
		_shot["hits"] += 1
		_shot["damage"] += hit.amount
		(_shot["targets"] as Dictionary)[enemy.get_instance_id()] = true
	_refresh_stats()


func _on_enemy_died(_enemy: Actor, hit: HitInfo) -> void:
	if hit == null or hit.kind != HitInfo.KIND_DRUM:
		return
	var name := String(hit.tag)
	_total(name)["kills"] += 1
	if _counts_for_shot(name):
		_shot["kills"] += 1
	_refresh_stats()


func _counts_for_shot(module: String) -> bool:
	return not _shot.is_empty() and _shot["module"] == module and _time - float(_shot["t"]) <= SHOT_WINDOW_SEC


func _total(module: String) -> Dictionary:
	if not _totals.has(module):
		_totals[module] = {"shots": 0, "hits": 0, "damage": 0.0, "kills": 0}
	return _totals[module]


func _title_of(module: String) -> String:
	var def := ModuleDb.get_def(StringName(module))
	if def != null:
		return def.title
	match module:
		"misfire":
			return "осечка"
		"glitch":
			return "сбой"
	return module


func _refresh_stats() -> void:
	if _last_label == null:
		return
	if _shot.is_empty():
		_last_label.text = "Выстрел: F. Попадания и урон модуля — здесь."
	else:
		_last_label.text = "Последний: %s — целей %d, попаданий %d, урон %d, убито %d" % [
			_title_of(_shot["module"]), (_shot["targets"] as Dictionary).size(), _shot["hits"],
			roundi(_shot["damage"]), _shot["kills"],
		]
	var lines: Array[String] = []
	for module: String in _totals:
		var row: Dictionary = _totals[module]
		lines.append("%s: выстрелов %d, попаданий %d, урон %d, убито %d" % [
			_title_of(module), row["shots"], row["hits"], roundi(row["damage"]), row["kills"],
		])
	_totals_label.text = "\n".join(lines)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RangeUi"
	layer.layer = 50
	add_child(layer)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(UiStyle.COLOR_ACCENT))
	# Top left: the drum widget and the psychosis scale take the bottom right,
	# the hero's bars the bottom left.
	panel.offset_left = 12.0
	panel.offset_top = 12.0
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	panel.add_child(box)
	box.add_child(UiStyle.label("ТИР · F6 — назад в забег", UiStyle.FONT_BODY))
	for i in SPAWNS.size():
		var button := Button.new()
		button.text = SPAWNS[i]["title"]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(spawn.bind(i))
		box.add_child(button)
	var clear := Button.new()
	clear.text = "0  Убрать всех"
	clear.focus_mode = Control.FOCUS_NONE
	clear.pressed.connect(clear_enemies)
	box.add_child(clear)
	_hunt_button = Button.new()
	_hunt_button.focus_mode = Control.FOCUS_NONE
	_hunt_button.pressed.connect(_toggle_hunt)
	box.add_child(_hunt_button)
	_refresh_hunt_button()
	var heal := Button.new()
	heal.text = "J  Вылечить героя"
	heal.focus_mode = Control.FOCUS_NONE
	heal.pressed.connect(func() -> void: player.health.reset())
	box.add_child(heal)
	box.add_child(_wrapped("Пресет барабана — F1. Манекены встают сами.", UiStyle.COLOR_TEXT_DIM))
	_last_label = _wrapped("", UiStyle.COLOR_TEXT)
	box.add_child(_last_label)
	_totals_label = _wrapped("", UiStyle.COLOR_TEXT_DIM)
	box.add_child(_totals_label)
	_refresh_stats()


## A small label that wraps inside the panel instead of widening it.
func _wrapped(text: String, color: Color) -> Label:
	var label := UiStyle.label(text, UiStyle.FONT_SMALL, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PANEL_WIDTH - 24.0, 0.0)
	return label


func _refresh_hunt_button() -> void:
	if _hunt_button != null:
		_hunt_button.text = "H  Враги: %s" % ("нападают" if _hunting() else "стоят")

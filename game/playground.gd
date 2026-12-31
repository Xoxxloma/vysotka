## The grey test room: the player, the drum with its widget, the psychosis scale
## and the shot caption, one creep, one brute and one support that come back
## after they die, the lift shaft to throw them into, and the debug HUD (F1) with
## the knobs of the run. No waves, no doors, no run: the drum always has somebody
## to work on (`combat_active` is always true). This is where the fight is tuned.
##   godot --path game res://playground.tscn      (or tools\play.ps1 -Playground)
##
## The knob `playground/enemies_hunt` (1) lets the enemies fight; at 0 they stand
## like dummies. A player who dies stands up again at the entrance after
## REVIVE_SEC with full health; the drum and psychosis stay as they were. The
## F1 panel's restarts (rules §8н.3) start the room anew with a new drum.
extends Node3D

const CAMERA_VIEW := preload("res://core/camera_view.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
## One of each role, on the first enemy spawns of the room in this order.
const ENEMY_SCENES: Array[PackedScene] = [
	preload("res://enemies/creep.tscn"),
	preload("res://enemies/brute.tscn"),
	preload("res://enemies/support.tscn"),
]
## The room: the grey room of the fights, with its lift shaft.
const LAYOUT := &"open"
## A dead enemy comes back at its spawn point after this, under the usual spawn mark.
const RESPAWN_SEC := 2.0
## A dead player stands up again after this.
const REVIVE_SEC := 1.5
const HUNT_KEY := &"playground/enemies_hunt"
const TUNING: Dictionary[StringName, float] = {
	## 1: the enemies chase and attack the player; 0: they stand still.
	HUNT_KEY: 1.0,
}
## The spawn mark is the wave director's: its key and its default live there.
const SPAWN_MARK_KEY := &"wave/spawn_telegraph"

var arena: Arena
var player: Player
var camera_rig: CameraRig
var hud: DebugHud
var overlay: RunOverlay
var drum: DrumController
var effects: ModuleEffects
## The seed of the drum's generator (there is no run to give one).
var drum_seed: int = 0

## Per role: the enemy that stands now (null while it waits to come back).
var _enemies: Array[Enemy] = []
## Per role: seconds until it comes back.
var _respawn_left: Array[float] = []
var _spawns: Array[Vector3] = []
## Seconds until the dead player stands up; negative while he lives.
var _revive_left: float = -1.0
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
	drum_seed = RunState.random_seed()
	drum.setup(RunState.start(drum_seed).rng(RunState.STREAM_DRUM))
	drum.combat_active = true
	overlay.bind_player(player)
	overlay.bind_drum(drum)
	print("playground: drum seed=%d" % drum_seed)

	_spawns = arena.get_enemy_spawns()
	for index in ENEMY_SCENES.size():
		_enemies.append(null)
		_respawn_left.append(0.0)
		_spawn(index)


func _physics_process(delta: float) -> void:
	# As in the run: the drum keys are read while the player acts.
	drum.input_enabled = player.has_control()
	var hunt := Tuning.f(HUNT_KEY, TUNING[HUNT_KEY]) > 0.5
	for index in _enemies.size():
		var enemy := _enemies[index]
		if is_instance_valid(enemy):
			enemy.target = player if hunt else null
			continue
		_respawn_left[index] -= delta
		if _respawn_left[index] <= 0.0:
			_spawn(index)
	if _revive_left >= 0.0:
		_revive_left -= delta
		if _revive_left < 0.0:
			_revive()


## The enemies standing now, one per role; a role that waits to come back is left out.
func get_enemies() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy in _enemies:
		if is_instance_valid(enemy):
			out.append(enemy)
	return out


## The enemy of role `index` (ENEMY_SCENES) appears at its spawn point.
func _spawn(index: int) -> void:
	var enemy: Enemy = ENEMY_SCENES[index].instantiate()
	enemy.setup(player, arena.nav)
	# Placed before add_child, so physics interpolation starts at the spawn point.
	enemy.position = _spawns[index % _spawns.size()]
	add_child(enemy)
	enemy.spawn_in(Tuning.f(SPAWN_MARK_KEY, WaveDirector.TUNING_DEFAULTS[SPAWN_MARK_KEY]))
	enemy.health.died.connect(_on_enemy_died.bind(index), CONNECT_ONE_SHOT)
	_enemies[index] = enemy
	_respawn_left[index] = RESPAWN_SEC


func _on_enemy_died(_hit: HitInfo, index: int) -> void:
	_enemies[index] = null
	_respawn_left[index] = RESPAWN_SEC


func _on_player_died(_hit: HitInfo) -> void:
	_revive_left = REVIVE_SEC


## There is no end here: the player stands up at the entrance with full health.
func _revive() -> void:
	_revive_left = -1.0
	player.teleport(arena.get_player_spawn())
	player.health.reset()
	player.control_enabled = true

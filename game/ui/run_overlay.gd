## Run UI: the in-fight HUD and the end screens. It owns no rules: it listens to
## game events, shows them, and asks the RunDirector for a new run.
##
## Everything is updated by signals (Health.changed, Player.dash_charges_changed,
## RunDirector.room_started, Events.wave_started, Events.casing_changed); nothing is
## polled per frame. The drum widgets inside the HUD read the DrumController
## given to bind_drum().
## The debug HUD (layer 100) stays above this layer.
##
## The overlay keeps running while the tree is paused; the HUD inside it stops
## with the game.
##
## It also starts the sessions of the playtest host (rules, section 9): F2 the
## drum on / off, F3 roulette / revolver, F4 peeking, and the four presets the
## debug HUD asks for through the group GROUP. Each sets the knobs and asks the
## director for a new run with a new seed.
class_name RunOverlay
extends CanvasLayer

## The overlay is in this group: the debug HUD calls apply_session() through it.
const GROUP := &"run_overlay"
## Presets of a session: the values of drum/enabled, drum/mode, drum/peek.
const SESSION_NO_DRUM := &"no_drum"
const SESSION_ROULETTE := &"roulette"
const SESSION_REVOLVER := &"revolver"
const SESSION_REVOLVER_PEEK := &"revolver_peek"
const SESSIONS: Dictionary[StringName, Array] = {
	SESSION_NO_DRUM: [0.0, 0.0, 0.0],
	SESSION_ROULETTE: [1.0, 0.0, 0.0],
	SESSION_REVOLVER: [1.0, 1.0, 0.0],
	SESSION_REVOLVER_PEEK: [1.0, 1.0, 1.0],
}
const ENABLED_KEY := &"drum/enabled"
const MODE_KEY := &"drum/mode"
const PEEK_KEY := &"drum/peek"

var hud: GameHud
var install_screen: InstallScreen
var end_screen: EndScreen

var _director: RunDirector
## The controls are shown from the start of a run until its first wave is dead.
var _hint_pending: bool = true


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = GameHud.new()
	hud.name = "GameHud"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)
	install_screen = InstallScreen.new()
	install_screen.name = "InstallScreen"
	add_child(install_screen)
	end_screen = EndScreen.new()
	end_screen.name = "EndScreen"
	add_child(end_screen)

	Events.wave_started.connect(_on_wave_started)
	Events.room_cleared.connect(_on_room_cleared)
	Events.casing_changed.connect(_on_casing_changed)
	Events.module_resolved.connect(_on_module_resolved)
	add_to_group(GROUP)


## Call once, after the player is in the tree and before the director begins a run.
func bind(director: RunDirector) -> void:
	_director = director
	director.room_started.connect(_on_room_started)
	director.run_ended.connect(_on_run_ended)
	install_screen.bind(director)
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		bind_player(player)


## The drum widget and the psychosis scale show this controller.
func bind_drum(controller: DrumController) -> void:
	hud.bind_drum(controller)
	install_screen.bind_drum(controller)


## Shows this actor's health and dash charges. bind() finds the player by its group;
## call this directly only when there is no `player` group member yet.
func bind_player(player: Node) -> void:
	var health := player.get_node_or_null(^"Health") as Health
	if health != null:
		health.changed.connect(_on_health_changed)
		# Signals do not replay: set the current value once.
		_on_health_changed(health.hp, health.max_hp)
	if player.has_signal(&"dash_charges_changed"):
		player.connect(&"dash_charges_changed", _on_dash_charges_changed)
		_on_dash_charges_changed(
			player.call(&"get_dash_charges"), player.call(&"get_max_dash_charges")
		)


## Sets the three session knobs and starts a new run with a new seed. `preset`
## is one of the SESSION_* names. False for an unknown one.
func apply_session(preset: StringName) -> bool:
	if not SESSIONS.has(preset):
		push_error("RunOverlay: no session preset `%s`" % preset)
		return false
	var values: Array = SESSIONS[preset]
	Tuning.set_value(ENABLED_KEY, values[0])
	Tuning.set_value(MODE_KEY, values[1])
	Tuning.set_value(PEEK_KEY, values[2])
	_new_run()
	return true


## Flips one of the session knobs (0 <-> 1) and starts a new run with a new seed.
func toggle_session_knob(key: StringName) -> void:
	var on := Tuning.base(key, DrumController.TUNING[key]) > 0.5
	Tuning.set_value(key, 0.0 if on else 1.0)
	_new_run()


func _new_run() -> void:
	if _director != null:
		_director.request_restart(true)


## The host's session keys work at any time; the end screen takes the restart
## keys: Enter starts a new run, R the same one again.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"session_drum"):
		get_viewport().set_input_as_handled()
		toggle_session_knob(ENABLED_KEY)
		return
	if event.is_action_pressed(&"session_mode"):
		get_viewport().set_input_as_handled()
		toggle_session_knob(MODE_KEY)
		return
	if event.is_action_pressed(&"session_peek"):
		get_viewport().set_input_as_handled()
		toggle_session_knob(PEEK_KEY)
		return
	if not end_screen.is_open() or _director == null or PauseOverlay.is_menu_open(get_tree()):
		return
	if event.is_action_pressed(&"confirm"):
		get_viewport().set_input_as_handled()
		_director.request_restart(true)
	elif event.is_action_pressed(&"drum_spin"):
		get_viewport().set_input_as_handled()
		_director.request_restart(false)


func _on_health_changed(hp: float, max_hp: float) -> void:
	hud.set_health(hp, max_hp)


func _on_casing_changed(charges: int) -> void:
	hud.set_casing(charges)


func _on_module_resolved(_module_id: StringName, _action: StringName, _chamber: int) -> void:
	_refresh_install_mark()


## The mark on the drum widget: the install of this level is spent.
func _refresh_install_mark() -> void:
	hud.set_install_used(_director != null and _director.is_install_used())


func _on_dash_charges_changed(current: int, maximum: int) -> void:
	hud.set_dash_charges(current, maximum)


func _on_room_started(info: Dictionary) -> void:
	end_screen.close()
	_refresh_install_mark()
	hud.set_room(info.get("level", 1), info.get("room", 1), info.get("rooms", 1), not info.get("fight", true))
	hud.set_controls_hint_visible(_hint_pending)


func _on_wave_started(index: int, total: int) -> void:
	hud.set_wave(index, total)
	if index > 0:
		_drop_hint()


func _on_room_cleared() -> void:
	_drop_hint()


## The first wave is dead: the player has used the controls.
func _drop_hint() -> void:
	_hint_pending = false
	hud.set_controls_hint_visible(false)


func _on_run_ended(summary: Dictionary) -> void:
	_drop_hint()
	end_screen.show_summary(summary)

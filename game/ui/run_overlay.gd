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
class_name RunOverlay
extends CanvasLayer

var hud: GameHud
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
	end_screen = EndScreen.new()
	end_screen.name = "EndScreen"
	add_child(end_screen)

	Events.wave_started.connect(_on_wave_started)
	Events.room_cleared.connect(_on_room_cleared)
	Events.casing_changed.connect(_on_casing_changed)


## Call once, after the player is in the tree and before the director begins a run.
func bind(director: RunDirector) -> void:
	_director = director
	director.room_started.connect(_on_room_started)
	director.run_ended.connect(_on_run_ended)
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		bind_player(player)


## The drum widget and the psychosis scale show this controller.
func bind_drum(controller: DrumController) -> void:
	hud.bind_drum(controller)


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


## The end screen takes the restart keys: Enter starts a new run, R the same one again.
func _unhandled_input(event: InputEvent) -> void:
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


func _on_dash_charges_changed(current: int, maximum: int) -> void:
	hud.set_dash_charges(current, maximum)


func _on_room_started(info: Dictionary) -> void:
	end_screen.close()
	hud.set_room(info.get("level", 1), info.get("room", 1), info.get("rooms", 1))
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

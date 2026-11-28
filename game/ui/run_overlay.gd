## Run UI: the in-fight HUD, the implant choice and the end screens. It owns no
## rules: it listens to game events, shows them, and reports the implant pick to
## the RunDirector.
##
## Everything is updated by signals (Health.changed, Events.ammo_changed,
## Player.dash_charges_changed, RunDirector.floor_started, Events.wave_started,
## Events.hunt_*, and the WaveDirector's own signals once bind_waves() gave it);
## nothing is polled per frame. The debug HUD (layer 100) stays above this layer.
class_name RunOverlay
extends CanvasLayer

## The player picked the implant at `index` of the current offer.
signal implant_chosen(index: int)

const CHOOSE_ACTIONS: Array[StringName] = [&"choose_1", &"choose_2", &"choose_3"]
## The floor every run starts on: the controls are shown there until its first wave is dead.
const FIRST_FLOOR := 50

var hud: GameHud
var choice: ImplantChoice
var end_screen: EndScreen

var _director: RunDirector
var _waves: WaveDirector
## The snitch that is running now and the loudspeaker it runs to; null when none is.
var _runner: Node3D
var _runner_speaker: Node3D


func _ready() -> void:
	layer = 50
	hud = GameHud.new()
	hud.name = "GameHud"
	add_child(hud)
	choice = ImplantChoice.new()
	choice.name = "ImplantChoice"
	add_child(choice)
	end_screen = EndScreen.new()
	end_screen.name = "EndScreen"
	add_child(end_screen)

	choice.chosen.connect(_on_choice_chosen)
	Events.wave_started.connect(_on_wave_started)
	Events.ammo_changed.connect(_on_ammo_changed)
	Events.player_dry_fired.connect(_on_player_dry_fired)
	Events.room_cleared.connect(_on_room_cleared)
	Events.hunt_level_changed.connect(_on_hunt_level_changed)
	Events.hunt_call_started.connect(_on_hunt_call_started)
	Events.hunt_call_interrupted.connect(_on_hunt_call_ended)
	Events.hunt_reinforcements_called.connect(_on_hunt_reinforcements_called)
	Events.hunt_stopped.connect(_on_hunt_stopped)
	Events.hunt_runner_started.connect(_on_hunt_runner_started)
	Events.enemy_died.connect(_on_enemy_died)


## Call once, after the player is in the tree and before the director begins a run.
func bind(director: RunDirector) -> void:
	_director = director
	director.floor_started.connect(_on_floor_started)
	director.offer_ready.connect(_on_offer_ready)
	director.implant_taken.connect(_on_implant_taken)
	director.run_ended.connect(_on_run_ended)
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		bind_player(player)


## Gives the HUD the floor in progress: the cleared halls of a floor of garrisons,
## and the arrow towards the nearest enemy when none is in the frame. Without
## this call the HUD shows waves only. `player` defaults to the `player` group member.
func bind_waves(waves: WaveDirector, player: Node3D = null) -> void:
	_waves = waves
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Node3D
	hud.get_enemy_pointer().bind(waves, player)
	waves.started.connect(_on_waves_started)
	waves.garrison_cleared.connect(_on_garrison_cleared)
	waves.cleared.connect(_on_waves_cleared)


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


func _unhandled_input(event: InputEvent) -> void:
	if not choice.is_open():
		return
	for index in CHOOSE_ACTIONS.size():
		if event.is_action_pressed(CHOOSE_ACTIONS[index]):
			if choice.choose_by_key(index):
				get_viewport().set_input_as_handled()
			return


func _on_choice_chosen(index: int) -> void:
	implant_chosen.emit(index)
	if _director != null:
		_director.choose_index(index)


func _on_health_changed(hp: float, max_hp: float) -> void:
	hud.set_health(hp, max_hp)


func _on_ammo_changed(current: int, maximum: int) -> void:
	hud.set_ammo(current, maximum)


func _on_dash_charges_changed(current: int, maximum: int) -> void:
	hud.set_dash_charges(current, maximum)


func _on_floor_started(plan: FloorPlan) -> void:
	choice.close()
	end_screen.close()
	# hunt_stopped comes from the HuntDirector; a new floor starts clean either way.
	_clear_hunt()
	hud.get_enemy_pointer().set_active(false)
	hud.set_floor(plan.number, plan.is_boss)
	hud.set_controls_hint_visible(plan.number == FIRST_FLOOR)


func _on_wave_started(index: int, total: int) -> void:
	hud.set_wave(index, total)
	if index > 0:
		# The first wave is dead: the player has used the controls.
		hud.set_controls_hint_visible(false)


func _on_room_cleared() -> void:
	hud.set_controls_hint_visible(false)


## The wave director has placed the floor: its garrisons are known from here on.
func _on_waves_started() -> void:
	_show_halls()
	hud.get_enemy_pointer().set_active(true)


func _on_garrison_cleared(_index: int) -> void:
	_show_halls()


func _on_waves_cleared() -> void:
	hud.get_enemy_pointer().set_active(false)


func _show_halls() -> void:
	hud.set_halls(_waves.garrisons_cleared(), _waves.garrison_count())


func _on_player_dry_fired() -> void:
	hud.show_ammo_empty()


func _on_offer_ready(implants: Array[ImplantDef]) -> void:
	choice.show_offer(implants)


func _on_implant_taken(_implant: ImplantDef) -> void:
	choice.close()


func _on_hunt_level_changed(level: float) -> void:
	hud.set_hunt_level(level)


func _on_hunt_call_started(speaker: Node3D, duration_sec: float) -> void:
	# The snitch has reached its loudspeaker: from here on the call is the news.
	if _runner != null and speaker == _runner_speaker:
		_end_runner()
	hud.start_hunt_call(speaker, duration_sec)


## A snitch set off to a loudspeaker; it reports again each time it picks the next one.
func _on_hunt_runner_started(runner: Node3D, speaker: Node3D) -> void:
	_runner = runner
	_runner_speaker = speaker
	hud.start_hunt_runner(runner)


func _on_enemy_died(enemy: Node3D, _hit: HitInfo) -> void:
	if _runner != null and enemy == _runner:
		_end_runner()


func _end_runner() -> void:
	_runner = null
	_runner_speaker = null
	hud.end_hunt_runner()


func _clear_hunt() -> void:
	_runner = null
	_runner_speaker = null
	hud.clear_hunt()


func _on_hunt_call_ended(_speaker: Node3D) -> void:
	hud.end_hunt_call()


func _on_hunt_reinforcements_called(_speaker: Node3D, _count: int) -> void:
	hud.end_hunt_call()


func _on_hunt_stopped() -> void:
	_clear_hunt()


func _on_run_ended(summary: Dictionary) -> void:
	choice.close()
	hud.set_controls_hint_visible(false)
	_clear_hunt()
	hud.get_enemy_pointer().set_active(false)
	end_screen.show_summary(summary)

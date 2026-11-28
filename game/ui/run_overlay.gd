## Run UI: the in-fight HUD, the implant choice and the end screens. It owns no
## rules: it listens to game events, shows them, and reports the implant pick to
## the RunDirector.
##
## Everything is updated by signals (Health.changed, Events.ammo_changed,
## Player.dash_charges_changed, RunDirector.floor_started, Events.wave_started);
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
	hud.set_floor(plan.number, plan.is_boss)
	hud.set_controls_hint_visible(plan.number == FIRST_FLOOR)


func _on_wave_started(index: int, total: int) -> void:
	hud.set_wave(index, total)
	if index > 0:
		# The first wave is dead: the player has used the controls.
		hud.set_controls_hint_visible(false)


func _on_room_cleared() -> void:
	hud.set_controls_hint_visible(false)


func _on_player_dry_fired() -> void:
	hud.show_ammo_empty()


func _on_offer_ready(implants: Array[ImplantDef]) -> void:
	choice.show_offer(implants)


func _on_implant_taken(_implant: ImplantDef) -> void:
	choice.close()


func _on_run_ended(summary: Dictionary) -> void:
	choice.close()
	hud.set_controls_hint_visible(false)
	end_screen.show_summary(summary)

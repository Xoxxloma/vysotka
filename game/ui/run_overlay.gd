## Run UI: the in-fight HUD, the implant choice and the end screens. It owns no
## rules: it listens to game events, shows them, and reports the implant pick to
## the RunDirector.
##
## Everything is updated by signals (Health.changed, Events.ammo_changed,
## Player.dash_charges_changed, RunDirector.floor_started, Events.wave_started,
## Events.hunt_*, and the WaveDirector's own signals once bind_waves() gave it);
## nothing is polled per frame. The debug HUD (layer 100) stays above this layer.
##
## The overlay itself keeps running while the tree is paused, so an implant can
## be chosen in the middle of a floor (RunDirector pauses the tree for that);
## the HUD inside it stops with the game.
##
## On a floor the player leaves instead of clearing (a level) it also follows
## the exits: bind_exits() gives the exit line its state, bind_arena() gives the
## plan its floor, and Events.exit_*, carrier_died, implant_case_* and
## house_said drive the arrows, the carriers line and the line of the house.
class_name RunOverlay
extends CanvasLayer

## The player picked the implant at `index` of the current offer.
signal implant_chosen(index: int)

const CHOOSE_ACTIONS: Array[StringName] = [&"choose_1", &"choose_2", &"choose_3"]
## The floor every run starts on: the controls are shown there until its first wave is dead.
const FIRST_FLOOR := 50
const PLAN_HEADING := "ПЛАН ЭВАКУАЦИИ · ЭТАЖ %d"

var hud: GameHud
var choice: ImplantChoice
var end_screen: EndScreen

var _director: RunDirector
var _waves: WaveDirector
## The snitch that is running now and the loudspeaker it runs to; null when none is.
var _runner: Node3D
var _runner_speaker: Node3D
## The floor in progress is a level: it has exits and nobody has to be killed.
var _level_floor: bool = false
var _has_arena: bool = false
## Carriers of this floor that are dead.
var _carriers_dead: int = 0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = GameHud.new()
	hud.name = "GameHud"
	# Countdowns and arrows are part of the game: they stand still with it.
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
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
	Events.exit_lift_called.connect(_on_exit_lift_called)
	Events.exit_lift_opened.connect(_on_exit_lift_opened)
	Events.exit_lift_left.connect(_on_exit_lift_left)
	Events.exit_cargo_changed.connect(_on_exit_cargo_changed)
	Events.exit_taken.connect(_on_exit_taken)
	Events.carrier_died.connect(_on_carrier_died)
	Events.implant_case_dropped.connect(_on_implant_case_dropped)
	Events.implant_case_taken.connect(_on_implant_case_taken)
	Events.house_said.connect(_on_house_said)
	Events.player_hit.connect(_on_fight_started)
	Events.enemy_hit.connect(_on_fight_started)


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
	waves.garrison_woken.connect(_on_garrison_woken)
	waves.cleared.connect(_on_waves_cleared)


## Gives the exit line the state of the lift and the hole. Without this call
## the line is never shown.
func bind_exits(exits: ExitDirector) -> void:
	hud.get_exit_meter().bind(exits)


## Gives the evacuation plan the floor it draws. Without this call there is no
## plan. `player` defaults to the `player` group member.
func bind_arena(arena: Arena, player: Node3D = null) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Node3D
	hud.get_plan().bind(arena, player)
	_has_arena = arena != null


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
	# Under the pause menu nothing is chosen: a pick would let the game run behind it.
	if not choice.is_open() or PauseOverlay.is_menu_open(get_tree()):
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
	_level_floor = plan.is_level()
	_carriers_dead = 0
	hud.set_carriers(0, 0)
	hud.point_at_lift(null)
	hud.point_at_case(null)
	hud.get_house_line().clear()
	hud.get_exit_meter().set_active(true)
	hud.get_enemy_pointer().awake_only = _level_floor
	hud.set_plan_hint(_level_floor and _has_arena)
	if _has_arena:
		# The arena is already built for this floor when the director announces it.
		hud.get_plan().show_floor(PLAN_HEADING % plan.number)
	# A level is rebuilt under the player with no screen in between: a short fade covers the seam.
	hud.get_splash().show_floor(plan.number, plan.title, _level_floor)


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
	# The director marks the carriers right after the floor is placed.
	_refresh_carriers.call_deferred()
	# A floor that begins in a fight (a fall into a room that is awake).
	for index in _waves.garrison_count():
		if _waves.is_garrison_awake(index):
			hud.get_splash().hurry()


func _on_garrison_cleared(_index: int) -> void:
	_show_halls()


func _on_garrison_woken(_index: int) -> void:
	hud.get_splash().hurry()


## The first blow either way: the name of the floor gets out of the way.
func _on_fight_started(_a: Variant = null, _b: Variant = null) -> void:
	hud.get_splash().hurry()


func _on_waves_cleared() -> void:
	hud.get_enemy_pointer().set_active(false)


## The halls line belongs to a floor that is cleared; a level shows its exit instead.
func _show_halls() -> void:
	if _level_floor:
		hud.set_halls(0, 0)
	else:
		hud.set_halls(_waves.garrisons_cleared(), _waves.garrison_count())


func _refresh_carriers() -> void:
	var alive := 0
	for node in get_tree().get_nodes_in_group(EvacPlan.CARRIER_GROUP):
		if EvacPlan.is_alive(node):
			alive += 1
	hud.set_carriers(_carriers_dead, _carriers_dead + alive)


func _on_carrier_died(_enemy: Node3D, _at: Vector3) -> void:
	_carriers_dead += 1
	_refresh_carriers()


func _on_exit_lift_called(lift: Node3D, _wait_sec: float) -> void:
	hud.get_exit_meter().note_lift_called()
	hud.point_at_lift(lift)
	# Whoever found the lift has used the controls.
	hud.set_controls_hint_visible(false)


## The doors opened: after a wait, or at once when the house sent the lift itself.
func _on_exit_lift_opened(lift: Node3D, _cargo_count: int) -> void:
	hud.get_exit_meter().note_lift_called()
	hud.point_at_lift(lift)


func _on_exit_lift_left(_lift: Node3D) -> void:
	hud.get_exit_meter().note_lift_left()
	hud.point_at_lift(null)


func _on_exit_cargo_changed(count: int) -> void:
	hud.get_exit_meter().set_cargo(count)


func _on_exit_taken(_kind: StringName) -> void:
	hud.point_at_lift(null)
	hud.point_at_case(null)


func _on_implant_case_dropped(case: Node3D) -> void:
	hud.point_at_case(case)


## The arrow moves on to a case that still lies on the floor, if there is one.
func _on_implant_case_taken(case: Node3D) -> void:
	var other: Node3D = null
	for node in get_tree().get_nodes_in_group(ImplantCase.GROUP):
		var candidate := node as Node3D
		if candidate != null and candidate != case and not candidate.is_queued_for_deletion():
			other = candidate
	hud.point_at_case(other)


func _on_house_said(text: String) -> void:
	hud.say(text)


func _on_player_dry_fired() -> void:
	hud.show_ammo_empty()


func _on_offer_ready(implants: Array[ImplantDef]) -> void:
	# A choice in the middle of a floor: the director has frozen the tree for it.
	var from_case := _director != null and _director.has_method(&"offer_note") and get_tree().paused
	var note: String = _director.call(&"offer_note") if from_case else ""
	choice.show_offer(implants, from_case, note)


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
	if _level_floor:
		# No wave ends on a level: the first kill shows the controls are known.
		hud.set_controls_hint_visible(false)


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
	hud.get_exit_meter().set_active(false)
	hud.point_at_lift(null)
	hud.point_at_case(null)
	hud.get_house_line().clear()
	hud.get_splash().clear()
	hud.get_plan().clear()
	end_screen.show_summary(summary)

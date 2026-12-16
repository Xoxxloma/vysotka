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
## director for a new run with a new seed; the new run opens with the big
## caption "СЕССИЯ: НАГАН" for two seconds. session_text() is the line of the
## host: label, session and how long it has been going.
class_name RunOverlay
extends CanvasLayer

## The session is about to change (the knobs are not set yet): the run log
## closes the run that is going on.
signal session_switching

## The overlay is in this group: the debug HUD calls apply_session() and
## start_new_run() through it.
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
## The drum preset (rules §3а, DrumPresets); -1: the old sessions above.
const PRESET_KEY := &"drum/preset"
## The knobs of a session: chosen by a button or a key, never by the settings file.
const SESSION_KEYS: Array[StringName] = [ENABLED_KEY, MODE_KEY, PEEK_KEY, PRESET_KEY]
const SESSION_NAMES: Dictionary[StringName, String] = {
	SESSION_NO_DRUM: "Без барабана",
	SESSION_ROULETTE: "Рулетка",
	SESSION_REVOLVER: "Наган",
	SESSION_REVOLVER_PEEK: "Наган + подсматривание",
}
const SESSION_SHORT_NAMES: Dictionary[StringName, String] = {
	SESSION_NO_DRUM: "Без барабана",
	SESSION_ROULETTE: "Рулетка",
	SESSION_REVOLVER: "Наган",
	SESSION_REVOLVER_PEEK: "Наган + подсм.",
}
const SESSION_CAPTION := "СЕССИЯ: %s"
const SESSION_CAPTION_SEC := 2.0
const SESSION_LINE := "%s · %s · %s"
const NO_LABEL := "без метки"
## Frames the end screen ignores gamepad buttons after it opens (about 0.6 s).
const END_PAD_DELAY_FRAMES := 36
## Rules §8г.22 (task 12): a death's end screen opens this long after it (the
## knob's default), so the hero's death is seen; the input waits with it.
const DEATH_DELAY_KEY := &"ui/death_screen_delay"
const DEATH_DELAY := 1.2
## The controls hint stays on the screen through this many rooms of a run.
const HINT_ROOMS := 2
## Rules §8б.7, §8б.9: the heading of the augmentations' cards and their «В ЛОМ».
const AUGMENT_TITLE := &"OVERLAY_AUGMENT_TITLE"
const AUGMENT_SCRAP_TEXT := &"OVERLAY_AUGMENT_SCRAP"
## Rules §8щ (task 21, idea 11): a boss's trophies - their title, their cards' notes.
const TROPHY_TITLE := &"OVERLAY_TROPHY_TITLE"
const TROPHY_NOTE := &"CARD_TROPHY_PASSIVE"
## Rules §8б.13: the heading of the upgrades' cards.
const UPGRADE_TITLE := &"OVERLAY_UPGRADE_TITLE"
## Rules §8л («Переброс»): the reroll under the upgrades' cards, the run's left in it.
const REROLL_TEXT := &"OVERLAY_REROLL"
## Rules §8л.13 («Перемена»), §8м.3 («Перестановка»): the hint in a rest room,
## over the bottom's bars - the one open, or both (E asks which).
## Rules §8н.13, §8н.15б: keys of the strings table, the key of the device in them.
const SWAP_HINT := &"HINT_REST_SWAP"
const REORDER_HINT := &"HINT_REST_REORDER"
const REST_BOTH_HINT := &"HINT_REST_BOTH"
const REST_HINT_BOTTOM := 130.0

## The caption of a session switch for the run that the switch starts: the
## scene is reloaded in between. Empty when there is none.
static var pending_session_caption: String = ""
## The session knobs are being set by a button: their changes are no switch of their own.
var _setting_session: bool = false
## Engine milliseconds when the session began: the last switch, or the start
## of the game.
static var session_started_msec: int = 0

var hud: GameHud
## Rules §8ям.3 (task 31): the decree's plate and its mark by the wave counter
## (res://ui/decree_hud.gd, on the HUD; made by bind()).
var decree_hud: Control
## Task 48.6: the note's window (NoteReader).
var note_reader: CanvasLayer
const DECREE_HUD := preload("res://ui/decree_hud.gd")
## Task 48.6: a note picked up read at once (its window).
const NOTE_READER := preload("res://ui/note_reader.gd")
var install_screen: InstallScreen
## Task 6 (rules §8а.11): the install screen of a module of the tier.
var module_choice: ModuleChoiceScreen
## Task 6 (rules §8а.14а): the screen before the climb.
var before_climb: BeforeClimbScreen
## Task 8 (rules §8б.13, §8б.21): the screen of cards - the upgrades' choice here.
var cards: CardChoiceScreen
## Task 8 (rules §8б.9, §8б.17): the chamber on the drum's circle for an
## augmentation chosen on its card, or for the module bought before the climb.
var chambers: ChamberChoiceScreen
var _drum_controller: DrumController
## A choice's screen is up (the cards or the circle): the world's words hidden.
var _choosing: bool = false
## The words of the world hidden for it, to be shown again.
var _muted: Array[Node3D] = []
var end_screen: EndScreen
## Rules §8и.3: the panel of a talk in the basement.
var talk_panel: TalkPanel
var ally_menu: AllyMenu
## Rules §8л.5 (task 17): the screen of permanent purchases of the one of the three
## the hero talks to - over the talk's panel, the game paused under it.
var perk_shop: PerkShopScreen
## Rules §8л.12: a task of the teacher's done - its banner for 2 s.
var task_banner: TaskBanner
## Rules §8л.13 («Перемена»): in a rest room the upgrades taken, one to swap.
var swap_screen: UpgradeSwapScreen
## Rules §8м.3 («Перестановка», task 18): the drum's circle, two chambers swapped.
var reorder: ChamberReorderScreen
## §8м.3: with «Перемена» and «Перестановка» both open, which of the two.
var rest_choice: RestChoiceScreen
var event_choice: EventChoiceScreen
## The rest room's hint while «Перемена» or «Перестановка» is open
## (director.swap_open(), director.reorder_open()).
var _rest_hint: Label
## A screen of the purchases or of the rest is up: what lies under it - the HUD
## (the room's line «Убежище», the shot's caption «КАМОРА ВСКРЫТА»), the talk's
## panel, the task's banner - is not seen through it (the lead, task 18).
var _covered: bool = false
## The last device touched was a gamepad: the hint names its button.
var _gamepad: bool = false

var _director: RunDirector
## Task 50: the controls hint taken off under the choice of cards (_refresh_cover).
var _hint_under_cards: bool = false
## Rooms of this run entered so far: the controls are shown in the first
## HINT_ROOMS of them, whole (D-037: the author never found the grab when the
## hint went away with the first wave).
var _rooms_entered: int = 0
## The player's grab: its readiness goes to the HUD (with `grab/cooldown` on).
var _grab: Grab
## Process frame the end screen opened on.
var _end_opened_frame: int = 0
## The run's ends asked and the one whose screen opened (a newer end or a new
## room drops a screen still waiting).
var _end_ticket: int = 0
var _end_shown_ticket: int = 0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	Tuning.f(DEATH_DELAY_KEY, DEATH_DELAY)
	Tuning.value_changed.connect(_on_tuning_changed)
	var cursed := CursedFlash.new()
	cursed.name = "CursedFlash"
	add_child(cursed)
	hud = GameHud.new()
	hud.name = "GameHud"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)
	install_screen = InstallScreen.new()
	install_screen.name = "InstallScreen"
	add_child(install_screen)
	module_choice = ModuleChoiceScreen.new()
	add_child(module_choice)
	before_climb = BeforeClimbScreen.new()
	add_child(before_climb)
	cards = CardChoiceScreen.new()
	cards.name = "CardChoiceScreen"
	add_child(cards)
	cards.chosen.connect(_on_card_chosen)
	cards.extra_chosen.connect(_on_card_extra)
	cards.left.connect(func() -> void:
		if _director != null:
			_director.leave_augments())
	chambers = ChamberChoiceScreen.new()
	chambers.name = "ChamberChoiceScreen"
	add_child(chambers)
	chambers.chosen.connect(_on_chamber_chosen)
	chambers.back.connect(_on_chamber_back)
	end_screen = EndScreen.new()
	end_screen.name = "EndScreen"
	add_child(end_screen)
	# Rules §8и.3 (task 15): the panel of a talk in the basement.
	# Task 27 §2: the menu of the one of the three in reach (over the talk's window's place).
	ally_menu = AllyMenu.new()
	ally_menu.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ally_menu)
	talk_panel = TalkPanel.new()
	talk_panel.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(talk_panel)
	# The lead (the integration look): the bottom HUD hidden while the window is open in a room.
	talk_panel.visibility_changed.connect(func() -> void: hud.set_talk_open(talk_panel.visible))
	# Rules §8л.5 (task 17): over the talk's panel.
	perk_shop = PerkShopScreen.new()
	perk_shop.name = "PerkShopScreen"
	add_child(perk_shop)
	perk_shop.buy_asked.connect(_on_perk_buy_asked)
	perk_shop.reset_confirmed.connect(_on_perk_reset)
	perk_shop.archive_read.connect(_on_archive_read)
	Events.meta_changed.connect(_on_meta_changed)
	task_banner = TaskBanner.new()
	add_child(task_banner)
	Events.teacher_task_done.connect(_on_teacher_task_done)
	# Rules §8л.13, §8м.3: «Перемена» and «Перестановка» - the hint at the
	# bottom, their screens over the room.
	_rest_hint = UiStyle.chip(Strings.hint(SWAP_HINT, false), Palette.ALLY, UiStyle.FONT_BODY)
	_rest_hint.name = "RestHint"
	_rest_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rest_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rest_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_rest_hint.offset_bottom = -REST_HINT_BOTTOM
	_rest_hint.visible = false
	add_child(_rest_hint)
	swap_screen = UpgradeSwapScreen.new()
	add_child(swap_screen)
	swap_screen.chosen.connect(_on_swap_chosen)
	reorder = ChamberReorderScreen.new()
	add_child(reorder)
	reorder.closed.connect(_on_reorder_closed)
	rest_choice = RestChoiceScreen.new()
	add_child(rest_choice)
	rest_choice.chosen.connect(_on_rest_chosen)
	# Rules §8ш.2 (task 21): a resident's deals.
	event_choice = EventChoiceScreen.new()
	add_child(event_choice)

	Events.wave_started.connect(_on_wave_started)
	Events.casing_changed.connect(_on_casing_changed)
	Events.module_resolved.connect(_on_module_resolved)
	Events.module_picked.connect(_on_module_picked)
	add_to_group(GROUP)
	if not pending_session_caption.is_empty():
		hud.shot_caption.show_caption(pending_session_caption, &"info", SESSION_CAPTION_SEC)
		pending_session_caption = ""


## Call once, after the player is in the tree and before the director begins a run.
func bind(director: RunDirector) -> void:
	_director = director
	director.room_started.connect(_on_room_started)
	director.run_ended.connect(_on_run_ended)
	install_screen.bind(director)
	module_choice.bind(director)
	before_climb.bind(director)
	director.upgrade_offered.connect(_on_upgrade_offered)
	director.event_offered.connect(_on_event_offered)
	director.reorder_offered.connect(func() -> void: open_reorder())
	event_choice.chosen.connect(func(id: StringName) -> void:
		if is_instance_valid(_director):
			_director.choose_event(id))
	director.augment_offered.connect(_on_augment_offered)
	director.chamber_offered.connect(_on_chamber_offered)
	director.state_changed.connect(_on_director_state_changed)
	director.talk_changed.connect(_on_talk_changed)
	director.bark_changed.connect(_on_bark_changed)
	director.ally_screen_asked.connect(open_ally_screen)
	director.doors_opened.connect(_on_doors_opened)
	# Rules §8ц.8: the house's summary on its own plate.
	if director.has_signal(&"house_plate"):
		director.connect(&"house_plate", hud.show_house)
	# Rules §8ям.3 (task 31): the decree's plate as it begins, its mark while the fight lasts.
	if decree_hud == null:
		decree_hud = DECREE_HUD.new()
		hud.add_child(decree_hud)
	director.decree_started.connect(decree_hud.begin)
	director.decree_ended.connect(func(_id: StringName) -> void: decree_hud.end())
	# Task 48.6 (the author: «если находишь записку — её можно сразу читать»).
	if note_reader == null:
		note_reader = NOTE_READER.new()
		add_child(note_reader)
	director.note_picked.connect(note_reader.open)
	# §8яу.28: «Модернизация» - a taken card a rarity up on «Перемена»'s list (after the choice shuts).
	director.swap_offered.connect(func() -> void: open_swap.call_deferred())  # Task 67.2: the moonshiner's swap
	director.refine_due.connect(func() -> void: swap_screen.call_deferred(&"open_refine", director.refine_choices()))
	swap_screen.refined.connect(func(id: StringName) -> void: director.refine_upgrade(id))
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		bind_player(player)


## The drum widget and the psychosis scale show this controller.
func bind_drum(controller: DrumController) -> void:
	_drum_controller = controller
	hud.bind_drum(controller)
	install_screen.bind_drum(controller)
	module_choice.bind_drum(controller)


## Shows this actor's health and dash charges. bind() finds the player by its group;
## call this directly only when there is no `player` group member yet.
func bind_player(player: Node) -> void:
	var health := player.get_node_or_null(^"Health") as Health
	if health != null:
		health.changed.connect(_on_health_changed)
		# Signals do not replay: set the current value once.
		_on_health_changed(health.hp, health.max_hp)
		# §8м.2: the armour as it stands (Events.armor_changed tells the rest).
		hud.set_armor(health.armor, health.max_armor)
	if player.has_signal(&"dash_charges_changed"):
		player.connect(&"dash_charges_changed", _on_dash_charges_changed)
		_on_dash_charges_changed(
			player.call(&"get_dash_charges"), player.call(&"get_max_dash_charges")
		)
	# Rules §8як.8: the dial's charging dash arc fills with the recharge.
	if player.has_method(&"dash_recharge_share"):
		hud.dash_recharge = Callable(player, &"dash_recharge_share")
	_grab = player.get_node_or_null(^"WeaponMount/Grab") as Grab


func _process(_delta: float) -> void:
	# Task 27 §2: the shelter gone under an entry line (a run begun, a scene
	# changed) - its subtitle with it.
	if talk_panel.is_bark():
		var talk := _director.basement_talk() if _director != null else null
		if talk == null or not talk.barking():
			talk_panel.close()
	var choosing := cards.is_open() or chambers.is_open()
	if choosing != _choosing:
		_mute_world(choosing)
	_refresh_rest_hint()
	if _rest_hint.visible and Input.is_action_just_pressed(&"interact"):
		# Rules §8л.13, §8м.3: E in a rest room - «Перемена»'s list, the drum's
		# circle, or which of the two. Read as the pickups and the talk read it
		# (the action, not an event: a held key, the bot's press).
		open_rest()
	_refresh_cover()
	if is_instance_valid(_grab):
		# No grab (rules §8в.1, `grab/enabled` 0): no row of its readiness.
		var shown := Tuning.f(&"grab/cooldown", Grab.TUNING[&"grab/cooldown"]) > 0.0 and _grab.is_on()
		hud.set_grab_readiness(_grab.readiness(), shown)


## Sets the three session knobs and starts a new run with a new seed. `preset`
## is one of the SESSION_* names. False for an unknown one.
func apply_session(preset: StringName) -> bool:
	if not SESSIONS.has(preset):
		push_error("RunOverlay: no session preset `%s`" % preset)
		return false
	var values: Array = SESSIONS[preset]
	session_switching.emit()
	_setting_session = true
	Tuning.set_value(ENABLED_KEY, values[0])
	Tuning.set_value(MODE_KEY, values[1])
	Tuning.set_value(PEEK_KEY, values[2])
	# The old sessions are the drum as it was.
	Tuning.set_value(PRESET_KEY, float(DrumPresets.LEGACY))
	_setting_session = false
	_session_switched()
	return true


## Rules §3а: the drum preset `preset` (DrumPresets) and a new run with a new seed.
func apply_preset(preset: int) -> bool:
	if preset < DrumPresets.FIRST or preset > DrumPresets.LAST:
		push_error("RunOverlay: no drum preset %d" % preset)
		return false
	session_switching.emit()
	_setting_session = true
	Tuning.set_value(ENABLED_KEY, 1.0)
	Tuning.set_value(PRESET_KEY, float(preset))
	_setting_session = false
	_session_switched()
	return true


## Flips one of the session knobs (0 <-> 1) and starts a new run with a new seed.
func toggle_session_knob(key: StringName) -> void:
	var on := Tuning.base(key, DrumController.TUNING[key]) > 0.5
	session_switching.emit()
	_setting_session = true
	Tuning.set_value(key, 0.0 if on else 1.0)
	Tuning.set_value(PRESET_KEY, float(DrumPresets.LEGACY))
	_setting_session = false
	_session_switched()


## A new run with a new seed in the same session ("Сбросить" of the debug HUD).
func start_new_run() -> void:
	if _director != null:
		_director.request_restart(true)


## The session the knobs make now: one of the SESSION_* names. Peeking means
## nothing in the roulette, so roulette with peeking is the roulette.
static func current_session() -> StringName:
	if Tuning.base(ENABLED_KEY, DrumController.TUNING[ENABLED_KEY]) < 0.5:
		return SESSION_NO_DRUM
	if Tuning.base(MODE_KEY, DrumController.TUNING[MODE_KEY]) < 0.5:
		return SESSION_ROULETTE
	if Tuning.base(PEEK_KEY, DrumController.TUNING[PEEK_KEY]) > 0.5:
		return SESSION_REVOLVER_PEEK
	return SESSION_REVOLVER


## The name of the session now: the drum preset ("Шаг 1"), or for the drum as it
## was "Наган + подсматривание", short "Наган + подсм.".
static func session_name(short: bool = false) -> String:
	var preset := DrumPresets.of(Tuning.base(PRESET_KEY, DrumController.TUNING[PRESET_KEY]))
	if preset != DrumPresets.LEGACY:
		return DrumPresets.title(preset)
	return (SESSION_SHORT_NAMES if short else SESSION_NAMES)[current_session()]


## The line of the playtest host: "P3-1203 · Наган + подсм. · 12:31", the time
## being wall-clock time since the session began (the last switch, or the start
## of the game).
static func session_text() -> String:
	var label := RunLog.player_label if not RunLog.player_label.is_empty() else NO_LABEL
	var seconds := (Time.get_ticks_msec() - session_started_msec) / 1000.0
	return SESSION_LINE % [label, session_name(true), UiStyle.clock_text(seconds)]


## The knobs are set: the session clock starts over, the next run opens with
## the caption of the session.
func _session_switched() -> void:
	session_started_msec = Time.get_ticks_msec()
	var caption := SESSION_CAPTION % session_name().to_upper()
	if _director != null:
		# The scene is reloaded: the overlay of the new run shows it.
		pending_session_caption = caption
		_director.request_restart(true)
	else:
		hud.shot_caption.show_caption(caption, &"info", SESSION_CAPTION_SEC)


## Rules §3а: a new drum preset, set anywhere (the F1 panel's row, a preset of
## values), starts a new run.
func _on_tuning_changed(key: StringName, _value: float) -> void:
	# An overlay of a scene on its way out (reloaded, or a test cleaning up) starts nothing.
	if key == PRESET_KEY and not _setting_session and not _leaving():
		session_switching.emit()
		_session_switched()


## True when this overlay or a node above it is queued for deletion.
func _leaving() -> bool:
	var node: Node = self
	while node != null:
		if node.is_queued_for_deletion():
			return true
		node = node.get_parent()
	return not is_inside_tree()


## The last device touched: the hint names its keys or buttons.
func _input(event: InputEvent) -> void:
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE:
		hud.set_gamepad(device == GameHud.DEVICE_GAMEPAD)
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		if talk_panel.is_shown() and _director != null:
			# The key in the purchase's line: the device's.
			_on_talk_changed.call_deferred(_director.talking_ally())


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
	# A on the gamepad is also the dash: a player still mashing it as the run ends
	# would skip the summary. Gamepad buttons wait a moment; keys act at once.
	if event is InputEventJoypadButton and Engine.get_process_frames() - _end_opened_frame < END_PAD_DELAY_FRAMES:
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
	_refresh_carried()


## The mark on the drum widget: the install of this level is spent.
func _refresh_install_mark() -> void:
	hud.set_install_used(_director != null and _director.is_install_used())


func _on_dash_charges_changed(current: int, maximum: int) -> void:
	hud.set_dash_charges(current, maximum)


func _on_room_started(info: Dictionary) -> void:
	# A new room: an end screen still waiting to open does not.
	_end_ticket += 1
	end_screen.close()
	_refresh_install_mark()
	# Rules §8с.8 (task 21): a tier's name where it has one (a tier's rooms only:
	# run/structure 0 has a level 2 of its own); the stairs between the tiers
	# their name alone - «Ярус 2 · Цеха · лестница».
	# A rest's caption ends with its room (the lead, the roof's frames): the
	# stairs' «ОТДЫХ: ...» is not carried over the door.
	if _left_rest and hud.shot_caption.shown_kind() == RunDirector.CAPTION_KIND:
		hud.shot_caption.clear()
	_left_rest = not info.get("fight", true)
	var tier_name := Tiers.name_of(info.get("level", 1)) if info.has("type") else ""
	# Rules §8ф (task 21): the roof and its stairs by their names alone.
	if info.has("type") and Tiers.is_roof(info.get("level", 0)):
		hud.set_place(tr(ROOF_STAIRS_KEY) if info["type"] == Tiers.STAIRWAY else tier_name)
		_refresh_carried()
		return
	if info.get("type", &"") == Tiers.STAIRWAY:
		hud.set_place(tr(STAIRS_KEY) % [info.get("level", 2), tier_name])
		_refresh_carried()
		return
	# Task 49.P3: the stash between the tiers by its name alone - «Схрон».
	if info.get("type", &"") == Tiers.STASH:
		hud.set_place(tr(StashRoom.NAME_KEY))
		_refresh_carried()
		return
	# Rules §8яе.1: the Host's arena by its name - «Студия» (its copies' waves after it).
	if info.get("type", &"") == Host.ROLE:
		hud.set_place(tr(STUDIO_KEY))
		_refresh_carried()
		_rooms_entered += 1
		hud.set_controls_hint_visible(_rooms_entered <= HINT_ROOMS)
		return
	# §8ш (task 21): a resident's room is no rest - its type says what it is.
	var rest: bool = not info.get("fight", true) and info.get("type", &"") != TierPlan.EVENT
	hud.set_room(info.get("level", 1), info.get("room", 1), info.get("rooms", 1), rest, tier_name)
	if info.has("type"):
		# Task 6 (rules §8а.16): the type of this room and of the next.
		var next: StringName = info.get("next_type", &"")
		# §8ш.7: the stray thing's room no resident's - «находка».
		var this := Strings.of(&"ROOM_STRAY") if info.get("event", &"") == ResidentEvents.STRAY_THING else TierPlan.title_of(info["type"])
		hud.set_tier_types(this, TierPlan.title_of(next))
	_refresh_carried()
	_rooms_entered += 1
	hud.set_controls_hint_visible(_rooms_entered <= HINT_ROOMS)


func _on_module_picked(_module_id: StringName) -> void:
	_refresh_carried()


## Rules §8а.18 (the author's review): no corner «В РУКАХ» - a module is put in
## at once, never carried; the corner stays empty.
func _refresh_carried() -> void:
	hud.set_carried([] as Array[StringName])


func _on_wave_started(index: int, total: int) -> void:
	# Rules §8ф.9 (task 21): on the roof the core's waves counted, no «из».
	hud.set_wave(index, -1 if _director != null and _director.on_roof() else total)


## Rules §8б.13: the choice of an upgrade - its cards; §8л («Переброс», task 17):
## «Перебросить (N)» under them while the run has a reroll left - three new
## cards, the same choice (upgrade_offered again).
func _on_upgrade_offered(ids: Array[StringName]) -> void:
	var shown: Array[Dictionary] = []
	for id in ids:
		# Rules §8яс.2: its style and the path to it, «Стрелок 2/3» (upgrade/styles 1).
		shown.append(Upgrades.PSYCH_CARDS.noted(Styles.marked(Upgrades.card(id), _director.run if _director != null else null), _director.run if _director != null else null, _drum_controller.drum if is_instance_valid(_drum_controller) else null))  # Task 62.3: «сразу перепрошьёт».
	var rerolls := _director.rerolls_left() if _director != null else 0
	cards.open(Strings.of(UPGRADE_TITLE), shown, Strings.of(REROLL_TEXT) % rerolls if rerolls > 0 else "")


## A card chosen: the upgrade, when the director's choice is about it; an
## augmentation goes on to its chamber on the circle (§8б.21); a boss's trophy
## into its slot at once, no chamber to choose (§8яф.2, task 55).
func _on_card_chosen(_index: int, id: StringName) -> void:
	if _director == null:
		return
	if _director.offered_upgrades().has(id):
		_director.take_upgrade(id)
	elif _director.offered_augments().has(id) and (ModuleDb.is_trophy(id) or preload("res://drum/module_levels.gd").is_raise(_drum_controller.drum, _director.is_augment_exchange(), id)):
		if not _director.take_augment(id, -1):  # Task 67.3б: a held one's next level takes no chamber either.
			_on_augment_offered(_director.offered_augments())
	elif _director.offered_augments().has(id):
		_open_chambers(id, true)


## Rules §8б.7-8: the container opened - the cards of three augmentations, «В ЛОМ» under them.
func _on_augment_offered(ids: Array[StringName]) -> void:
	var shown: Array[Dictionary] = []
	var trophies := false
	# §8яу.5-6 (task 50): the cards drawn «перепрошитыми» - rimmed with static.
	var hot: Array[StringName] = _director.offered_overclocked() if _director != null else ([] as Array[StringName])
	for id in ids:
		var def := ModuleDb.get_def(id)
		var passive := def != null and def.passive
		var card := {
			"id": id, "kind": CardFrame.PASSIVE if passive else CardFrame.ACTIVE,
			"title": def.title if def != null else String(id), "line": ModuleDb.augment_line(id),
			# Rules §8ц.8: the house's guard against this module - a grey line.
			"guard": install_screen.guard_line(id) if install_screen != null else "",
			"overclocked": hot.has(id),
		}
		preload("res://drum/module_levels.gd").card_level(card, _drum_controller.drum if is_instance_valid(_drum_controller) else null, id)  # Task 67.3б
		# Rules §8щ.4: a boss's trophy - its gear in cold white, «трофей · …».
		if ModuleDb.is_trophy(id):
			trophies = true
			card["kind"] = CardFrame.ELITE
			card["note"] = Strings.of(TROPHY_NOTE)
		shown.append(Styles.marked(card, _director.run if _director != null else null))
	var title := Strings.of(TROPHY_TITLE if trophies else AUGMENT_TITLE)
	# §8ш.3 (the lead, task 30.1): the storekeeper's exchange - no «В ЛОМ» (a
	# new one for the old, nothing for it), Esc declines.
	if _director != null and _director.is_augment_exchange():
		cards.open(title, shown, "", true)
		return
	cards.open(title, shown, Strings.of(AUGMENT_SCRAP_TEXT) % roundi(TierRewards.tuned(&"reward/module_scrap")))


## «В ЛОМ» under the augmentations' cards; «Перебросить (N)» under the upgrades'.
func _on_card_extra() -> void:
	if _director == null:
		return
	if not _director.offered_augments().is_empty():
		_director.scrap_augments()
	elif not _director.offered_upgrades().is_empty() and not _director.reroll_upgrades():
		# No reroll after all: the same cards again, the choice is still to be made.
		_on_upgrade_offered(_director.offered_upgrades())


## Rules §8б.17: the module bought before the climb - its chamber, no way back.
func _on_chamber_offered(module_id: StringName) -> void:
	_open_chambers(module_id, false)


## The circle for `id`: an augmentation on the director's offer goes into the
## chambers the director takes it into (RunDirector.augment_chambers - the
## storekeeper's exchange only a chamber holding one, task 30.1); a module bought
## before the climb, into those the drum takes it into.
func _open_chambers(id: StringName, can_back: bool) -> void:
	if _drum_controller == null:
		return
	var allowed: Array[int] = []
	var note := &""
	if _director != null and _director.offered_augments().has(id):
		allowed = _director.augment_chambers(id)
		if _director.is_augment_exchange():
			note = ChamberChoiceScreen.NOTE_EXCHANGE
	else:
		for chamber in _drum_controller.drum.chamber_count():
			if _drum_controller.can_install(chamber, id):
				allowed.append(chamber)
	chambers.open(id, _drum_controller.drum, allowed, can_back, roundi(TierRewards.tuned(&"reward/module_scrap")), note)


func _on_chamber_chosen(chamber: int) -> void:
	if _director == null:
		return
	var id := chambers.augment()
	if _director.offered_augments().has(id):
		# Task 30.1: the circle shut itself - a chamber the director turns down
		# brings the same cards back, never a paused room with no screen.
		if not _director.take_augment(id, chamber):
			_on_augment_offered(_director.offered_augments())
	elif _director.state == RunDirector.State.INSTALL:
		if not _director.install_carried(id, chamber):
			_open_chambers(id, false)


## Esc on the circle: back to the same three cards.
func _on_chamber_back() -> void:
	if _director != null and not _director.offered_augments().is_empty():
		_on_augment_offered(_director.offered_augments())


## The lead (task 8): while the cards or the circle are up, nothing of the world
## reads as a part of them - the words standing in the air (a pickup's title, a
## door's sign, a name) and the caption frozen by the pause are hidden; shown
## again as the screen closes.
func _mute_world(on: bool) -> void:
	_choosing = on
	hud.shot_caption.visible = not on
	if on:
		for node in get_tree().root.find_children("*", "Label3D", true, false):
			var label := node as Label3D
			if label.visible:
				label.visible = false
				_muted.append(label)
		return
	for label in _muted:
		if is_instance_valid(label):
			label.visible = true
	_muted.clear()


## True while the world's words are hidden for a choice.
func is_world_muted() -> bool:
	return _choosing


## Rules §8и.3-5: a talk in the basement - the ally's name, its line, its
## purchase; null closes the panel (and the ally's screen with it). §8к.8: in a
## talk to the engineer or the doctor (the two who sell) the drum and the
## psychosis show - only for the one-run buys (`meta/perks` 0): §8л (9730ca5)
## drops it, nothing of the drum is bought in a talk.
func _on_talk_changed(ally: BasementAlly) -> void:
	if ally == null or not is_instance_valid(ally):
		talk_panel.close()
		hud.set_shelter_drum(false)
		perk_shop.close()
		return
	hud.set_shelter_drum(ally.sells() and not ally.offers_screen())
	# Rules §8н.14 (task 19): the dialogue window shows the talk's lines, then the purchase.
	talk_panel.open_talk(_director.basement_talk(), ally, _director.talk_offer(ally), ally.is_offer_open())


## Task 27 §2: an entry line of the three as the subtitle with the speaker's
## portrait (TalkPanel.show_bark); {} closes it - never a talk's window.
func _on_bark_changed(line: Dictionary) -> void:
	if _director != null and _director.talking_ally() != null:
		return
	if line.is_empty():
		if talk_panel.is_bark():
			talk_panel.close()
		return
	var who := StringName(line.get("who", &""))
	talk_panel.show_bark(who, BasementAlly.title_of(who), tr(StringName(line.get("text", &""))))


## Rules §8л.5: E in a talk - the screen of `who`'s permanent purchases.
func open_ally_screen(who: StringName) -> void:
	perk_shop.open(ally_page(who))


## What `who`'s screen shows (PerkShopScreen.open): his rows, the scrap; the
## engineer's reset (§8л.6: MetaPerks.spent(), all but the notebook); the
## teacher's tasks and the pages of lore open (§8л.12).
static func ally_page(who: StringName) -> Dictionary:
	var page := {
		"who": who, "title": BasementAlly.title_of(who), "scrap": MetaPerks.scrap(),
		"rows": MetaPerks.rows(who),
	}
	if who == BasementAlly.ENGINEER:
		page["reset"] = MetaPerks.spent()
	if who == BasementAlly.TEACHER:
		page["tasks"] = TeacherTasks.tasks()
		var pages: Array[Dictionary] = []
		for lore: Dictionary in TeacherTasks.lore():
			if lore.get("open", false):
				pages.append(lore)
		page["pages"] = pages
		# Rules §8ч.3: the notebook's «Записки» and «Картотека» (Archive's).
		page["notes"] = Archive.notes_page()
		page["notes_total"] = Archive.notes_total()
		page["cards"] = Archive.cards_page()
		page["cards_total"] = Archive.CARDS.size()
	return page


func _on_perk_buy_asked(id: StringName) -> void:
	MetaPerks.buy(id)
	_on_meta_changed()


func _on_perk_reset() -> void:
	MetaPerks.reset()
	_on_meta_changed()


## Rules §8ч.3: a note or a card shown in the notebook - read (Archive: its dot
## and one of the teacher's «новое N» gone, Events.meta_changed).
func _on_archive_read(kind: StringName, id: String) -> void:
	if kind == PerkShopScreen.TAB_NOTES:
		Archive.read_note(int(id))
	elif kind == PerkShopScreen.TAB_CARDS:
		Archive.read_card(StringName(id))


## A purchase, the reset or F1's actions: the screen shows them at once.
func _on_meta_changed() -> void:
	if perk_shop.is_open():
		perk_shop.refresh(ally_page(perk_shop.who()))


## Rules §8л.13 («Перемена»), §8м.3 («Перестановка»): the hint while the
## director offers either and no screen or pause is over the room. Task 51: not
## where E is another's (RestChoiceScreen.e_taken: the stairs' way up, a thing).
func _refresh_rest_hint() -> void:
	var swap := _director != null and _director.swap_open()
	var shuffle := _director != null and _director.reorder_open()
	var shown := (swap or shuffle) and not swap_screen.is_open() and not reorder.is_open() \
		and not rest_choice.is_open() and not cards.is_open() and not chambers.is_open() \
		and not end_screen.is_open() and not PauseOverlay.is_menu_open(get_tree()) \
		and not RestChoiceScreen.e_taken(get_tree())
	if shown:
		if swap and shuffle:
			_rest_hint.text = Strings.hint(REST_BOTH_HINT, _gamepad)
		elif swap:
			_rest_hint.text = Strings.hint(SWAP_HINT, _gamepad)
		else:
			_rest_hint.text = Strings.hint(REORDER_HINT, _gamepad)
	_rest_hint.visible = shown


## While the screen of one of the three (§8л.5) or one of the rest's (§8л.13,
## §8м.3) is up, the HUD, the talk's panel and the task's banner under it are
## not seen: their alpha 0, their state as it is (a talk still on, a caption
## still timed - the game stands still under the screen anyway).
func _refresh_cover() -> void:
	# Task 50: the choice of cards' keys' line sits where the controls hint is
	# (rooms 1-2): the hint off while the cards are up, back as they go.
	if cards.is_open() != _hint_under_cards:
		_hint_under_cards = cards.is_open()
		hud.set_controls_hint_visible(not _hint_under_cards and _rooms_entered <= HINT_ROOMS)
	var covered := perk_shop.is_open() or swap_screen.is_open() or rest_choice.is_open() or reorder.is_open() or event_choice.is_open()
	if covered == _covered:
		return
	_covered = covered
	for node: CanvasItem in [hud, talk_panel, task_banner, ally_menu]:
		node.modulate.a = 0.0 if covered else 1.0


## True while a screen of the purchases or of the rest hides what is under it.
func is_covered() -> bool:
	return _covered


## The rest room's hint as shown ("" when it is not).
func rest_hint_text() -> String:
	return _rest_hint.text if _rest_hint.visible else ""


## E in a rest room (§8л.13, §8м.3): «Перемена»'s list, the drum's circle, or
## with both the choice of the two. False when neither is open.
func open_rest() -> bool:
	if _director == null:
		return false
	var swap := _director.swap_open()
	var shuffle := _director.reorder_open()
	if swap and shuffle:
		rest_choice.open()
		return true
	if swap:
		return open_swap()
	if shuffle:
		return open_reorder()
	return false


## Rules §8ш.2: a resident's deals - the choice over the paused room.
func _on_event_offered(title: String, rows: Array[Dictionary]) -> void:
	event_choice.open(title, rows)


## Rules §8м.3: the drum's circle, two chambers swapped by the director.
func open_reorder() -> bool:
	if _director == null or not _director.reorder_open() or not is_instance_valid(_drum_controller):
		return false
	reorder.open(_drum_controller.drum, _director.reorder_chambers)
	return true


func _on_reorder_closed() -> void:
	# §8м.3: the hammer off an empty chamber onto the next loaded one, free.
	if _director != null:
		_director.reorder_done()


func _on_rest_chosen(id: StringName) -> void:
	if id == RestChoiceScreen.SWAP:
		open_swap()
	elif id == RestChoiceScreen.REORDER:
		open_reorder()


## Rules §8л.13: the list of the upgrades the run has taken, one to swap.
func open_swap() -> bool:
	if _director == null or not _director.swap_open():
		return false
	# The upgrades taken but «Перемена» itself (director.swap_choices), each with its count.
	var taken: Dictionary = _director.taken_upgrades()
	var shown: Array[Dictionary] = []
	for id: StringName in _director.swap_choices():
		var card := Upgrades.card(id).duplicate()
		card["count"] = int(taken.get(id, 1))
		shown.append(card)
	if shown.is_empty():
		return false
	swap_screen.open(shown)
	return true


## The one chosen goes; the director offers three of its kind (upgrade_offered).
func _on_swap_chosen(id: StringName) -> void:
	if _director != null:
		_director.swap_upgrade(id)


## Rules §8л («Разведка путей»): under each way of a fork its rooms in order;
## nothing without the purchase (scouted_rooms empty).
func _on_doors_opened(_kinds: Array) -> void:
	if _director == null:
		return
	for node in get_tree().get_nodes_in_group(Door.GROUP):
		var door := node as Door
		if door != null and door.is_path() and not door.is_queued_for_deletion():
			# §8ям.2: a room's decree by its name - «бой (Капремонт)».
			door.set_scout(_director.scouted_rooms(door.kind), _director.scouted_decrees(door.kind))


## Rules §8л.12: «ЗАДАНИЕ УЧИТЕЛЯ: «…» — выполнено» for 2 s, at once.
func _on_teacher_task_done(_id: StringName, text: String) -> void:
	task_banner.show_done(text)


## The choice answered past the screen (the gate's bot, a restart): it closes too.
## Rules §8н.7: the hall's name on the room's line (the strings' HUD_HALL).
const HALL_KEY := &"HUD_HALL"
## Rules §8с.2: the stairs' (HUD_STAIRS: «Ярус 2 · Цеха · лестница»).
const STAIRS_KEY := &"HUD_STAIRS"
## Rules §8яе.1: the Host's arena's line.
const STUDIO_KEY := &"PLACE_STUDIO"
## The room before was a rest (its caption ends with it).
var _left_rest: bool = false
const ROOF_STAIRS_KEY := &"HUD_ROOF_STAIRS"


func _on_director_state_changed(state: RunDirector.State) -> void:
	if state == RunDirector.State.BASEMENT:
		# Rules §8з: the run begins in the basement - its name on the room's line.
		hud.set_basement()
	elif state == RunDirector.State.HALL:
		# Rules §8н.7 (task 19): the hall as the shelter, its own name.
		hud.set_place(tr(HALL_KEY))
	# Rules §8к.8: in the shelter (its install screen too) none of the game's
	# interface; out of it, in room 1, all as it was. §8н.7: the hall as it.
	hud.set_shelter(_director != null and (_director.in_basement() or state == RunDirector.State.HALL))
	# §8ям.3: the decree's mark by the wave counter only while the fight lasts.
	if decree_hud != null:
		decree_hud.set_fighting(state == RunDirector.State.FIGHT)
	if cards.is_open() and state != RunDirector.State.CHOOSE:
		cards.close()
	if chambers.is_open() and state != RunDirector.State.CHOOSE and state != RunDirector.State.INSTALL:
		chambers.close()


func _on_run_ended(summary: Dictionary) -> void:
	# The next run starts counting its rooms again.
	_rooms_entered = 0
	hud.set_controls_hint_visible(false)
	# Rules §8н.8 (task 19): run/end_screen 0 - no end screen; the story's noise
	# and the summary over the shelter instead (StoryDirector).
	# Rules §8яе.0: the Host's arena is no run of the story - its end screen always.
	if StoryDirector.story_ending() and not bool(summary.get("host", false)):
		return
	# Rules §8г.22 (task 12): a death's screen waits DEATH_DELAY_KEY - it covered
	# the hero's death; the input acts on the screen only, so not meanwhile.
	_end_ticket += 1
	var delay := 0.0 if summary.get("victory", false) else Tuning.f(DEATH_DELAY_KEY, DEATH_DELAY)
	if delay > 0.0:
		var ticket := _end_ticket
		await get_tree().create_timer(delay, true, false, true).timeout
		if ticket != _end_ticket or not is_inside_tree():
			return
	end_screen.show_summary(summary)
	_end_shown_ticket = _end_ticket
	# The gamepad's guard counts from the screen's opening, as before.
	_end_opened_frame = Engine.get_process_frames()


## True from a death to its end screen opening (DEATH_DELAY_KEY).
func is_end_pending() -> bool:
	return _end_ticket > _end_shown_ticket and not end_screen.is_open()

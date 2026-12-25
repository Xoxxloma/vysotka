## Run UI: the in-fight HUD, the choice screens and the end screens. Owns no rules: listens to game events by
## signals (nothing polled per frame), shows them, and asks the RunDirector for a new run. The run's offers, rooms,
## state and rest by the live run's contract (RunLive, bind); the director's own words - the talk, the plates, the
## doors' scouting, the run's end - by bind_director. Keeps running while the tree is paused; the HUD inside stops
## with the game. session_text() is the playtest host's line (design §9).
class_name RunOverlay
extends CanvasLayer

const SESSION_LINE := "%s · %s"
const NO_LABEL := "без метки"
## The controls hint stays on the screen through this many rooms of a run.
const HINT_ROOMS := 2
## Rules §8л.13 («Перемена»), §8м.3 («Перестановка»): the hint in a rest room,
## over the bottom's bars - the one open, or both (E asks which).
## Rules §8н.13, §8н.15б: keys of the strings table, the key of the device in them.
const SWAP_HINT := &"HINT_REST_SWAP"
const REORDER_HINT := &"HINT_REST_REORDER"
const REST_BOTH_HINT := &"HINT_REST_BOTH"
const REST_HINT_BOTTOM := 130.0
const RUSH_KEY := &"HUD_RUSH"

## Engine milliseconds when the host's session began: the start of the game.
static var session_started_msec: int = 0

var hud: GameHud
## §8ям.3: the decree's plate and its mark by the wave counter (made by bind()).
var decree_hud: Control
const DECREE_HUD := preload("res://ui/decree_hud.gd")
## The registry of the screens the run's offers open (П11).
const SCREENS := preload("res://ui/screens.gd")
## The live run's contract (bind).
const RUN_LIVE := preload("res://run/run_live.gd")
## §8л.5: the kind of the screen of one of the three (closed with its talk).
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
## A screen of the registry that mutes the world is up (the cards, the circle; OfferScreen.mutes_world): the world's
## words hidden.
var _choosing: bool = false
## The words of the world hidden for it, to be shown again.
var _muted: Array[Node3D] = []
## Rules §8и.3: the panel of a talk in the basement.
var talk_panel: TalkPanel
var ally_menu: AllyMenu
## Rules §8л.12: a task of the teacher's done - its banner for 2 s.
var task_banner: TaskBanner
## The registry's screens (ui/screens.gd) by their offer's kind, made as the overlay is.
var _screens: Dictionary[StringName, OfferScreen] = {}
## The rest room's hint while «Перемена» or «Перестановка» is open (director.rest_open()).
var _rest_hint: Label
## A screen of the purchases or of the rest is up: what lies under it - the HUD, the talk's panel, the task's
## banner - is not seen through it.
var _covered: bool = false

var _live: RUN_LIVE
var _director: RunDirector
## The controls hint taken off under a screen whose keys' line stands there (OfferScreen.over_hint; _refresh_cover).
var _hint_under: bool = false
## Rooms of this run entered so far: the controls are shown whole in the first HINT_ROOMS of them (D-037: with
## the first wave the hint went away too soon to find the grab).
var _rooms_entered: int = 0
## §8в.12: where the HUD stands when the loop's psychosis does not shake it (taken at its first shake).
var _hud_rest: Vector2 = Vector2.ZERO
var _hud_rest_kept: bool = false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cursed := CursedFlash.new()
	cursed.name = "CursedFlash"
	add_child(cursed)
	hud = GameHud.new()
	hud.name = "GameHud"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)
	_add_screens()
	_add_talk()
	_add_shop()
	_add_rest_screens()

	Events.wave_started.connect(_on_wave_started)
	Events.casing_changed.connect(_on_casing_changed)
	add_to_group(Groups.RUN_OVERLAY)


## §8и.3: the panel of a talk in the basement; the menu of the one of the three in reach (over the talk's window).
func _add_talk() -> void:
	ally_menu = AllyMenu.new()
	ally_menu.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ally_menu)
	talk_panel = TalkPanel.new()
	talk_panel.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(talk_panel)
	# The bottom HUD hidden while the window is open in a room.
	talk_panel.visibility_changed.connect(func() -> void: hud.set_talk_open(talk_panel.visible))


## Rules §8л.12: the teacher's task banner.
func _add_shop() -> void:
	task_banner = TaskBanner.new()
	add_child(task_banner)
	Events.teacher_task_done.connect(_on_teacher_task_done)
	Settings.device_changed.connect(_on_device_changed.unbind(1))


## The screens of the registry (П11): each by its script, the offers of its kind shown on it (_on_offer_due); the
## world's words asked again as one is shown or shut (_refresh_muting).
func _add_screens() -> void:
	for kind: StringName in SCREENS.kinds():
		var made := (load(SCREENS.path_of(kind)) as GDScript).new() as OfferScreen
		add_child(made)
		_screens[kind] = made
		made.visibility_changed.connect(_refresh_muting)


## The registry's screen of offers of `kind`; null for a kind it has none of.
func screen(kind: StringName) -> OfferScreen:
	return _screens.get(kind) as OfferScreen


## True while a screen of the registry is up.
func _screen_up() -> bool:
	for each: OfferScreen in _screens.values():
		if each.is_open():
			return true
	return false


## True while a screen of the registry that covers what lies under it is up (OfferScreen.covers).
func _cover_up() -> bool:
	for each: OfferScreen in _screens.values():
		if each.is_open() and each.covers():
			return true
	return false


## True while a screen of the registry that mutes the world is up (OfferScreen.mutes_world).
func _muting_up() -> bool:
	for each: OfferScreen in _screens.values():
		if each.is_open() and each.mutes_world():
			return true
	return false


## True while a screen of the registry with its keys' line where the controls hint is is up (OfferScreen.over_hint).
func _over_hint_up() -> bool:
	for each: OfferScreen in _screens.values():
		if each.is_open() and each.over_hint():
			return true
	return false


## П11: the run asks the player - the registry's screen of its kind shows it and takes it; else it passes by.
func _on_offer_due(offer: Offer) -> void:
	var shown := screen(offer.kind)
	if shown != null and shown.show_offer(offer):
		offer.take()


## Rules §8л.13, §8м.3: «Перемена» and «Перестановка» - the hint at the bottom (their screens the registry's).
func _add_rest_screens() -> void:
	# The interface's ochre: the three's gold is theirs alone (art bible §2).
	_rest_hint = UiStyle.chip(Settings.hint(Strings.of(SWAP_HINT), false), Palette.UI_HEAD, UiStyle.FONT_BODY)
	_rest_hint.name = "RestHint"
	_rest_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_rest_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rest_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_rest_hint.offset_bottom = -REST_HINT_BOTTOM
	_rest_hint.visible = false
	add_child(_rest_hint)


## Call once, after the player is in the tree and before the run begins: the live run's offers, rooms and state.
func bind(live: RUN_LIVE) -> void:
	_live = live
	live.room_started.connect(_on_room_started)
	live.offer_due.connect(_on_offer_due)
	live.state_changed.connect(_on_director_state_changed)
	var player := get_tree().get_first_node_in_group(Groups.PLAYER)
	if player != null:
		bind_player(player)


## Call once in place of bind (the scene's run): the live run's contract, and the director's own words - the talk in
## the basement, the shelter's lines, the house's plate, the decree's, the doors' scouting, the run's end.
func bind_director(director: RunDirector) -> void:
	_director = director
	bind(director)
	director.run_ended.connect(_on_run_ended)
	director.talk_changed.connect(_on_talk_changed)
	director.bark_changed.connect(_on_bark_changed)
	director.doors_opened.connect(_on_doors_opened)
	# §8ш.10: the delivery's count - taken, a fight of it over (its doors open after the count), a new run.
	director.event_done.connect(_refresh_run_note.unbind(1))
	director.doors_opened.connect(_refresh_run_note.unbind(1))
	director.room_started.connect(_refresh_run_note.unbind(1))
	# Rules §8ц.8: the house's summary on its own plate.
	director.house_plate.connect(hud.show_house)
	# §8ям.3: the decree's plate as it begins, its mark while the fight lasts.
	if decree_hud == null:
		decree_hud = DECREE_HUD.new()
		hud.add_child(decree_hud)
	director.decree_started.connect(decree_hud.begin)
	director.decree_ended.connect(func(_id: StringName) -> void: decree_hud.end())
	# §8яэ: its live count by the mark, told by the room's decree itself.
	director.decree_started.connect(func(_id: StringName) -> void: _hear_decree(director.decree()))


## §8яэ: `decree`'s live count on the HUD's mark while it lasts (its signal goes with it).
func _hear_decree(decree: Decree) -> void:
	if decree != null and decree_hud != null:
		decree.count_told.connect((decree_hud as DECREE_HUD).set_count)


## The drum widget and the psychosis scale show this controller; the loop's psychosis
## in the tree shakes the HUD (§8в.12, PsychosisLoop.hud_shaken).
func bind_drum(controller: DrumController) -> void:
	hud.bind_drum(controller)
	var loop := PsychosisLoop.of(get_tree()) if is_inside_tree() else null
	if loop != null and not loop.hud_shaken.is_connected(_on_hud_shaken):
		loop.hud_shaken.connect(_on_hud_shaken)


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
	var hero := player as Hero
	if hero == null:
		return
	hero.dash_charges_changed.connect(_on_dash_charges_changed)
	_on_dash_charges_changed(hero.get_dash_charges(), hero.get_max_dash_charges())
	# Rules §8як.8: the dial's charging dash arc fills with the recharge.
	hud.dash_recharge = hero.dash_recharge_share


func _process(_delta: float) -> void:
	# The shelter gone under an entry line (a run begun, a scene changed) - its subtitle with it.
	if talk_panel.is_bark():
		var talk := _director.basement_talk() if _director != null else null
		if talk == null or not talk.barking():
			talk_panel.close()
	_refresh_rest_hint()
	if _rest_hint.visible and Input.is_action_just_pressed(&"interact"):
		# Rules §8л.13, §8м.3: E in a rest room - the run offers «Перемена»'s list, the drum's circle, or which of the
		# two. Read as the pickups and the talk read it (the action, not an event: a held key, the bot's press).
		_live.ask_rest()
	_refresh_cover()


## A new run with a new seed in the same session ("Сбросить" of the debug HUD).
func start_new_run() -> void:
	if _director != null:
		_director.request_restart(true)


## The line of the playtest host: "P3-1203 · 12:31", the time being wall-clock time
## since the session began (the start of the game).
static func session_text() -> String:
	var label := RunLog.player_label if not RunLog.player_label.is_empty() else NO_LABEL
	var seconds := (Time.get_ticks_msec() - session_started_msec) / 1000.0
	return SESSION_LINE % [label, UiStyle.clock_text(seconds)]


## §8э.3: the other device touched - the key in the open talk's purchase line is its.
func _on_device_changed() -> void:
	if talk_panel.is_shown() and _director != null:
		_on_talk_changed(_director.talking_ally())


## §8в.12: the HUD shaken by `by` px, back where it stood at zero.
func _on_hud_shaken(by: Vector2) -> void:
	if not is_instance_valid(hud):
		return
	if not _hud_rest_kept:
		_hud_rest = hud.position
		_hud_rest_kept = true
	hud.position = _hud_rest + by


func _on_health_changed(hp: float, max_hp: float) -> void:
	hud.set_health(hp, max_hp)


func _on_casing_changed(charges: int) -> void:
	hud.set_casing(charges)


func _on_dash_charges_changed(current: int, maximum: int) -> void:
	hud.set_dash_charges(current, maximum)


func _on_room_started(info: RoomInfo) -> void:
	# §8с.8: a tier's name where it has one; the stairs between the tiers their name alone - «Ярус 2 · Цеха ·
	# лестница». A rest's caption ends with its room: the stairs' «ОТДЫХ: ...» is not carried over the door.
	if _left_rest and hud.shot_caption.shown_kind() == Events.CAPTION_INFO:
		hud.shot_caption.clear()
	_left_rest = not info.fight
	var typed := info.type != &""
	var tier_name := Tiers.name_of(info.level) if typed else ""
	# §8ф: the roof and its stairs by their names alone.
	if typed and Tiers.is_roof(info.level):
		hud.set_place(tr(ROOF_STAIRS_KEY) if info.type == Tiers.STAIRWAY else tier_name)
		_refresh_carried()
		return
	if info.type == Tiers.STAIRWAY:
		hud.set_place(Strings.fill(STAIRS_KEY, {"tier": info.level, "name": tier_name}))
		_refresh_carried()
		return
	# §8яяа: an easter's rooms by their name alone.
	if info.place != &"":
		hud.set_place(tr(info.place))
		_refresh_carried()
		return
	# Rules §8яе.1: the Host's arena by its name - «Студия» (its copies' waves after it).
	if info.type == Host.ROLE:
		hud.set_place(tr(STUDIO_KEY))
		_refresh_carried()
		_rooms_entered += 1
		hud.set_controls_hint_visible(_rooms_entered <= HINT_ROOMS)
		return
	# §8ш: a resident's room is no rest - its type says what it is.
	var rest: bool = not info.fight and info.type != Tiers.EVENT
	hud.set_room(info.level, info.room, info.rooms, rest, tier_name)
	if typed:
		# §8а.16: the type of this room and of the next.
		# §8ш.7: the stray thing's room no resident's - «находка».
		var this := Strings.of(&"ROOM_STRAY") if info.event == ResidentEvents.STRAY_THING else Tiers.title_of(info.type)
		hud.set_tier_types(this, Tiers.title_of(info.next_type))
	_refresh_carried()
	_rooms_entered += 1
	hud.set_controls_hint_visible(_rooms_entered <= HINT_ROOMS)


## §8а.18: no corner «В РУКАХ» - a module is put in at once, never carried; the corner stays empty.
func _refresh_carried() -> void:
	hud.set_carried([] as Array[StringName])


## §8ш.10: the fights the delivery's rush still lasts, on the room's line.
func _refresh_run_note() -> void:
	var run := _live.run if _live != null else null
	var fights := run.rush_fights if run != null else 0
	hud.run_note = Strings.fill(RUSH_KEY, {"fights": fights}) if fights > 0 else ""


func _on_wave_started(index: int, total: int) -> void:
	# §8ф.9: on the roof the core's waves counted, no «из»; §8яяа.5: the Corridor's one endless wave none.
	var room := _live.room_info() if _live != null else null
	var shown := 0 if room != null and not room.wave_line else total
	hud.set_wave(index, -1 if _director != null and _director.on_roof() else shown)


## A screen shown or shut: the world's words hidden while one that mutes the world is up, shown again as the last goes.
func _refresh_muting() -> void:
	var choosing := _muting_up()
	if choosing != _choosing:
		_mute_world(choosing)


## While a screen that mutes the world is up (the cards, the circle), nothing of the world reads as a part of it - the
## words standing in the air (a pickup's title, a door's sign, a name) and the caption frozen by the pause are hidden;
## shown again as the screen closes.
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
	for label: Node3D in _muted:
		if is_instance_valid(label):
			label.visible = true
	_muted.clear()


## True while the world's words are hidden for a choice.
func is_world_muted() -> bool:
	return _choosing


## §8и.3-5: a talk in the basement - the ally's name, its line, its purchase; null closes the panel (and the ally's
## screen with it). §8к.8: the drum and the psychosis show in a talk to one who sells on the panel itself; §8л.5's
## screens sell nothing of the drum in a talk.
func _on_talk_changed(ally: BasementAlly) -> void:
	if ally == null or not is_instance_valid(ally):
		talk_panel.close()
		hud.set_shelter_drum(false)
		(screen(ALLY_OFFER.KIND) as PerkShopScreen).close()
		return
	hud.set_shelter_drum(ally.sells() and not ally.offers_screen())
	# §8н.14: the dialogue window shows the talk's lines, then the purchase (its line, the key of the device in it).
	var talk := _director.basement_talk()
	talk_panel.open_talk(talk, ally, talk.offer_text(ally) if talk != null else ally.offer_text(), ally.is_offer_open())


## An entry line of the three as the subtitle with the speaker's portrait (TalkPanel.show_bark); {} closes it -
## never a talk's window.
func _on_bark_changed(who: StringName, text: StringName) -> void:
	if _director != null and _director.talking_ally() != null:
		return
	if who == &"":
		if talk_panel.is_bark():
			talk_panel.close()
		return
	talk_panel.show_bark(who, BasementAlly.title_of(who), tr(text))


## §8л.13 («Перемена»), §8м.3 («Перестановка»): the hint while the director offers either and no screen or pause
## is over the room; not where E belongs to something else (RestChoiceScreen.e_taken: the stairs' way up, a thing).
func _refresh_rest_hint() -> void:
	var open: Array[StringName] = _live.rest_open() if _live != null else ([] as Array[StringName])
	var swap := open.has(RestChoiceScreen.REST_OFFER.SWAP)
	var shuffle := open.has(RestChoiceScreen.REST_OFFER.REORDER)
	var shown := (swap or shuffle) and not _screen_up() \
		and not PauseOverlay.is_menu_open(get_tree()) \
		and not RestChoiceScreen.e_taken(get_tree())
	if shown:
		if swap and shuffle:
			_rest_hint.text = Settings.hint(Strings.of(REST_BOTH_HINT), Settings.is_gamepad())
		elif swap:
			_rest_hint.text = Settings.hint(Strings.of(SWAP_HINT), Settings.is_gamepad())
		else:
			_rest_hint.text = Settings.hint(Strings.of(REORDER_HINT), Settings.is_gamepad())
	_rest_hint.visible = shown


## While the screen of one of the three (§8л.5) or one of the rest's (§8л.13,
## §8м.3) is up, the HUD and the task's banner under it are
## not seen (the talk's panel: under every screen): their alpha 0, their state as it is (a talk still on, a caption
## still timed - the game stands still under the screen anyway).
func _refresh_cover() -> void:
	# The choice of cards' keys line sits where the controls hint is (rooms 1-2): the hint off while the cards are up,
	# back as they go.
	var under := _over_hint_up()
	if under != _hint_under:
		_hint_under = under
		hud.set_controls_hint_visible(not _hint_under and _rooms_entered <= HINT_ROOMS)
	# The talk's window lies over the cards' lines: off under every screen, the ones that keep the HUD too.
	talk_panel.modulate.a = 0.0 if _screen_up() else 1.0
	var covered := _cover_up()
	if covered == _covered:
		return
	_covered = covered
	for node: CanvasItem in [hud, task_banner, ally_menu]:
		node.modulate.a = 0.0 if covered else 1.0


## True while a screen of the purchases or of the rest hides what is under it.
func is_covered() -> bool:
	return _covered


## The rest room's hint as shown ("" when it is not).
func rest_hint_text() -> String:
	return _rest_hint.text if _rest_hint.visible else ""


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


func _on_director_state_changed(state: RUN_LIVE.State) -> void:
	if state == RUN_LIVE.State.BASEMENT:
		# Rules §8з: the run begins in the basement - its name on the room's line.
		hud.set_basement()
	elif state == RUN_LIVE.State.HALL:
		# §8н.7: the hall as the shelter, its own name.
		hud.set_place(tr(HALL_KEY))
	# Rules §8к.8: in the shelter (its install screen too) none of the game's
	# interface; out of it, in room 1, all as it was. §8н.7: the hall as it.
	hud.set_shelter(_live != null and (_live.in_basement() or state == RUN_LIVE.State.HALL))
	# §8ям.3: the decree's mark by the wave counter only while the fight lasts.
	if decree_hud != null:
		decree_hud.set_fighting(state == RUN_LIVE.State.FIGHT)


func _on_run_ended(summary: RunSummary) -> void:
	# The next run starts counting its rooms again.
	_rooms_entered = 0
	hud.set_controls_hint_visible(false)
	# §8н.8: no end screen - the story's noise and the summary over the shelter (StoryDirector).

## The author's plan 26, А9: short hints at the first meeting - the drum's first
## full charge, the first misfire, the first throw chamber under the hammer with
## the drum charged, the first armoured brute, the first ampoule that may be
## pricked, the first rest room; §8ял.3 the run's first mark «БРАК» (its one
## line HINT_INSPECTOR - once a run, RUN_IDS, not a save). Each once a save
## (MetaStore's [hints], marked as
## it shows; «Новая игра» wipes it, F1 «сбросить подсказки» too), none with the
## setting off (Settings.hints). The game never stands for them (a pause before
## a room broke every test of main.tscn once): a card at the top of the screen,
## SHOW_SEC, faded; met at once they queue, one after another. They show in a
## fight or a room done (SHOW_STATES) - never over a screen of choice; while a
## scene or a comic of the story plays, or the house's plate is up, they wait;
## paused, the card hides and its time stands. Their words are keys of the
## strings table (TEXT_KEYS, the scriptwriter's), the keys of the game in them
## by Settings.hint. Task 62.3 (the author: «у нас отсутствую пояснения»): six more -
## the first overclocked module in the drum, the floor's first rise (the cobalt in the
## blood), the first breakdown, the ladder's first step, a style's first rung, the
## first blow on the hero's armour.
## Task 64.2 (the author on build task-60: «все подсказки закрывают пол экрана и это
## пиздец неудобно»): the card a narrow strip at the screen's top left, under the room's
## line, away from the fight in the middle - its words small and left, a strip at most
## 1/6 of a 1600 x 900 screen high.
## Task 83 (§8яяа): none in an easter's room - one up as it comes in waits for its exit room.
class_name FirstHints
extends CanvasLayer

signal shown(id: StringName)

const DRUM_FULL := &"drum_full"
const MISFIRE := &"misfire"
const AIM_CHAMBER := &"aim_chamber"
const ARMORED_BRUTE := &"armored_brute"
const AMPOULE := &"ampoule"
const REST_ROOM := &"rest_room"
const INSPECTOR := &"inspector"
const OVERCLOCK := &"overclock"
const FLOOR := &"floor"
const BREAKDOWN := &"breakdown"
const PSY_STEP := &"psy_step"
const RUNG := &"rung"
const HERO_ARMOR := &"hero_armor"
const IDS: Array[StringName] = [DRUM_FULL, MISFIRE, AIM_CHAMBER, ARMORED_BRUTE, AMPOULE, REST_ROOM, INSPECTOR,
	OVERCLOCK, FLOOR, BREAKDOWN, PSY_STEP, RUNG, HERO_ARMOR]
const TEXT_KEYS: Dictionary[StringName, StringName] = {
	DRUM_FULL: &"FIRST_DRUM_FULL", MISFIRE: &"FIRST_MISFIRE", AIM_CHAMBER: &"FIRST_AIM_CHAMBER",
	ARMORED_BRUTE: &"FIRST_ARMORED_BRUTE", AMPOULE: &"FIRST_AMPOULE", REST_ROOM: &"FIRST_REST_ROOM",
	INSPECTOR: &"HINT_INSPECTOR", OVERCLOCK: &"FIRST_OVERCLOCK", FLOOR: &"FIRST_FLOOR",
	BREAKDOWN: &"FIRST_BREAKDOWN", PSY_STEP: &"FIRST_PSY_STEP", RUNG: &"FIRST_RUNG", HERO_ARMOR: &"FIRST_HERO_ARMOR",
}
const LADDER := preload("res://drum/psychosis_ladder.gd")
## §8ял.3: the hints shown once a run (the run's first), not once a save.
const RUN_IDS: Array[StringName] = [INSPECTOR]
## A card shown shorter than SHOW_SEC: the inspector's one line - gone before
## his next mark (inspector/period 4 s), the hint of the first only.
const SHOW_SEC_OF: Dictionary[StringName, float] = {INSPECTOR: 3.5}
## The hints of a moment (the run's first mark): before the queue, the card
## showing cut short for them (shown again after); the inspector's card gone
## as the next stamp lands (Inspector.stamps_landed).
const URGENT: Array[StringName] = [INSPECTOR]
const TITLE_KEY := &"FIRST_HINT_TITLE"
## Rules §8ям.3: how long a decree's plate stays (ui/decree_hud.gd, no class_name).
const DECREE_PLATE_SEC: float = preload("res://ui/decree_hud.gd").PLATE_SEC
const LAYER := 55
## The director's states a card shows in.
const SHOW_STATES: Array[int] = [RunDirector.State.FIGHT, RunDirector.State.CLEARED]
const SHOW_SEC := 6.0
const FADE_SEC := 0.4
## Between two cards of the queue.
const GAP_SEC := 0.4
## How often the game is looked at for a first meeting.
const POLL_SEC := 0.2
## The card (task 64.2): this wide at most, this far from the left edge, its top this
## far down (under the room's line, RoomLine at 14 px, 28 px font), at the base 1600 x 900.
const WIDTH := 500.0
const LEFT := 20.0
const TOP := 64.0
const FONT := 17
const TITLE_FONT := 13

## How long a card shows (SHOW_SEC; a test shortens it).
var show_sec: float = SHOW_SEC
## The run's nodes it looks at (main.gd's).
var director: RunDirector
var drum: DrumController
var card: PanelContainer
var title: Label
var text: Label
## The hint showing now (&"" none) and its seconds left; the queue.
var current: StringName = &""
var left: float = 0.0
var queue: Array[StringName] = []
var _gap: float = 0.0
var _poll: float = 0.0
var _gamepad: bool = false
## The house's plate up at the top (RunDirector.house_plate).
var _plate_up: bool = false
## Task 83: in an easter's room (not its exit room) - no card.
var _in_easter: bool = false
## Rules §8ям.3 (task 31; the lead on the GIFs of «Капремонт»: the hint's card
## lay over the decree's rule): the seconds the decree's plate stays at the top
## (ui/decree_hud.gd's PLATE_SEC) - no card meanwhile, the plate first.
var _decree_left: float = 0.0
## RUN_IDS shown, by the run they were shown in (the director's RunState).
var _run_seen: Dictionary[StringName, Object] = {}
## The stamps landed as the inspector's card came (its card goes with the next).
var _stamps_at_show: int = -1


func setup(p_director: RunDirector, p_drum: DrumController) -> FirstHints:
	director = p_director
	drum = p_drum
	if director != null:
		director.house_plate.connect(_on_house_plate)
		director.decree_started.connect(_on_decree_started)
		director.style_rung.connect(func(_style: StringName, _rung: StringName) -> void: notice(RUNG))
	return self


func _ready() -> void:
	name = "FirstHints"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_PAUSABLE
	card = PanelContainer.new()
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(&"panel", _style())
	card.visible = false
	add_child(card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 0)
	card.add_child(column)
	title = UiStyle.label(Strings.of(TITLE_KEY), TITLE_FONT, UiStyle.COLOR_TEXT_DIM)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(title)
	text = UiStyle.label("", FONT, UiStyle.COLOR_TEXT)
	text.name = "Text"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(WIDTH - MARGIN_X * 2.0 - EDGE_BAR, 0.0)
	column.add_child(text)
	Events.drum_fired.connect(_on_drum_fired)
	Events.tier_room_started.connect(_on_room_started)
	Events.player_hit.connect(_on_player_hit)
	get_viewport().size_changed.connect(_place)


## True when the hints are on (the setting).
static func enabled() -> bool:
	return Settings.hints()


## True when `id` was shown in this save.
static func seen(id: StringName) -> bool:
	return MetaStore.hint_seen(id)


## True when `id` was shown: a RUN_IDS one in this run, the others in this save.
func seen_now(id: StringName) -> bool:
	if RUN_IDS.has(id):
		var run: Object = director.run if director != null else null
		return _run_seen.has(id) and _run_seen[id] == run
	return seen(id)


## F1 «сбросить подсказки»: every hint new again.
static func reset_seen() -> void:
	MetaStore.hints_wipe()


## `id` met: queued to show unless it was seen, is queued or shows now, or the
## hints are off. True when queued.
func notice(id: StringName) -> bool:
	if not IDS.has(id) or not enabled() or seen_now(id) or current == id or queue.has(id):
		return false
	if not URGENT.has(id):
		queue.append(id)
		return true
	queue.push_front(id)
	if current != &"" and not URGENT.has(current):
		# Its card again after the urgent one, whole.
		queue.insert(1, current)
		_hide()
		_gap = 0.0
	return true


## The words of `id`'s card (its key's, the game's keys in it).
func words_of(id: StringName) -> String:
	return Settings.hint(Strings.of(text_key(id)), _gamepad)


## Task 67 (the lead: under the wheel no «Q — случайный выстрел»): `id`'s key - under
## the wheel the drum's two cards their wheel's words (Q nothing, or «перещёлкнуть»
## with `drum/wheel_q_click`; GameHud.loop_hint_key's choice).
static func text_key(id: StringName) -> StringName:
	var hint := GameHud.loop_hint_key()
	if hint != GameHud.HINT_LOOP and Guards.loop_on():
		if id == DRUM_FULL:
			return &"FIRST_DRUM_FULL_WHEEL_Q" if hint == GameHud.HINT_LOOP_WHEEL_Q else &"FIRST_DRUM_FULL_WHEEL"
		if id == MISFIRE:
			return &"FIRST_MISFIRE_WHEEL"
	return TEXT_KEYS[id]


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad != _gamepad and (pad or event is InputEventKey or event is InputEventMouseButton):
		_gamepad = pad
		if current != &"":
			text.text = words_of(current)


func _process(delta: float) -> void:
	if not enabled():
		queue.clear()
		_hide()
		return
	_decree_left = maxf(_decree_left - delta, 0.0)
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SEC
		_look()
	if current == INSPECTOR and Inspector.stamps_landed != _stamps_at_show:
		left = 0.0
	if current != &"":
		left -= delta
		card.modulate.a = clampf(left / FADE_SEC, 0.0, 1.0)
		if left <= 0.0:
			_hide()
			_gap = GAP_SEC
		return
	if _gap > 0.0:
		_gap -= delta
		return
	if not queue.is_empty() and _may_show():
		_show(queue.pop_front())


func _notification(what: int) -> void:
	if card == null:
		return
	if what == NOTIFICATION_PAUSED:
		card.visible = false
	elif what == NOTIFICATION_UNPAUSED:
		card.visible = current != &""


## A card may come now: a fight or a room done, no scene of the story playing,
## no plate of the house's memory at the top (§8ц.8: over room 1 a while - the
## critic on fca18c5: they lay on each other).
func _may_show() -> bool:
	if _plate_up or _in_easter or _decree_left > 0.0 or (director != null and not SHOW_STATES.has(int(director.state))):
		return false
	return not _story_playing()


func _show(id: StringName) -> void:
	current = id
	left = minf(show_sec, SHOW_SEC_OF.get(id, show_sec))
	if RUN_IDS.has(id):
		_run_seen[id] = director.run if director != null else null
	else:
		MetaStore.set_hint_seen(id)
	_stamps_at_show = Inspector.stamps_landed
	title.text = Strings.of(TITLE_KEY)
	text.text = words_of(id)
	card.modulate.a = 1.0
	card.visible = true
	_place()
	shown.emit(id)


func _hide() -> void:
	current = &""
	left = 0.0
	card.visible = false


## Task 64.2: the card at the top left under the room's line, WIDTH wide.
func _place() -> void:
	if card == null:
		return
	card.reset_size()
	card.size = card.get_combined_minimum_size()
	card.position = Vector2(LEFT, TOP)


## The strip's margins and its edge's bar on the left (task 64.2; the frame the UI's
## ochre, Palette.UI_HEAD).
const MARGIN_X := 12.0
const MARGIN_Y := 6.0
const EDGE_BAR := 3.0


static func _style() -> StyleBoxFlat:
	var box := UiStyle.panel_box(Palette.UI_HEAD.darkened(0.35), Color(UiStyle.COLOR_PANEL, 0.88), 1)
	box.content_margin_left = MARGIN_X + EDGE_BAR
	box.content_margin_right = MARGIN_X
	box.content_margin_top = MARGIN_Y
	box.content_margin_bottom = MARGIN_Y + 2.0
	box.border_width_left = int(EDGE_BAR)
	box.border_color = Palette.UI_HEAD
	return box


## A scene or a comic of the story plays (the group cutscenes).
func _story_playing() -> bool:
	for node in get_tree().get_nodes_in_group(Cutscene.GROUP):
		if node.has_method(&"is_running") and bool(node.call(&"is_running")):
			return true
	return false


## The first meetings the game shows by its state, in a fight: the drum's full
## charge, a chamber F fires at the cursor under the hammer charged, an ampoule that may be
## pricked, an armoured brute among the enemies.
func _look() -> void:
	# §8ял.3: the run's first mark «БРАК» on the hero (a mark is a fight's; the
	# card waits for _may_show as every other).
	if not seen_now(INSPECTOR) and Inspector.Mark.current != null and is_instance_valid(Inspector.Mark.current):
		notice(INSPECTOR)
	if director == null or director.state != RunDirector.State.FIGHT:
		return
	if drum != null and is_instance_valid(drum) and drum.is_enabled() and drum.combat_active:
		var ready := drum.is_ready()
		if ready:
			notice(DRUM_FULL)
			var under := drum.shot_under_hammer()
			# §8ящ: a chamber F fires at the cursor - a throw or one with a direction.
			if ModuleEffects.THROWN_MODULES.has(under) or ModuleDb.DIRECTED.has(under):
				notice(AIM_CHAMBER)
		if drum.can_use_ampoule():
			notice(AMPOULE)
	_look_psychosis()
	if not seen(ARMORED_BRUTE):
		for node in get_tree().get_nodes_in_group(Enemy.GROUP):
			var enemy := node as Enemy
			if enemy == null or not enemy.is_active() or not enemy.has_method(&"armor"):
				continue
			var armor: Variant = enemy.call(&"armor")
			if armor is BruteArmor and (armor as BruteArmor).is_intact():
				notice(ARMORED_BRUTE)
				break


## Task 62.3: the first meetings of psychosis in a fight - an overclocked module in
## the drum, the floor over 0, a breakdown, a step of the ladder.
func _look_psychosis() -> void:
	if drum == null or not is_instance_valid(drum):
		return
	if Upgrades.PSYCH_CARDS.has_source(drum.drum):
		notice(OVERCLOCK)
	if drum.psychosis_floor() > 0.001:
		notice(FLOOR)
	if PsychosisLoop.breaking(get_tree()):
		notice(BREAKDOWN)
	if LADDER.step_of(drum.psychosis_total()) > 0:
		notice(PSY_STEP)


## Task 62.3: the first blow the hero's armour took.
func _on_player_hit(hit: HitInfo) -> void:
	if hit != null and hit.armor_taken > 0.0:
		notice(HERO_ARMOR)


func _on_house_plate(lines: Array[String], low: bool) -> void:
	_plate_up = not lines.is_empty() and not low


## §8ям.3: a decree began - its plate first; a card up now goes back to the
## queue's front, whole, and comes again after the plate.
func _on_decree_started(_id: StringName) -> void:
	_decree_left = DECREE_PLATE_SEC
	if current != &"":
		queue.push_front(current)
		_hide()
		_gap = 0.0


func _on_drum_fired(result: Dictionary) -> void:
	if StringName(result.get("outcome", &"")) == Drum.OUT_MISFIRE:
		notice(MISFIRE)


func _on_room_started(info: Dictionary) -> void:
	# Task 83 (§8яяа): none in an easter (the Corridor's drum silent); a card up goes
	# back to the queue's front, whole, and comes again in its exit room.
	_in_easter = info.has("easter") and StringName(info.get("type", &"")) != RunDirector.DoorsPart.EasterPart.EXIT
	if _in_easter and current != &"":
		queue.push_front(current)
		_hide()
		_gap = 0.0
	if StringName(info.get("type", &"")) == TierPlan.REST:
		notice(REST_ROOM)

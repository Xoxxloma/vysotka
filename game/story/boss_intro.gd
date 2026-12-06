## Rules §8о.4 (task 20; the critic's review, e8a5d30): the Trio's entrance as
## the fight in her arena begins. RunDirector makes it once the room is built
## (boss/intro 1); it waits for her to stand there (her spawn done), then:
## - the full one (the first meeting by boss_met, or boss/intro_full 1): black
##   bars; her heads go round once - the cook, the cleaner, the concierge - each
##   says its line (BOSS_INTRO_<HEAD>_<N>, the one the data chose) in the dialogue
##   window with its portrait, the hero's dimmed on the right; between them the
##   head turns with the drum's mechanical click and the common portrait shows;
##   after the concierge a fourth click with no line - back to the cook, the whole
##   turn; about 14 s;
## - the short one (the meetings after; the author, 82c55c8): no bars, a head at
## random and a line of its five at random, never the same line twice running;
## the fight begins with that head (phase 1 round from it); the window goes by
## itself in SHORT_SEC, sooner by E or a punch.
## - the house remembers (rules §8ц.2 with the critic's §8ц.7, task 21): the
## short one with the head she fell under last (RunDirector.house_trio) and a
## line of its «помню» (BOSS_REMEMBER_<HEAD>_<N>) in place of the random one.
## While it lasts she stands and nothing hurts her (Boss.held), the hero has no
## control, the others the wave brought stand. A short E - the rest of the line,
## then the next; a short Esc or Start - the pause, it waits; E or Esc held
## HOLD_SEC (Y or B) - straight to the fight. No «Esc — уйти» in the window.
class_name BossIntro
extends Node

signal finished(skipped: bool)

const GROUP := &"boss_intros"
const HOLD_SEC := 1.0
const TURN_SEC := 0.55
const SHORT_SEC := 2.5
## Typed as the talks (§8н.14).
const CHARS_PER_SEC := 60.0
const CLICK := "res://audio/sfx/drum/q_spin_01.wav"
const BAR := 0.11
## Under the game's interface (the window over it): the bars cover the room only.
const LAYER := 5
const COMMON := &"boss_all"
## The heads in their order, the persona of each and its portrait.
const ORDER: Array[StringName] = [&"cook", &"cleaner", &"concierge"]
const TITLE_KEYS: Dictionary[StringName, StringName] = {&"cook": &"BOSS_COOK", &"cleaner": &"BOSS_CLEANER", &"concierge": &"BOSS_CONCIERGE"}
const NEXT_KEY := &"DLG_NEXT"
## The short one's line said last ([talks] boss/short_last: head x 10 + line),
## never twice running.
const LAST_KEY := "short_last"
const SAVE_WHO := &"boss"
## §8ц.2: the «помню» lines a head has.
const REMEMBER_LINES := 2

var full: bool = true
var skipped: bool = false
## The head now (the rules' names: cook, cleaner, warden) and the step (0..:
## each line and each turn a step).
var head: StringName = &""
## Her persona now (Boss's: cook, cleaner, concierge).
var _persona: StringName = &""
var step: int = 0
var boss: Node
var _director: Node
var _player: Node
var _waves: Node
var _running: bool = false
var _started: bool = false
var _key: StringName = &""
var _typed: float = 0.0
var _held_e: float = 0.0
var _held_esc: float = 0.0
var _esc_down: bool = false
var _age: float = 0.0
var _gamepad: bool = false
var _bars: CanvasLayer
var _click: AudioStreamPlayer
var _frozen: Array[Node] = []
var _hud: CanvasItem


func _ready() -> void:
	name = "BossIntro"
	add_to_group(GROUP)


## Starts it over the fight just begun: `full` the whole round of heads.
func start(director: Node, player: Node, waves: Node, p_full: bool) -> void:
	_director = director
	_player = player
	_waves = waves
	full = p_full
	_running = true
	_hold_hero(true)


func is_running() -> bool:
	return _running


## The key of the line in the window now (&"" between them).
func line_key() -> StringName:
	return _key


## The line typed so far (signs) and whether it still types.
func typed() -> int:
	return int(_typed)


func is_typing() -> bool:
	return not _key.is_empty() and _typed < float(_text().length())


func _text() -> String:
	return String(tr(_key)) if not _key.is_empty() else ""


func _process(delta: float) -> void:
	if not _running:
		return
	if not _started:
		boss = _the_boss()
		if boss == null:
			return
		_started = true
		_begin()
		return
	# A long frame (a room just built) no step of it: the short one's 2.5 s are seen.
	_age += minf(delta, 0.1)
	if is_typing():
		_typed = minf(_typed + delta * CHARS_PER_SEC, float(_text().length()))
	_show()
	# E: held - the fight; a short one - the rest of the line, then on.
	if Input.is_action_pressed(&"interact"):
		_held_e += delta
		if _held_e >= HOLD_SEC:
			_skip()
			return
	elif _held_e > 0.0:
		_held_e = 0.0
		_advance()
	if _esc_down:
		_held_esc += delta
		if _held_esc >= HOLD_SEC:
			_esc_down = false
			_skip()
			return
	if not full:
		if _age >= SHORT_SEC or Input.is_action_just_pressed(&"punch"):
			_end(false)


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	if pad or event is InputEventKey or event is InputEventMouseButton:
		_gamepad = pad
	if not _running or not _started:
		return
	# Esc / Start / B: held - the fight; a short one - the pause (it waits).
	if event.is_action(&"pause") or event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_esc_down = true
			_held_esc = 0.0
		elif not event.is_pressed() and _esc_down:
			_esc_down = false
			if _held_esc < HOLD_SEC:
				for menu in get_tree().get_nodes_in_group(&"pause_menu"):
					menu.call(&"set_paused", true)
					break


## The boss of the wave, standing (her spawn done); null till then.
func _the_boss() -> Node:
	if _waves == null:
		return null
	for enemy: Node in _waves.call(&"get_enemies"):
		if is_instance_valid(enemy) and enemy.has_method(&"intro_turn") and bool(enemy.call(&"is_active")):
			return enemy
	return null


func _begin() -> void:
	boss.set(&"held", true)
	# The others the wave brought (phantoms) stand too.
	for enemy: Node in _waves.call(&"get_enemies"):
		if is_instance_valid(enemy) and enemy != boss:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			_frozen.append(enemy)
	_click = AudioStreamPlayer.new()
	_click.name = "Click"
	_click.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	if ResourceLoader.exists(CLICK):
		_click.stream = load(CLICK)
	add_child(_click)
	if full:
		# The full one begins with the cook (§7а): she faces him first.
		boss.call(&"intro_turn", &"cook", 0.0)
		_persona = &"cook"
		head = &"cook"
		_build_bars()
		_hide_hud(true)
		_say(Dialogues.boss_line(&"cook"))
	else:
		# §8ц.2: the house remembers the head she fell under - it speaks first.
		var remembered: StringName = &""
		if _director != null and _director.has_method(&"house_trio"):
			remembered = _director.call(&"house_trio")
		var said := _remember_line(remembered) if HouseMemory.HEADS.has(remembered) else _short_line()
		# Her head on the one that speaks: the fight begins with it.
		boss.call(&"intro_turn", _persona, 0.0)
		_say(said)


## The short one's line: a head at random and a line of its at random, never
## the last one said (of all fifteen); the head and her persona set by it.
func _short_line() -> StringName:
	var last := MetaStore.talk_value(SAVE_WHO, LAST_KEY, -1)
	var pool: Array[int] = []
	for at_head in ORDER.size():
		var lines := Dialogues.boss_lines(Boss.intro_head(ORDER[at_head]))
		for index in lines.size():
			var code := at_head * 10 + index
			if code != last:
				pool.append(code)
	if pool.is_empty():
		_persona = &"cook"
		head = &"cook"
		return &""
	var code := pool[randi() % pool.size()]
	MetaStore.set_talk_value(SAVE_WHO, LAST_KEY, code)
	_persona = ORDER[code / 10]
	head = Boss.intro_head(_persona)
	return Dialogues.boss_lines(head)[code % 10]


## §8ц.2: the head `persona` and a line of its «помню» at random.
func _remember_line(persona: StringName) -> StringName:
	_persona = persona
	head = Boss.intro_head(persona)
	return StringName("BOSS_REMEMBER_%s_%d" % [HouseMemory.HEADS[persona], randi_range(1, REMEMBER_LINES)])


func _say(key: StringName) -> void:
	_key = key
	_typed = 0.0
	if not key.is_empty():
		var said: Dictionary = boss.get(&"intro_said")
		said[head] = key
	_show()


## A short E: the rest of the line; else the next step.
func _advance() -> void:
	if is_typing():
		_typed = float(_text().length())
		return
	if not full:
		_end(false)
		return
	var at := ORDER.find(_persona)
	_key = &""
	_show()
	step += 1
	_turn_to(ORDER[(at + 1) % ORDER.size()], at + 1 >= ORDER.size())


## The click, the head turning; then its line (none for the fourth: the fight).
func _turn_to(next: StringName, last: bool) -> void:
	if _click.stream != null:
		_click.play()
	boss.call(&"intro_turn", next, TURN_SEC)
	_persona = next
	head = Boss.intro_head(next)
	await get_tree().create_timer(TURN_SEC, false).timeout
	if not _running:
		return
	step += 1
	if last:
		_end(false)
	else:
		_say(Dialogues.boss_line(head))


func _skip() -> void:
	skipped = true
	_end(true)


func _end(was_skipped: bool) -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(boss):
		# The full one's fight begins with the cook (§7а), her head back on her; the
		# short one's with the head that spoke.
		if full and _persona != &"cook":
			boss.call(&"intro_turn", &"cook", 0.0)
		boss.set(&"held", false)
	for enemy in _frozen:
		if is_instance_valid(enemy):
			enemy.process_mode = Node.PROCESS_MODE_INHERIT
	_frozen.clear()
	if _bars != null:
		_bars.queue_free()
	_hide_hud(false)
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


func _show() -> void:
	for panel in get_tree().get_nodes_in_group(TalkPanel.GROUP):
		var who := COMMON if _key.is_empty() else StringName("boss_%s" % head)
		var keys := Settings.hint(tr(NEXT_KEY), _gamepad) if full else ""
		(panel as TalkPanel).show_speaker(who, tr(TITLE_KEYS.get(_persona, &"")), _text(), typed() if is_typing() else -1, keys, Palette.DANGER)


func _hold_hero(hold: bool) -> void:
	if _player != null and is_instance_valid(_player) and &"control_enabled" in _player:
		_player.set(&"control_enabled", not hold)


func _hide_hud(hide: bool) -> void:
	if hide:
		var overlay: Variant = _director.get_parent().get(&"overlay") if _director != null and _director.get_parent() != null else null
		if overlay is CanvasLayer:
			_hud = (overlay as CanvasLayer).get(&"hud") as CanvasItem
			if _hud != null:
				_hud.visible = false
	elif _hud != null and is_instance_valid(_hud):
		_hud.visible = true
		_hud = null


func _build_bars() -> void:
	_bars = CanvasLayer.new()
	_bars.name = "Bars"
	_bars.layer = LAYER
	add_child(_bars)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR
		bar.anchor_bottom = BAR if top else 1.0
		_bars.add_child(bar)

## Rules §8о.4, §8ц.2: the Trio's entrance as her arena's fight begins - the full
## round of three heads at the first meeting, a short line of one head after (§8ц.9:
## about her last fight with him, by the head that ended it); she stands and the hero waits meanwhile.
class_name BossIntro
extends BossEntrance

const GROUP := &"boss_intros"
const HOLD_SEC := 1.0
const TURN_SEC := 0.55
const SHORT_SEC := 2.5
## Typed as the talks (§8н.14).
const CHARS_PER_SEC := 60.0
const CLICK := "res://audio/sfx/drum/q_spin_01.wav"
const BAR := 0.11
const SPOKEN := preload("res://text/spoken.gd")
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

var full: bool = true
var skipped: bool = false
## The head now (the rules' names: cook, cleaner, warden) and the step (0..:
## each line and each turn a step).
var head: StringName = &""
## Her persona now (Boss's: cook, cleaner, concierge).
var _persona: StringName = &""
var step: int = 0
var boss: Boss
## §8ц.9-10: the key of her line about the last fight or her note and the head of it (Boss.intro_head's names); &"" none.
var _memory: StringName = &""
var _remembered: StringName = &""
var _waves: WaveDirector
var _started: bool = false
var _key: StringName = &""
var _typed: float = 0.0
var _held_e: float = 0.0
var _held_esc: float = 0.0
var _esc_down: bool = false
var _age: float = 0.0
var _bars: CanvasLayer
var _click: AudioStreamPlayer
var _frozen: Array[Node] = []
var _hud_hidden: CanvasItem
## The talk's windows, made at the first read (_talk_panels).
var _panels: GroupList


func _ready() -> void:
	name = "BossIntro"
	add_to_group(GROUP)


## The run's call: her entrance over the fight just begun, she found among its waves as she stands (`hud` hidden
## under the full one).
func play(cue: STAGE_CUE) -> void:
	start(cue.hero, cue.waves as WaveDirector, cue.full, cue.line, cue.remembered)


## Starts it over the fight just begun: `full` the whole round of heads; `memory` her line about the last
## fight, said by the head `remembered` (§8ц.9).
func start(player: Node, waves: WaveDirector, p_full: bool, memory: StringName = &"", remembered: StringName = &"") -> void:
	_memory = memory
	_remembered = remembered
	_player = player
	_waves = waves
	full = p_full
	_running = true
	_hold_hero(true)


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
	# A long frame (a room just built) is no step of it: the short one's 2.5 s are seen.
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
		if _age >= _short_sec() or Input.is_action_just_pressed(&"punch"):
			_end(false)


func _input(event: InputEvent) -> void:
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
				for menu in get_tree().get_nodes_in_group(PauseOverlay.GROUP):
					(menu as PauseOverlay).set_paused(true)
					break


## The boss of the wave, standing (her spawn done); null till then.
func _the_boss() -> Boss:
	if _waves == null:
		return null
	for enemy: Node3D in _waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Boss and (enemy as Boss).is_active():
			return enemy as Boss
	return null


func _begin() -> void:
	boss.held = true
	# The others the wave brought (phantoms) stand too.
	for enemy: Node3D in _waves.get_enemies():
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
		boss.intro_turn(&"cook", 0.0)
		_persona = &"cook"
		head = &"cook"
		_build_bars()
		_hide_hud(true)
		_say(_round_line())
	else:
		# §8ц.9: the head that ended the last fight speaks of it; else any.
		var said := _memory_line() if _memory != &"" else _short_line()
		# Her head on the one that speaks: the fight begins with it.
		boss.intro_turn(_persona, 0.0)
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


## The full round's line of the head in front: the remembered one's its own (§8ц.10: the first meeting, her note read).
func _round_line() -> StringName:
	return _memory if _memory != &"" and head == _remembered else Dialogues.boss_line(head)


## §8ц.9: her line about the last fight, the head of it in front.
func _memory_line() -> StringName:
	_persona = ORDER[0]
	for persona: StringName in ORDER:
		if Boss.intro_head(persona) == _remembered:
			_persona = persona
	head = Boss.intro_head(_persona)
	return _memory


## How long the short one lasts: a line about the last fight is read to its end.
func _short_sec() -> float:
	return SPOKEN.seconds(_text(), SHORT_SEC) if _memory != &"" else SHORT_SEC


func _say(key: StringName) -> void:
	_key = key
	_typed = 0.0
	if not key.is_empty():
		boss.intro_said[head] = key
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
	boss.intro_turn(next, TURN_SEC)
	_persona = next
	head = Boss.intro_head(next)
	await get_tree().create_timer(TURN_SEC, false).timeout
	if not _running:
		return
	step += 1
	if last:
		_end(false)
	else:
		_say(_round_line())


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
			boss.intro_turn(&"cook", 0.0)
		boss.held = false
	for enemy in _frozen:
		if is_instance_valid(enemy):
			enemy.process_mode = Node.PROCESS_MODE_INHERIT
	_frozen.clear()
	if _bars != null:
		_bars.queue_free()
	_hide_hud(false)
	for panel in _talk_panels():
		(panel as TalkPanel).close()
	_hold_hero(false)
	finished.emit(was_skipped)


func _show() -> void:
	for panel in _talk_panels():
		var who := COMMON if _key.is_empty() else StringName("boss_%s" % head)
		var keys := Settings.hint(tr(NEXT_KEY), Settings.is_gamepad()) if full else ""
		(panel as TalkPanel).show_speaker(who, tr(TITLE_KEYS.get(_persona, &"")), _text(), typed() if is_typing() else -1, keys, Palette.DANGER)


func _hide_hud(hide: bool) -> void:
	if hide:
		_hud_hidden = hud if is_instance_valid(hud) else null
		if _hud_hidden != null:
			_hud_hidden.visible = false
	elif _hud_hidden != null and is_instance_valid(_hud_hidden):
		_hud_hidden.visible = true
		_hud_hidden = null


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


## The talk's windows (their group kept for the tick's reads: engineering §11.2); made at the first.
func _talk_panels() -> Array[Node]:
	if _panels == null:
		_panels = GroupList.new(get_tree(), TalkPanel.GROUP)
	return _panels.nodes()

## Rules §8и.3 (task 15, D-052, R-83): talking to the three in the basement.
## The nearest of them within REACH of the hero (measured from its talk_from())
## shows «E — поговорить» (no outline since §8к.6: its own lamp tells it). E
## begins the talk: the ally
## leaves its work and turns to the hero; the hero stands - his control off
## for the whole talk (§8н.14: a move frees nothing); the window below shows
## the lines, then the purchase (the director, talk_changed).
## In the talk E buys from the engineer and the doctor while their line sells
## (buy_asked: the director buys and the talk goes on; the module's install
## screen ends it), and ends it at the teacher or with nothing to buy; Esc (B,
## Start on the gamepad) ends it, and so does the hero END_REACH away. §8л.5: E
## opens the ally's screen of permanent purchases (buy_asked too, the line
## «E — улучшения · лом N»); the Esc that closes the screen leaves the talk on.
## Rules §8к.5 (task 16): the way out is one of what E answers - the blast door
## (BasementExit) within REACH of its point shows «E — выйти» when it is nearer
## than any of the three; E there asks to go up (exit_asked), once. One hint at a
## time, the nearest's.
##
## Rules §8н.14 (task 19): a talk is a dialogue - the ally's lines and the hero's
## (Dialogues: the group that fits the story's counters), typed CHARS_PER_SEC
## (game time); E shows a line still typing whole, else the next; after the last
## the choice: E - the ally's purchases (buy_asked, as before), Esc - away. The
## world stands: the hero holds still for the whole talk (a move frees nothing),
## the ally in its talk's clip; Esc ends it. The lines once a return (§8н.15б):
## a talk again with the same ally opens at the choice.
class_name BasementTalk
extends Node3D

## A talk began (`ally`), its panel changed (the same ally) or it ended (null).
signal talk_changed(ally: BasementAlly)
## Task 27 §2: an entry line began ({who, text, cond}) or they are over ({}).
signal bark_changed(line: Dictionary)
## E in a talk while the ally's line sells.
signal buy_asked(ally: BasementAlly)
## §8к.5: E at the way out - up to the tier's first room.
signal exit_asked

const GROUP := &"basement_talk"
## §8и.3: near as a place of purchase was, ~1.6 m; the talk ends past ~2.5 m.
const REACH := 1.6
const END_REACH := 2.5
## Rules §8н.13, §8н.15б: the hint by an ally, the key of the device in it.
const TALK_HINT := &"HINT_TALK"
## §8н.14: the lines typed this fast, signs a second, no sound.
const CHARS_PER_SEC := 60.0
## Task 27 §2: the entry lines (ShelterTalks.entry) one after another, each
## over its speaker's head and as the subtitle: BARK_BASE + its signs at
## BARK_READ a second, BARK_MIN..BARK_MAX; ENTRY_DELAY after the shelter is
## there (and no film on). E with no one in reach shows the next; a talk ends them.
const BARK_BASE := 1.2
const BARK_READ := 18.0
const BARK_MIN := 3.0
const BARK_MAX := 6.0
const ENTRY_DELAY := 0.8
## Task 27 §2: the menu of the one in reach (AllyMenu) - «Поговорить» (his next
## talk, ShelterTalks.next_conv) and his action (the teacher's notebook, the
## engineer's chambers, the doctor's healing: what E at a talk's choice opens -
## shown while it is open). menu_focus the one E picks; ui_up / ui_down (the
## arrows, the d-pad) turn it, a click picks either.
const MENU_TALK := &"talk"
const MENU_ACT := &"act"
const TALK_WORD := &"ALLY_MENU_TALK"
## Task 62.3: «Напомни» - his explanations heard said again (ShelterTalks.remind).
const MENU_REMIND := &"remind"
const REMIND_WORD := &"ALLY_MENU_REMIND"
const ACT_WORDS: Dictionary[StringName, StringName] = {
	&"teacher": &"ALLY_MENU_ACT_TEACHER", &"engineer": &"ALLY_MENU_ACT_ENGINEER", &"doctor": &"ALLY_MENU_ACT_DOCTOR",
}

var _allies: Array[BasementAlly] = []
var _talking: BasementAlly
var _hint_ally: BasementAlly
## The hero held still by the talk (his control off) until he moves.
var _held: Node
## §8к.5: the way out, its hint shown, asked once.
var _exit: BasementExit
var _exit_hinted: bool = false
var _exit_asked: bool = false
## §8н.14: the talk's lines ({who, text (a key), expression}), the one shown, its
## signs typed so far; past the last - the choice.
var _lines: Array[Dictionary] = []
var _line: int = 0
var _typed: float = 0.0
## The allies talked to this return (§8н.15б, §8о.2: their lines once a return).
var _heard: Dictionary[StringName, bool] = {}
## Task 27 §2: the entry lines to say, the one said now (-1 before the first),
## its seconds left; the wait before the first.
var _entry: Array[Dictionary] = []
var _entry_at: int = -1
var _entry_left: float = 0.0
var _entry_wait: float = -1.0
## Task 27 §2: the menu's item E picks; the hero's answer E picks.
var menu_focus: StringName = MENU_TALK
var answer_focus: int = 0
## §8н.8: the summary plate is open, or its E (that may have shut it) is still held.
var _plate_e: bool = false
## Task 48.8: the talk going on ({who, id}: ShelterTalks.next_conv's; {} none) -
## left before its last line it is not heard (ShelterTalks.unhear).
var _conv: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)


func setup(allies: Array[BasementAlly], way_out: BasementExit = null) -> void:
	_allies = allies
	_exit = way_out


## The way out (§8к.5); null without one.
func exit() -> BasementExit:
	# Out of the tree (the basement going, the scene changing): no way out to
	# measure - its door's place would be read off the tree.
	if _exit == null or not is_instance_valid(_exit) or not _exit.is_inside_tree():
		return null
	return _exit


func allies() -> Array[BasementAlly]:
	var out: Array[BasementAlly] = []
	for ally in _allies:
		if is_instance_valid(ally):
			out.append(ally)
	return out


## The ally the hero talks to; null outside a talk.
func talking_ally() -> BasementAlly:
	return _talking if _talking != null and is_instance_valid(_talking) else null


## The ally whose hint is shown (the nearest within REACH); null for none.
func hint_ally() -> BasementAlly:
	return _hint_ally if _hint_ally != null and is_instance_valid(_hint_ally) else null


func is_hint_visible() -> bool:
	var ally := hint_ally()
	return ally != null and ally.is_hint_visible()


## True while the talk holds the hero still (his control off till he moves).
func is_holding() -> bool:
	return _held != null and is_instance_valid(_held)


## The line of the ally's purchase on the panel, the key of the device in it.
func offer_text(ally: BasementAlly) -> String:
	return ally.offer_text(_gamepad()) if ally != null else ""


# --- §8н.14: the dialogue -----------------------------------------------------

## The talk's lines (each {who, text, expression}); empty at a talk again.
func lines() -> Array[Dictionary]:
	return _lines


## The line shown now ({} at the choice or outside a talk).
func line() -> Dictionary:
	return _lines[_line] if talking_ally() != null and _line < _lines.size() else {}


func line_index() -> int:
	return _line


## The line's text in the language now ("" at the choice).
func line_text() -> String:
	var shown := line()
	return tr(StringName(shown.get("text", &""))) if not shown.is_empty() else ""


## The signs of the line typed so far.
func typed() -> int:
	return mini(int(_typed), line_text().length())


func is_typing() -> bool:
	return not line().is_empty() and typed() < line_text().length()


## After the lines: E - the purchases, Esc - away.
func at_choice() -> bool:
	return talking_ally() != null and _line >= _lines.size()


## E in the lines: a line still typing shown whole, else the next one (a line
## waiting for the hero's answer waits - answer()).
func next() -> void:
	if at_choice() or answering():
		return
	if is_typing():
		_typed = float(line_text().length())
		return
	_line += 1
	_typed = 0.0


# --- task 27 §2: the menu and the hero's answers ---------------------------------

## The one whose menu shows (in reach, no talk); null for none.
func menu_ally() -> BasementAlly:
	return hint_ally()


## What `ally`'s menu holds: «Поговорить», «Напомни» once one of his explanations
## was heard (task 62.3), and his action while it is open.
func menu_items(ally: BasementAlly) -> Array[StringName]:
	var out: Array[StringName] = [MENU_TALK]
	if ally != null and not ShelterTalks.remind_items(ally.who).is_empty():
		out.append(MENU_REMIND)
	if ally != null and ally.is_offer_open():
		out.append(MENU_ACT)
	return out


## The words of `what` in `ally`'s menu.
static func menu_word(ally: BasementAlly, what: StringName) -> String:
	if what == MENU_ACT and ally != null:
		return Strings.of(ACT_WORDS.get(ally.who, TALK_WORD))
	if what == MENU_REMIND:
		return Strings.of(REMIND_WORD)
	return Strings.of(TALK_WORD)


## The menu's `what` picked (E, a click, AllyMenu.choose): his next talk, or his
## action - the talk at its choice and what E there opens.
func choose(what: StringName) -> void:
	var ally := menu_ally()
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if ally == null or player == null or not menu_items(ally).has(what):
		return
	if what == MENU_ACT:
		_begin(ally, player, false)
		buy_asked.emit(ally)
	else:
		_begin(ally, player, true, what == MENU_REMIND)


## True while the line shown waits for the hero's answer (typed whole; its
## answers on, F1 «Рыжий отвечает»; «Напомни»'s question always - task 62.3: a menu).
func answering() -> bool:
	var shown := line()
	return not shown.is_empty() and not is_typing() and not shown.get("answered", false) \
		and not (shown.get("answers", []) as Array).is_empty() and (ShelterTalks.answers_on() or shown.get("remind", false))


## The answers the hero may give now ({text, reply}); empty with none.
func answers() -> Array:
	return line().get("answers", []) if answering() else []


## The hero's answer `index`: his line next, the ally's reply (if it has one)
## in place of the line after it (§2: an answer changes the next line at most).
func answer(index: int) -> void:
	var given := answers()
	if index < 0 or index >= given.size():
		return
	var picked: Dictionary = given[index]
	_lines[_line]["answered"] = true
	var hero := {"who": Dialogues.HERO, "text": StringName(picked.get("text", &"")), "expression": &"", "answers": []}
	_lines.insert(_line + 1, hero)
	var reply := StringName(picked.get("reply", &""))
	if picked.has("conv"):
		# Task 62.3: «Напомни» - the talk asked for after the question (none: «Ничего.»).
		var again := ShelterTalks.conv_again(_talking.who, str(picked["conv"]))
		for at in again.size():
			_lines.insert(_line + 2 + at, again[at])
	elif reply != &"":
		var said := {"who": _talking.who, "text": reply, "expression": &"", "answers": []}
		if picked.get("insert", false):
			# Task 62.3: the explanations' replies come between, the talk's next line kept.
			_lines.insert(_line + 2, said)
		elif _line + 2 < _lines.size():
			_lines[_line + 2] = said
		else:
			_lines.append(said)
	_line += 1
	_typed = 0.0
	answer_focus = 0


## True when `who`'s lines were heard this return.
func heard(who: StringName) -> bool:
	return _heard.get(who, false)


func _type(delta: float) -> void:
	if not at_choice():
		_typed = minf(_typed + delta * CHARS_PER_SEC, float(line_text().length()))


# --- task 27 §2: the entry lines -------------------------------------------------

## The three's lines as the hero comes back (ShelterTalks.entry, the save moved
## on now), said once the shelter has stood ENTRY_DELAY with no film on.
func begin_entry() -> void:
	_entry = ShelterTalks.entry()
	_entry_at = -1
	_entry_wait = ENTRY_DELAY if not _entry.is_empty() else -1.0


## True while an entry line is said.
func barking() -> bool:
	return _entry_at >= 0 and _entry_at < _entry.size()


## The entry line said now ({who, text, cond}); {} with none.
func bark_line() -> Dictionary:
	return _entry[_entry_at] if barking() else {}


## The entry lines of this return (said or to come).
func entry_lines() -> Array[Dictionary]:
	return _entry


## Seconds an entry line of `text` (a key) stays.
static func bark_seconds(text: String) -> float:
	return clampf(BARK_BASE + float(text.length()) / BARK_READ, BARK_MIN, BARK_MAX)


## The next entry line (the one said now off); past the last, over.
func next_bark() -> void:
	var said := _ally_of(StringName(bark_line().get("who", &"")))
	if said != null:
		said.say("")
	_entry_at += 1
	if not barking():
		end_entry()
		return
	var line := bark_line()
	var ally := _ally_of(StringName(line.get("who", &"")))
	var text := tr(StringName(line.get("text", &"")))
	_entry_left = bark_seconds(text)
	if ally != null:
		ally.say(text, get_tree().get_first_node_in_group(&"player") as Node3D)
	bark_changed.emit(line)


## The entry lines over: each one quiet and back to work.
func end_entry() -> void:
	var was := _entry_wait >= 0.0 or barking()
	for ally in allies():
		if ally.is_saying():
			ally.say("")
	_entry_at = _entry.size()
	_entry_wait = -1.0
	if was:
		bark_changed.emit({})


func _tick_entry(delta: float) -> void:
	if _entry_wait >= 0.0:
		var director := get_tree().get_first_node_in_group(Groups.STORY_DIRECTOR) as StoryDirector
		if director != null and director.in_film():
			return
		_entry_wait -= delta
		if _entry_wait < 0.0:
			next_bark()
		return
	if barking():
		_entry_left -= delta
		if _entry_left <= 0.0:
			next_bark()


func _ally_of(who: StringName) -> BasementAlly:
	for ally in allies():
		if ally.who == who:
			return ally
	return null


func _physics_process(_delta: float) -> void:
	var plate_e := _plate_takes_e()
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	_exit_hinted = false
	if talking_ally() == null:
		_tick_entry(_delta)
	if player == null or _dead(player):
		end_talk()
		_show_reach(null, player)
		return
	var talking := talking_ally()
	if talking == null and _talking != null:
		end_talk()
	if talking != null:
		if _distance(player, talking) > END_REACH or _cancel_pressed():
			end_talk()
		elif answering() and (Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"ui_down")):
			# Task 62.3: up back, down on («Напомни» has five).
			answer_focus = posmod(answer_focus + (-1 if Input.is_action_just_pressed(&"ui_up") else 1), maxi(answers().size(), 1))
		elif Input.is_action_just_pressed(&"interact"):
			if answering():
				answer(answer_focus)
			elif not at_choice():
				next()
			elif talking.is_offer_open():
				buy_asked.emit(talking)
			else:
				end_talk()
		else:
			_type(_delta)
		_show_reach(talking_ally(), player)
		return
	var near := _nearest(player)
	# §8к.5: the way out answers E when it is nearer than the nearest of the three.
	var way := exit()
	var to_exit := _exit_distance(player) if way != null else INF
	_exit_hinted = way != null and _free(player) and to_exit <= REACH and (near == null or to_exit < _distance(player, near))
	if _exit_hinted:
		near = null
	# Task 27 §2: the menu's focus - back on «Поговорить» with another or none in
	# reach, turned by the arrows or the d-pad.
	var items := menu_items(near)
	if near != _hint_ally or not items.has(menu_focus):
		menu_focus = MENU_TALK
	elif near != null and (Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"ui_down")):
		menu_focus = items[(items.find(menu_focus) + 1) % items.size()]
	_show_reach(near, player)
	if not Input.is_action_just_pressed(&"interact") or plate_e:
		return
	if _exit_hinted:
		if not _exit_asked:
			_exit_asked = true
			exit_asked.emit()
	elif near != null:
		choose(menu_focus)
	elif barking():
		# Task 27 §2: E with no one in reach - the next entry line.
		next_bark()


## §8к.5: «E — выйти» lit by the way out (§8ц.8: the house's plate shows then).
func is_exit_hinted() -> bool:
	return _exit_hinted


## §8н.8 with §8яж.4: the summary plate over the shelter shuts on E («{interact} —
## дальше»), and that press is the plate's: no talk, no way out, no entry line by
## it. Up from the doctor's chair (moving never shuts the plate) he is still in the
## doctor's reach: the one E shut the plate and opened the talk that holds him (task
## 48.1, with _free). True while the plate is open and till its E is let go - the
## plate reads E in _process, after or before this tick by the frame rate.
func _plate_takes_e() -> bool:
	var story := get_tree().get_first_node_in_group(Groups.STORY_DIRECTOR) as StoryDirector
	if story != null and story.plate != null and story.plate.is_open():
		_plate_e = true
	elif _plate_e and not Input.is_action_pressed(&"interact"):
		_plate_e = false
	return _plate_e


## Esc or B ends a talk before the pause takes the key.
func _input(event: InputEvent) -> void:
	if talking_ally() == null:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		end_talk()


## Ends the talk (if any): the ally back to work, the hero free, the panel gone.
func end_talk() -> void:
	if _talking == null:
		_release()
		return
	var ally := _talking
	_talking = null
	# Task 48.8 (the author: «если выходишь из разговора, второй раз в него зайти
	# нельзя»): a talk left before its choice opens again next «Поговорить».
	if not _conv.is_empty() and _line < _lines.size():
		ShelterTalks.unhear(StringName(_conv["who"]), String(_conv["id"]))
	_conv = {}
	_lines.clear()
	_line = 0
	_typed = 0.0
	_release()
	if is_instance_valid(ally):
		ally.end_talk()
	talk_changed.emit(null)


## The panel says it again (a purchase changed the line).
func refresh() -> void:
	var ally := talking_ally()
	if ally != null:
		talk_changed.emit(ally)


func _begin(ally: BasementAlly, player: Node3D, talk: bool = true, remind: bool = false) -> void:
	# Task 27 §2: a talk ends the entry lines.
	end_entry()
	_talking = ally
	_lines.clear()
	answer_focus = 0
	# Task 27 §2 (in place of task 20's opening, once a return): each
	# «Поговорить» his next talk (ShelterTalks.next_conv: the meeting, after a
	# breakthrough, the open ones in turn; the return's lines are the entry's
	# now); with none, the choice at once. His action: the choice at once.
	_conv = {}
	if remind:
		_lines.assign(ShelterTalks.remind(ally.who).get("lines", []))
	elif talk:
		var conv := ShelterTalks.next_conv(ally.who)
		_lines.assign(conv.get("lines", []))
		if not _lines.is_empty():
			_conv = {"who": ally.who, "id": str(conv.get("id", ""))}
	_heard[ally.who] = true
	_line = 0
	_typed = 0.0
	ally.begin_talk(player)
	# §8и.3: the hero stands: what he was doing stops, his control waits for a move.
	var control: Variant = player.get(&"control_enabled")
	if control is bool and control:
		player.set(&"control_enabled", false)
		_held = player
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	talk_changed.emit(ally)


func _release() -> void:
	if is_holding():
		_held.set(&"control_enabled", true)
	_held = null


func _show_reach(ally: BasementAlly, player: Node3D) -> void:
	_hint_ally = ally if talking_ally() == null else null
	var gamepad := _gamepad(player)
	var text := Strings.hint(TALK_HINT, gamepad)
	# Task 27 §2: the hint names what E picks in the menu now.
	if menu_focus != MENU_TALK and _hint_ally != null:
		text = "%s — %s" % [Settings.key_name(&"interact", gamepad), menu_word(_hint_ally, menu_focus).to_lower()]
	for each in allies():
		each.set_reachable(each == ally)
		each.show_hint(each == _hint_ally, text)
	var way := exit()
	if way != null:
		way.show_hint(_exit_hinted and talking_ally() == null and player != null, Strings.hint(BasementExit.HINT, gamepad))


## The nearest ally within REACH of a hero who has his control (not mid-dash,
## not stunned); null for none.
func _nearest(player: Node3D) -> BasementAlly:
	if not _free(player):
		return null
	var best: BasementAlly = null
	var best_distance := REACH
	for ally in allies():
		var distance := _distance(player, ally)
		if distance <= best_distance:
			best = ally
			best_distance = distance
	return best


## True for a hero who has his control (not mid-dash, not stunned, not held) and
## is up. §8н.8: coming to in the doctor's chair he is in the doctor's reach, and
## the E that turned the entry lines (Task 27 §2: no one in reach) opened the
## doctor's talk, whose world pause held him (the author on build task-48, after
## «Продолжить»: «я очнулся в убежище, и почему я не могу двигаться?»). Seated,
## nobody's in his reach; his first move gets him up (Player.stand).
func _free(player: Node3D) -> bool:
	if player.has_method(&"has_control") and not player.call(&"has_control"):
		return false
	if player.has_method(&"is_seated") and player.call(&"is_seated"):
		return false
	var control: Variant = player.get(&"control_enabled")
	return not (control is bool and not control)


func _exit_distance(player: Node3D) -> float:
	var offset := player.global_position - exit().exit_from()
	return Vector2(offset.x, offset.z).length()


func _distance(player: Node3D, ally: BasementAlly) -> float:
	var offset := player.global_position - ally.talk_from()
	return Vector2(offset.x, offset.z).length()


## Esc or B now - unless it closed an ally's screen (§8л.5: the talk goes on).
func _cancel_pressed() -> bool:
	if PerkShopScreen.holds_input(get_tree()):
		return false
	return Input.is_action_just_pressed(&"pause") or Input.is_action_just_pressed(&"ui_cancel")


func _dead(player: Node) -> bool:
	var health := player.get_node_or_null(^"Health") as Health
	return health != null and health.is_dead()


func _gamepad(player: Node = null) -> bool:
	var hero := player if player != null else get_tree().get_first_node_in_group(&"player")
	return hero != null and hero.has_method(&"is_gamepad_mode") and hero.call(&"is_gamepad_mode")

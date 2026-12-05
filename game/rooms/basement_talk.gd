## Rules §8и.3 (task 15, D-052, R-83): talking to the three in the basement.
## The nearest of them within REACH of the hero (measured from its talk_from())
## shows «E — поговорить» (no outline since §8к.6: its own lamp tells it). E
## begins the talk: the ally
## leaves its work and turns to the hero; the hero stands - his control off
## until any move, a move frees him and he may walk off; the panel below shows
## the name, the line and the purchase (the director, talk_changed).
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
class_name BasementTalk
extends Node3D

## A talk began (`ally`), its panel changed (the same ally) or it ended (null).
signal talk_changed(ally: BasementAlly)
## E in a talk while the ally's line sells.
signal buy_asked(ally: BasementAlly)
## §8к.5: E at the way out - up to the tier's first room.
signal exit_asked

const GROUP := &"basement_talk"
## §8и.3: near as a place of purchase was, ~1.6 m; the talk ends past ~2.5 m.
const REACH := 1.6
const END_REACH := 2.5
const TALK_HINT := "E — поговорить"
const TALK_HINT_GAMEPAD := "Y — поговорить"
## The key that buys, in the purchase's line on the panel.
const BUY_KEY := "E"
const BUY_KEY_GAMEPAD := "Y"
## A move of the stick or the keys past this frees the hero held by a talk.
const MOVE_FREES := 0.2

var _allies: Array[BasementAlly] = []
var _talking: BasementAlly
var _hint_ally: BasementAlly
## The hero held still by the talk (his control off) until he moves.
var _held: Node
## §8к.5: the way out, its hint shown, asked once.
var _exit: BasementExit
var _exit_hinted: bool = false
var _exit_asked: bool = false


func _ready() -> void:
	add_to_group(GROUP)


func setup(allies: Array[BasementAlly], way_out: BasementExit = null) -> void:
	_allies = allies
	_exit = way_out


## The way out (§8к.5); null without one.
func exit() -> BasementExit:
	return _exit if _exit != null and is_instance_valid(_exit) else null


## True while «E — выйти» is shown by the door.
func is_exit_hint_visible() -> bool:
	var way := exit()
	return way != null and way.is_hint_visible()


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


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	_exit_hinted = false
	if player == null or _dead(player):
		end_talk()
		_show_reach(null, player)
		return
	var talking := talking_ally()
	if talking == null and _talking != null:
		end_talk()
	if talking != null:
		_free_on_move()
		if _distance(player, talking) > END_REACH or _cancel_pressed():
			end_talk()
		elif Input.is_action_just_pressed(&"interact"):
			if talking.is_offer_open():
				buy_asked.emit(talking)
			else:
				end_talk()
		_show_reach(talking_ally(), player)
		return
	var near := _nearest(player)
	# §8к.5: the way out answers E when it is nearer than the nearest of the three.
	var way := exit()
	var to_exit := _exit_distance(player) if way != null else INF
	_exit_hinted = way != null and _free(player) and to_exit <= REACH and (near == null or to_exit < _distance(player, near))
	if _exit_hinted:
		near = null
	_show_reach(near, player)
	if not Input.is_action_just_pressed(&"interact"):
		return
	if _exit_hinted:
		if not _exit_asked:
			_exit_asked = true
			exit_asked.emit()
	elif near != null:
		_begin(near, player)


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
	_release()
	if is_instance_valid(ally):
		ally.end_talk()
	talk_changed.emit(null)


## The panel says it again (a purchase changed the line).
func refresh() -> void:
	var ally := talking_ally()
	if ally != null:
		talk_changed.emit(ally)


func _begin(ally: BasementAlly, player: Node3D) -> void:
	_talking = ally
	ally.begin_talk(player)
	# §8и.3: the hero stands: what he was doing stops, his control waits for a move.
	var control: Variant = player.get(&"control_enabled")
	if control is bool and control:
		player.set(&"control_enabled", false)
		_held = player
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	talk_changed.emit(ally)


func _free_on_move() -> void:
	if not is_holding():
		return
	if Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").length() > MOVE_FREES:
		_release()


func _release() -> void:
	if is_holding():
		_held.set(&"control_enabled", true)
	_held = null


func _show_reach(ally: BasementAlly, player: Node3D) -> void:
	_hint_ally = ally if talking_ally() == null else null
	var gamepad := _gamepad(player)
	var text := TALK_HINT_GAMEPAD if gamepad else TALK_HINT
	for each in allies():
		each.set_reachable(each == ally)
		each.show_hint(each == _hint_ally, text)
	var way := exit()
	if way != null:
		way.show_hint(_exit_hinted and talking_ally() == null and player != null, BasementExit.HINT_GAMEPAD if gamepad else BasementExit.HINT)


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


## True for a hero who has his control (not mid-dash, not stunned, not held).
func _free(player: Node3D) -> bool:
	if player.has_method(&"has_control") and not player.call(&"has_control"):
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

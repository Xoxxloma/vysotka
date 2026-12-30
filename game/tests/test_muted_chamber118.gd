## Rules §8ш.9 (the Tuner's felt): a silenced chamber is told from the others wherever the drum is shown - a felt with
## a crossed speaker, no red and no static - and a shot of it is the empty chamber's: a misfire said, nothing fired.
extends TestCase

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const MUTE := preload("res://ui/mute_look.gd")
const NEXT_SHOT := preload("res://drum/next_shot.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")

var _captions: Array[String] = []
var _cast: Array[StringName] = []


func cleanup() -> void:
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)
	_captions.clear()
	_cast.clear()
	super()


func _on_caption(text: String, _outcome: StringName) -> void:
	_captions.append(text)


func _on_cast(id: StringName) -> void:
	_cast.append(id)


## A run's drum in a fight holding `ids`: the run's own chamber, then its places in order.
func _drum(ids: Array[StringName]) -> DrumController:
	var controller := DrumController.new()
	add_node(controller)
	LoopDrum.start(controller, 118, ids)
	return controller


## The next shot told as a misfire (his mark and the cursor crossed).
static func _crossed(controller: DrumController) -> bool:
	return NEXT_SHOT.of(controller)["crossed"] == true


## Two that fire: the run's own chamber and another in the second place.
func _two() -> Array[StringName]:
	var ids := ModuleDb.augment_actives()
	return [ids[0], Drum.EMPTY, ids[1]] as Array[StringName]


func test_the_silent_one_alone_is_told() -> bool:
	var ids := _two()
	var drum := _drum(ids).drum
	for chamber in drum.places():
		check(not MUTE.is_mute(drum, chamber), "none silent: chamber %d" % (chamber + 1))
	drum.muted = ids[2]
	for chamber in drum.places():
		check_eq(MUTE.is_mute(drum, chamber), chamber == 1, "%s silent: chamber %d (the empty ones are not)" % [ids[2], chamber + 1])
	check(drum.swap_chambers(1, 4), "control: moved")
	check(MUTE.is_mute(drum, 4) and not MUTE.is_mute(drum, 1), "the felt goes with its module")
	return true


## Nothing else loaded: the shot is the empty chamber's - a misfire, said by its name, nothing cast.
func test_a_shot_of_it_misfires() -> bool:
	var id := _two()[0]
	var controller := _drum([id] as Array[StringName])
	controller.module_cast.connect(_on_cast)
	Events.caption_requested.connect(_on_caption)
	controller.drum.muted = id
	check(_crossed(controller), "told ahead: crossed over him")
	check(controller.fire(), "control: the shot goes off")
	check(_cast.is_empty(), "nothing fired: %s" % [_cast])
	check_eq(_captions, [Strings.of(&"SHOT_MISFIRE") % ModuleDb.get_def(id).title] as Array[String], "said a misfire")
	controller.drum.muted = ModuleDb.NONE
	check(not _crossed(controller), "the felt out: it fires again")
	return true


static func _says(screen: Node, words: String) -> bool:
	for label: Label in screen.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == words:
			return true
	return false


## The pause: the felt over its chamber alone; its card says till when.
func test_the_pause_shows_it() -> bool:
	var ids := _two()
	var controller := _drum(ids)
	controller.drum.muted = ids[2]
	var screen: BUILD = BUILD.new()
	add_node(screen)
	screen.refresh(null, controller)
	screen.open()
	await frames(2)
	var till := Strings.of(&"BUILD_CHAMBER_MUTED")
	check(till != "BUILD_CHAMBER_MUTED", "control: its words in the table")
	var under: Array[Node] = screen.find_children("Muted", "", true, false)
	check_eq(under.size(), 1, "the felt over one chamber")
	var cell := screen.find_child("Chamber_2", true, false) as Button
	check(cell != null and not under.is_empty() and cell.is_ancestor_of(under[0]), "the silent module's")
	check(not _says(screen, till), "another's card: nothing of it")
	cell.grab_focus()
	await frames(2)
	check(_says(screen, till), "its card: till when")
	return true


## Art bible §2: red is the enemies', teal the hero's, the static the glitch's.
func test_no_signal_colour() -> bool:
	for ink: Color in [MUTE.FELT, MUTE.FELT_EDGE, MUTE.INK]:
		check(ink.r - maxf(ink.g, ink.b) < 0.1, "%s: no red" % ink)
		check(ink.g <= ink.r and ink.b <= ink.r, "%s: no teal" % ink)
	return true

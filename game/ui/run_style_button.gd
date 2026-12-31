## «Стиль забега» (§8яс.17): a test mode, no lore. A small button in the main menu and the pause; each press
## picks the next of «любой» and the four styles (Settings.run_style). The director fixes it at the shelter's
## door (Styles.chosen). None in the public build; its look is set by the parent (pause_kit.gd style_button).
extends Button

const CHOICES: Array[StringName] = [&"", Styles.HEAVY, Styles.AGILE, Styles.SHOOTER, Styles.PSYCH]
const TEXT := &"RUN_STYLE"
const TEXT_NEXT := &"RUN_STYLE_NEXT"
const ANY := &"RUN_STYLE_ANY"
const NAME := "RunStyle"

## The run going on (its style fixed), null in the menu or the shelter.
var run: RunState


func _ready() -> void:
	name = NAME
	visible = not Tuning.public_build
	pressed.connect(next)
	pressed.connect(func() -> void: Events.sfx.emit(&"menu_ok", Vector3.INF))
	UiFocus.hover(self)
	refresh()


## The next style of CHOICES chosen (after the last, «любой»).
func next() -> void:
	var at := CHOICES.find(Styles.chosen())
	Settings.set_run_style(CHOICES[(at + 1) % CHOICES.size()])
	refresh()


## Its words: the style chosen; with `run` going on in another, «со следующего забега».
func refresh() -> void:
	text = label(Styles.chosen(), run.style_only if run != null else Styles.chosen())


## «Стиль забега: Стрелок»; `now` the run's own when it differs.
static func label(style: StringName, now: StringName) -> String:
	var named := Styles.name_of(style)
	return Strings.fill(TEXT_NEXT if now != style else TEXT, {"style": named if not named.is_empty() else Strings.of(ANY)})

## Rules §8яс.17 (task 63.2; the author: «мне нужно сделать по 2-3 забега каждым
## типом … генерить карточки так чтобы я собирал один тип»): «Стиль забега» - a test
## mode, no lore. A small button in the main menu's corner and under the pause's
## buttons (not among buttons() of either): each press the next of «любой» and the
## four styles (Settings.run_style, kept between launches). The director fixes it
## in a run at the shelter's door (Styles.chosen); mid-run another than the run's
## says it acts from the next.
## None in the build for people (Tuning.public_build). Its look the parent's
## (PauseOverlay.style_button: no preload of the pause here, it preloads this).
extends Button

const CHOICES: Array[StringName] = [&"", Styles.HEAVY, Styles.AGILE, Styles.SHOOTER, Styles.PSYCH]
const TEXT := "Стиль забега: %s"
const ANY := "любой"
const NEXT_RUN := " (со следующего забега)"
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
	var words := TEXT % (Styles.NAMES[style] if Styles.NAMES.has(style) else ANY)
	return words + (NEXT_RUN if now != style else "")

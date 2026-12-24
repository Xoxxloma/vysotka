## One drum module as data (docs/engineering.md §14 П4): everything a module differs by from the others, in its one row
## of ModuleDb - its name, how it weighs on the drum, its effect's script, its style, its sound, its aim, its place
## among the augments, its levels' knobs and its card's words. What the module does lives in its effect's script
## (`effect`, a ModuleEffect); rules are in docs/features/drum-brawl/design.md, section 4. from_row() checks a row's
## keys: one missing or one more is no module.
class_name ModuleDef
extends RefCounted

## Its letters on a mark (the hero's ChamberMark, a copy's), as many as the widget's framed ones.
const LETTERS := 3
## A mark's letters for no module.
const NO_LETTERS := "—"
## §8ц.3: what the house's guard against a module does to its blow (`guard`): none of these - nothing; STOP - no blow;
## HALF - half its damage; HALF_STILL - half and no push.
const GUARD_STOP := &"stop"
const GUARD_HALF := &"half"
const GUARD_HALF_STILL := &"half_still"
## A number's kind on its card (`numbers`, `extras`; drum/module_lines.gd writes it): metres or seconds (a decimal
## comma), a whole number, a share as per cent, an active module's damage (× its level's factor, whole), a damage a
## second (the key ÷ its second key, × the factor).
const DECIMAL := &"decimal"
const WHOLE := &"whole"
const PERCENT := &"percent"
const DAMAGE := &"damage"
const PER_SECOND := &"per_second"

## The rows' kinds: a module that fires (ModuleDb.ROWS, PRESET_ROWS, one given at run time), a passive augment, a
## boss's trophy.
const FIRED := &"fired"
const PASSIVE := &"passive"
const TROPHY := &"trophy"
## The keys of a row of each kind: KEYS each once, OPTIONAL at most once (left out: the field's default). Any other
## key, or one of KEYS missing, is an error (row_errors).
const KEYS: Dictionary[StringName, Array] = {
	FIRED: ["id", "title", "category", "strong", "handmade", "effect", "text"],
	PASSIVE: ["id", "title", "short", "text"],
	TROPHY: ["id", "title", "short", "boss", "text"],
}
const OPTIONAL: Dictionary[StringName, Array] = {
	FIRED: [
		"short", "guard", "guard_stun", "reach_look", "style", "sound", "cast_sound", "directed", "thrown",
		"always_overclocked", "augment", "line", "starts_open", "levels", "level_stun", "numbers", "extras",
	],
	PASSIVE: ["step", "style", "levels", "numbers", "extras"],
	TROPHY: ["effect"],
}

var id: StringName
## Name shown to the player.
var title: String
## One of ModuleDb.CATEGORIES: &"impact", &"elemental", &"body", &"mad", &"rare"; a passive one's ModuleDb.PASSIVE,
## a trophy's ModuleDb.TROPHY.
var category: StringName
## A strong module: the install screen names its misfire tax (no shot is taxed in the loop).
var strong: bool
## A handmade module gives the larger psychosis base.
var handmade: bool
## One line about the effect for the install screen.
var text: String
## A passive augment (rules §8б.1, 11): its effect is on while it is in the
## drum; a shot from its chamber is a misfire.
var passive: bool
## The name on the drum widget's chamber (rules §8б.20); the title when none.
var short: String
## Its effect by path: a fired one's a script from ModuleEffect (docs/engineering.md §14 П5), a trophy's one from
## TrophyEffect; "" - a passive one's, a trophy's whose rule the hero's trophies keep themselves.
var effect: String = ""
## §8ц.3: what the house's guard against it does to its blow (GUARD_*; &"" nothing), and whether a body guarded
## against it is never stunned by the drum.
var guard: StringName = &""
var guard_stun: bool = false
## §8яу.32: its look is the long-range ones' (reach_fx.gd) - drawn once, out of sight, as the drum comes to hold it.
var reach_look: bool = false
## Its style's mark (§8яс, docs/catalog.md «Стили»: &"heavy", &"agile", &"shooter", &"psych"); &"" a neutral one.
var style: StringName = &""
## §8яб.8: its shot's own sound (SfxPlayer); &"" the wave's (AudioDirector).
var sound: StringName = &""
## A chamber's own cast (SfxPlayer): played in place of `sound` once its files are there (AudioDirector.shot_sound);
## &"" none - `sound` always.
var cast_sound: StringName = &""
## §8ящ: a chamber with a direction - its aim drawn on the floor under the hammer, F fires it at the cursor at once.
var directed: bool = false
## §8яб: thrown at the aim point - F throws it at the cursor at once.
var thrown: bool = false
## §8яу.3: overclocked always - its +10 psychosis a shot is the overclock; its numbers its own, never drawn overclocked.
var always_overclocked: bool = false
## §8б.8: its place among the active augments a choice offers (1 the first; the order the draws go by); 0 none.
var augment: int = 0
## §8б.21: its augment card's words (the catalog's effect) where they are not its text.
var line: String = ""
## §8л.10: in the choice of augments from the start of the game (the others as the engineer sells them).
var starts_open: bool = false
## §8б: the keys its level moves (their `_l2`, `_l3` knobs, drum/module_levels.gd).
var levels: Array[StringName] = []
## Level 3's stun: its hit stuns `module/<id>/stun` seconds (ModuleLevels; «Импульс», «Стриж»).
var level_stun: bool = false
## Its card's numbers by level (drum/module_lines.gd): [its words with %s, [[key, kind(, key2)], ...]]; [] none.
var numbers: Array = []
## A level's new thing on its card: [[from level, its words, [[key, kind], ...]], ...].
var extras: Array = []
## §8яс.11: the styles' step a passive one is offered from (CardMarks.step).
var step: int = 1


## The kind of a row given at run time: a trophy's names its boss, any other is one that fires.
static func kind_of(row: Dictionary) -> StringName:
	return TROPHY if row.has("boss") else FIRED


## The module of `row` of `kind` (KEYS, OPTIONAL); null, with an error, for a row missing a key or holding another.
static func from_row(row: Dictionary, kind: StringName = FIRED) -> ModuleDef:
	var wrong := row_errors(row, kind)
	if not wrong.is_empty():
		push_error("ModuleDef %s: %s" % [row.get("id", "?"), ", ".join(wrong)])
		return null
	var def := ModuleDef.new()
	def.id = row["id"]
	def.title = row["title"]
	def.text = row["text"]
	def.short = row.get("short", row["title"])
	def.passive = kind != FIRED
	def.category = row["category"] if kind == FIRED else kind
	def.strong = row["strong"] if kind == FIRED else false
	def.handmade = row["handmade"] if kind == FIRED else false
	def.effect = row.get("effect", def.effect)
	def.guard = row.get("guard", def.guard)
	def.guard_stun = row.get("guard_stun", def.guard_stun)
	def.reach_look = row.get("reach_look", def.reach_look)
	def.style = row.get("style", def.style)
	def.sound = row.get("sound", def.sound)
	def.cast_sound = row.get("cast_sound", def.cast_sound)
	def.directed = row.get("directed", def.directed)
	def.thrown = row.get("thrown", def.thrown)
	def.always_overclocked = row.get("always_overclocked", def.always_overclocked)
	def.augment = row.get("augment", def.augment)
	def.line = row.get("line", def.line)
	def.starts_open = row.get("starts_open", def.starts_open)
	def.levels.assign(row.get("levels", []) as Array)
	def.level_stun = row.get("level_stun", def.level_stun)
	def.numbers = row.get("numbers", [])
	def.extras = row.get("extras", [])
	def.step = row.get("step", def.step)
	return def


## What is wrong with `row`'s keys for a row of `kind`: "missing <key>", "unknown <key>"; [] none.
static func row_errors(row: Dictionary, kind: StringName = FIRED) -> PackedStringArray:
	var wrong := PackedStringArray()
	if not KEYS.has(kind):
		wrong.append("unknown kind %s" % kind)
		return wrong
	var keys: Array = KEYS[kind]
	var optional: Array = OPTIONAL[kind]
	for key: String in keys:
		if not row.has(key):
			wrong.append("missing %s" % key)
	for key: Variant in row:
		if not keys.has(str(key)) and not optional.has(str(key)):
			wrong.append("unknown %s" % key)
	return wrong


## Its letters on a mark: the short name's first LETTERS, else the title's, upper case.
func letters() -> String:
	return (short if not short.is_empty() else title).left(LETTERS).to_upper()


## §8ящ: F fires it at the cursor at once - a throw or a chamber with a direction.
func at_cursor() -> bool:
	return thrown or directed

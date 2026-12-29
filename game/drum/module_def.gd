## One drum module as data (docs/engineering.md §14 П4): everything a module differs by from the others, in its one row
## of ModuleDb - how it weighs on the drum, its effect's script, its style, its sound, its aim, its place among the
## augments, its levels' knobs. Its words are the strings table's, by its id (TEXTS). What it does lives in its script
## (`effect`, a ModuleEffect); rules are in docs/features/drum-brawl/design.md, section 4. from_row() checks a row's
## keys: one missing or one more is no module.
class_name ModuleDef
extends RefCounted

## Its texts in the strings table, MOD_<ID>_<part>: its TITLE; its SHORT name (none: the title); its LETTERS on a
## mark or a chamber; its TEXT, one line about the effect; its card's LINE where it is not the text; its SIZE, what the
## metres of `size` are of («лужа»); its card's NUM and
## LEVEL<n>, the words of `numbers` and `extras` by the numbers' names.
const TEXTS := &"MOD"
## A mark's letters for no module.
const NO_LETTERS := "—"
## §8ц.3: what the house's guard against a module does to its blow (`guard`): none of these - nothing; STOP - no blow;
## HALF - half its damage; HALF_STILL - half and no push.
const GUARD_STOP := &"stop"
const GUARD_HALF := &"half"
const GUARD_HALF_STILL := &"half_still"
## A number's kind on its card (`numbers`, `extras`; drum/module_lines.gd writes it): metres or seconds (a decimal
## comma), a whole number, a share as per cent, a damage (whole: an active module's × its level's factor, a chamber's own
## passive's × all its chamber's blows have in the drum now), a damage a second (the key ÷ its second key, ×
## the factor); METRES - its chamber's knob in metres that a chamber's own passive grows (`grows`), as the shot has it: «now
## → with it».
const DECIMAL := &"decimal"
const WHOLE := &"whole"
const PERCENT := &"percent"
const DAMAGE := &"damage"
const PER_SECOND := &"per_second"
const METRES := &"metres"

## The rows' kinds: a module that fires (ModuleDb.ROWS, PRESET_ROWS, one given at run time), a passive augment (one of
## a chamber's own names it: "chamber" and "effect"), a boss's trophy.
const FIRED := &"fired"
const PASSIVE := &"passive"
const TROPHY := &"trophy"
## The keys of a row of each kind: KEYS each once, OPTIONAL at most once (left out: the field's default). Any other
## key, or one of KEYS missing, is an error (row_errors).
const KEYS: Dictionary[StringName, Array] = {
	FIRED: ["id", "category", "strong", "handmade", "effect"],
	PASSIVE: ["id"],
	TROPHY: ["id", "boss"],
}
const OPTIONAL: Dictionary[StringName, Array] = {
	FIRED: [
		"guard", "guard_stun", "reach_look", "style", "sound", "cast_sound", "directed", "thrown",
		"always_overclocked", "flight", "blow", "size", "augment", "starts_open", "levels", "level_stun", "numbers", "extras",
		"gives", "takes",
	],
	PASSIVE: ["step", "style", "levels", "numbers", "extras", "chamber", "effect", "grows", "stronger", "lays", "says", "not_with", "gives", "takes"],
	TROPHY: ["effect", "shelved", "overclocked_only", "waits_overclock", "lays", "says", "gives", "takes"],
}

var id: StringName
## Name shown to the player (a stand-in's of no table: its id).
var title: String:
	get:
		var word := _word("TITLE")
		return word if not word.is_empty() else String(id)
## One of ModuleDb.CATEGORIES: &"impact", &"elemental", &"body", &"mad", &"rare"; a passive one's ModuleDb.PASSIVE,
## a trophy's ModuleDb.TROPHY.
var category: StringName
## A strong module: the install screen names its misfire tax (no shot is taxed in the loop).
var strong: bool
## A handmade module gives the larger psychosis base.
var handmade: bool
## One line about the effect for the install screen.
var text: String:
	get:
		return _word("TEXT")
## A passive augment (rules §8б.1, 11): its effect is on while it is in the
## drum; a shot from its chamber is a misfire.
var passive: bool
## The name on the drum widget's chamber (rules §8б.20); the title when none.
var short: String:
	get:
		var word := _word("SHORT")
		return word if not word.is_empty() else title
## Its effect by path: a fired one's a script from ModuleEffect (docs/engineering.md §14 П5), a trophy's one from
## TrophyEffect, a chamber's own passive's one from PassiveEffect; "" - a common passive's, a trophy's whose rule the
## hero's trophies keep themselves.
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
## Its shot flies the hero himself (§8яъ): nothing repeats it unasked.
var flight: bool = false
## The knob of its shot's own blow (rules §8яяд.3: what a share of the chamber's damage is a share of); &"" none of its own.
var blow: StringName = &""
## The knob of its metres a card says («лужа 2 → 2,3 м», run/hero_numbers.gd), its text SIZE what it is of.
var size: StringName = &""
## §8б.8: its place among the active augments a choice offers (1 the first; the order the draws go by); 0 none.
var augment: int = 0
## §8б.21: its augment card's words (the catalog's effect) where they are not its text.
var line: String:
	get:
		return _word("LINE")
## How a run with it is played: its card's words before the run (rules §8яяг).
var play: String:
	get:
		return _word("PLAY")
## §8л.10: in the choice of augments from the start of the game (the others as the engineer sells them).
var starts_open: bool = false
## §8б: the keys its level moves (their `_l2`, `_l3` knobs, drum/module_levels.gd).
var levels: Array[StringName] = []
## Level 3's stun: its hit stuns `module/<id>/stun` seconds (ModuleLevels; «Импульс», «Стриж»).
var level_stun: bool = false
## Its card's numbers by level (drum/module_lines.gd): the name in its NUM -> [key, kind(, key2)]; {} none.
var numbers: Dictionary = {}
## A level's new thing on its card: from level -> the numbers of its LEVEL<n>, as `numbers`.
var extras: Dictionary = {}
## §8яс.11: the styles' step a passive one is offered from (CardMarks.step).
var step: int = 1
## A trophy no boss gives now (rules §8яяд.2): its row and its deed stay, the key gone it is back.
var shelved: bool = false
## A trophy that works by overclocked shots alone (rules §8яяд.3): given only in a run whose chamber is overclocked.
var overclocked_only: bool = false
## A trophy that works by overclocked shots too, but given without one (rules §8яяд.3: its boss falls before any card may
## overclock): its card says it waits.
var waits_overclock: bool = false
## The chamber a passive one is the own of (ModuleDb id): it works and is offered with that chamber alone; &"" one of
## all chambers.
var chamber: StringName = &""
## What a chamber's own passive adds to the metres of its chamber's shot: the chamber's knob -> the share, a knob of the
## passive's (its `_l2`, `_l3` at its levels). The shot takes it by itself, no word in its effect (drum/shot_size.gd).
var grows: Dictionary[StringName, StringName] = {}
## The share, a knob of the passive's, that every blow of its chamber's shot is harder by, whoever it falls on; &"" none.
var stronger: StringName = &""
## What it adds to the hero's knobs while it is held: the knob -> the share, a knob of its own.
var lays: Dictionary[StringName, StringName] = {}
## The hero's numbers it changes (run/hero_numbers.gd): its card says each «now → then».
var says: Array[StringName] = []
## The chamber's own passives it does nothing beside: while the drum holds one of the two, the other is in no choice
## (AugmentDraw.fresh). Named by one of them.
var not_with: Array[StringName] = []
## The words of a build (BuildWords) it gives and those it goes off by, its card says them (run/run_build.gd): a
## chamber's own passive hears each of its `takes` and no other (PassiveEffect.hear).
var gives: Array[StringName] = []
var takes: Array[StringName] = []


## The kind of a row given at run time: a trophy's names its boss, a chamber's own passive its chamber, any other is
## one that fires.
static func kind_of(row: Dictionary) -> StringName:
	if row.has("boss"):
		return TROPHY
	return PASSIVE if row.has("chamber") else FIRED


## The module of `row` of `kind` (KEYS, OPTIONAL); null, with an error, for a row missing a key or holding another.
static func from_row(row: Dictionary, kind: StringName = FIRED) -> ModuleDef:
	var wrong := row_errors(row, kind)
	if not wrong.is_empty():
		push_error("ModuleDef %s: %s" % [row.get("id", "?"), ", ".join(wrong)])
		return null
	var def := ModuleDef.new()
	def.id = row["id"]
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
	def.flight = row.get("flight", def.flight)
	def.blow = row.get("blow", def.blow)
	def.size = row.get("size", def.size)
	def.augment = row.get("augment", def.augment)
	def.starts_open = row.get("starts_open", def.starts_open)
	def.levels.assign(row.get("levels", []) as Array)
	def.level_stun = row.get("level_stun", def.level_stun)
	def.numbers = row.get("numbers", def.numbers)
	def.extras = row.get("extras", def.extras)
	def.step = row.get("step", def.step)
	def.shelved = row.get("shelved", def.shelved)
	def.overclocked_only = row.get("overclocked_only", def.overclocked_only)
	def.waits_overclock = row.get("waits_overclock", def.waits_overclock)
	def.chamber = row.get("chamber", def.chamber)
	def.grows.assign(row.get("grows", {}) as Dictionary)
	def.stronger = row.get("stronger", def.stronger)
	def.lays.assign(row.get("lays", {}) as Dictionary)
	def.says.assign(row.get("says", []) as Array)
	def.not_with.assign(row.get("not_with", []) as Array)
	def.gives.assign(row.get("gives", []) as Array)
	def.takes.assign(row.get("takes", []) as Array)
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
	# A common passive's work is the hero's (Augments): a script only a chamber's own one has.
	if kind == PASSIVE and not row.has("chamber"):
		for key: String in ["effect", "grows", "stronger", "lays", "says", "not_with"]:
			if row.has(key):
				wrong.append("unknown %s" % key)
	wrong.append_array(BuildWords.row_errors(row))
	# Such a one's levels are the `_l2`, `_l3` knobs of that script (PassiveEffect.tune).
	if kind == PASSIVE and row.has("levels") and row.has("chamber"):
		wrong.append("unknown levels")
	return wrong


## Its letters on a mark or a chamber.
func letters() -> String:
	var word := _word("LETTERS")
	return word if not word.is_empty() else NO_LETTERS


## Its name among the others in a line: «Импульс Гарина», a passive one said so.
func listed() -> String:
	return Strings.fill(&"LIST_PASSIVE", {"name": title}) if passive else Strings.quoted(title)


## The key of its text `part` (TEXTS).
func text_key(part: String) -> StringName:
	return Strings.key_of(TEXTS, id, part)


func _word(part: String) -> String:
	return Strings.word(text_key(part))


## §8ящ: F fires it at the cursor at once - a throw or a chamber with a direction.
func at_cursor() -> bool:
	return thrown or directed

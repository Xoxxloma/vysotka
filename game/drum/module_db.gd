## The table of drum modules. A chamber's own passive is a row of its chamber's file (OWN_ROWS). Adding a module is
## adding a row to ROWS or PRESET_ROWS (a ModuleDef: everything about it in that row, its effect's script by path - "effect",
## drum/effects/), a preset's numbers to PRESET_TUNING, its words to the strings table (ModuleDef.TEXTS); or, at run
## time, give() it.
## Rules: docs/features/drum-brawl/design.md, sections 3.1, 4 and 8.10.
class_name ModuleDb
extends RefCounted

## No module: an empty chamber, nothing dropped.
const NONE := &""

const IMPACT := &"impact"
const ELEMENTAL := &"elemental"
const BODY := &"body"
const MAD := &"mad"
const RARE := &"rare"

## The category of the passive augments (rules §8б.11): not one of the
## module categories of the loot (CATEGORIES).
const PASSIVE := ModuleDef.PASSIVE
## Rules §8щ: the bosses' trophies - a category of their own (their frame a gear in cold white, §8щ.4: old
## power, torn out of the house).
const TROPHY := ModuleDef.TROPHY
## Cold white, a little blue: the trophies' rim on the circle and their gear.
const TROPHY_COLOR := Color(0.82, 0.9, 1.0)
## The chambers a run is played with (rules §8яяг: one is chosen before it) and their own passives (PassiveEffect), a
## file of rows a chamber: a new passive is a row there and its effect's file beside it (OWN_EFFECT).
const OWN_ROWS: Dictionary[StringName, Array] = {
	&"wave": preload("res://drum/passives/wave/rows.gd").ROWS,
	&"lunge": preload("res://drum/passives/lunge/rows.gd").ROWS,
	&"harpoon": preload("res://drum/passives/harpoon/rows.gd").ROWS,
	&"rail": preload("res://drum/passives/rail/rows.gd").ROWS,
	&"chain": preload("res://drum/passives/chain/rows.gd").ROWS,
	&"arson": preload("res://drum/passives/arson/rows.gd").ROWS,
}
const OWN_EFFECT := "res://drum/passives/%s/%s.gd"
## Those files' knobs are the game's (Knob.FOLDERS): their rows name no path.
const KNOB_FOLDERS: Array[String] = ["res://drum/passives/"]
## The styles' step (§8яс.11: step 2's rows) and the teacher's perks' styles - the cards' model under the drum.
const MARKS := preload("res://run/card_marks.gd")

const CATEGORIES: Array[StringName] = [IMPACT, ELEMENTAL, BODY, MAD, RARE]

## The colour of a category: the rim and the letters of its chamber on the widget (the chamber itself is the
## hero's teal), the block of a module on the floor, its name on the install screen. Neutral colours only (art
## bible, section 2): no red or teal, and no gold, which is the allies'.
const CATEGORY_COLORS: Dictionary[StringName, Color] = {
	IMPACT: Palette.ORANGE,
	ELEMENTAL: Palette.YELLOW,
	BODY: Palette.GREEN,
	MAD: Palette.WHITE,
	RARE: Palette.GREY,
	PASSIVE: Palette.GREY,
	TROPHY: TROPHY_COLOR,
}

## Names: the catalog (docs/catalog.md, rules §8б.23) for the seven modules it
## has; the rest (ram, uppercut, stim, rage, rewind) only in the old drum. Each row a ModuleDef (from_row: its keys
## checked) - its style (§8яс, the catalog's «Стили»), its sound (§8яб.8), its aim (§8ящ), its place among the active
## augments (§8б.8) and in the start's choice (§8л.10), and its levels' knobs and numbers
## (§8б, drum/module_levels.gd, drum/module_lines.gd).
const ROWS: Array[Dictionary] = [
	{
		"id": &"wave", "category": IMPACT,
		"level_stun": true,
		"strong": false, "handmade": false, "effect": "res://drum/effects/wave.gd",
		"style": &"heavy", "blow": &"module/wave/damage", "augment": 1, "starts_open": true,
		"size": &"module/wave/radius", "gives": [BuildWords.WALL],
		"levels": [&"module/wave/radius", &"module/wave/stun"],
		"numbers": {"radius": [&"module/wave/radius", ModuleDef.DECIMAL], "damage": [&"module/wave/damage", ModuleDef.DAMAGE],
			"firm": [&"module/wave/firm", ModuleDef.DECIMAL]},
		"extras": {3: {"stun": [&"module/wave/stun", ModuleDef.DECIMAL]}},
	},
	{
		"id": &"ram", "category": IMPACT,
		"cast_sound": &"ram_cast",
		"strong": false, "handmade": true, "effect": "res://drum/effects/ram.gd",
	},
	{
		"id": &"uppercut", "category": IMPACT,
		"cast_sound": &"uppercut_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/uppercut.gd",
	},
	{
		"id": &"chain", "category": ELEMENTAL,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_STOP, "guard_stun": true,
		"effect": "res://drum/effects/chain.gd",
		"style": &"shooter", "sound": &"bolt_shot", "blow": &"module/chain/damage", "augment": 4,
		"size": &"module/chain/jump_range", "gives": [BuildWords.WEAK],
		"levels": [&"module/chain/targets"],
		"numbers": {"targets": [&"module/chain/targets", ModuleDef.WHOLE], "damage": [&"module/chain/damage", ModuleDef.DAMAGE],
			"firm": [&"module/chain/firm", ModuleDef.DECIMAL]},
	},
	{
		"id": &"arson", "category": ELEMENTAL,
		"strong": false, "handmade": true, "guard": ModuleDef.GUARD_STOP, "effect": "res://drum/effects/arson.gd",
		"style": &"heavy", "sound": &"canister_shot", "thrown": true, "blow": &"module/arson/hit", "augment": 5,
		"size": &"mod/canister_radius", "gives": [BuildWords.WEAK],
		"levels": [&"module/arson/sec", &"mod/canister_radius"],
		"numbers": {"hit": [&"module/arson/hit", ModuleDef.DAMAGE], "sec": [&"module/arson/sec", ModuleDef.DECIMAL], "damage": [&"module/arson/tick_damage", ModuleDef.PER_SECOND, &"module/arson/tick_sec"]},
		"extras": {3: {"radius": [&"mod/canister_radius", ModuleDef.DECIMAL]}},
	},
	{
		"id": &"stim", "category": BODY,
		"cast_sound": &"stim_cast",
		"strong": false, "handmade": false, "effect": "res://drum/effects/stim.gd",
	},
	{
		"id": &"casing", "category": BODY,
		"strong": false, "handmade": false, "effect": "res://drum/effects/casing.gd",
		"sound": &"casing_shot", "augment": 6,
		"levels": [&"module/casing/hits", &"module/casing/push"],
		"numbers": {"hits": [&"module/casing/hits", ModuleDef.WHOLE]},
		"extras": {3: {"push": [&"module/casing/push", ModuleDef.WHOLE]}},
	},
	{
		"id": &"heartburst", "category": MAD,
		"strong": true, "handmade": true, "guard": ModuleDef.GUARD_HALF, "effect": "res://drum/effects/heartburst.gd",
		"style": &"psych", "sound": &"synth_throw", "thrown": true, "always_overclocked": true, "augment": 7, "starts_open": true,
		"levels": [&"mod/synth_radius"],
		"numbers": {"radius": [&"mod/synth_radius", ModuleDef.DECIMAL], "damage": [&"mod/synth_damage", ModuleDef.DAMAGE]},
	},
	{
		"id": &"rage", "category": MAD,
		"cast_sound": &"rage_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/rage.gd",
	},
	{
		"id": &"rewind", "category": RARE,
		"cast_sound": &"rewind_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/rewind.gd",
	},
]

## Modules only the drum presets load (rules §3а): not in the pool of the old
## drum (ids(), the loot), but known to get_def() and has().
const PRESET_ROWS: Array[Dictionary] = [
	{
		"id": &"lunge", "category": IMPACT,
		"level_stun": true,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_HALF_STILL, "effect": "res://drum/effects/lunge.gd",
		"style": &"agile", "sound": &"lunge_shot", "directed": true, "flight": true, "blow": &"module/lunge/lane_damage", "augment": 2, "starts_open": true,
		"size": &"module/lunge/width", "gives": [BuildWords.DASH, BuildWords.WALL],
		"levels": [&"module/lunge/stun"],
		"numbers": {"lane": [&"module/lunge/lane_damage", ModuleDef.DAMAGE], "blast": [&"module/lunge/splash_damage", ModuleDef.DAMAGE], "radius": [&"module/lunge/splash_radius", ModuleDef.DECIMAL]},
		"extras": {3: {"stun": [&"module/lunge/stun", ModuleDef.DECIMAL]}},
	},
	{
		"id": &"stun", "category": ELEMENTAL,
		"strong": true, "handmade": false, "effect": "res://drum/effects/stun.gd", "guard_stun": true,
		"style": &"shooter", "sound": &"jam_shot", "directed": true, "augment": 3, "starts_open": true,
		"levels": [&"module/stun/cone_deg", &"module/stun/range", &"module/stun/seconds"],
		"numbers": {"cone": [&"module/stun/cone_deg", ModuleDef.WHOLE], "range": [&"module/stun/range", ModuleDef.DECIMAL], "sec": [&"module/stun/seconds", ModuleDef.DECIMAL], "damage": [&"module/stun/damage", ModuleDef.DAMAGE]},
	},
	# Rules §8яо.1: the hero's grey projection at the aim (Decoy).
	{
		"id": &"decoy", "category": BODY,
		"cast_sound": &"decoy_cast",
		"strong": false, "handmade": false, "effect": "res://drum/effects/decoy.gd",
		"style": &"agile", "thrown": true, "augment": 8,
		"levels": [&"decoy/sec", &"decoy/burst"],
		"numbers": {"sec": [&"decoy/sec", ModuleDef.DECIMAL]},
		"extras": {3: {"damage": [&"decoy/burst", ModuleDef.WHOLE], "radius": [&"decoy/burst_radius", ModuleDef.DECIMAL]}},
	},
	# Rules §8яо.2: the world slower, the hero as ever (drum/slowtime.gd, WorldTime).
	{
		"id": &"slowtime", "category": RARE,
		"cast_sound": &"slowtime_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/slowtime.gd",
		"augment": 9, "starts_open": true,
		"levels": [&"slowtime/sec", &"slowtime/slow"],
		"numbers": {"sec": [&"slowtime/sec", ModuleDef.DECIMAL], "slow": [&"slowtime/slow", ModuleDef.PERCENT]},
	},
	# Rules §8яу.32: the long-range two (drum/effects/), amber - the technics' (reach_fx.gd).
	{
		"id": &"rail", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/rail.gd", "reach_look": true,
		"style": &"shooter", "sound": &"rail_shot", "directed": true, "blow": &"module/rail/damage", "augment": 10, "starts_open": true,
		"size": &"module/rail/width", "gives": [BuildWords.WEAK],
		"levels": [&"module/rail/width"],
		"numbers": {"damage": [&"module/rail/damage", ModuleDef.DAMAGE], "width": [&"module/rail/width", ModuleDef.DECIMAL],
			"burn": [&"module/rail/burn", ModuleDef.DAMAGE], "sec": [&"module/rail/burn_sec", ModuleDef.DECIMAL]},
	},
	{
		"id": &"harpoon", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/harpoon.gd", "reach_look": true,
		"style": &"heavy", "sound": &"harpoon_shot", "directed": true, "blow": &"module/harpoon/damage", "augment": 11, "starts_open": true,
		"size": &"module/harpoon/splash_radius", "gives": [BuildWords.WEAK, BuildWords.DASH, BuildWords.WALL],
		"levels": [&"module/harpoon/splash", &"module/harpoon/hooks"],
		"numbers": {"damage": [&"module/harpoon/damage", ModuleDef.DAMAGE], "splash": [&"module/harpoon/splash", ModuleDef.DAMAGE],
			"slam": [&"module/harpoon/slam", ModuleDef.DAMAGE]},
		"extras": {3: {}},
	},
	# Rules §8яу.19: the fourth style's chamber, bought from the engineer (a screen's discharge, Shot.discharge).
	{
		"id": &"white_noise", "category": MAD,
		"strong": false, "handmade": false, "effect": "res://drum/effects/white_noise.gd",
		"style": &"psych", "always_overclocked": true, "augment": 12,
		"numbers": {"damage": [&"mod/white_noise_damage", ModuleDef.DAMAGE]},
	},
]

## The numbers of the modules of the drum presets (rules §3а), Tuning's defaults: the hero's chambers
## (ModuleEffects) and a copy's (CopyCasts, §8яе.3) read them by this one table.
const PRESET_TUNING: Dictionary[StringName, float] = {
	&"module/wave/radius": 5.0,
	&"module/wave/damage": 25.0,
	&"module/wave/knockback": 14.0,
	## The brute is thrown this fast whatever its weight.
	&"module/wave/brute_knockback": 7.0,
	## Whom it does not move - a boss, the brute and its kin - it strikes this many times as hard.
	&"module/wave/firm": 1.5,
	## «Стриж» flies this far along the aim (short of a wall or a pit), this fast, untouchable.
	&"module/lunge/lane": 9.0,
	&"module/lunge/speed": 32.0,
	## A chamber carries him no less than this, m: «Стриж»'s shot with less way before him is refused, its charge kept;
	## «Гарпун» does not draw him to one so near.
	&"module/flight_least": 1.0,
	## The lane he has passed, this wide, blows up behind him: this much to each in it,
	## once, thrown aside off its axis this fast.
	&"module/lunge/width": 2.0,
	&"module/lunge/lane_damage": 30.0,
	&"module/lunge/lane_knockback": 10.0,
	## Where he lands, a blast this wide: this much to each in it, thrown away.
	&"module/lunge/splash_radius": 2.5,
	&"module/lunge/splash_damage": 30.0,
	&"module/lunge/splash_knockback": 10.0,
	&"module/stun/cone_deg": 90.0,
	&"module/stun/range": 7.0,
	&"module/stun/seconds": 2.0,
	&"module/stun/damage": 10.0,
	## Step 3 and on (rules §3а): the chain, the arson, the casing, stronger than §4.
	&"module/chain/targets": 5.0,
	&"module/chain/damage": 25.0,
	&"module/chain/first_range": 8.0,
	&"module/chain/jump_range": 6.0,
	## No link of it, nor the flood's water, takes one farther from the hero than this.
	&"module/chain/limit": 10.0,
	&"module/chain/stun": 1.0,
	## A boss, whom no stun holds, it strikes this many times as hard.
	&"module/chain/firm": 1.25,
	&"module/arson/length": 6.0,
	&"module/arson/width": 3.0,
	## The canister's own blow, on the one nearest its landing.
	&"module/arson/hit": 25.0,
	&"module/arson/sec": 4.0,
	&"module/arson/tick_damage": 4.0,
	&"module/arson/tick_sec": 0.25,
	## One who left the fire burns on this much a second, this long.
	&"module/arson/afterburn_dps": 8.0,
	&"module/arson/afterburn_sec": 3.0,
	## Blows the casing takes whole (levels 2-3 in module_levels.gd).
	&"module/casing/hits": 2.0,
}
## The presets' metres «Дальнобой» and an overclock lengthen: reaches, ranges, radii, widths, the hero's own flight, no
## angle. module/chain/limit is none of them: it holds whatever the shot is.
const PRESET_KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"module/wave/radius": Knob.REACH, &"module/chain/first_range": Knob.REACH, &"module/chain/jump_range": Knob.REACH,
	&"module/lunge/lane": Knob.REACH, &"module/lunge/width": Knob.REACH, &"module/lunge/splash_radius": Knob.REACH,
	&"module/stun/range": Knob.REACH, &"module/arson/length": Knob.REACH, &"module/arson/width": Knob.REACH,
}

## The passive augments (rules §8б.11, the catalog): each takes a chamber, its
## effect on while it is there (Augments; a chamber's own - OWN_ROWS, Passives), a shot from it a misfire. In the
## psychosis base as an ordinary module (§8б.6). Not in the loot pool (ids()). Each row a ModuleDef of the PASSIVE
## kind: its style, its levels' knobs and its card's numbers as the fired ones'.
const PASSIVE_ROWS: Array[Dictionary] = [
	{"id": &"nozzle",
		"style": &"agile", "levels": [&"aug/nozzle/boost", &"aug/nozzle/sec"],
		"numbers": {"sec": [&"aug/nozzle/sec", ModuleDef.DECIMAL], "boost": [&"aug/nozzle/boost", ModuleDef.PERCENT]}},
	{"id": &"neverov_break",
		"style": &"psych", "levels": [&"aug/neverov_break/blows", &"aug/neverov_break/cooldown"],
		"numbers": {"blows": [&"aug/neverov_break/blows", ModuleDef.WHOLE], "cooldown": [&"aug/neverov_break/cooldown", ModuleDef.DECIMAL]}},
	{"id": &"counter",
		"style": &"agile", "levels": [&"aug/counter/stun", &"aug/counter/pass", &"aug/counter/radius"],
		"numbers": {"stun": [&"aug/counter/stun", ModuleDef.DECIMAL], "pass": [&"aug/counter/pass", ModuleDef.DECIMAL]},
		"extras": {3: {"radius": [&"aug/counter/radius", ModuleDef.DECIMAL]}}},
	{"id": &"screen",
		"levels": [&"aug/screen/push", &"aug/screen/hits"],
		"numbers": {"hits": [&"aug/screen/hits", ModuleDef.WHOLE]},
		"extras": {2: {"push": [&"aug/screen/push", ModuleDef.WHOLE]}}},
	# Rules §8яо.3: Augments._on_hero_hit.
	{"id": &"thorns",
		"style": &"heavy", "levels": [&"thorns/share", &"thorns/push"],
		"numbers": {"share": [&"thorns/share", ModuleDef.PERCENT], "push": [&"thorns/push", ModuleDef.WHOLE]}},
	# Rules §8яу.19: the fourth style's two (Augments), step 2 as its cards.
	{"id": &"vent", "step": 2,
		"style": &"psych", "levels": [&"aug/vent/floor", &"aug/vent/heal"],
		"numbers": {"floor": [&"aug/vent/floor", ModuleDef.WHOLE]},
		"extras": {3: {"heal": [&"aug/vent/heal", ModuleDef.WHOLE]}}},
	{"id": &"whisper", "step": 2,
		"style": &"psych", "levels": [&"aug/whisper/psychosis", &"aug/whisper/burst"],
		"numbers": {"psychosis": [&"aug/whisper/psychosis", ModuleDef.WHOLE]},
		"extras": {3: {"damage": [&"aug/whisper/burst", ModuleDef.WHOLE]}}},
]

## Rules §8щ, §8яф (§8яф.12-17, §8яф.14; §8яф.18: a fourth trophy a boss): the bosses' trophies (docs/catalog.md) -
## all passive (is_passive), each in its boss's slot of the drum outside the chambers (Drum.take_trophy), at
## work while it is there (Trophies); none fires, none misfires. Never in an elite's offer or the loot; a
## boss's four after its fall (trophies_of_tier: all four shown), one taken.
## "boss": whose - its id (BossDef.id; a tier's boss: TierDef.tier_boss).
const TROPHY_ROWS: Array[Dictionary] = [
	{"id": &"thermo_loop", "boss": &"trio", "lays": {&"crit/chance": &"trophy/thermo_loop/crit"}, "says": [&"crit_chance"], "gives": [BuildWords.CRIT], "takes": [BuildWords.CRIT]},
	{"id": &"ram_drive", "boss": &"trio", "gives": [BuildWords.WALL], "takes": [BuildWords.STRIKE]},
	{"id": &"watch_code", "boss": &"trio"},
	{"id": &"desync", "boss": &"trio", "waits_overclock": true},
	{"id": &"coupling", "boss": &"brigade", "takes": [BuildWords.DASH]},
	{"id": &"counter_plan", "boss": &"brigade", "takes": [BuildWords.KILL]},
	{"id": &"smoke_break", "boss": &"brigade", "takes": [BuildWords.HURT], "shelved": true},
	{"id": &"hot_shop", "boss": &"brigade", "gives": [BuildWords.WALL], "takes": [BuildWords.KILL]},
	# §8яф.22: the Kadrovik's trophies, a style's branch each.
	{"id": &"flourish", "boss": &"kadrovik", "gives": [BuildWords.WEAK], "takes": [BuildWords.DASH]},
	{"id": &"rubber_stamp", "boss": &"kadrovik", "gives": [BuildWords.WEAK], "takes": [BuildWords.WALL]},
	{"id": &"penalty", "boss": &"kadrovik"},
	{"id": &"personal_file", "boss": &"kadrovik"},
	# §8яф.24: the Conductor's trophies, each its effect in a file of its own.
	{"id": &"extra_arms", "boss": &"conductor", "takes": [BuildWords.CRIT],
		"effect": "res://drum/trophies/extra_arms.gd"},
	{"id": &"kettledrums", "boss": &"conductor", "gives": [BuildWords.WALL], "takes": [BuildWords.STRIKE],
		"effect": "res://drum/trophies/kettledrums.gd"},
	{"id": &"mark", "boss": &"conductor", "gives": [BuildWords.CRIT],
		"effect": "res://drum/trophies/mark.gd"},
	{"id": &"six_batons", "boss": &"conductor", "overclocked_only": true,
		"effect": "res://drum/trophies/six_batons.gd"},
]

## The modules and trophies given at run time (give(): the extension point of a new one, docs/engineering.md §14 П4),
## rows as PRESET_ROWS' (fired, known to get_def(), not in the loot) or TROPHY_ROWS' (ModuleDef.kind_of).
static var _given_registry: Array[Dictionary] = []
## id -> its def, made once: read, never changed (the psychosis asks every chamber's many times a tick).
static var _defs_cache: Dictionary[StringName, ModuleDef] = {}
## The rows of OWN_ROWS' files with their chamber and their effect's path, read once.
static var _own_cache: Array[Dictionary] = []


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in ROWS:
		out.append(row["id"])
	return out


## Every module that fires (ROWS, then PRESET_ROWS, then the given ones): the ones with an effect.
static func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _fired_rows():
		out.append(row["id"])
	return out


## Module `row` (a ModuleDef row of the fired kind, or a trophy's: its keys checked) known from now on as PRESET_ROWS'
## or TROPHY_ROWS' are, a chamber's own passive (it names its "chamber" and its "effect") as OWN_ROWS'; false, with an
## error, for a wrong row or an id already known. take() forgets it.
static func give(row: Dictionary) -> bool:
	var wrong := ModuleDef.row_errors(row, ModuleDef.kind_of(row))
	var id: StringName = row.get("id", NONE)
	if not wrong.is_empty() or has(id):
		push_error("ModuleDb.give %s: %s" % [id, ", ".join(wrong) if not wrong.is_empty() else "known"])
		return false
	_given_registry.append(row.duplicate(true))
	return true


static func take(id: StringName) -> void:
	for index: int in range(_given_registry.size() - 1, -1, -1):
		if _given_registry[index]["id"] == id:
			_given_registry.remove_at(index)
	_defs_cache.erase(id)


static func has(id: StringName) -> bool:
	for row in _fired_rows() + _passive_rows() + _trophy_rows():
		if row["id"] == id:
			return true
	return false


## Null when there is no module with this id.
static func get_def(id: StringName) -> ModuleDef:
	if not _defs_cache.has(id):
		var made := _made(id)
		if made == null:
			return null
		_defs_cache[id] = made
	return _defs_cache[id]


static func _made(id: StringName) -> ModuleDef:
	for row in _fired_rows():
		if row["id"] == id:
			return ModuleDef.from_row(row)
	for row in _passive_rows():
		if row["id"] == id:
			return ModuleDef.from_row(row, ModuleDef.PASSIVE)
	for row in _trophy_rows():
		if row["id"] == id:
			return ModuleDef.from_row(row, ModuleDef.TROPHY)
	return null


## The passive augments' ids, in the catalog's order. Rules §8яс.11: a row of step 2
## (its "step" 2) only at upgrade/styles_step 2.
static func passive_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in PASSIVE_ROWS:
		if int(row.get("step", 1)) <= MARKS.step():
			out.append(row["id"])
	return out


## The passives that belong to one chamber alone (ModuleDef.chamber) and have their effect: `chamber`'s, every
## chamber's for &"".
static func own_passives(chamber: StringName = NONE) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _own_rows():
		if row.has("effect") and (chamber == NONE or row["chamber"] == chamber):
			out.append(row["id"])
	return out


## The chambers a run is played with, one chosen before it (rules §8яяг).
static func start_chambers() -> Array[StringName]:
	return OWN_ROWS.keys()


## True for a passive augment's id - and a boss's trophy's (§8яф.4: all six passive).
static func is_passive(id: StringName) -> bool:
	return passive_ids().has(id) or _own_rows().any(func(row: Dictionary) -> bool: return row["id"] == id) or is_trophy(id)


## Rules §8щ: true for a boss's trophy.
static func is_trophy(id: StringName) -> bool:
	for row in _trophy_rows():
		if row["id"] == id:
			return true
	return false


## Every boss's trophy, the registry's order.
static func all_trophies() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _trophy_rows():
		out.append(row["id"])
	return out


## The trophies of `boss` (&"trio", &"brigade", &"kadrovik"), in the catalog's order.
static func trophy_ids(boss: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _trophy_rows():
		if row["boss"] == boss:
			out.append(row["id"])
	return out


## The trophies the boss of tier `level` gives (§8щ.1, TierDef.tier_boss; none for a tier without them) to a run with its
## chamber `overclocked` or not: none shelved, none that would do nothing there.
static func trophies_of_tier(level: int, overclocked: bool) -> Array[StringName]:
	var boss := TierDef.tier_boss(level)
	if boss == null:
		return [] as Array[StringName]
	return trophy_ids(boss.id).filter(func(id: StringName) -> bool:
		var def := get_def(id)
		return not def.shelved and (overclocked or not def.overclocked_only))


## Rules §8яф.2-3: the slot of the drum trophy `id` stands in - its boss's tier's less one, tier 1's the first (0);
## -1 for no trophy.
static func trophy_slot(id: StringName) -> int:
	for row in _trophy_rows():
		if row["id"] == id:
			for tier: int in TierDef.TABLE:
				var boss := TierDef.tier_boss(tier)
				if boss != null and boss.id == row["boss"]:
					return tier - 1
			return -1
	return -1


## The boss whose trophy slot `slot` takes (tier slot + 1's, TierDef.tier_boss); &"" while the game has no boss of
## that tier with trophies yet (§8яф.2: the slot is closed).
static func slot_boss(slot: int) -> StringName:
	var boss := TierDef.tier_boss(slot + 1)
	return boss.id if boss != null and not trophy_ids(boss.id).is_empty() else &""


## The active augments' ids (rules §8б.8): the modules whose row has a place among them (`augment`), by it.
static func augment_actives() -> Array[StringName]:
	var placed: Array[ModuleDef] = []
	for id in module_ids():
		var def := get_def(id)
		if def != null and def.augment > 0:
			placed.append(def)
	placed.sort_custom(func(a: ModuleDef, b: ModuleDef) -> bool: return a.augment < b.augment)
	var out: Array[StringName] = []
	for def in placed:
		out.append(def.id)
	return out


## The words of an augment's card (§8б.21): the catalog's effect - an active
## one's its row's `line`, a passive one's (and a trophy's) its text (the catalog's already). Its card's line
## by level - drum/module_lines.gd augment_line.
static func augment_words(id: StringName) -> String:
	var def := get_def(id)
	if def == null:
		return ""
	return def.line if not def.line.is_empty() else def.text


## Rules §8яу.3: true for a module overclocked always (its row's `always_overclocked`).
static func always_overclocked(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.always_overclocked


## §8ящ: a chamber F fires at the cursor at once - a throw or one with a direction (ModuleDef.at_cursor); false for
## no module.
static func at_cursor(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.at_cursor()


## Level 3's stun (its row's `level_stun`): module `id`'s hit stuns `module/<id>/stun` seconds; false for no module.
static func level_stun(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.level_stun


## §8ящ: a chamber with a direction (its row's `directed`): its aim drawn on the floor.
static func directed(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.directed


## The style's mark of module or teacher's perk `id` (rules §8яс): a module's its row's, a perk's CardMarks.PERK_STYLES'; &"" a
## neutral one, a boss's trophy, anything else (a card's: Styles.style_of).
static func style_of(id: StringName) -> StringName:
	var def := get_def(id)
	if def != null:
		return def.style
	return MARKS.PERK_STYLES.get(id, &"")


## Every module and teacher's perk with a style's mark (style_of), the modules' first.
static func marked_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Dictionary in _fired_rows() + _passive_rows():
		if row.get("style", &"") != &"":
			out.append(row["id"])
	for id: StringName in MARKS.PERK_STYLES:
		out.append(id)
	return out


## The knobs module `id`'s level moves (its row's `levels`); none for a trophy or no module.
static func levels_of(id: StringName) -> Array[StringName]:
	var def := get_def(id)
	return def.levels if def != null else ([] as Array[StringName])


## The category name shown to the player; empty for an unknown category.
static func category_title(category: StringName) -> String:
	return Strings.word(Strings.key_of(&"MODULE_CATEGORY", category))


## The colour of the module's category; white for an unknown module.
static func color_of(id: StringName) -> Color:
	var def := get_def(id)
	if def == null:
		return Color.WHITE
	return CATEGORY_COLORS.get(def.category, Color.WHITE)


## The rows of the modules that fire: ROWS, PRESET_ROWS, the given ones.
static func _fired_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(ROWS)
	out.append_array(PRESET_ROWS)
	out.append_array(_given_of(ModuleDef.FIRED))
	return out


## The rows of the passive augments: the common ones (PASSIVE_ROWS), the chambers' own.
static func _passive_rows() -> Array[Dictionary]:
	return PASSIVE_ROWS + _own_rows()


## The rows of the chambers' own passives: OWN_ROWS' (their chamber named, their effect once its file is there), the
## given ones.
static func _own_rows() -> Array[Dictionary]:
	if _own_cache.is_empty():
		for chamber in OWN_ROWS:
			for row: Dictionary in OWN_ROWS[chamber]:
				var own := row.merged({"chamber": chamber})
				var effect := OWN_EFFECT % [chamber, row["id"]]
				if ResourceLoader.exists(effect):
					own["effect"] = effect
				_own_cache.append(own)
	return _own_cache + _given_of(ModuleDef.PASSIVE)


## The rows of the bosses' trophies: TROPHY_ROWS, the given ones.
static func _trophy_rows() -> Array[Dictionary]:
	return TROPHY_ROWS + _given_of(ModuleDef.TROPHY)


## The rows given at run time of `kind`.
static func _given_of(kind: StringName) -> Array[Dictionary]:
	return _given_registry.filter(func(row: Dictionary) -> bool: return ModuleDef.kind_of(row) == kind)

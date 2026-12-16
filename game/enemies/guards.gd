## What guards an enemy in the drum's loop (rules §8в.13-14, task 10): the
## brute's armour (BruteArmor) and an elite's shield (EliteShield). Both hold
## only under the loop's preset (`drum/preset` 7, as all of §8в): with the
## defaults the brute and the elites are as they were.
##
## A guard is a node under its enemy (Enemy.add_guard) with guard_hit(hit) ->
## bool, asked by the enemy's Health.pre_hit: it may change the amount; false
## takes the hit whole (no damage, no push). Broken, it says so with
## Events.guard_broken(enemy, ARMOR or SHIELD, cause).
class_name Guards
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	## §8в.13: the fists (the punches and the strong strike) on an armoured brute.
	&"brute/armor_fist_scale": 0.25,
	## §8в.14: the share of the elites with a shield in front.
	&"elite/shield_share": 0.5,
	## The arc in front it covers, degrees.
	&"elite/shield_arc_deg": 120.0,
	## An enemy knocked into it this fast breaks it (as the concierge's, §7а.4).
	&"elite/shield_break_speed": 6.0,
	## §8яд.5 (task 25, section 5): the blows of the fists on the armour that
	## break it - a swing counts once; a strong strike counts this many.
	&"brute/armor_hits": 10.0,
	&"brute/armor_strike_hits": 3.0,
	## Its plates crack (and spark) at these counts.
	&"brute/armor_crack_1": 5.0,
	&"brute/armor_crack_2": 8.0,
	## §8яд.5б: the loader's armour is in front only - the arc it covers, degrees.
	&"loader/armor_arc_deg": 180.0,
}
## The loop's preset (game-developer2's DrumPresets.LOOP).
const LOOP_PRESET := DrumPresets.LOOP
const PRESET_KEY := &"drum/preset"
## Events.guard_broken: which guard, and what broke it.
const ARMOR := &"armor"
const SHIELD := &"shield"
## A shot of the drum touched it (a module's damage, push or stun; a screen's discharge).
const CAUSE_SHOT := &"shot"
## Task 65 (the lead 16.12): a blow of the fists that breaks it as a shot (HitInfo.as_shot:
## the solo strike §8ящ.3, «Пробой») - the fight as a shot's, no shot for the teacher's
## lessons and the record.
const CAUSE_AS_SHOT := &"as_shot"
## Knocked by the hero into a hazard, an edge or a pit (the armour).
const CAUSE_HAZARD := &"hazard"
## §8яд.5: the fists' counted blows reached `brute/armor_hits` (the armour).
const CAUSE_FISTS := &"fists"
## A blow of the fists from outside the shield's arc.
const CAUSE_BEHIND := &"behind"
## An enemy knocked into it (the shield).
const CAUSE_KNOCKED := &"knocked"
## The hits of the fists: the punches, the finisher, the strike out of a dash, the strong strike,
## «Туполин»'s blow on its way (dash_upgrades.gd TUPOLIN_TAG; §8яс.11, the lead: a fist's).
const FIST_TAGS: Array[StringName] = [&"", Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, Strike.TAG, &"tupolin"]


## The eye pass of task 10 (the lead): a blow of the fists a guard took says so
## above the enemy - «БРОНЯ», «ЩИТ» - in steel white (no signal colour), as
## «НЕ ВЗЯТЬ» says a refused grab; WORD_SEC, renewed by every such blow.
const ARMOR_WORD := &"WORD_ARMOR"
const SHIELD_WORD := &"WORD_SHIELD"
## Rules §8в.16г: the first time a run, with what breaks it.
const ARMOR_FIRST := &"WORD_ARMOR_FIRST"
const SHIELD_FIRST := &"WORD_SHIELD_FIRST"
const WORD_SEC := 0.6
const WORD_COLOR := Color(0.86, 0.89, 0.93)
const WORD_HEIGHT := 3.0
## A word's middle this far over the top of its enemy's health bar (half its line and a gap).
const WORD_OVER_BAR := 0.3
## The flash of the guard itself on such a blow.
const FLASH_SEC := 0.12


## The guards whose word was said whole this run (ARMOR, SHIELD).
static var _told: Dictionary[StringName, bool] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## A new run (RunDirector.begin): the first word of each guard is the whole one again.
static func new_run() -> void:
	_told.clear()


## The word over an enemy whose `guard` took a blow of the fists: the whole one
## the first time a run (§8в.16г), the short one after.
static func word_for(guard: StringName) -> String:
	var first: bool = not bool(_told.get(guard, false))
	_told[guard] = true
	if guard == SHIELD:
		return Strings.of(SHIELD_FIRST) if first else Strings.of(SHIELD_WORD)
	return Strings.of(ARMOR_FIRST) if first else Strings.of(ARMOR_WORD)


## The word over `host` (made once, under it; shown for WORD_SEC by the caller).
static func make_word(host: Node3D, text: String) -> Label3D:
	# It slides along the screen's edge rather than leave it (the lead, task 12).
	var label := ScreenWord.new()
	label.name = "GuardWord"
	label.text = text
	label.font_size = 56
	label.outline_size = 16
	label.pixel_size = 0.008
	label.modulate = WORD_COLOR
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, word_height(host), 0.0)
	label.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	label.visible = false
	host.add_child(label)
	return label


## How high a word stands over `host`: WORD_HEIGHT, or over the top of its
## health bar (§8яд, EnemyHealthBar) when that is higher - the brute's bar
## stood where its «БРОНЯ» did (frames of task 25).
static func word_height(host: Node3D) -> float:
	var enemy := host as Enemy
	if enemy == null or not EnemyHealthBar.wants_bar(enemy):
		return WORD_HEIGHT
	return maxf(WORD_HEIGHT, EnemyHealthBar.top_over(enemy) + WORD_OVER_BAR)


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## The drum's loop is on: §8в's enemies hold.
static func loop_on() -> bool:
	return DrumPresets.is_loop(DrumPresets.of(Tuning.f(PRESET_KEY, DrumController.TUNING[PRESET_KEY])))


## Whether the elite being spawned comes shielded (§8в.14): `elite/shield_share`
## of them, drawn from `rng`; outside the loop never, and `rng` untouched.
static func shield_drawn(rng: RandomNumberGenerator) -> bool:
	if not loop_on() or rng == null:
		return false
	return rng.randf() < tuned(&"elite/shield_share")


## A shot of the drum (game-developer2: KIND_DRUM, and not a passive augment's
## own effect - «Кинетик»'s wave is no shot).
static func is_shot(hit: HitInfo) -> bool:
	return is_drum_shot(hit) or hit.as_shot


## A hit of the drum's shot itself (is_shot without the blows taken as shots).
static func is_drum_shot(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_DRUM and not ModuleDb.is_passive(hit.tag)


## The cause a guard broken by `hit` (is_shot) gives: CAUSE_SHOT for the drum's,
## CAUSE_AS_SHOT for a blow taken as one (task 65).
static func shot_cause(hit: HitInfo) -> StringName:
	return CAUSE_SHOT if is_drum_shot(hit) else CAUSE_AS_SHOT


## A blow of the fists: a punch, the finisher, the strike out of a dash or the
## strong strike - not the wall's blow, the shaft or a hazard of a push of theirs.
static func is_fist(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_MELEE and FIST_TAGS.has(hit.tag)

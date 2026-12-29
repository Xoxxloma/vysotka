## What guards an enemy in the drum's loop (§8в.13-14): the brute's armour and an elite's shield. A guard is a node
## under its enemy (Enemy.add_guard) whose guard_hit(hit) -> bool, asked by Health.pre_hit, may change the amount;
## false takes the hit whole. Broken, it emits Events.guard_broken(enemy, ARMOR or SHIELD, cause).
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
	## §8яд.5: the blows of the fists on the armour that break it - a swing counts once; a strong strike counts
	## this many.
	&"brute/armor_hits": 10.0,
	&"brute/armor_strike_hits": 3.0,
	## Its plates crack (and spark) at these counts.
	&"brute/armor_crack_1": 5.0,
	&"brute/armor_crack_2": 8.0,
	## §8яд.5б: the loader's armour is in front only - the arc it covers, degrees.
	&"loader/armor_arc_deg": 180.0,
}
## Events.guard_broken: which guard, and what broke it.
const ARMOR := &"armor"
const SHIELD := &"shield"
## A shot of the drum touched it (a module's damage, push or stun; a screen's discharge).
const CAUSE_SHOT := &"shot"
## A blow of the fists that breaks it as a shot does (HitInfo.as_shot: the solo strike §8ящ.3, «Пробой») - a
## shot's in the fight, not a shot for the teacher's lessons and the record.
const CAUSE_AS_SHOT := &"as_shot"
## Knocked by the hero into a hazard, an edge or a pit (the armour).
const CAUSE_HAZARD := &"hazard"
## §8яд.5: the fists' counted blows reached `brute/armor_hits` (the armour).
const CAUSE_FISTS := &"fists"
## A blow of the fists from outside the shield's arc.
const CAUSE_BEHIND := &"behind"
## An enemy knocked into it (the shield).
const CAUSE_KNOCKED := &"knocked"
## The hits of the fists: the punches, the finisher, the strike out of a dash, the strong strike, «Туполин»'s blow
## on its way (dash_upgrades.gd TUPOLIN_TAG; a fist's, §8яс.11).
const FIST_TAGS: Array[StringName] = [&"", Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG, Strike.TAG, &"tupolin"]


## The word over what takes no blow (the roof's core, «НЕТ УРОНА»): steel white, no signal colour; WORD_SEC, renewed by
## every such blow.
const WORD_SEC := 0.6
const WORD_COLOR := Color(0.86, 0.89, 0.93)
const WORD_HEIGHT := 3.0
## The flash of a guard - the plates, the band - on a blow of the fists it held.
const FLASH_SEC := 0.12


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The word over `host` (made once, under it; shown for WORD_SEC by the caller).
static func make_word(host: Node3D, text: String) -> Label3D:
	# It slides along the screen's edge rather than leave it.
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
	label.position = Vector3(0.0, WORD_HEIGHT, 0.0)
	label.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	label.visible = false
	host.add_child(label)
	return label


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## Whether the elite being spawned comes shielded (§8в.14): `elite/shield_share`
## of them, drawn from `rng` (none: never).
static func shield_drawn(rng: RandomNumberGenerator) -> bool:
	if rng == null:
		return false
	return rng.randf() < tuned(&"elite/shield_share")


## A shot of the drum (KIND_DRUM, and neither a passive augment's own effect nor a card's beside it - «Кинетик»'s wave
## is no shot).
static func is_shot(hit: HitInfo) -> bool:
	return is_drum_shot(hit) or hit.as_shot


## A hit of the drum's shot itself (is_shot without the blows taken as shots).
static func is_drum_shot(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_DRUM and not hit.second_hand and not ModuleDb.is_passive(hit.tag)


## The cause a guard broken by `hit` (is_shot) gives: CAUSE_SHOT for the drum's, CAUSE_AS_SHOT for a blow taken
## as one.
static func shot_cause(hit: HitInfo) -> StringName:
	return CAUSE_SHOT if is_drum_shot(hit) else CAUSE_AS_SHOT


## The side of `enemy` a blow came from, flat, a metre long: where its source stands, else against its way; ZERO when
## neither is known.
static func side_of(hit: HitInfo, enemy: Enemy) -> Vector3:
	var side := Vector3.ZERO
	if is_instance_valid(hit.source) and hit.source is Node3D:
		side = Flat.of((hit.source as Node3D).global_position - enemy.global_position)
	if side.length_squared() < 0.0001:
		side = -Flat.of(hit.direction)
	return side.normalized()


## Whether a blow comes within the arc of `arc_deg` before `enemy`; one from no side known does.
static func in_front(hit: HitInfo, enemy: Enemy, arc_deg: float) -> bool:
	var side := side_of(hit, enemy)
	var facing := Flat.of(enemy.facing)
	if side.is_zero_approx() or facing.is_zero_approx():
		return true
	return facing.angle_to(side) <= deg_to_rad(clampf(arc_deg, 0.0, 360.0)) * 0.5 + 0.0001


## A blow of the fists: a punch, the finisher, the strike out of a dash or the
## strong strike - not the wall's blow, the shaft or a hazard of a push of theirs.
static func is_fist(hit: HitInfo) -> bool:
	return hit.kind == HitInfo.KIND_MELEE and FIST_TAGS.has(hit.tag)

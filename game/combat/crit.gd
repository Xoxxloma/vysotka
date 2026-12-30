## The hero's crit (§8яс.11): decided per hit of the fists and the strong strike in apply(), before
## Hurtbox.take_hit; chance capped by crit/chance_max, sure crits for «Выпад», «Добивание» on a stunned
## one and «Уклон» on a weakened one (Actor.is_weakened). The style's say on a blow (`style`: «Пробой»'s HitInfo.as_shot, «Выпад»'s sure crit) comes by a
## hook; it shows the crit's number.
class_name Crit
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"crit/chance": 0.0,
	&"crit/chance_max": 0.6,
	&"crit/mult": 2.0,
	## «Добивание» (crossings.gd): 1 - every blow on a stunned target a crit; the chance more on any weakened one.
	&"crit/stunned": 0.0,
	&"crit/weakened": 0.0,
	## «Уклон» (agile.gd lays it by the card's level): sure crits on a weakened target per stretch; 0 - none.
	&"crit/held_blows": 0.0,
	## «Препарат Н-7» (PsychEffects lays it live): extra share of a blow on a weakened target.
	&"crit/held_bonus": 0.0,
	&"crit/stop": 0.14,
}
## The number over a crit: white, because red and teal are signal colours.
const NUMBER_SEC := 0.6
const NUMBER_RISE := 0.8
const NUMBER_HIGH := 2.3
const NUMBER_FONT := 84
const NUMBER_GROUP := &"crit_numbers"

## Draws from the run's seed (STREAM_CRIT, laid per room by seed_with): one seed, one row of crits.
static var _rng := RandomNumberGenerator.new()
## «Уклон» on a weakened enemy: its stretch (Actor.weak_stretch) and the sure blows left in it.
const HELD_STRETCH := &"crit_held_stretch"
const HELD_LEFT := &"crit_held_left"
## The agile's and the crossings' say on a blow of the run now (StyleEffects.crit_marks sets itself; empty none):
## func(hit: HitInfo) -> bool - lays «Пробой»'s as_shot on `hit`, true for «Выпад»'s sure crit.
static var style: Callable
static var _heard: bool = false
## What things of the run add to the chance against one enemy: source -> func(target: Actor) -> float (give).
static var _target_registry: Dictionary[StringName, Callable] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `hit` of the hero's fists on `hurtbox`: a crit or not, and «Пробой»'s mark.
static func apply(hit: HitInfo, hurtbox: Hurtbox) -> void:
	if hit == null:
		return
	_hear()
	var sure := style.is_valid() and bool(style.call(hit))
	var target := hurtbox.get_parent() as Actor if hurtbox != null else null
	if tuned(&"crit/stunned") > 0.5 and target != null and target.is_stunned():
		sure = true
	if target != null and target.is_weakened():
		hit.amount *= on_weakened()
		sure = held_due(target) or sure
	if not sure and not rolls(chance(target)):
		return
	hit.amount *= times()
	hit.crit = true


## The room's crits from the run's seed, laid as each room starts.
static func seed_with(value: int) -> void:
	_rng.seed = value


## One draw of the crits' chance: true - a crit at `share` (0..1), the fists' or a trophy's.
static func rolls(share: float) -> bool:
	return _rng.randf() < share


## «Уклон»: a sure crit on weakened `target` - one of its stretch's first `crit/held_blows`
## blows (spends it).
static func held_due(target: Actor) -> bool:
	var most := roundi(tuned(&"crit/held_blows"))
	if most <= 0:
		return false
	if int(target.get_meta(HELD_STRETCH, -1)) != target.weak_stretch:
		target.set_meta(HELD_STRETCH, target.weak_stretch)
		target.set_meta(HELD_LEFT, most)
	var left := int(target.get_meta(HELD_LEFT, 0))
	target.set_meta(HELD_LEFT, maxi(left - 1, 0))
	return left > 0


## The hero's crit chance now - against `target` when there is one: crit/chance of all sources, «Добивание»'s on a
## weakened one and what is given against him, never over crit/chance_max.
static func chance(target: Actor = null) -> float:
	return chance_of(is_instance_valid(target) and target.is_weakened(), on_target(target))


## chance() against one `weakened` or not, `given` against him alone.
static func chance_of(weakened: bool, given: float = 0.0) -> float:
	return capped(tuned(&"crit/chance") + given + (maxf(tuned(&"crit/weakened"), 0.0) if weakened else 0.0))


## What a crit's blow is times.
static func times() -> float:
	return maxf(tuned(&"crit/mult"), 1.0)


## What a blow on a weakened one is times («Препарат Н-7»).
static func on_weakened() -> float:
	return 1.0 + maxf(tuned(&"crit/held_bonus"), 0.0)


## `share` as a crit's chance, the fists' or a shot's: never over crit/chance_max.
static func capped(share: float) -> float:
	return clampf(share, 0.0, clampf(tuned(&"crit/chance_max"), 0.0, 1.0))


## `source` adds `say` (target: Actor) -> float to the chance of the fists' and the shots' crits against one enemy,
## until take().
static func give(source: StringName, say: Callable) -> void:
	_target_registry[source] = say


static func take(source: StringName) -> void:
	_target_registry.erase(source)


## What the given sources add to the chance against `target` together (0 with none).
static func on_target(target: Actor) -> float:
	var all := 0.0
	if not is_instance_valid(target):
		return all
	for say: Callable in _target_registry.values():
		if say.is_valid():
			var share: float = say.call(target)
			all += maxf(share, 0.0)
	return all


## The crits that landed: their numbers, Events.player_crit (heard once a game).
static func _hear() -> void:
	if _heard:
		return
	_heard = true
	Events.enemy_hit.connect(_landed)


static func _landed(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not hit.crit or not is_instance_valid(enemy):
		return
	show_number(enemy, times())
	Events.player_crit.emit(enemy, hit)


## The crit's number over `enemy`: «×N», rising and fading NUMBER_SEC (game time).
static func show_number(enemy: Node3D, mult: float) -> Label3D:
	var parent := enemy.get_parent()
	if parent == null:
		return null
	var number := Label3D.new()
	number.name = "CritNumber"
	number.text = "×" + Strings.decimal(mult, 0.1)
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.font_size = NUMBER_FONT
	number.outline_size = 14
	number.outline_modulate = Color(0.08, 0.08, 0.09)
	number.modulate = Color(1.0, 1.0, 1.0)
	number.pixel_size = 0.01
	number.add_to_group(NUMBER_GROUP)
	parent.add_child(number)
	number.global_position = enemy.global_position + Vector3(0.0, NUMBER_HIGH, 0.0)
	var fade := number.create_tween()
	fade.set_parallel(true)
	fade.tween_property(number, ^"global_position:y", number.global_position.y + NUMBER_RISE, NUMBER_SEC)
	fade.tween_property(number, ^"modulate:a", 0.0, NUMBER_SEC).set_ease(Tween.EASE_IN)
	fade.chain().tween_callback(number.queue_free)
	return number

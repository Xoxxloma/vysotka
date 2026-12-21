## Rules §8яс.11 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html; the
## lead's answers): the hero's crit. Decided on each hit of his on each target by
## apply(), before Hurtbox.take_hit - in Fists' arc (the punches, the strike out of a
## dash) and the strong strike's (Strike); no added blow of a card crits («Туполин»,
## «Жёсткая посадка», «Молот»). By chance crit/chance (a share 0..1: «Глазомер», the
## engineer's «Прицел» add to it), or for sure - «Выпад» (StyleEffects.lunge_due: the
## first blow after a dash, once in style/lunge_every) and «Добивание» (crit/stunned:
## the target stunned, any stun). A crit: its amount × crit/mult (2; «Болевая точка»
## 3), HitInfo.crit. Landed (Events.enemy_hit): its number over the target - white,
## «×2»/«×3», NUMBER_SEC - and Events.player_crit («Искра»); FeelDirector's hit-stop
## crit/stop. Task 67: the chance of all sources together («Глазомер», «Прицел», a
## trophy's, «Тремор») never over crit/chance_max 0.6 (chance()).
## The fist's other mark of a hit is laid here too: «Пробой»
## (StyleEffects.breach_open: style/breach_sec after a shot) - HitInfo.as_shot.
## Task 81.3 (design «Общие механики: отброс, оглушение, замедление»): a target stunned
## or slowed (dazed()) - «Уклон»: its first `crit/held_blows` blows of the stretch
## (Enemy.daze.count) crit for sure, outside crit/chance_max («Добивание» with it: one
## sure crit); «Препарат Н-7»: the blow × (1 + `crit/held_bonus`), PsychEffects lays it
## live by the psychosis (its own cap psy/held_max).
class_name Crit
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"crit/chance": 0.0,
	&"crit/chance_max": 0.6,
	&"crit/mult": 2.0,
	&"crit/stunned": 0.0,
	## Task 81.3 «Уклон» (agile.gd lays it at the card's level): sure crits on a dazed
	## target a stretch; 0 - none.
	&"crit/held_blows": 0.0,
	## Task 81.3 «Препарат Н-7» (PsychEffects lays it live): a blow on a dazed target more.
	&"crit/held_bonus": 0.0,
	&"crit/stop": 0.14,
}
## The number over a crit: white (no signal colour: red, teal and violet are taken), big.
const NUMBER_SEC := 0.6
const NUMBER_RISE := 0.8
const NUMBER_HIGH := 2.3
const NUMBER_FONT := 84
const NUMBER_GROUP := &"crit_numbers"

## Its chance's draws: the run's (the director's fight part, STREAM_CRIT, laid at each room's
## start by seed_with) - one seed, one row of crits (ARCHITECTURE: chance in play only from the seed).
static var _rng := RandomNumberGenerator.new()
## Task 81.3 («Уклон»): on a dazed enemy - its stretch (Enemy.daze.count) and the sure blows left of it.
const HELD_STRETCH := &"crit_held_stretch"
const HELD_LEFT := &"crit_held_left"
## The agile's and the crossings' effects of the run now (StyleEffects sets itself).
static var effects: Node
static var _heard: bool = false


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## `hit` of the hero's fists on `hurtbox`: a crit or not (see the top), «Пробой»'s mark.
static func apply(hit: HitInfo, hurtbox: Hurtbox) -> void:
	if hit == null:
		return
	_hear()
	var style: Node = effects if is_instance_valid(effects) else null
	if style != null and bool(style.call(&"breach_open")):
		hit.as_shot = true
	var sure := style != null and bool(style.call(&"lunge_due"))
	var target := hurtbox.get_parent() as Enemy if hurtbox != null else null
	if tuned(&"crit/stunned") > 0.5 and target != null and target.is_stunned():
		sure = true
	if dazed(target):
		hit.amount *= 1.0 + maxf(tuned(&"crit/held_bonus"), 0.0)
		sure = held_due(target) or sure
	if not sure and not rolls(chance()):
		return
	hit.amount *= maxf(tuned(&"crit/mult"), 1.0)
	hit.crit = true


## The room's crits from the run's seed (the director's fight part, as each room starts).
static func seed_with(value: int) -> void:
	_rng.seed = value


## One draw of the crits' chance: true - a crit at `share` (0..1), the fists' or a trophy's.
static func rolls(share: float) -> bool:
	return _rng.randf() < share


## Task 81.3: `target` stunned or slowed - the shared mechanics' payers read it.
static func dazed(target: Enemy) -> bool:
	return target != null and (target.is_stunned() or target.is_slowed())


## «Уклон»: a sure crit on dazed `target` - one of its stretch's first `crit/held_blows`
## blows (spends it).
static func held_due(target: Enemy) -> bool:
	var most := roundi(tuned(&"crit/held_blows"))
	if most <= 0:
		return false
	if int(target.get_meta(HELD_STRETCH, -1)) != target.daze.count:
		target.set_meta(HELD_STRETCH, target.daze.count)
		target.set_meta(HELD_LEFT, most)
	var left := int(target.get_meta(HELD_LEFT, 0))
	target.set_meta(HELD_LEFT, maxi(left - 1, 0))
	return left > 0


## Task 67: the hero's crit chance now - crit/chance of all its sources, never over
## crit/chance_max.
static func chance() -> float:
	return clampf(tuned(&"crit/chance"), 0.0, clampf(tuned(&"crit/chance_max"), 0.0, 1.0))


## The crits that landed: their numbers, Events.player_crit (heard once a game).
static func _hear() -> void:
	if _heard:
		return
	_heard = true
	Events.enemy_hit.connect(_landed)


static func _landed(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not hit.crit or not is_instance_valid(enemy):
		return
	show_number(enemy, maxf(tuned(&"crit/mult"), 1.0))
	Events.player_crit.emit(enemy, hit)


## The crit's number over `enemy`: «×N», rising and fading NUMBER_SEC (game time).
static func show_number(enemy: Node3D, mult: float) -> Label3D:
	var parent := enemy.get_parent()
	if parent == null:
		return null
	var number := Label3D.new()
	number.name = "CritNumber"
	number.text = "×%d" % roundi(mult)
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

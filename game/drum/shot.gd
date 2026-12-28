## The port of one module's shot (docs/engineering.md §14 П5): what a module's effect (ModuleEffect) is given to do
## its work - the hero, his aim, the shot's scales, the enemies it may strike, its blow and its stun, its knobs, the
## floor's marks. Built by the hero's effects (ModuleEffects) as the module is cast, kept by the effect while its
## shot lives on (a hook in flight, a pool burning). Names nothing of the effects that build it.
class_name Shot
extends RefCounted

## What the shot did, for the chamber's own passives (Passives hears the ones cast): a blow of it went through `enemy`
## (`amount` with its scales; `killed` - it died of it); the chamber's own word midway (say); its end at `at` (finish).
signal struck(shot: Shot, enemy: Actor, amount: float, killed: bool)
signal told(shot: Shot, word: StringName, at: Vector3, enemy: Actor)
signal ended(shot: Shot, at: Vector3)

## Closer than this a target has no usable direction.
const POINT_BLANK := 0.05
## A line over the floor is looked over for walls at this height.
const LINE_HEIGHT := 1.0
## The marks on the floor (floor_traces_look.gd).
const TRACES := preload("res://drum/floor_traces_look.gd")

const TUNING: Dictionary[StringName, float] = {
	## What makes a shot's metres longer - the level, a passive, «Дальнобой», the overclock - together, at most.
	&"module/size_most": 0.75,
}


## What a passive's own shot goes off by (rules §8яяг.17).
class OffHand:
	extends RefCounted

	## The passive: its blows' tag.
	var by: StringName
	## The module's numbers that are this shot's own (knob -> its value in the knob's place).
	var knobs: Dictionary[StringName, float]
	## The words of the shape that turn it still: the size's.
	var sizes: Array[StringName]


## The module cast (ModuleDb id): its blows' tag.
var id: StringName = &""
## The hero who fires it, and his health.
var hero: Hero
var health: Health
## The node its looks and its own nodes go under (the hero's effects).
var stage: Node
## Its damage ×this: §8щ.3 «Встречный план», §8яу.3 an overclocked chamber's, its level's - capped (module_levels.gd).
var scale: float = 1.0
## §8яу.3: its metres ×this (overclock/area) when overclocked.
var reach: float = 1.0
## §8яу.3: its chamber was overclocked (not one always overclocked): its time knobs ×overclock/duration.
var overclocked: bool = false
## §8яс.11 «Дальнобой»: its metres ×this (module/reach_scale); «Накал Корчатова»: its blows ×damage
## (module/damage_scale) - both read as it is cast.
var far: float = 1.0
var damage: float = 1.0
## §8яф.23: the crit of the cast this shot goes off by (its repeat's too); null - no cast: an aim, a discharge with no shot.
var crit: ShotCrit
## How much harder its own blows are by its passives (ShotMight.raise); null - no cast.
var might: ShotMight
## A passive let it off, not the player (ModuleEffects.let_off); null - his own shot.
var off_hand: OffHand
## The knobs in metres (a reach, a range, a radius, a width; no angle) - the ones `far` and `reach` lengthen.
var metres: Dictionary[StringName, bool] = {}
## The floor's marks of the hero's effects: rings, lanes, bolts, arcs.
var traces: TRACES
## Rules §8яб.6-7а: where a throw lands now (the effects' throws); its psychosis added (the drum's controller);
## §8яб.3: a white discharge over the screen of `damage` tagged by it.
var _aim_point: Callable
var _psychosis: Callable
var _discharge: Callable
## Its shape as the chamber's own passives turned it (PassiveEffect.shape): the effect's word -> its value.
var _shape: Dictionary[StringName, float] = {}
var _over: bool = false
## Where the hero stood as it was built (a cast's: where he fired).
var origin: Vector3 = Vector3.ZERO
## The enemies its blows went through and the ones that died of them (instance ids); a passive's own blows not among.
var struck_ids: Dictionary[int, bool] = {}
var killed_ids: Dictionary[int, bool] = {}
## The enemies whose crit's number this shot has shown (instance ids): a pool says it once, not every tick.
var _told: Dictionary[int, bool] = {}


## Everything a shot needs from its maker at once.
func _init(p_id: StringName = &"", p_hero: Hero = null, p_stage: Node = null) -> void:
	id = p_id
	hero = p_hero
	stage = p_stage
	health = p_hero.get_node_or_null(^"Health") as Health if p_hero != null else null
	if p_hero != null and p_hero.is_inside_tree():
		origin = from()


## The host's services a shot calls on: the aim point, psychosis, the screen's discharge.
func serve(point_of: Callable, psychosis_of: Callable, discharge_of: Callable) -> void:
	_aim_point = point_of
	_psychosis = psychosis_of
	_discharge = discharge_of


## The hero is there and alive: a shot of a dead or freed one does nothing more.
func is_live() -> bool:
	return is_instance_valid(stage) and is_instance_valid(hero) and hero.is_inside_tree() and health != null and not health.is_dead()


## The hero's place on the floor (flat).
func from() -> Vector3:
	return flat(hero.global_position)


## The hero's aim: flat, unit, never zero. A gamepad's - at the enemies its throw would take (§8яб.7а): a stick is
## no cursor, and a narrow blow along it goes past.
func aim() -> Vector3:
	return toward_aim_point() if hero.is_gamepad_mode() and _aim_point.is_valid() else _flat_aim(hero)


## Rules §8яб.6, §8яб.7а: where a throw lands - the cursor's point, a stick's group (the effects' throws).
func aim_point() -> Vector3:
	return _aim_point.call()


## The way to aim_point() from the hero (the strong strike's aim, §8яб.7а): flat, unit; his aim when it is under him.
func toward_aim_point() -> Vector3:
	var to := flat(aim_point()) - from()
	return to.normalized() if to.length() > POINT_BLANK else _flat_aim(hero)


## The knob `key` (its default `default`) for this shot. A metres' one is longer by its level's share, by `wider` (a
## passive's), by `far` and by `reach` - added up, `module/size_most` at most (rules §8яяг.18).
func tune(key: StringName, default: float, wider: float = 0.0) -> float:
	var own := off_hand != null and off_hand.knobs.has(key)
	var value: float = off_hand.knobs[key] if own else Tuning.f(key, default)
	if not metres.has(key):
		return value
	var base := value if own else Tuning.base(key, default)
	var level := value / base - 1.0 if base > 0.0 else 0.0
	return _longer(base, level + wider)


## `length` metres of this shot: longer by `far` and by `reach`.
func lengthened(length: float) -> float:
	return _longer(length, 0.0)


func _longer(length: float, share: float) -> float:
	return length * (1.0 + minf(share + far - 1.0 + reach - 1.0, Tuning.f(&"module/size_most", TUNING[&"module/size_most"])))


## The enemies it may strike now (alive, past their spawn).
func targets() -> Array[Actor]:
	return live_targets(stage.get_tree())


## Rules §8яб.3: the enemies the camera's frame shows (their bodies' middle in its frustum); with no camera, all.
func on_screen() -> Array[Actor]:
	var camera := stage.get_viewport().get_camera_3d() if stage.is_inside_tree() else null
	var out: Array[Actor] = []
	for enemy in targets():
		if camera == null or camera.is_position_in_frustum(enemy.global_position + Vector3(0.0, LINE_HEIGHT, 0.0)):
			out.append(enemy)
	return out


## One blow of the shot on `enemy`: `amount` ×scale ×damage, by the hero, tagged by its module. True when it went
## through.
func strike(enemy: Actor, amount: float, direction: Vector3, knockback: float) -> bool:
	return strike_scaled(enemy, amount * scale, direction, knockback)


## strike() for an `amount` that has the shot's scale in it already (a pool's, its numbers laid with the shot).
func strike_scaled(enemy: Actor, amount: float, direction: Vector3 = Vector3.ZERO, knockback: float = 0.0) -> bool:
	var by := might.factor(enemy, scale) if might != null and enemy != null else 1.0
	var landed := _land(enemy, amount * by, direction, knockback, id if off_hand == null else off_hand.by, off_hand != null)
	if landed <= 0.0:
		return false
	var killed := enemy.health == null or enemy.health.is_dead()
	struck_ids[enemy.get_instance_id()] = true
	if killed:
		killed_ids[enemy.get_instance_id()] = true
	struck.emit(self, enemy, landed, killed)
	return true


## A blow that comes with the shot but is not its own (a passive's, `tag` its id), at second hand: `amount` ×scale ×damage
## and the shot's crit; struck does not tell of it.
func strike_beside(enemy: Actor, amount: float, direction: Vector3, knockback: float, tag: StringName) -> bool:
	return _land(enemy, amount * scale, direction, knockback, tag, true) > 0.0


## The damage of the blow that went through; 0 for one that did not.
func _land(enemy: Actor, amount: float, direction: Vector3, knockback: float, tag: StringName, beside: bool) -> float:
	var by := crit.factor(enemy) if crit != null and enemy != null and amount > 0.0 else 1.0
	var hit := PlayerDamage.hit(amount * damage * by, HitInfo.KIND_DRUM, hero, direction, knockback, tag)
	hit.shot_crit = by
	hit.second_hand = beside
	if might != null and not beside:
		hit.slam = might.slam
	if not land_blow(enemy, hit):
		return 0.0
	if by > 1.0 and not _told.has(enemy.get_instance_id()):
		_told[enemy.get_instance_id()] = true
		Crit.show_number(enemy, by)
	return amount * damage * by


## The shot's shape turned: `word` of the chamber's effect at `value` (PassiveEffect.shape).
func shape(word: StringName, value: float = 1.0) -> void:
	_shape[word] = value


## How the shot's shape is turned by `word`; 0 - it is not.
func shaped(word: StringName) -> float:
	return _shape.get(word, 0.0) if off_hand == null or off_hand.sizes.has(word) else 0.0


## The chamber's own word of the shot midway (a hook that bit, a pool that lies), for its passives.
func say(word: StringName, at: Vector3, enemy: Actor = null) -> void:
	told.emit(self, word, at, enemy)


## The shot is over at `at`: told once, whatever the effect says after.
func finish(at: Vector3) -> void:
	if _over:
		return
	_over = true
	ended.emit(self, at)


## `enemy` stunned for `seconds` (not one the house guards against it).
func stun(enemy: Actor, seconds: float) -> void:
	stun_body(enemy, seconds)


## Its psychosis `amount` added to the hero's (scaled as the drum scales it).
func add_psychosis(amount: float) -> void:
	_psychosis.call(amount)


## Rules §8яб.3: every enemy on screen struck by a white discharge of the glitch, `amount` each, tagged by it.
func discharge(amount: float) -> void:
	_discharge.call(amount, id)


## The room's arena (its pits); null outside one.
func arena() -> Arena:
	if not is_instance_valid(stage) or not stage.is_inside_tree():
		return null
	return stage.get_tree().get_first_node_in_group(Groups.ARENA) as Arena


static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


## `hero`'s aim: flat, unit, never zero (his facing when he aims nowhere).
static func _flat_aim(p_hero: Hero) -> Vector3:
	var at := flat(p_hero.get_aim_direction())
	if at.length_squared() > 0.0001:
		return at.normalized()
	var forward := flat(-p_hero.global_basis.z)
	return forward.normalized() if forward.length_squared() > 0.0001 else Vector3.FORWARD


## Live enemies past their spawn mark, each with a Hurtbox.
static func live_targets(tree: SceneTree) -> Array[Actor]:
	var out: Array[Actor] = []
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Actor
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		var body_health := enemy.get_node_or_null(^"Health") as Health
		if body_health == null or body_health.is_dead() or enemy.get_node_or_null(^"Hurtbox") is not Hurtbox:
			continue
		if enemy is Enemy and not enemy.is_active():
			continue
		out.append(enemy)
	return out


## One blow of module `hit.tag` on `enemy` (the hero's, PlayerDamage.hit, all its scales taken): the house's guard
## against the module answers first, as the module's row says (§8ц.3: ModuleDef.guard). True when damage went through.
static func land_blow(enemy: Actor, hit: HitInfo) -> bool:
	var hurtbox := enemy.get_node_or_null(^"Hurtbox") as Hurtbox if enemy != null else null
	if hurtbox == null:
		return false
	if HouseGuard.against(enemy, hit.tag):
		var def := ModuleDb.get_def(hit.tag)
		match def.guard if def != null else &"":
			ModuleDef.GUARD_STOP:
				return false
			ModuleDef.GUARD_HALF_STILL:
				hit.amount *= HouseGuard.HALF
				hit.knockback = 0.0
			ModuleDef.GUARD_HALF:
				hit.amount *= HouseGuard.HALF
	return hurtbox.take_hit(hit)


## `enemy` stunned for `seconds`: an enemy alive whose guard does not keep stuns off (§8ц.3: ModuleDef.guard_stun -
## screened implants, grounded).
static func stun_body(enemy: Actor, seconds: float) -> void:
	var body_health := enemy.get_node_or_null(^"Health") as Health if enemy != null else null
	if body_health == null or body_health.is_dead() or enemy is not Enemy:
		return
	var def := ModuleDb.get_def(enemy.house_guard) if enemy.house_guard != &"" else null
	if def != null and def.guard_stun:
		return
	enemy.stun(seconds)


## How far off the line from `from` along `aim` (`length` long) `enemy`'s body is, its radius taken off: INF behind
## the start or past the line's end.
static func off_line(from_point: Vector3, aim_way: Vector3, length: float, enemy: Actor) -> float:
	var body := body_of(enemy)
	var to := flat(enemy.global_position) - from_point
	var along := to.dot(aim_way)
	if along < -body or along > length + body:
		return INF
	return maxf((to - aim_way * along).length() - body, 0.0)


## A body's radius: an enemy's own, else the hero's.
static func body_of(enemy: Actor) -> float:
	return (enemy as Enemy).body_radius if enemy is Enemy else Hero.BODY_RADIUS

## Rules §8яу.32 (task 50, slice 2; the critic's 50b, the author: «сразу делай», «ок
## 40»): the two long-range chambers' shots, in the choice of augmentations from
## tier 1 - «Гиперболоид» (`rail`, the shooter's) and «Гарпун» (`harpoon`, the
## heavyweight's). Their look is game-developer-3's (rail_look.gd, harpoon_look.gd);
## ModuleEffects.cast routes them here (cast()).
##   - «Гиперболоид»: a beam from the hero along his aim, `module/rail/length` long and
##     `module/rail/width` wide, through every enemy and every wall at once: each on
##     the line `module/rail/damage`, no push; a drum's hit, so armour and shield break.
##   - «Гарпун»: a hook along the aim up to `module/harpoon/reach`, `module/harpoon/width`
##     wide, stopped by a wall: the first enemy on the line takes `module/harpoon/damage`
##     as the hook bites and flies to the hero at `module/harpoon/pull_speed` (a brute
##     and a loader at half) till `module/harpoon/stop` m before him - a pit on the way
##     and it falls, as one pushed; there it is stunned `module/harpoon/stun` s and all
##     within `module/harpoon/splash_radius` of it take `module/harpoon/splash` and a
##     push of `module/harpoon/splash_push` m/s. Those no core draws (ModuleEffects.drawn:
##     bosses, the Brigade's workers, the fused, the antennas, the house's core) are
##     not pulled: the damage and `module/harpoon/held_stun` s.
##     Task 67 (levels.csv, «тянет двух первых»): `module/harpoon/hooks` the enemies
##     hooked at once, the first ones along the line (level 3 - 2, ModuleLevels):
##     a hook each, its own cable and pull, its own bite, stun and splash.
## The aim: the strong strike's - toward the cursor; a stick, the nearest group in its
## cone (ModuleEffects.throw_point, §8яб.7а). Overclocked (§8яу.3): the cast's damage
## ×1.5 (ModuleEffects._strike), the metres - the reach keys (ShooterEffects.REACH_KEYS,
## «Дальнобой»'s too) - ×1.25, the stun ×overclock/duration.
## §8яу.19: «Белый шум» (`white_noise`, the fourth style's, overclocked always) is
## routed here too - a white discharge of the glitch on every enemy on screen, mod/white_noise_damage
## each, no push (ModuleEffects.discharge_screen: the cursed shot's of §8яб.3).
## No class_name: preload("res://drum/reach_casts.gd").
extends RefCounted

const RAIL_LOOK := preload("res://drum/rail_look.gd")
const HARPOON_LOOK := preload("res://drum/harpoon_look.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const RAIL := &"rail"
const HARPOON := &"harpoon"
const WHITE_NOISE := &"white_noise"
const IDS: Array[StringName] = [RAIL, HARPOON, WHITE_NOISE]
const TUNING: Dictionary[StringName, float] = {
	&"module/rail/length": 18.0,
	&"module/rail/width": 1.2,
	&"module/rail/damage": 40.0,
	&"module/harpoon/reach": 14.0,
	&"module/harpoon/width": 1.0,
	&"module/harpoon/damage": 30.0,
	&"module/harpoon/pull_speed": 24.0,
	&"module/harpoon/stop": 1.5,
	&"module/harpoon/stun": 1.5,
	&"module/harpoon/splash": 15.0,
	&"module/harpoon/splash_radius": 2.0,
	&"module/harpoon/splash_push": 10.0,
	&"module/harpoon/held_stun": 0.5,
	## Task 67: how many of the first on the line are hooked (its level 3: 2).
	&"module/harpoon/hooks": 1.0,
	## §8яу.19 (the critic's 50b: 15, was 30).
	&"mod/white_noise_damage": 15.0,
}
## A brute and a loader come at this share of the pull's speed.
const HEAVY_PULL := 0.5
## A pull that never gets there (a body stuck on a wall's corner) ends after its
## way's time and this.
const PULL_SLACK := 1.0
## Within this of its stop the pull is over.
const ARRIVED := 0.1
## The hook bit and pulls: its cable taut and reeled in (SfxPlayer; the shots' own -
## AudioDirector.SHOT_SOUNDS).
const PULL_SOUND := &"harpoon_pull"


static func register() -> void:
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])


## `key` for the cast now: «Дальнобой»'s and the overclock's metres on the reach keys.
static func tuned(fx: ModuleEffects, key: StringName) -> float:
	return Tuning.f(key, TUNING[key]) * ShooterEffects.reach_of(key) * fx._reach(key)


## Casts `id` when it is one of these two; false for any other.
static func cast(fx: ModuleEffects, id: StringName) -> bool:
	match id:
		RAIL:
			_rail(fx)
		HARPOON:
			_harpoon(fx)
		WHITE_NOISE:
			fx.discharge_screen(Tuning.f(&"mod/white_noise_damage", TUNING[&"mod/white_noise_damage"]), WHITE_NOISE)
		_:
			return false
	return true


## The way of the shot: toward the cursor, a stick's toward its group (flat, unit).
static func aim_of(fx: ModuleEffects) -> Vector3:
	var here := ModuleEffects._flat(fx._player.global_position)
	var to := ModuleEffects._flat(fx.throw_point()) - here
	return to.normalized() if to.length() > ModuleEffects.POINT_BLANK else fx._aim()


## How far off the line from `from` along `aim` (`length` long) `enemy`'s body is,
## its radius taken off: INF behind him or past the line's end.
static func off_line(from: Vector3, aim: Vector3, length: float, enemy: Node3D) -> float:
	var body := body_of(enemy)
	var to := ModuleEffects._flat(enemy.global_position) - from
	var along := to.dot(aim)
	if along < -body or along > length + body:
		return INF
	return maxf((to - aim * along).length() - body, 0.0)


static func body_of(enemy: Node3D) -> float:
	var radius: Variant = enemy.get(&"body_radius")
	return float(radius) if radius != null else ModuleEffects.PLAYER_RADIUS


static func _rail(fx: ModuleEffects) -> void:
	var from := ModuleEffects._flat(fx._player.global_position)
	var aim := aim_of(fx)
	var length := tuned(fx, &"module/rail/length")
	var width := tuned(fx, &"module/rail/width")
	var struck: Array[Node3D] = []
	for enemy in fx.targets():
		if off_line(from, aim, length, enemy) <= width * 0.5:
			struck.append(enemy)
	RAIL_LOOK.spawn(fx, fx._player.global_position, fx._player.global_position + aim * length, width)
	var damage := Tuning.f(&"module/rail/damage", TUNING[&"module/rail/damage"])
	for enemy in struck:
		RAIL_LOOK.pierce(fx, enemy.global_position)
		fx._strike(enemy, damage, aim, 0.0, RAIL)


## How far along `aim` from `from` the hook flies: its reach, or the first wall.
static func hook_reach(fx: ModuleEffects, from: Vector3, aim: Vector3, reach: float) -> float:
	var up := Vector3(0.0, ModuleEffects.LINE_HEIGHT, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from + up, from + aim * reach + up, Layers.WORLD)
	var hit := fx._player.get_world_3d().direct_space_state.intersect_ray(query)
	return reach if hit.is_empty() else ModuleEffects._flat(hit["position"]).distance_to(from)


## The first enemy on the hook's line (nearest along it), null with none.
static func hooked_of(fx: ModuleEffects, from: Vector3, aim: Vector3, reach: float, width: float) -> Node3D:
	var first := hooked_all(fx, from, aim, reach, width, 1)
	return first[0] if not first.is_empty() else null


## The first `count` enemies on the hook's line, nearest along it first.
static func hooked_all(fx: ModuleEffects, from: Vector3, aim: Vector3, reach: float, width: float, count: int) -> Array[Node3D]:
	var on_line: Array = []
	for enemy in fx.targets():
		if off_line(from, aim, reach, enemy) > width * 0.5:
			continue
		on_line.append([(ModuleEffects._flat(enemy.global_position) - from).dot(aim), enemy])
	on_line.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array[Node3D] = []
	for entry: Array in on_line.slice(0, maxi(count, 1)):
		out.append(entry[1])
	return out


## The hooks the shot throws (`module/harpoon/hooks`, its level's): 1 at least.
static func hooks() -> int:
	return maxi(roundi(Tuning.f(&"module/harpoon/hooks", TUNING[&"module/harpoon/hooks"])), 1)


static func _harpoon(fx: ModuleEffects) -> void:
	var from := ModuleEffects._flat(fx._player.global_position)
	var aim := aim_of(fx)
	var reach := hook_reach(fx, from, aim, tuned(fx, &"module/harpoon/reach"))
	var hooked := hooked_all(fx, from, aim, reach, tuned(fx, &"module/harpoon/width"), hooks())
	if hooked.is_empty():
		_hook(fx, from, from + aim * reach, null, true)
	for index in hooked.size():
		_hook(fx, from, ModuleEffects._flat(hooked[index].global_position), hooked[index], index == 0)


## One hook from `from` to `point` (`enemy` on it, null a miss): its look and its pull;
## `loud` - the pull's sound (one a shot).
static func _hook(fx: ModuleEffects, from: Vector3, point: Vector3, enemy: Node3D, loud: bool) -> void:
	var pull := Pull.new()
	pull.name = "HarpoonPull"
	pull.fx = fx
	pull.enemy = enemy
	pull.loud = loud
	pull.scale = fx._cast_scale
	pull.stun = Tuning.f(&"module/harpoon/stun", TUNING[&"module/harpoon/stun"]) * (OVERCLOCK.scale(&"overclock/duration", HARPOON) if fx._cast_overclocked else 1.0)
	pull.splash_radius = tuned(fx, &"module/harpoon/splash_radius")
	pull.wait = HARPOON_LOOK.flight_sec(from, point)
	pull.look = HARPOON_LOOK.fire(fx._player, point + Vector3(0.0, fx._player.global_position.y, 0.0), fx)
	fx.add_child(pull)


## The hook's flight, its bite and the pull to the hero (one shot's; frees itself).
class Pull:
	extends Node
	var fx: ModuleEffects
	var enemy: Node3D
	var look: Node3D
	var scale := 1.0
	var stun := 0.0
	var splash_radius := 0.0
	var wait := 0.0
	## Its pull's sound (the shot's first hook; a second one quiet).
	var loud := true
	var _pulling := false
	var _left := 0.0

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(fx) or not is_instance_valid(fx._player):
			_end()
			return
		if not _pulling:
			wait -= delta
			if wait <= 0.0:
				_bite()
			return
		_left -= delta
		if not _alive() or _left <= 0.0:
			_end()
			return
		var hero := ModuleEffects._flat(fx._player.global_position)
		var at := ModuleEffects._flat(enemy.global_position)
		var stop := Tuning.f(&"module/harpoon/stop", TUNING[&"module/harpoon/stop"])
		var goal := hero + (at - hero).normalized() * stop
		if at.distance_to(hero) <= stop + ARRIVED or at.distance_to(goal) <= ARRIVED:
			_arrive()
			return
		enemy.call(&"pull", (goal - at).normalized() * _speed())

	## The hook got there: a bite (its damage), then the pull - or, for one no core
	## draws, a short stun and the hook let go. Nobody hooked: it comes back.
	func _bite() -> void:
		if not _alive():
			_end()
			return
		_struck(enemy, Tuning.f(&"module/harpoon/damage", TUNING[&"module/harpoon/damage"]), 0.0)
		if is_instance_valid(look):
			look.call(&"attach", enemy)
		if not _alive():
			_end()
			return
		if not ModuleEffects.drawn(enemy) or not enemy.has_method(&"pull"):
			fx._stun(enemy, Tuning.f(&"module/harpoon/held_stun", TUNING[&"module/harpoon/held_stun"]))
			_end()
			return
		_pulling = true
		if loud:
			Events.sfx.emit(PULL_SOUND, Vector3.INF)
		var way := ModuleEffects._flat(enemy.global_position).distance_to(ModuleEffects._flat(fx._player.global_position))
		_left = way / maxf(_speed(), 0.1) + PULL_SLACK

	func _speed() -> float:
		var speed := Tuning.f(&"module/harpoon/pull_speed", TUNING[&"module/harpoon/pull_speed"])
		return speed * HEAVY_PULL if enemy is Brute or enemy is Loader else speed

	## Before him: its stun, and the splash on those round it.
	func _arrive() -> void:
		if enemy.has_method(&"clear_knockback"):
			enemy.call(&"clear_knockback")
		fx._stun(enemy, stun)
		var at := ModuleEffects._flat(enemy.global_position)
		for other in fx.targets():
			if other == enemy:
				continue
			var off := ModuleEffects._flat(other.global_position) - at
			var radius: Variant = other.get(&"body_radius")
			if off.length() <= splash_radius + (float(radius) if radius != null else ModuleEffects.PLAYER_RADIUS):
				var away := off.normalized() if off.length() > 0.01 else (at - ModuleEffects._flat(fx._player.global_position)).normalized()
				_struck(other, Tuning.f(&"module/harpoon/splash", TUNING[&"module/harpoon/splash"]), Tuning.f(&"module/harpoon/splash_push", TUNING[&"module/harpoon/splash_push"]), away)
		_end()

	## A hit of the shot's scale (its overclock, «Накал»'s) as the cast's.
	func _struck(who: Node3D, amount: float, push: float, direction: Vector3 = Vector3.ZERO) -> void:
		var before := fx._cast_scale
		fx._cast_scale = scale
		var way := direction if direction != Vector3.ZERO else (ModuleEffects._flat(fx._player.global_position) - ModuleEffects._flat(who.global_position)).normalized()
		fx._strike(who, amount, way, push, HARPOON)
		fx._cast_scale = before

	func _alive() -> bool:
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			return false
		var health := enemy.get_node_or_null(^"Health") as Health
		return health != null and not health.is_dead()

	func _end() -> void:
		if is_instance_valid(look):
			look.call(&"release")
		queue_free()

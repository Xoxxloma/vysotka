## Task 83.4 (rules §8яяа.7): the Night shift - tier 3's easter, a nod to «Hotline
## Miami»: an office at night seen straight down, in big pixels, lit by neon strips
## alone (its look - night_look.gd; its place - rooms/night_room.gd).
## The author: «про ночную смену ок - 3 смерти и выход». Here the rules:
##   - one blow kills both ways: any hit on an enemy of the room kills it (its health
##     ONE_HIT_HP); any hit of an enemy on the hero that lands is the try's death -
##     past his armour, «Защита», the casing and «Заслон» (his pre_hit is the room's
##     while it lasts); the dash's i-frames keep him as ever, the drum works;
##   - `night/count_min` 8 - `night/count_max` 12 enemies of tier 3 by the seed: the
##     clerks of «Отдел» by threes, two or three typists, one or two couriers, each on
##     its place (night_room.gd), asleep: no target till the hero comes within
##     `night/notice` m in its sight, or one falls within `night/alarm` m of it (a
##     clerk wakes his squad with him);
##   - `night/tries` 3: a death restarts the room at once - the same enemies on their
##     places, the hero at the way in with his health of the way in, the counter
##     on the screen one up; the third ends it - the exit room, no reward
##     (run/director/easter.gd); all of them down - the win: the exit room with the
##     reward after `night/win_beat` s.
## The easter part's room script (EasterRooms.ROOMS "room"): begin(part), stop(),
## caught(hit), back_key. Its enemies the director's waves count (adopt: the drum, the
## run's log), the room's fight its own: no wave of the director's, no clear of its.
## No class_name: preload("res://run/easter/night_shift.gd").
extends Node3D

const ROOM := preload("res://rooms/night_room.gd")
const LOOK := preload("res://run/easter/night_look.gd")
const PLACE_KEY := &"NIGHT_NAME"
const HINT_KEY := &"NIGHT_HINT"
const TRY_KEY := &"NIGHT_CAPTION_TRY"
## An enemy's health in the room: any blow over it kills.
const ONE_HIT_HP := 0.01
## The restart's caption on the screen (s).
const TRY_CAPTION_SEC := 1.2
const TUNING: Dictionary[StringName, float] = {
	&"night/tries": 3.0,
	&"night/count_min": 8.0,
	&"night/count_max": 12.0,
	&"night/notice": 6.5,
	&"night/alarm": 7.0,
	&"night/win_beat": 0.8,
}

## The exit room's caption after the third death (the easter part reads it).
var back_key: StringName = &"NIGHT_CAPTION_BACK"
## The tries' deaths so far.
var deaths: int = 0
var stopped: bool = false
## Each enemy of the room: {role, at (Vector2, the room's), yaw (rad)} - every try the same.
var plan: Array[Dictionary] = []
var enemies: Array[Node3D] = []
var look: Node
var part: RefCounted
var d: RunDirector
var _asleep: Dictionary[Node3D, bool] = {}
var _health: Health
var _hero_pre_hit: Callable = Callable()
var _entry_hp: float = 0.0
var _restarting: bool = false
var _won_left: float = -1.0
var _entered_ms: int = 0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)
	LOOK.register()


static func tries() -> int:
	return maxi(roundi(tuned(&"night/tries")), 1)


## The room's enemies of `seed`: their count, roles and places.
static func plan_of(seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var low := roundi(tuned(&"night/count_min"))
	var count := rng.randi_range(low, maxi(roundi(tuned(&"night/count_max")), low))
	var couriers := 1 if count < 11 else 2
	var typists := 2 if count < 10 else 3
	var clerks := mini(maxi(count - couriers - typists, 0), ROOM.SQUADS.size() * 3)
	var out: Array[Dictionary] = []
	var wings: Array[int] = [0, 1, 2]
	_shuffle(wings, rng)
	for wing in wings:
		for at: Vector2 in ROOM.SQUADS[wing]:
			if clerks <= 0:
				break
			out.append({"role": Department.ROLE, "at": at, "yaw": rng.randf() * TAU})
			clerks -= 1
	var spots: Array[int] = [0, 1, 2]
	_shuffle(spots, rng)
	for index in mini(typists, ROOM.TYPISTS.size()):
		out.append({"role": Typist.ROLE, "at": ROOM.TYPISTS[spots[index]], "yaw": rng.randf() * TAU})
	for index in mini(couriers, ROOM.COURIERS.size()):
		out.append({"role": Courier.ROLE, "at": ROOM.COURIERS[index], "yaw": rng.randf() * TAU})
	return out


static func _shuffle(items: Array[int], rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := items[i]
		items[i] = items[j]
		items[j] = swap


## The easter part's call: the room built, its look, its enemies asleep, the fight on.
func begin(easter_part: RefCounted) -> void:
	register()
	part = easter_part
	d = part.get(&"d") as RunDirector
	name = "NightShift"
	part.call(&"build_room", ROOM.make(), PLACE_KEY)
	_health = d.ctx.fight.player_health()
	if _health != null:
		_entry_hp = _health.hp
		_hero_pre_hit = _health.pre_hit
		_health.pre_hit = _hero_hit
		_health.damaged.connect(_on_hero_damaged)
	plan = plan_of(hash([d.run.run_seed, d.run.level, &"night"]))
	look = LOOK.new()
	add_child(look)
	look.call(&"setup", d.ctx.arena, tries())
	_spawn_all()
	_entered_ms = Time.get_ticks_msec()
	d.set_state(RunDirector.State.FIGHT)
	# Tier 3's industrial (MusicVariants: a crowded room's), the fight's music on.
	MusicDirector.mark_room(&"crowd", true)
	Events.wave_started.emit(0, 1)
	Events.caption_requested.emit(Strings.of(HINT_KEY), Events.CAPTION_INFO)


## The room over (the part's finish): its enemies gone, no more deaths of its.
func stop() -> void:
	stopped = true
	_clear_enemies()


## Health.before_death through the easter part: true - a try's death of the room's own
## (the restart); false on the last try - the part leads out (no reward).
func caught(_hit: HitInfo) -> bool:
	if stopped:
		return false
	if _restarting:
		_restore_hero()
		return true
	deaths += 1
	_log({"step": "try", "try": deaths, "sec": RunLog._round(float(Time.get_ticks_msec() - _entered_ms) / 1000.0)})
	if deaths >= tries():
		return false
	_restore_hero()
	_restarting = true
	_restart.call_deferred()
	return true


## The room's enemies still standing.
func alive() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_inside_tree() and not _dead(enemy):
			out.append(enemy)
	return out


func is_asleep(enemy: Node3D) -> bool:
	return _asleep.get(enemy, false)


func _physics_process(delta: float) -> void:
	if stopped:
		return
	if d == null or not is_instance_valid(d.ctx.arena) or d.ctx.arena.layout == null or d.ctx.arena.layout.id != ROOM.ID:
		# The room left some other way (a new run): nothing of it stays.
		stop()
		queue_free()
		return
	if _restarting:
		return
	if _won_left >= 0.0:
		_won_left -= delta
		if _won_left < 0.0:
			part.call(&"finish", true)
		return
	_wake_seen()
	if not plan.is_empty() and alive().is_empty():
		Events.room_cleared.emit()
		_won_left = maxf(tuned(&"night/win_beat"), 0.0)


func _exit_tree() -> void:
	stopped = true
	_clear_enemies()
	if _health != null and is_instance_valid(_health):
		if _health.pre_hit == Callable(self, &"_hero_hit"):
			_health.pre_hit = _hero_pre_hit
		if _health.damaged.is_connected(_on_hero_damaged):
			_health.damaged.disconnect(_on_hero_damaged)


# --- the hero ----------------------------------------------------------------------

## His pre_hit in the room: an enemy's blow that lands is lethal (past the armour, the
## casing, «Заслон», «Защита»); his own (the drum's) as anywhere.
func _hero_hit(hit: HitInfo) -> bool:
	if _restarting:
		return false
	if stopped or (hit.source != null and hit.source == d.ctx.hero):
		return not _hero_pre_hit.is_valid() or bool(_hero_pre_hit.call(hit))
	hit.non_lethal = false
	hit.amount = _health.hp + _health.armor + 1.0
	return true


## A blow that landed and left him standing (true damage, a non-lethal one): a death too.
func _on_hero_damaged(hit: HitInfo) -> void:
	if stopped or _restarting or _health.hp <= 0.0 or (hit.source != null and hit.source == d.ctx.hero):
		return
	part.call(&"_caught", hit)


func _restore_hero() -> void:
	if _health == null:
		return
	_health.hp = maxf(_entry_hp, Health.NON_LETHAL_FLOOR)
	_health.refill_armor()
	_health.changed.emit(_health.hp, _health.max_hp)


# --- the tries ---------------------------------------------------------------------

## Instantly again: the enemies gone and laid anew on their places, the hero at the way in.
func _restart() -> void:
	if stopped:
		return
	_clear_enemies()
	AttackTokens.clear()
	var hero := d.ctx.hero
	if is_instance_valid(hero):
		var spawn := d.ctx.arena.get_player_spawn()
		if hero.has_method(&"teleport"):
			hero.call(&"teleport", spawn)
		else:
			hero.global_position = spawn
		if hero is CharacterBody3D:
			(hero as CharacterBody3D).velocity = Vector3.ZERO
	_drop_trails()
	_restore_hero()
	_spawn_all()
	_restarting = false
	look.call(&"set_try", deaths + 1)
	Events.caption_requested_for.emit(Strings.of(TRY_KEY) % [deaths + 1, tries()], Events.CAPTION_INFO, TRY_CAPTION_SEC)


## A dash or a throw cut short by the restart draws no teal line from the death's place
## to the way in (DashVanish ends its line where he stands now): its line and its
## afterimages so far hidden; the next dash shows its own.
func _drop_trails() -> void:
	if not is_inside_tree():
		return
	for node in get_tree().get_nodes_in_group(DashVanish.GROUP):
		if node is Node3D:
			(node as Node3D).visible = false


func _spawn_all() -> void:
	enemies.clear()
	_asleep.clear()
	for entry: Dictionary in plan:
		var enemy := _spawn(entry)
		if enemy != null:
			enemies.append(enemy)
			_asleep[enemy] = true


## One enemy of the plan on its place, asleep (no target), dying of any blow, counted.
func _spawn(entry: Dictionary) -> Node3D:
	var scene: PackedScene = d._enemy_scenes.get(entry["role"]) as PackedScene
	if scene == null:
		return null
	var enemy := scene.instantiate() as Node3D
	if enemy == null:
		return null
	enemy.set_meta(WaveDirector.SCENE_META, scene)
	if enemy.has_method(&"setup"):
		enemy.call(&"setup", null, d.ctx.arena.nav)
	var at: Vector2 = entry["at"]
	var world := d.ctx.arena.to_global(Vector3(at.x, 0.0, at.y))
	var parent: Node = d.ctx.waves.spawn_parent if d.ctx.waves.spawn_parent != null else d.ctx.waves
	enemy.position = (parent as Node3D).to_local(world) if parent is Node3D else world
	parent.add_child(enemy)
	if enemy.has_method(&"face"):
		var yaw := float(entry["yaw"])
		enemy.call(&"face", Vector3(sin(yaw), 0.0, cos(yaw)))
	var health := enemy.get_node_or_null(^"Health") as Health
	if health != null:
		health.max_hp = ONE_HIT_HP
		health.hp = ONE_HIT_HP
		health.changed.emit(health.hp, health.max_hp)
		health.died.connect(_on_enemy_died.bind(enemy), CONNECT_ONE_SHOT)
	d.ctx.waves.adopt(enemy)
	return enemy


func _clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			if enemy.get_parent() != null:
				enemy.get_parent().remove_child(enemy)
			enemy.queue_free()
	enemies.clear()
	_asleep.clear()
	if is_inside_tree():
		for letter in get_tree().get_nodes_in_group(TypistLetter.LETTER_GROUP):
			if is_instance_valid(letter):
				letter.queue_free()


# --- waking ------------------------------------------------------------------------

## The asleep ones that see the hero within `night/notice` wake.
func _wake_seen() -> void:
	var hero := d.ctx.hero
	if not is_instance_valid(hero):
		return
	var reach := tuned(&"night/notice")
	for enemy: Node3D in _asleep.keys():
		if not is_instance_valid(enemy) or _dead(enemy):
			continue
		if Flat.distance(enemy.global_position, hero.global_position) > reach:
			continue
		if enemy.has_method(&"has_clear_line") and not bool(enemy.call(&"has_clear_line", hero.global_position)):
			continue
		_wake(enemy)


## One falls: the asleep within `night/alarm` of it wake.
func _on_enemy_died(_hit: HitInfo, fallen: Node3D) -> void:
	if stopped or not is_instance_valid(fallen):
		return
	var reach := tuned(&"night/alarm")
	for enemy: Node3D in _asleep.keys():
		if is_instance_valid(enemy) and enemy != fallen and Flat.distance(enemy.global_position, fallen.global_position) <= reach:
			_wake(enemy)


## Its target the hero; a clerk's squad with him.
func _wake(enemy: Node3D) -> void:
	var group: Array[Node3D] = [enemy]
	var squad: Variant = enemy.get(&"squad")
	if squad is Object and is_instance_valid(squad) and (squad as Object).get(&"members") is Array:
		for member: Variant in (squad as Object).get(&"members"):
			if member is Node3D and is_instance_valid(member) and not group.has(member):
				group.append(member)
	for one in group:
		if not _asleep.has(one):
			continue
		_asleep.erase(one)
		one.set(&"target", d.ctx.hero)


func _dead(enemy: Node3D) -> bool:
	var health := enemy.get_node_or_null(^"Health") as Health
	return health == null or health.is_dead()


func _log(fields: Dictionary) -> void:
	fields["easter"] = String(part.get(&"id")) if part != null else ""
	fields["level"] = d.run.level if d != null and d.run != null else 0
	Events.easter_logged.emit(fields)

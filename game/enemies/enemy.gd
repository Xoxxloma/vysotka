## Base of every enemy: body layers, Health + Hurtbox children, spawn mark,
## target and route following, separation, knockback, hit flash and the global Events.
## It also owns what the player can do to any enemy: stun, enrage, being held,
## thrown and falling down the lift shaft.
##
## Wave spawner contract:
##     enemy.setup(player, arena.nav)   # before add_child
##     enemy.make_elite()               # optional, before add_child
##     parent.add_child(enemy)
##     enemy.spawn_in(seconds)          # optional: floor mark, inactive and invulnerable
##
## Subclasses set `role` in _init(), steer by setting `move_velocity` in _tick()
## (walk_to() / stop()), list their Tuning keys in _tuning(), react to hits in
## _on_hit_taken(), drop an attack in _interrupt() and change what death does in
## _die(). A subclass that overrides _ready() or _physics_process() must call super.
class_name Enemy
extends CharacterBody3D

const GROUP := &"enemies"
const FLASH_SEC := 0.08
## Height of sight rays and attack queries: the middle of a standing actor.
const EYE_HEIGHT := 1.0
## How often the route is looked for again when the goal is near. A search on a
## whole floor costs milliseconds and grows with the length of the route, so far
## from the goal it is repeated less often: REPATH_SEC_PER_METRE for every metre
## of straight distance, never above REPATH_SEC_MAX.
const REPATH_SEC := 0.3
const REPATH_SEC_PER_METRE := 0.03
const REPATH_SEC_MAX := 2.0
## The route is looked at again early when the goal moved further than this.
const REPATH_DISTANCE := 1.0
## All enemies together search this many metres of route (straight, from the
## enemy to its goal) in one physics tick; the first search of a tick is always
## allowed. Whoever did not get a turn keeps its old route and asks again next
## tick, so a wave that appears at once gets its routes over several ticks.
const SEARCH_METRES_PER_TICK := 40.0
## An enemy that stands in the way of a route (one that waits or winds up)
## is walked round, not pushed against: the route grid knows
## walls only. Others are looked for this far ahead of the two bodies touching...
const STEER_AHEAD := 1.2
## ...and passed with this much room to spare.
const STEER_GAP := 0.15
## How much of the step leads away from a body that is being walked round at arm's length.
const STEER_OFF := 0.2
## Less than this share of a full step made in a tick: no headway.
const STEER_HEADWAY := 0.25
## Nobody further ahead than this can be in the way, whatever the two radii are.
const STEER_REACH := 4.0
## Both sides tried this many times and still no way round (somebody stands in
## a gap the body only just fits): the enemy squeezes through. Until it is clear of
## other enemies its body neither stops at them nor shoves them. Never through
## walls or the player.
const STEER_TRIES := 2
## Slower than this, another enemy counts as standing. Faster ones move out of
## the way themselves and are left to separation.
const STEER_SLOW_SPEED := 1.0
## No headway for this long on the side chosen (a wall is there): try the other.
## Every next try on the same errand lasts twice as long, so a tight spot is not
## left half way round.
const STEER_FLIP_SEC := 0.5
const WAYPOINT_RADIUS := 0.15
const MAX_ATTACK_TARGETS := 8
## Directions a blast is traced in to find where walls cut it (blast_outline()).
const BLAST_SEGMENTS := 96
## A traced blast ends this far before the wall, so its drawing stays on the floor.
const BLAST_WALL_GAP := 0.03
## The mark of an enemy about to appear: red, a danger coming.
const SPAWN_MARK_COLOR := Color(Palette.DANGER, 0.5)
const SPAWN_START_SCALE := 0.05
const SPAWN_MARK_MARGIN := 0.25
## Coming in by a way in (enter_from()): how far it walks in, and how high a
## vent is that it drops from.
const ENTRY_WALK := 1.2
const ENTRY_VENT_HEIGHT := 2.0
## Clearance added to the body radius when a wider route grid is requested.
const NAV_MARGIN := 0.05
## Every enemy's body stands on the floor of the room (Player.FLOOR_Y): nothing
## lifts it (a drop from a vent is the look's, not the body's).
const FLOOR_Y := 0.0
## Two bodies with one centre are parted by the physics along their axis: straight
## up (Q-12). One of them is first moved this far across the floor, by its id.
const UNSTACK_STEP := 0.02
## Plan 26 (the night bot's find, A3: seed 6, room 2.8, a shock-worker inside the
## west wall): a body whose middle stands in a wall or a thing of the room is put
## back on its nav's nearest open point - looked at every WALL_CHECK_FRAMES
## physics frames, each enemy on a frame of its own.
const WALL_CHECK_FRAMES := 6
## A body pressed into the walls deeper than this (its own shape this much
## narrower still meets them), two looks running, is put back too.
const WALL_PRESS := 0.06
## Its body this far over a pit (its middle short of it) as its push ends: off the edge first.
const EDGE_WEDGE := 0.15
## The frames of its past kept for a put-back's line (half a second).
const WALL_HISTORY := 30
## Plan 26 (the lead): the guard's least way out - its steps, how far, the ways
## round, the gap past the touch (Enemy._free_near).
const RESCUE_STEP := 0.02
const RESCUE_REACH := 0.6
const RESCUE_WAYS := 16
const RESCUE_GAP := 0.02
const RESCUE_LIFT := 0.05
## QA's seed 102 (f4cc007, the roof's 3.1): a loader put out 0.1 m stood back on
## its spot 0.2 s later, pressed again - 10 times in 3 s. Pressed again within
## RESCUE_AGAIN_FRAMES and RESCUE_AGAIN_NEAR of its last put-back: the nav's cell
## (the way off its spot), not the least way.
const RESCUE_AGAIN_FRAMES := 60
const RESCUE_AGAIN_NEAR := 0.3
const UNSTACK_DISTANCE := 0.005
## A spread round a way in that enter_from() keeps (across the way, not into the wall).
const ENTRY_SPREAD_MAX := 1.5
## Plan 26: a body coming in by a way clears the wall by this at least.
const ENTRY_CLEAR := 0.05
const BODY_MASK := Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY | Layers.RAIL
## Rules §8ял.1 (sight_spot): the points round the hero tried on each ring, how
## often they are looked for again, how many of the nearest are measured by
## their routes, how far inside the room's walls they keep.
const SIGHT_ANGLES := 24
const SIGHT_EVERY := 0.5
const SIGHT_ROUTES := 4
const SIGHT_ROOM_MARGIN := 0.6
## HitInfo.tag of the hit that kills an enemy fallen down the lift shaft.
const SHAFT_TAG := &"shaft"
## The tag of the blow of a wall an enemy was knocked into (rules §2.15).
const WALL_TAG := &"wall"
## Kinds of the player's blows: a wall slam they cause is the player's damage too.
const PLAYER_KINDS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]
## The room is found by this group (Arena.GROUP) to ask it where the shaft is.
const ARENA_GROUP := &"arena"
## How far in front of the holder a held enemy hangs.
const HOLD_DISTANCE := 1.1
## A thrown enemy strikes those whose body comes this close to its own.
const THROW_HIT_MARGIN := 0.25
## An elite has no colour of its own (rules §7, D-043; gold is ours (the allies', art bible §2, from 4 December), the elite more red):
## its glow brighter, its spot larger - more red, more danger.
## Said in red above a brute the grab cannot take: a danger, in the interface's red.
const REFUSAL_TEXT := &"WORD_REFUSAL"
const REFUSAL_SEC := 0.8
## The kind of the caption of an elite: ShotCaption writes it in the danger's red.
const CAPTION_ELITE := &"elite"
## Keys every enemy uses. The only place their defaults live.
const BASE_TUNING: Dictionary[StringName, float] = {
	&"enemy/knockback_friction": 30.0,
	&"enemy/separation_radius": 1.3,
	&"enemy/separation_speed": 3.0,
	## A glitch of the drum enrages every enemy: walking speed and pauses after attacks.
	&"glitch/enrage_speed": 1.5,
	&"glitch/enrage_recovery": 0.6,
	&"throw/damage": 25.0,
	&"throw/distance": 6.0,
	&"throw/speed": 18.0,
	&"throw/hit_knockback": 8.0,
	&"throw/knockdown": 1.0,
	## Task 2, A2.1 (rules §2.10): every enemy a thrown one flies into lies this long.
	&"throw/hit_knockdown": 1.0,
	## Knocked back at least this fast, an enemy goes over the edge of the shaft.
	&"shaft/min_speed": 6.0,
	## Knocked into a wall or an obstacle at least this fast (times the enemy's
	## knockback scale: 1.5 m/s for the brute), an enemy takes the wall's blow and
	## is stunned, once a push (rules §2.15).
	&"enemy/wall_slam_speed": 6.0,
	&"enemy/wall_slam_damage": 15.0,
	&"enemy/wall_slam_stun": 0.6,
	## 1: on the Bottom the blows of the brute (and later the kamikaze's blast and the
	## thrower's fire) hurt and push enemies as they do the player (rules §7.4).
	&"enemy/friendly_fire": 1.0,
	&"elite/hp_scale": 2.0,
	## Rules §7 (D-043, task 6): an elite is 1.2 times as big and hits 1.3 times as hard.
	&"elite/size_scale": 1.2,
	&"elite/damage_scale": 1.3,
}

## Mesh that flashes white when the enemy takes damage. Optional.
@export var flash_mesh: GeometryInstance3D
## Node that turns towards `facing` and rises from the floor on spawn. Optional.
@export var visual: Node3D
## Radius of the body capsule: sizes the spawn mark and picks the route grid.
@export var body_radius: float = 0.4
## Shown on the death screen as the killer's name.
@export var display_name: String = ""

## What kind of enemy this is: &"creep", &"brute" (later &"support"). Loot and the
## run log read it. Set by the subclass in _init().
var role: StringName = &""
## Rules §8як.18: an aura's touch lasts this long (a healer touches every tick).
const AURA_HOLD := 0.15
## Set by make_elite() before the enemy enters the tree.
var is_elite: bool = false
## What guards it (rules §8в.13-14, add_guard): the brute's armour, an elite's shield.
var guards: Array[Node] = []
## Set by give_shield() before the enemy enters the tree.
var _shield_due: bool = false

## Velocity the AI wants this tick (XZ only). Separation and knockback are added on top.
var move_velocity: Vector3 = Vector3.ZERO
## Multiplier of every incoming knockback.
var knockback_scale: float = 1.0
## False while the enemy must stay exactly where it is (attack states).
var separation_enabled: bool = true
var target: Node3D
## Route grid for this body's radius.
var nav: RoomNav
## The room's grid as it was passed to setup(): the bounds its telegraphs are cut to.
var room_nav: RoomNav
## Flat unit vector the enemy looks along.
var facing: Vector3 = Vector3.FORWARD
var health: Health
var hurtbox: Hurtbox

var _knockback: Vector3 = Vector3.ZERO
## Plan 26, A3: the frames to the next look at the walls; the times put back (tests, the log).
var _wall_check: int = -1
var wall_rescues: int = 0
var _pressed_looks: int = 0
var _press_probe: Shape3D
## Plan 26, A3 (the critic on 0890207): it has stood on free floor - one the
## game set in a thing of its own (the Host on his stage) is never put back.
var _seen_free: bool = false
## Plan 26 (QA's trace of seed 204): one that never moves - the fused, grown into
## its machine (§8т.2) - takes no step of its own: no unstacking, no move_and_slide
## (whose push out of a body pressed into it moved it 1.17 m in a run, its speed
## nil); the body pressed in goes out by its own move. Out of the wall guard too.
var rooted: bool = false
## Where and when (physics frame) the guard last put it back (RESCUE_AGAIN_*).
var _rescued_from: Vector2 = Vector2.INF
var _rescued_frame: int = -1000000
var _told_set_in: bool = false
## Its last WALL_HISTORY frames: [x, z, push, thrown, held, stunned, spawning, neighbours' press].
var _wall_history: Array[PackedFloat32Array] = []
var _last_separation: float = 0.0
var _flash_left: float = 0.0
var _flash_material: StandardMaterial3D
static var _flash_shared: StandardMaterial3D
var _normal_material: Material
var _spawn_left: float = 0.0
var _spawn_total: float = 0.0
var _spawn_mark: MeshInstance3D
var _entering: bool = false
var _entry_velocity: Vector3 = Vector3.ZERO
var _entry_drop: float = 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _path_goal: Vector3 = Vector3.INF
var _repath_left: float = 0.0
var _stun_left: float = 0.0
var _enrage_left: float = 0.0
## Rules §8як.18: in a healer's aura this long more - each healer's tick that
## covers it sets it again (AURA_HOLD): one aura or two the same (a time, no count).
var _aura_left: float = 0.0
## Rules §8як.18 (the critic, the lead): frozen this long more - its healer's aura
## popped (freeze): no step, no blow; not a stun (its look holds its pose).
var _freeze_left: float = 0.0
## Rules §8ям.6 (task 31.11b): walking off a floor that is going (walk_off) - its
## goal (INF: none) and its speed.
var _walk_off_goal: Vector3 = Vector3.INF
var _walk_off_speed: float = 0.0
## «Конспект» (rules §8л.13): seconds left of the slow and how fast it walks then.
var _slow_left: float = 0.0
## Rules §8ям.9 (task 31.14): the floor's say over its walk (the flood's water
## `decree/flood_slow`), set by a decree every tick, 1 as it ends.
var floor_pace: float = 1.0
var _slow_scale: float = 1.0
## Who holds this enemy in the air (the player's Grab); null when nobody does.
var _holder: Node3D
var _thrown: bool = false
var _throw_direction: Vector3 = Vector3.FORWARD
## Metres of the flight that are left.
var _throw_left: float = 0.0
## Instance ids of the enemies this flight has already struck.
var _throw_struck: Dictionary[int, bool] = {}
var _thrower: Node
## The kind and the source of the player's last hit: what a fall down the shaft is blamed on.
var _last_kind: StringName = HitInfo.KIND_MELEE
var _last_source: Node
var _fallen: bool = false
## The flight being flown broke a cover: it ends on it with the bonus (rules §2а.3).
var _through_cover: bool = false
## The push being taken has already slammed the enemy into a wall: one slam a push.
## Rules §8яа.8а: the last push the hero's strong strike's (is_knocked).
var _strike_push: bool = false
var _slam_spent: bool = false
## The kind and the source of the hit that pushed the enemy last: its wall slam is theirs.
var _push_kind: StringName = HitInfo.KIND_AREA
var _push_source: Node
var _arena: Node
var _visual_scale: float = 1.0
## Task 14 (rules §8ж.4): the whole body is this many times its scene's - the
## model, the capsules of the body and of the hurtbox, body_radius and the
## route grid (and the zones of the brute's blows). Set entering the tree, by
## _grown_scale(); health and damage never follow it.
var body_size: float = 1.0
var _refusal: Label3D
var _refusal_left: float = 0.0

## Which side a standing enemy is being passed on: -1 left, 1 right, 0 nobody is in the way.
var _steer_side: float = 0.0
var _steer_blocked: float = 0.0
var _steer_patience: float = STEER_FLIP_SEC
## Where the body was a tick ago: a body pressed into a wall keeps its velocity
## and goes nowhere, so headway is measured by place.
var _steer_was_at: Vector3 = Vector3.INF
var _steer_flips: int = 0
## True while the body passes through other enemies (see STEER_TRIES).
var _squeezing: bool = false
## Rules §8ял.1: seconds it has gone without the line its attack needs; true
## once that passed ai/no_sight_sec, till its next attack begins (end_press);
## the point it sees the hero from (INF: none) and when it looks again.
var _blind_for: float = 0.0
var _pressing: bool = false
var _sight_at: Vector3 = Vector3.INF
var _sight_in: float = 0.0

static var _search_tick: int = -1
static var _search_metres: float = 0.0

func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = Layers.ENEMY_BODY
	collision_mask = BODY_MASK
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	for key: StringName in BASE_TUNING:
		tune(key)
	for key: StringName in _tuning():
		tune(key)
	_grow(_grown_scale())

	var health_node := get_node_or_null(^"Health")
	var hurtbox_node := get_node_or_null(^"Hurtbox")
	if health_node is not Health or hurtbox_node is not Hurtbox:
		push_error("Enemy %s needs child nodes Health (Health) and Hurtbox (Hurtbox)" % get_path())
		set_physics_process(false)
		return
	health = health_node
	hurtbox = hurtbox_node
	hurtbox.health = health
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	var hp := _max_hp()
	if hp > 0.0:
		health.max_hp = hp
		health.reset()
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	# The polish tail (§7): one white for all, kept - a wave's last took its shader with it.
	if _flash_shared == null:
		_flash_shared = StandardMaterial3D.new()
		_flash_shared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material = _flash_shared
	if flash_mesh != null:
		_normal_material = flash_mesh.material_override
	if is_elite:
		_apply_elite()
	if _shield_due:
		EliteShield.attach(self)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_remember_frame()
	if _spawn_left > 0.0:
		_spawn_left -= delta
		if _entering and _entry_velocity != Vector3.ZERO:
			velocity = _entry_velocity * WorldTime.of(self)
			_unstack()
			move_and_slide()
			# 31.12e: the walls win as it comes in too - pressed out of a neighbour, never into its wall.
			if _touched_a_body():
				_out_of_world()
			_keep_on_floor()
		if _spawn_left <= 0.0:
			_finish_spawn()
		else:
			_show_spawn_progress()
		return
	_enrage_left = maxf(_enrage_left - delta, 0.0)
	_slow_left = maxf(_slow_left - delta, 0.0)
	_tick_aura(delta)
	_freeze_left = maxf(_freeze_left - delta, 0.0)
	_tick_marks(delta)
	if _holder != null:
		_follow_holder()
		return
	if _thrown:
		_fly(delta / maxf(WorldTime.of(self), 0.0001))  # §8яо.2: thrown by the hero - his deed, x1.
		return
	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - delta, 0.0)
		stop()
	elif _freeze_left > 0.0:
		stop()
	elif _walk_off_goal != Vector3.INF:
		walk_to(_walk_off_goal, _walk_off_speed, delta)
		if move_velocity.length_squared() > 0.0001:
			face(move_velocity)
	else:
		_tick(delta)
	var total := move_velocity * WorldTime.of(self) + _knockback  # §8яо.2: its step the world's, a push the hero's blow (x1)
	if separation_enabled:
		var apart := _separation()
		_last_separation = apart.length()
		total += apart * WorldTime.of(self)
	# The edge of the shaft holds whoever walks; a body knocked back hard goes over it.
	var flung := _knockback.length() >= tune(&"shaft/min_speed")
	if flung:
		collision_mask &= ~Layers.RAIL
	else:
		if collision_mask & Layers.RAIL == 0:
			_off_the_edge()
		collision_mask |= Layers.RAIL
	velocity = Vector3(total.x, 0.0, total.z)
	var pushed := _knockback
	if not rooted:
		_unstack()
		move_and_slide()
		# The walls win (plan 26, the lead; QA's seeds 197, 204, 102): its way out
		# of a neighbour pressed into it is no way into a wall or a thing - out
		# of those alone, after its move, when pressed or pushed.
		if _last_separation > 0.0 or pushed != Vector3.ZERO or _touched_a_body():
			_out_of_world()
	_keep_on_floor()
	_out_of_walls()
	# Flung into a switchboard or a pipe, it is out before it slams the wall (rules §2.17).
	if flung and _env_take():
		return
	if not _slam_spent:
		_check_wall_slam(pushed)
	# Rules §8яб.5 (task 23, game-developer2's): on «Таран-привод»'s wet floor a
	# push slides half as far again (its friction × WetFloor.FRICTION).
	var friction := tune(&"enemy/knockback_friction") * (WetFloor.friction_scale(get_tree(), global_position) if _knockback != Vector3.ZERO else 1.0)
	_knockback = _knockback.move_toward(Vector3.ZERO, friction * delta / maxf(WorldTime.of(self), 0.0001))  # §8яо.2: it fades in his time
	if flung and _over_shaft():
		_fall()
	elif flung and _over_hatch():
		_fall(EnvTarget.TAGS[EnvTarget.KIND_HATCH], EnvTarget.KIND_HATCH)
	elif flung and _over_drop():
		_fall(EnvTarget.TAGS[EnvTarget.KIND_EDGE], EnvTarget.KIND_EDGE)


# --- spawner contract --------------------------------------------------------

## Who to fight and how to get there. Call before add_child().
## `p_nav` null: walk in straight lines. No live target: stand still.
func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	room_nav = p_nav
	nav = p_nav
	if p_nav != null and body_radius + NAV_MARGIN > p_nav.agent_radius:
		nav = p_nav.with_radius(body_radius + NAV_MARGIN)


## Instead of spawn_in() (rules §8, A4): the enemy comes in by the way `entry`
## (Arena.entry_points()): it stands at its `at` and walks ENTRY_WALK along its
## `inward` for `seconds`, no actions and no damage taken, with no mark on the
## floor; from a vent it drops from ENTRY_VENT_HEIGHT.
func enter_from(entry: Dictionary, seconds: float) -> void:
	if health == null or seconds <= 0.0:
		return
	var at: Vector3 = entry.get("at", global_position)
	var inward: Vector3 = entry.get("inward", Vector3.ZERO)
	# Plan 26 (the night bot: a loader pressed 7 cm into the wall as it came in):
	# the way's spot is EntryPoint.DEPTH off the wall - a wider body starts as far
	# in as its own radius and ENTRY_CLEAR.
	var deeper := body_radius + ENTRY_CLEAR - EntryPoint.DEPTH
	if deeper > 0.0 and inward.length_squared() > 0.0001:
		at += Enemy.flat(inward).normalized() * deeper
	# The spread the spawner gave round the way is kept, across the way only (Q-12).
	var spread := flat(global_position) - flat(at)
	var into := flat(inward).normalized()
	spread -= into * spread.dot(into)
	if spread.length() > ENTRY_SPREAD_MAX:
		spread = Vector3.ZERO
	global_position = Vector3(at.x + spread.x, FLOOR_Y, at.z + spread.z)
	_spawn_total = seconds
	_spawn_left = seconds
	health.invulnerable = true
	_entry_velocity = flat(inward).normalized() * (ENTRY_WALK / seconds) if inward.length_squared() > 0.0001 else Vector3.ZERO
	_entry_drop = ENTRY_VENT_HEIGHT if entry.get("kind", &"") == &"vent" else 0.0
	_entering = true
	face(inward)
	_show_spawn_progress()
	Events.enemy_spawning.emit(self, seconds)


## True while it comes in by a way in.
func is_entering() -> bool:
	return _entering


## Call right after add_child(): a mark on the floor, no actions and no damage
## taken for `duration` seconds. Never called: the enemy is active at once.
func spawn_in(duration: float) -> void:
	if health == null or duration <= 0.0:
		return
	_spawn_total = duration
	_spawn_left = duration
	health.invulnerable = true
	Events.enemy_spawning.emit(self, duration)
	var disc := CylinderMesh.new()
	disc.top_radius = body_radius + SPAWN_MARK_MARGIN
	disc.bottom_radius = body_radius + SPAWN_MARK_MARGIN
	disc.height = 0.02
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = SPAWN_MARK_COLOR
	# §8як.11: an enemy coming behind a column - its mark seen through it.
	SeeThrough.show_through(material, SPAWN_MARK_COLOR)
	disc.material = material
	_spawn_mark = MeshInstance3D.new()
	_spawn_mark.name = "SpawnMark"
	_spawn_mark.mesh = disc
	_spawn_mark.position = Vector3(0.0, 0.03, 0.0)
	_spawn_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spawn_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spawn_mark)
	_show_spawn_progress()


## Alive and acting: past its spawn mark.
func is_active() -> bool:
	return _takes_space()


## Call before add_child(): this enemy is an elite. Its hit points are multiplied
## by `elite/hp_scale`, its body glows a brighter red, bigger by `elite/size_scale` and carries a
## glowing augmentation; entering the tree it announces itself (Events.elite_spawned).
func make_elite() -> void:
	is_elite = true


## How many times its scene's the whole body is (body_size): 1, the brute's
## brute/scale (task 14, rules §8ж.4). Read entering the tree, after make_elite().
func _grown_scale() -> float:
	return 1.0


## How many times its scene's an elite's model is: elite/size_scale (D-043) -
## only the model grows; a body grown whole (the brute) has its elite's in it.
func _elite_model_scale() -> float:
	return tune(&"elite/size_scale")


## The body `by` times its scene's: body_radius, the capsules of the body and of
## the hurtbox (their own copies: the scene's shapes are shared), the model, the
## route grid for the new radius (setup() came before, with the scene's).
func _grow(by: float) -> void:
	body_size = by
	if is_equal_approx(by, 1.0):
		return
	body_radius *= by
	for holder: Node in [self, get_node_or_null(^"Hurtbox")]:
		if holder == null:
			continue
		for child in holder.get_children():
			var shape_node := child as CollisionShape3D
			if shape_node == null or shape_node.shape == null:
				continue
			var shape := shape_node.shape.duplicate() as Shape3D
			var capsule := shape as CapsuleShape3D
			var sphere := shape as SphereShape3D
			var cylinder := shape as CylinderShape3D
			var box := shape as BoxShape3D
			if capsule != null:
				capsule.radius *= by
				capsule.height *= by
			elif sphere != null:
				sphere.radius *= by
			elif cylinder != null:
				cylinder.radius *= by
				cylinder.height *= by
			elif box != null:
				box.size *= by
			shape_node.shape = shape
			shape_node.position *= by
	_visual_scale = by
	if visual != null:
		visual.scale = Vector3.ONE * _visual_scale
	if room_nav != null:
		nav = room_nav.with_radius(body_radius + NAV_MARGIN) if body_radius + NAV_MARGIN > room_nav.agent_radius else room_nav


## Call before add_child(): it enters the tree with a shield in front (rules
## §8в.14, the drum's loop: EliteShield; the spawner draws who gets one).
func give_shield() -> void:
	_shield_due = true


## A guard of this enemy (rules §8в.13-14: BruteArmor, EliteShield): asked
## before every hit that is not true damage (its guard_hit(hit) -> bool).
func add_guard(guard: Node) -> void:
	guards.append(guard)
	if health != null:
		health.pre_hit = _guard_hit


## The guard of `script` on this enemy (BruteArmor, EliteShield); null when none.
func guard_of(script: Script) -> Node:
	for guard in guards:
		if is_instance_valid(guard) and guard.get_script() == script:
			return guard
	return null


func _guard_hit(hit: HitInfo) -> bool:
	for guard in guards:
		if is_instance_valid(guard) and not guard.call(&"guard_hit", hit):
			return false
	return true


# --- what the player does to an enemy ------------------------------------------

## For `seconds` the enemy does not move and does not attack; an attack that has
## begun is dropped. A second call keeps the longer time. Nothing happens to an
## enemy that is held, thrown or under its spawn mark.
func stun(seconds: float) -> void:
	if seconds <= 0.0 or health == null or health.is_dead():
		return
	if _holder != null or _thrown or _spawn_left > 0.0:
		return
	_stun_left = maxf(_stun_left, seconds)
	_interrupt()
	stop()


func is_stunned() -> bool:
	return _stun_left > 0.0


## Rules §8ям.6 (task 31.11b, QA's seed 30601: a creep standing mid-section of
## «Капремонт» was nudged 1.99 m in the 3 s and fell with it): it walks to `goal`
## at `speed` m/s by its nav, round what the nav keeps it off; its own mind waits
## as in a stun - its target kept, no attack begun - till walk_off_end(). A stun,
## a freeze, a hold or a throw on the way stop it as ever.
func walk_off(goal: Vector3, speed: float) -> void:
	_walk_off_goal = goal
	_walk_off_speed = speed


## Its walk off over: its own mind again, from a standstill.
func walk_off_end() -> void:
	if _walk_off_goal == Vector3.INF:
		return
	_walk_off_goal = Vector3.INF
	stop()


func is_walking_off() -> bool:
	return _walk_off_goal != Vector3.INF


## For `seconds` the enemy walks `glitch/enrage_speed` times faster and rests
## `glitch/enrage_recovery` of the usual time after an attack. A second call keeps
## the longer time.
func enrage(seconds: float) -> void:
	if seconds > 0.0:
		_enrage_left = maxf(_enrage_left, seconds)


func is_enraged() -> bool:
	return _enrage_left > 0.0


## For `seconds` the enemy walks `scale` as fast (rules §8л.13, «Конспект»).
## A second call keeps the longer time and the slower walk.
func slow(seconds: float, scale: float) -> void:
	if seconds <= 0.0 or health == null or health.is_dead():
		return
	_slow_scale = clampf(scale, 0.0, 1.0) if _slow_left <= 0.0 else minf(_slow_scale, clampf(scale, 0.0, 1.0))
	_slow_left = maxf(_slow_left, seconds)


func is_slowed() -> bool:
	return _slow_left > 0.0


## Multiplier of the walking speed: more than 1 while enraged or raged in a
## healer's aura (§8як.18: ×(1 + support/aura_rage)), less while slowed.
func pace() -> float:
	var enraged := tune(&"glitch/enrage_speed") if is_enraged() else 1.0
	var raged := 1.0 + aura_rage() if in_aura() else 1.0
	return enraged * raged * (_slow_scale if is_slowed() else 1.0) * floor_pace


## Multiplier of the pause after an attack: less than 1 while enraged, and in a
## healer's aura (§8як.18: its attacks ×(1 + support/aura_rage) as often - the
## pauses between them, never a windup: the telegraphs read as ever).
func rest_scale() -> float:
	var enraged := tune(&"glitch/enrage_recovery") if is_enraged() else 1.0
	return enraged / (1.0 + aura_rage() if in_aura() else 1.0)


# --- a healer's aura (rules §8як.18) -------------------------------------------

## A healer's aura covers it now (Support, each of its ticks): AURA_HOLD more.
func touch_aura() -> void:
	if health != null and not health.is_dead():
		_aura_left = AURA_HOLD


## True while a healer's aura covers it: healed, raged.
func in_aura() -> bool:
	return _aura_left > 0.0


## Its rage off at once (its healer died: the aura popped).
func clear_aura() -> void:
	_aura_left = 0.0


## Its healer's aura popped (§8як.18, the critic, the lead): it stands as it is
## for `seconds` - its pose held (CharacterVisual), a flinch away along `away` -
## no step, no blow; an attack begun dropped. Not a stun: never knocked down.
## Nothing happens to one held, thrown or under its spawn mark.
func freeze(seconds: float, away: Vector3) -> void:
	if seconds <= 0.0 or health == null or health.is_dead():
		return
	if _holder != null or _thrown or _spawn_left > 0.0:
		return
	_freeze_left = maxf(_freeze_left, seconds)
	_interrupt()
	stop()
	var look := SkinShell.look_of(self) as CharacterVisual
	if look != null:
		look.flinch(away)


func is_frozen() -> bool:
	return _freeze_left > 0.0


## The rage of an aura: support/aura_rage (+25 %).
static func aura_rage() -> float:
	return Tuning.f(&"support/aura_rage", Support.TUNING[&"support/aura_rage"])


## In an aura: its health back support/aura_heal of its most a second (never
## the armour: Health.heal).
func _tick_aura(delta: float) -> void:
	if _aura_left <= 0.0:
		return
	_aura_left = maxf(_aura_left - delta, 0.0)
	if health != null and not health.is_dead():
		health.heal(health.max_hp * Tuning.f(&"support/aura_heal", Support.TUNING[&"support/aura_heal"]) * delta)


## True when the player's grab can take this enemy now.
func can_be_grabbed() -> bool:
	return _takes_space() and _holder == null and not _thrown


## The enemy hangs in front of `holder` (along its -Z) until release() or
## throw_along(). It does not act, is not pushed and is not stunned; hits still
## damage it. A holder with attacker() names who is blamed for the throw.
func grab(holder: Node3D) -> void:
	if holder == null or not can_be_grabbed():
		return
	_holder = holder
	_stun_left = 0.0
	_knockback = Vector3.ZERO
	_interrupt()
	stop()
	collision_layer = 0
	collision_mask = 0
	_follow_holder()


## Let go: the enemy stands where it is and acts at once.
func release() -> void:
	if _holder == null:
		return
	_holder = null
	_restore_body()


## The enemy flies along `direction` for `throw/distance` at `throw/speed`, or
## to a wall. It passes through other enemies and strikes each once; one that
## stops_thrown() ends the flight. Over the lift shaft it falls. At the end it
## takes `throw/damage` and lies stunned for `throw/knockdown`.
func throw_along(direction: Vector3) -> void:
	if health == null or health.is_dead() or _spawn_left > 0.0:
		return
	var along := flat(direction)
	_thrower = target
	if is_instance_valid(_holder) and _holder.has_method(&"attacker"):
		_thrower = _holder.call(&"attacker")
	_holder = null
	_thrown = true
	_throw_direction = along.normalized() if along.length_squared() > 0.0001 else facing
	_throw_left = tune(&"throw/distance")
	_throw_struck.clear()
	_last_kind = HitInfo.KIND_THROW
	_last_source = _thrower
	_stun_left = 0.0
	_knockback = Vector3.ZERO
	_interrupt()
	stop()
	# In the air nothing but a wall stops it.
	collision_layer = 0
	collision_mask = Layers.WORLD
	face(_throw_direction)


func is_held() -> bool:
	return _holder != null


func is_thrown() -> bool:
	return _thrown


## A thrown enemy that flies into this one stops at it.
func stops_thrown() -> bool:
	return false


## The grab was refused: says so above the head for a moment.
func refuse_grab() -> void:
	if _refusal == null:
		_refusal = Label3D.new()
		_refusal.name = "Refusal"
		_refusal.text = Strings.of(REFUSAL_TEXT)
		_refusal.font_size = 64
		_refusal.outline_size = 16
		_refusal.pixel_size = 0.008
		_refusal.modulate = Palette.DANGER
		_refusal.outline_modulate = Color.BLACK
		_refusal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_refusal.no_depth_test = true
		_refusal.position = Vector3(0.0, 3.0, 0.0)
		_refusal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_refusal)
	_refusal.visible = true
	_refusal_left = REFUSAL_SEC


# --- shared behaviour --------------------------------------------------------

## Adds a push in m/s (flattened to XZ, scaled by the enemy's knockback scale)
## that fades with `enemy/knockback_friction`. A held or thrown enemy is not pushed.
## A new push may slam the enemy into a wall again (rules §2.15).
func apply_knockback(impulse: Vector3) -> void:
	_push(impulse, _knockback_scale())
	# §8яа.8а: a push of no strike is no «отброшен».
	_strike_push = false


## A push in m/s scaled by `scale` (apply_knockback; the strong strike's own, §8в.1).
func _push(impulse: Vector3, scale: float) -> void:
	if _holder != null or _thrown:
		return
	var push := Vector3(impulse.x, 0.0, impulse.z) * scale
	if push.length_squared() < 0.0001:
		return
	_knockback += push
	_slam_spent = false


func knockback_velocity() -> Vector3:
	return _knockback


## Rules §8яа.8 with the critic's §8яа.8а (task 22): «отброшен» - flying from
## the hero's strong strike (its hit Strike.TAG) faster than a wall's blow takes
## (`enemy/wall_slam_speed` 6 m/s times its push scale, §2.15); a series' blow,
## a shove, a blast - no. The fused's x2, the press's hold, the Brigade's stun.
func is_knocked() -> bool:
	return _strike_push and not _thrown and _knockback.length() >= tune(&"enemy/wall_slam_speed") * _knockback_scale()


## §8яа.8: the enemy knocked (is_knocked) into `target` - within its body's and
## `reach` of it and flying at it; null none.
static func knocked_into(target: Node3D, target_radius: float, reach: float) -> Enemy:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return null
	var here := flat(target.global_position)
	for node in target.get_tree().get_nodes_in_group(GROUP):
		var other := node as Enemy
		if other == null or other == target or not other.is_knocked():
			continue
		var to_it := here - flat(other.global_position)
		if to_it.length() <= target_radius + other.body_radius + reach and other.knockback_velocity().dot(to_it) > 0.0:
			return other
	return null


## Who sent the enemy flying with the last push that had a knockback (task 8,
## «Чапаев»: the hero's pushes only); null when nobody did.
func pushed_by() -> Node:
	return _push_source if is_instance_valid(_push_source) else null


## Rules §8яб.2 (task 23, game-developer2's «Синтез»): drawn at `velocity`
## (m/s, flat) this tick - its push set to it, not added and not scaled (the
## drawing's own strength is the caller's); no wall's blow of a pull. A held or
## thrown enemy is not drawn.
func pull(velocity: Vector3) -> void:
	if _holder != null or _thrown:
		return
	_knockback = Vector3(velocity.x, 0.0, velocity.z)
	_slam_spent = true
	# A pull is no strike's push (game-developer's is_knocked: none of its blows).
	_strike_push = false


func clear_knockback() -> void:
	_knockback = Vector3.ZERO


## Reads one of this enemy's Tuning keys. An unknown key is a script error.
func tune(key: StringName) -> float:
	var own := _tuning()
	var value := Tuning.f(key, own[key]) if own.has(key) else Tuning.f(key, BASE_TUNING[key])
	# Rules §7 (task 6): an elite hits elite/damage_scale times as hard - every
	# damage of its own role's (creep/damage, brute/piston_damage, shooter/rivet_damage ...).
	if is_elite and role != &"" and String(key).begins_with(String(role) + "/") and String(key).contains("damage"):
		value *= Tuning.f(&"elite/damage_scale", BASE_TUNING[&"elite/damage_scale"])
	return value


## How much harder `source` hits: elite/damage_scale for an elite enemy, else 1
## (for what an enemy leaves behind: the shooter's bottle and its fire).
static func damage_scale_of(source: Node) -> float:
	var enemy := source as Enemy
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_elite:
		return 1.0
	return Tuning.f(&"elite/damage_scale", BASE_TUNING[&"elite/damage_scale"])


## Rules §8яз (the night bot's seed 50: the inspector kept 8-10 m from the hero
## 60 s): true when no other live enemy is in the room but supports (the healer,
## the inspector - no company: they never keep one another running) and
## phantoms; one under its spawn mark counts (it is coming). The last one keeps
## no distance: the healer's rule of §7 for every ranged role (the healer, the
## inspector, the shooter, the welder, the fixer) - it stands facing the hero and
## attacks as ever.
func is_last_in_room() -> bool:
	if not is_inside_tree():
		return false
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy or node is Support or Phantom.is_phantom(node):
			continue
		var other: Enemy = node
		if other.health != null and not other.health.is_dead() and not other.is_queued_for_deletion():
			return false
	return true


## True while the target exists and is not dead.
func has_live_target() -> bool:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return false
	var node := target.get_node_or_null(^"Health")
	if node is Health:
		var target_health: Health = node
		return not target_health.is_dead()
	return true


func distance_to_target() -> float:
	return flat_distance(global_position, target.global_position)


## Flat unit vector towards the target; `facing` when they share a position.
func direction_to_target() -> Vector3:
	var offset := flat(target.global_position) - flat(global_position)
	if offset.length_squared() < 0.0001:
		return facing
	return offset.normalized()


## Walks towards `goal` at `speed` along the room's route (a straight line
## without nav). The route is looked for again from time to time (see
## REPATH_SEC) and when the goal moved; a goal that moved but can still be
## walked to from the last turn of the route only changes the route's end.
func walk_to(goal: Vector3, speed: float, delta: float) -> void:
	var here := flat(global_position)
	var flat_goal := flat(goal)
	_repath_left -= delta
	var due := _repath_left <= 0.0
	var goal_moved := _path_goal.distance_to(flat_goal) > REPATH_DISTANCE
	if nav == null:
		if due or goal_moved:
			_set_route(PackedVector3Array([flat_goal]), here, flat_goal)
	elif goal_moved and not due and _lead_route_to(here, flat_goal):
		pass
	elif (due or goal_moved) and _take_search(here.distance_to(flat_goal)):
		_set_route(nav.find_path(here, flat_goal), here, flat_goal)
	var reach := maxf(WAYPOINT_RADIUS, speed * delta)
	while _path_index < _path.size() and here.distance_to(flat(_path[_path_index])) <= reach:
		_path_index += 1
	if _path_index >= _path.size():
		move_velocity = Vector3.ZERO
		return
	var along := (flat(_path[_path_index]) - here).normalized()
	move_velocity = _steered(along, speed, delta) * speed


func stop() -> void:
	move_velocity = Vector3.ZERO


## `along` (flat, unit: where the route leads), turned aside while an enemy
## that stands still is in the way: the body heads for a point beside it and
## goes back to the route once it is past.
func _steered(along: Vector3, speed: float, delta: float) -> Vector3:
	var here := flat(global_position)
	var moved := here.distance_to(_steer_was_at)
	_steer_was_at = here
	var right := Vector3(-along.z, 0.0, along.x)
	var blocker_to := Vector3.ZERO
	var blocker_room := 0.0
	var blocker_ahead := INF
	var inside_somebody := false
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		var to := other.global_position - global_position
		to.y = 0.0
		if _squeezing:
			if to.length() < body_radius + other.body_radius + STEER_GAP and other._blocks():
				inside_somebody = true
			continue
		var ahead := to.dot(along)
		# Most of the floor is far away or behind: dropped before anything else is asked.
		if ahead <= 0.0 or ahead >= blocker_ahead or ahead > STEER_REACH:
			continue
		var room := body_radius + other.body_radius + STEER_GAP
		if ahead > room + STEER_AHEAD or absf(to.dot(right)) >= room:
			continue
		if not other._blocks():
			continue
		if flat(other.velocity).length() > STEER_SLOW_SPEED:
			continue
		blocker_to = to
		blocker_room = room
		blocker_ahead = ahead
	if _squeezing:
		if not inside_somebody:
			_squeezing = false
			collision_layer |= Layers.ENEMY_BODY
			collision_mask |= Layers.ENEMY_BODY
			_repath_left = 0.0
		return along
	if blocker_ahead == INF:
		if _steer_side != 0.0:
			# Off the route by a body or two: look at it again.
			_steer_side = 0.0
			_repath_left = 0.0
		_steer_blocked = 0.0
		_steer_patience = STEER_FLIP_SEC
		_steer_flips = 0
		return along
	if _steer_side == 0.0:
		var aside := blocker_to.dot(right)
		if absf(aside) > 0.05:
			_steer_side = -signf(aside)
		else:
			# Head-on: a side that is the same every time for this enemy.
			_steer_side = 1.0 if get_instance_id() % 2 == 0 else -1.0
	if _path_index < _path.size() and flat(_path[_path_index]).distance_to(here + blocker_to) < blocker_room:
		# The next turn of the route is where the other one stands: it cannot be
		# reached. The route is looked at again as often as near a goal, and
		# from the other side of that body it no longer has this turn.
		_repath_left = minf(_repath_left, REPATH_SEC)
	if moved < speed * delta * STEER_HEADWAY:
		_steer_blocked += delta
		if _steer_blocked >= _steer_patience:
			_steer_blocked = 0.0
			_steer_patience *= 2.0
			_steer_side = -_steer_side
			_steer_flips += 1
			if _steer_flips >= STEER_TRIES:
				_squeezing = true
				collision_layer &= ~Layers.ENEMY_BODY
				collision_mask &= ~Layers.ENEMY_BODY
				_steer_side = 0.0
				_steer_flips = 0
				_steer_patience = STEER_FLIP_SEC
				return along
	else:
		_steer_blocked = 0.0
	var distance := blocker_to.length()
	if distance < blocker_room and distance > 0.001:
		# Too close to aim beside it: round it, along its side and a little off it.
		var towards := blocker_to / distance
		var round := Vector3(-towards.z, 0.0, towards.x)
		if round.dot(right) * _steer_side < 0.0:
			round = -round
		return (round - towards * STEER_OFF).normalized()
	var beside := blocker_to + right * (_steer_side * blocker_room)
	if beside.length_squared() < 0.0001:
		return along
	return beside.normalized()


func _set_route(route: PackedVector3Array, here: Vector3, goal: Vector3) -> void:
	_path = route
	_path_index = 0
	_path_goal = goal
	_repath_left = clampf(here.distance_to(goal) * REPATH_SEC_PER_METRE, REPATH_SEC, REPATH_SEC_MAX)


## The goal moved to `goal`. True when no search is needed to follow it: there
## is a straight walk to it from the enemy itself (the route is now that walk),
## or from the last turn of the route in hand (only its end changes).
func _lead_route_to(here: Vector3, goal: Vector3) -> bool:
	var last := _path.size() - 1
	if last < 0 or _path_index > last:
		return false
	if nav.is_walkable_line(here, goal):
		_path = PackedVector3Array([goal])
		_path_index = 0
		_path_goal = goal
		return true
	if _path_index >= last or not nav.is_walkable_line(flat(_path[last - 1]), goal):
		return false
	_path[last] = goal
	_path_goal = goal
	return true


## Asks for a route search over `distance` metres in this physics tick (see
## SEARCH_METRES_PER_TICK). True: go ahead.
static func _take_search(distance: float) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != _search_tick:
		_search_tick = tick
		_search_metres = 0.0
	elif _search_metres + distance > SEARCH_METRES_PER_TICK:
		return false
	_search_metres += distance
	return true


func face(direction: Vector3) -> void:
	var flat_direction := flat(direction)
	if flat_direction.length_squared() < 0.0001:
		return
	facing = flat_direction.normalized()
	if visual != null:
		visual.rotation.y = atan2(-facing.x, -facing.z)


## True when no `world` body is between this enemy and `point` at eye height.
func has_clear_line(point: Vector3) -> bool:
	return _world_hit(global_position, point).is_empty()


## Rules §8ял.1 (the author after task 30: «я встал за станок, и оба просто
## стояли, ждали, пока я выйду; они должны быть агрессивнее»): an enemy whose
## attack needs a clear line to the hero (the shooter, the welder, the
## inspector) never waits behind a cover. Its clock: `counts` while its attack
## wants the line now (not its turn's wait behind a cover while another's
## attack goes on), `sees` it has one. Without one for ai/no_sight_sec it
## presses - to the nearest point it sees him from in its band (sight_spot),
## else round the cover at him - till its next attack begins (end_press).
## True while it presses.
func press_for_sight(sees: bool, counts: bool, delta: float) -> bool:
	if sees or not counts:
		_blind_for = 0.0
	else:
		_blind_for += delta
		if _blind_for >= AttackTokens.tune(&"ai/no_sight_sec"):
			_pressing = true
	return _pressing


## True while it presses for a line to the hero (§8ял.1).
func is_pressing() -> bool:
	return _pressing


## Its attack began (or was cut): it presses no more, its clock anew.
func end_press() -> void:
	_pressing = false
	_blind_for = 0.0
	_sight_at = Vector3.INF
	_sight_in = 0.0


## §8ял.1: the point it sees the hero from - `near` to `far` from him (rings of
## SIGHT_ANGLES round him, from its own bearing), open floor inside the room,
## `sees_from` (a point -> bool) true there; of those the one its route reaches
## first (the SIGHT_ROUTES nearest in a straight line measured by their routes).
## Kept while it still sees him from it, looked for again every SIGHT_EVERY.
## Vector3.INF when there is none: it goes round the cover at him.
func sight_spot(near: float, far: float, sees_from: Callable, delta: float) -> Vector3:
	_sight_in -= delta
	if _sight_in > 0.0 and (_sight_at == Vector3.INF or bool(sees_from.call(_sight_at))):
		return _sight_at
	_sight_in = SIGHT_EVERY
	_sight_at = _find_sight(near, far, sees_from)
	return _sight_at


func _find_sight(near: float, far: float, sees_from: Callable) -> Vector3:
	if not has_live_target():
		return Vector3.INF
	var hero := flat(target.global_position)
	var here := flat(global_position)
	var bearing := here - hero
	bearing = bearing.normalized() if bearing.length_squared() > 0.0001 else Vector3.BACK
	var room := room_nav.bounds().grow(-SIGHT_ROOM_MARGIN) if room_nav != null else Rect2()
	var found: Array = []
	for radius: float in [near, (near + far) * 0.5, far]:
		for step in SIGHT_ANGLES:
			var spot := hero + bearing.rotated(Vector3.UP, TAU * float(step) / SIGHT_ANGLES) * radius
			if room.has_area() and not room.has_point(Vector2(spot.x, spot.z)):
				continue
			if nav != null and not nav.is_walkable_line(spot, spot):
				continue
			if not bool(sees_from.call(spot)):
				continue
			found.append([here.distance_to(spot), spot])
	if found.is_empty():
		return Vector3.INF
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	if nav == null:
		return found[0][1]
	var best := Vector3.INF
	var best_length := INF
	for index in mini(found.size(), SIGHT_ROUTES):
		var spot: Vector3 = found[index][1]
		var route := nav.find_path(here, spot)
		if route.is_empty():
			continue
		var length := 0.0
		var at := here
		for point in route:
			length += at.distance_to(flat(point))
			at = flat(point)
		if length < best_length:
			best_length = length
			best = spot
	return best


## Creates this enemy's floor telegraph as its child, cut to the room when the
## room's rectangle is known.
func make_telegraph() -> Telegraph:
	var decal := Telegraph.new()
	decal.name = "Telegraph"
	if room_nav != null and room_nav.has_method(&"bounds"):
		var room: Variant = room_nav.call(&"bounds")
		if room is Rect2:
			decal.clip_rect = room
	add_child(decal)
	return decal


## Player hurtboxes whose centre is within `radius` (flat) of `centre` and is not
## hidden from it by a `world` body: walls and obstacles stop every blow.
func player_hurtboxes_near(centre: Vector3, radius: float) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if radius <= 0.0:
		return out
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(centre.x, EYE_HEIGHT, centre.z))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_ATTACK_TARGETS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var found: Hurtbox = collider
		if out.has(found) or flat_distance(found.global_position, centre) > radius:
			continue
		if _world_hit(centre, found.global_position).is_empty():
			out.append(found)
	return out


## Other enemies an area blow hurts (rules §7.4): alive, past their spawn mark,
## not in flight (one held still takes damage, as from the player), with the
## centre inside `outline` (a polygon on the floor, such as blast_outline() gives,
## walls already cut out of it) and, when `origin` is finite, not hidden from it
## by a `world` body. Empty while `enemy/friendly_fire` is 0.
func enemies_in(outline: PackedVector3Array, origin: Vector3 = Vector3.INF) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if tune(&"enemy/friendly_fire") <= 0.0 or outline.size() < 3:
		return out
	var polygon := PackedVector2Array()
	for point in outline:
		polygon.append(Vector2(point.x, point.z))
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._takes_space() or other._thrown:
			continue
		var at := other.global_position
		if not Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), polygon):
			continue
		if origin.is_finite() and not _world_hit(origin, at).is_empty():
			continue
		out.append(other)
	return out


## What a blast of `radius` at `centre` reaches: the circle, cut where a `world`
## body stands in the way. Points in order around the centre; the shape is seen
## from the centre, not convex. The same rays decide who is hit
## (player_hurtboxes_near()), so drawing this outline shows the real damage zone.
func blast_outline(centre: Vector3, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := flat(centre)
	for i in BLAST_SEGMENTS:
		var angle := TAU * float(i) / BLAST_SEGMENTS
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var reach := radius
		var hit := _world_hit(from, from + direction * radius)
		var hit_point: Variant = hit.get("position")
		if hit_point is Vector3:
			var wall: Vector3 = hit_point
			reach = maxf(flat_distance(wall, from) - BLAST_WALL_GAP, 0.0)
		out.append(from + direction * reach)
	return out


## The first `world` body on the straight line between two points at eye height;
## empty when the line is clear.
func _world_hit(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(from.x, EYE_HEIGHT, from.z), Vector3(to.x, EYE_HEIGHT, to.z), Layers.WORLD
	)
	return get_world_3d().direct_space_state.intersect_ray(query)


static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- for subclasses ---------------------------------------------------------

## AI step: set `move_velocity` here. Runs every physics tick once the enemy is active.
func _tick(_delta: float) -> void:
	pass


## This script's Tuning keys with their defaults (the only place a default lives).
func _tuning() -> Dictionary[StringName, float]:
	return {}


## Hit points at spawn; 0 keeps the value set in the scene.
func _max_hp() -> float:
	return 0.0


func _knockback_scale() -> float:
	return knockback_scale


## Multiplier of the strong strike's push (rules §8в.1): the enemy's own; the brute's is its knob.
func _strike_knockback_scale() -> float:
	return _knockback_scale()


## Whatever the enemy was doing is dropped: it was stunned, grabbed or thrown.
func _interrupt() -> void:
	pass


## Damage went through. Stagger and similar reactions go here.
func _on_hit_taken(_hit: HitInfo) -> void:
	pass


## What death does. The default removes the enemy with everything it draws.
func _die(_hit: HitInfo) -> void:
	queue_free()


func _end_flash() -> void:
	_flash_left = 0.0
	if flash_mesh != null:
		flash_mesh.material_override = _normal_material


# --- internals --------------------------------------------------------------

func _show_spawn_progress() -> void:
	if visual == null or _spawn_total <= 0.0:
		return
	var done := clampf(1.0 - _spawn_left / _spawn_total, 0.0, 1.0)
	if _entering:
		# Coming in by a door it is whole; from a vent it drops to the floor.
		visual.scale = Vector3.ONE * _visual_scale
		visual.position.y = _entry_drop * (1.0 - done)
		return
	visual.scale = Vector3(1.0, lerpf(SPAWN_START_SCALE, 1.0, done), 1.0) * _visual_scale


## Past its spawn mark and alive.
func _takes_space() -> bool:
	return _spawn_left <= 0.0 and health != null and not health.is_dead()


## On the floor and in the way: neighbours keep their distance from it and walk round it.
func _blocks() -> bool:
	return _takes_space() and _holder == null and not _thrown


func _finish_spawn() -> void:
	_spawn_left = 0.0
	health.invulnerable = false
	# 31.12e (dev3's bot, seed 31: a shock-worker in the small shop's far wall at its
	# vent): one come in by a way stood on the room's floor - pressed in at once is put back.
	_seen_free = _seen_free or _entering
	_entering = false
	_entry_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	if visual != null:
		visual.scale = Vector3.ONE * _visual_scale
		visual.position.y = 0.0
	if _spawn_mark != null:
		_spawn_mark.queue_free()
		_spawn_mark = null


## The hit flash and the refusal label run out whatever the enemy is doing.
func _tick_marks(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_end_flash()
	if _refusal_left > 0.0:
		_refusal_left -= delta
		if _refusal_left <= 0.0 and _refusal != null:
			_refusal.visible = false


## Rules §7 (D-043, task 6): no gold - more red is more danger. The body's red
## glows ELITE_GLOW times as bright (the model wears it as its tint), the bar of
## the augmentation glows red; its spot is a deeper red, bigger (CharacterVisual).
const ELITE_GLOW := 2.5


func _apply_elite() -> void:
	health.set_max_hp(health.max_hp * tune(&"elite/hp_scale"))
	_visual_scale = _elite_model_scale()
	var red := StandardMaterial3D.new()
	var base := _normal_material as BaseMaterial3D
	red.albedo_color = base.albedo_color.lerp(Palette.DANGER, 0.5) if base != null else Palette.DANGER
	red.roughness = 0.5
	red.emission_enabled = true
	red.emission = Palette.DANGER
	red.emission_energy_multiplier = ELITE_GLOW
	_normal_material = red
	if flash_mesh != null:
		flash_mesh.material_override = red
	if visual != null:
		visual.scale = Vector3.ONE * _visual_scale
		# The augmentation: a bar of red light across the shoulders (in the
		# model's own measure: a body grown whole is scaled with it, §8ж.4).
		var local_radius := body_radius / body_size
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Palette.DANGER
		var bar := BoxMesh.new()
		bar.size = Vector3(local_radius * 2.6, 0.12, 0.12)
		bar.material = glow
		var augmentation := MeshInstance3D.new()
		augmentation.name = "Augmentation"
		augmentation.mesh = bar
		augmentation.position = Vector3(0.0, 1.5, local_radius)
		augmentation.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(augmentation)
	Events.elite_spawned.emit(self)
	Events.caption_requested.emit(tr(&"CAPTION_ELITE_WORD"), CAPTION_ELITE)


func _restore_body() -> void:
	collision_layer = Layers.ENEMY_BODY
	collision_mask = BODY_MASK
	_squeezing = false
	velocity = Vector3.ZERO


## Held: the enemy hangs in front of the holder, never inside a wall.
func _follow_holder() -> void:
	if not is_instance_valid(_holder):
		release()
		return
	var forward := flat(-_holder.global_basis.z)
	forward = forward.normalized() if forward.length_squared() > 0.0001 else facing
	var from := flat(_holder.global_position)
	var reach := HOLD_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(from.x, EYE_HEIGHT, from.z),
		Vector3(from.x, EYE_HEIGHT, from.z) + forward * (HOLD_DISTANCE + body_radius),
		Layers.WORLD | Layers.RAIL
	)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	var wall_point: Variant = wall.get("position")
	if wall_point is Vector3:
		var hit_at: Vector3 = wall_point
		reach = clampf(flat_distance(hit_at, from) - body_radius, 0.0, HOLD_DISTANCE)
	global_position = from + forward * reach
	velocity = Vector3.ZERO
	face(forward)


## One tick of the flight of a thrown enemy.
func _fly(delta: float) -> void:
	var step := minf(tune(&"throw/speed") * delta, _throw_left)
	# Task 5 (rules §2а.3): the small things on the way break, the flight goes on.
	var small: Array[StringName] = [Breakable.SMALL]
	Breakables.break_near(self, global_position + _throw_direction * step, body_radius + 0.1, small, Breakable.CAUSE_THROW)
	velocity = _throw_direction * (step / delta)
	move_and_slide()
	_keep_on_floor()
	_throw_left -= step
	if _over_shaft():
		_fall()
		return
	if _over_hatch():
		_fall(EnvTarget.TAGS[EnvTarget.KIND_HATCH], EnvTarget.KIND_HATCH)
		return
	if _over_drop():
		_fall(EnvTarget.TAGS[EnvTarget.KIND_EDGE], EnvTarget.KIND_EDGE)
		return
	if _env_take():
		return
	var stopped := _strike_on_the_way()
	for index in get_slide_collision_count():
		# The floor under the feet is not a wall.
		var collision := get_slide_collision(index)
		if absf(collision.get_normal().y) >= 0.5:
			continue
		# Task 5 (rules §2а.3): thrown through a table - the cover breaks and the
		# flight ends on it, with the bonus; a small thing breaks, the flight goes on.
		var broke := Breakables.throw_ends_at(self, collision.get_collider(), Breakable.CAUSE_THROW)
		if broke == Breakable.SMALL:
			continue
		_through_cover = _through_cover or broke == Breakable.COVER
		stopped = true
	if stopped or _throw_left <= 0.0001:
		_land()


## Damages every enemy the flight passes through, once. True: one of them stopped the flight.
func _strike_on_the_way() -> bool:
	var stopped := false
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if _throw_struck.has(other.get_instance_id()) or not other._blocks():
			continue
		if flat_distance(other.global_position, global_position) > body_radius + other.body_radius + THROW_HIT_MARGIN:
			continue
		_throw_struck[other.get_instance_id()] = true
		other.hurtbox.take_hit(PlayerDamage.hit(
			tune(&"throw/damage"), HitInfo.KIND_THROW, _thrower, _throw_direction, tune(&"throw/hit_knockback")
		))
		Events.throw_hit.emit(other, self)
		if other.stops_thrown():
			stopped = true
		elif not other.health.is_dead():
			# Knocked off its feet: it lies as the thrown one does (§2.10, §2.11).
			other.stun(tune(&"throw/hit_knockdown"))
	return stopped


## The end of a flight: the thrown enemy takes its own damage and lies for a while.
## Thrown through a cover (rules §2а.3): the damage `break/throw_bonus` times,
## and `break/throw_stun` more on the ground; the ones struck on the way had theirs.
func _land() -> void:
	_thrown = false
	_restore_body()
	var through := _through_cover
	_through_cover = false
	var amount := tune(&"throw/damage") * (Breakables.tuned(&"break/throw_bonus") if through else 1.0)
	hurtbox.take_hit(PlayerDamage.hit(amount, HitInfo.KIND_THROW, _thrower, _throw_direction, 0.0))
	if not health.is_dead():
		stun(tune(&"throw/knockdown") + (Breakables.tuned(&"break/throw_stun") if through else 0.0))


## Rules §2.15: knocked into a wall or an obstacle (a `world` body; not the edge
## of the shaft, not a body) with `pushed` going into it at least
## `enemy/wall_slam_speed` times the knockback scale. A push that only grazes the
## wall slides along it.
func _check_wall_slam(pushed: Vector3) -> void:
	var threshold := tune(&"enemy/wall_slam_speed") * _knockback_scale()
	if threshold <= 0.0 or pushed.length() < threshold or health == null or health.is_dead():
		return
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var wall := collision.get_collider() as CollisionObject3D
		if wall == null or wall.collision_layer & Layers.WORLD == 0:
			continue
		var normal := flat(collision.get_normal())
		if normal.length_squared() < 0.25:
			continue
		normal = normal.normalized()
		if -pushed.dot(normal) >= threshold:
			# Task 5 (rules §2а.6): the wall's blow is a bearing thing's only; a
			# cover or a small thing knocked into breaks instead, no slam.
			if Breakables.throw_ends_at(self, wall, Breakable.CAUSE_KNOCK) != &"":
				return
			_slam_into_wall(normal)
			return


## The wall's blow: `enemy/wall_slam_damage` and `enemy/wall_slam_stun`, then
## Events.wall_slammed. The wall takes the push into it; along it the body still
## slides. The blow is of the kind and the source of the push: the player's
## damage, scaled like every blow of theirs, when they sent the body flying.
func _slam_into_wall(normal: Vector3) -> void:
	_slam_spent = true
	_knockback -= normal * minf(_knockback.dot(normal), 0.0)
	var amount := tune(&"enemy/wall_slam_damage")
	# The night bot's seed 48: who pushed may be gone (dead, a kamikaze blown) -
	# the blow is the wall's still, of no one.
	var source: Node = _push_source if is_instance_valid(_push_source) else null
	var hit: HitInfo
	if PLAYER_KINDS.has(_push_kind):
		hit = PlayerDamage.hit(amount, _push_kind, source, -normal, 0.0, WALL_TAG)
	else:
		hit = HitInfo.make(amount, _push_kind, source, -normal, 0.0, WALL_TAG)
	hurtbox.take_hit(hit)
	if not health.is_dead():
		stun(tune(&"enemy/wall_slam_stun"))
	Events.wall_slammed.emit(self, hit)


## Over the gallery's edge or a pit of it (rules §2.17): the one hazard that
## takes the brute too.
func _over_drop() -> bool:
	if not is_instance_valid(_arena):
		_arena = get_tree().get_first_node_in_group(ARENA_GROUP)
	var arena := _arena as Arena
	return arena != null and arena.drop_at(global_position)


## Over a chute hatch of the room: the brute is too heavy for any of the
## surroundings (rules §2.17).
func _over_hatch() -> bool:
	if stops_thrown():
		return false
	if not is_instance_valid(_arena):
		_arena = get_tree().get_first_node_in_group(ARENA_GROUP)
	return EnvTargets.hatch_at(_arena as Arena, global_position)


## Ends a throw or a push where the enemy is, with no landing (a hazard of the
## room took it, rules §2.17: what the hazard does comes instead).
func end_flight() -> void:
	if _thrown:
		_thrown = false
		_throw_left = 0.0
		_restore_body()
	_knockback = Vector3.ZERO


## A hazard of the room the enemy touches takes it (rules §2.17): true when one did.
func _env_take() -> bool:
	for target in EnvTargets.targets(self):
		if target.is_ready() and target.touches(self) and target.take(self, _last_kind, _last_source):
			return true
	return false


func _over_shaft() -> bool:
	if not is_instance_valid(_arena):
		_arena = get_tree().get_first_node_in_group(ARENA_GROUP)
	var arena := _arena as Arena
	return arena != null and arena.shaft_at(global_position)


## Down the lift shaft (or a chute hatch, `tag` of it): a lethal hit of the
## kind that sent the enemy flying.
func _fall(tag: StringName = SHAFT_TAG, what: StringName = &"") -> void:
	if _fallen or health.is_dead():
		return
	_fallen = true
	_thrown = false
	Events.enemy_fell.emit(self, global_position)
	# A hazard of the room took it (a hatch, the gallery's drop): not the shaft.
	if what != &"":
		Events.env_took.emit(self, what)
	var hit := HitInfo.make(health.hp + health.max_hp, _last_kind, _last_source, Vector3.ZERO, 0.0, tag)
	hit.true_damage = true
	health.invulnerable = false
	health.apply_hit(hit)
	_fallen = false


## Q-12: the body is put back on the floor whatever moved it off.
func _keep_on_floor() -> void:
	if global_position.y != FLOOR_Y:
		global_position.y = FLOOR_Y
	velocity.y = 0.0


## Q-12: a body with the very centre of another enemy's (or the target's) is
## moved UNSTACK_STEP across the floor first, the way its id points (each its own
## way): the physics then parts them across the floor, not along their axis.
func _unstack() -> void:
	var here := flat(global_position)
	var stacked := false
	if is_instance_valid(target) and flat_distance(target.global_position, here) < UNSTACK_DISTANCE:
		stacked = true
	if not stacked:
		for node: Node in get_tree().get_nodes_in_group(GROUP):
			if node == self or node is not Enemy:
				continue
			if flat_distance((node as Enemy).global_position, here) < UNSTACK_DISTANCE:
				stacked = true
				break
	if stacked:
		# Plan 26, A3: a step at a wall never into it - by its collisions with the
		# walls and the edges only (the body it stands in is no stop: they part).
		var mask := collision_mask
		collision_mask = mask & (Layers.WORLD | Layers.RAIL)
		move_and_collide(unstack_direction() * UNSTACK_STEP)
		collision_mask = mask


## Plan 26, A3 (QA's trace of the night bot's seed 6): its push spent while its
## body still lies part way over a pit (its middle short of it) - put back on its
## nav's open floor before the edge's body comes back into its mask: that body's
## push out of its box goes any way, by a wall into the wall (the stairwell 0.5 m
## off the wall pressed a shock-worker in, the run stuck). As the hero is
## (Player._wedged).
func _off_the_edge() -> void:
	if not is_instance_valid(_arena):
		_arena = get_tree().get_first_node_in_group(ARENA_GROUP)
	var arena := _arena as Arena
	if arena == null or nav == null or arena.over_pit(global_position):
		return
	if not arena.over_pit(global_position, body_radius - EDGE_WEDGE):
		return
	var at := Vector2(global_position.x, global_position.z)
	var open := nav.nearest_open(at)
	if open.is_equal_approx(at):
		return
	var info := _unstuck_info(nav.layout(), at, open)
	info["why"] = "edge"
	# How far its body lay over the pit's edge (its middle short of it).
	var over := 0.0
	for pit: Rect2 in Assemblies.holes_of(nav.layout()):
		var nearest := at.clamp(pit.position, pit.end)
		over = maxf(over, body_radius - nearest.distance_to(at))
	info["depth"] = snappedf(over, 0.01)
	global_position = Vector3(open.x, global_position.y, open.y)
	velocity = Vector3.ZERO
	wall_rescues += 1
	Events.enemy_unstuck.emit(self, info)


## Plan 26, A3: its middle in a wall or a thing of the room (the layout's
## geometry, no physics: RoomLayout.is_free at no radius) - put back on its nav's
## nearest open point, its push gone. Not the bosses, the roof's core and
## antennas, a dummy, the Brigade's workers, one rooted (moved by their own rules);
## never one that has not stood on free floor yet (the game set it in a thing:
## the Host on his stage - the critic on 0890207); never over a hole (it falls
## there; nor off a cracked section, 33.11c: it walks off or falls). True when put back.
func _out_of_walls() -> bool:
	if _wall_check < 0:
		_wall_check = get_instance_id() % WALL_CHECK_FRAMES
	_wall_check += 1
	if _wall_check < WALL_CHECK_FRAMES:
		return false
	_wall_check = 0
	# (One rooted too - the fused, grown into its machine, never moves, §8т.2;
	# QA's seed 46 caught it put back off its machine.)
	if nav == null or self is Boss or self is HouseCore or self is RoofAntenna or self is Dummy or self is BrigadeWorker or rooted:
		return false
	var layout := nav.layout()
	var at := Vector2(global_position.x, global_position.z)
	if layout == null or _over_shaft() or _over_hatch() or _over_drop() or layout.on_crack(at):
		return false
	if layout.is_free(at, 0.0):
		# Its middle out of the walls: is its body pressed into them, two looks running?
		var pressed := _pressed_into_walls()
		_seen_free = _seen_free or not pressed
		_pressed_looks = _pressed_looks + 1 if pressed else 0
		if _pressed_looks < 2 or not _seen_free:
			return false
	elif not _seen_free:
		# Set there by the game itself (a stage, a dais), never on free floor yet:
		# its place - told once (the critic: a spawn in a prop is the night bot's find).
		if not _told_set_in:
			_told_set_in = true
			var info := _unstuck_info(layout, at, at)
			info["why"] = "set_in"
			Events.enemy_unstuck.emit(self, info)
		return false
	_pressed_looks = 0
	# The least way out first (the lead: pressed 7 cm, put 0.5 m off by a nav
	# cell's step - seen); the nav's nearest open cell when none is near, or
	# when it is back on the spot it was just put off (RESCUE_AGAIN_*).
	var frame := Engine.get_physics_frames()
	var again := frame - _rescued_frame <= RESCUE_AGAIN_FRAMES and _rescued_from.is_finite() and _rescued_from.distance_to(at) < RESCUE_AGAIN_NEAR
	var open := Vector2.INF if again else _free_near(layout, at)
	if not open.is_finite():
		open = nav.nearest_open(at)
	_rescued_from = at
	_rescued_frame = frame
	if open.is_equal_approx(at):
		return false
	var info := _unstuck_info(layout, at, open)
	global_position = Vector3(open.x, global_position.y, open.y)
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	wall_rescues += 1
	Events.enemy_unstuck.emit(self, info)
	return true


## Plan 26 (the lead, QA's doubled seeds: loaders pressed 7-11 cm into a wall
## put 0.51-0.62 m off - a nav cell's step, seen): the nearest place, up to
## RESCUE_REACH off, where its whole body is clear of the walls, things and
## pits' edges and the layout has room for it - along the contact's normal
## first, then round it - RESCUE_GAP past the touch; INF when none is.
func _free_near(layout: RoomLayout, at: Vector2) -> Vector2:
	var own := _body_shape()
	if own == null or not is_inside_tree():
		return Vector2.INF
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = own.shape
	query.collision_mask = Layers.WORLD | Layers.RAIL
	query.exclude = [get_rid()]
	# Its whole body, lifted off the floor it stands on (the floor is WORLD too).
	var base := global_transform * own.transform
	base.origin.y += RESCUE_LIFT
	query.transform = base
	var ways: Array[Vector2] = []
	var rest := space.get_rest_info(query)
	if not rest.is_empty():
		var normal: Vector3 = rest["normal"]
		if Vector2(normal.x, normal.z).length() > 0.1:
			ways.append(Vector2(normal.x, normal.z).normalized())
	var around: Array[Vector2] = []
	for k in RESCUE_WAYS:
		around.append(Vector2.from_angle(TAU * float(k) / float(RESCUE_WAYS)))
	# Along the normal all the way out first, then each step round it.
	for pass_ways: Array[Vector2] in [ways, around]:
		var step := RESCUE_STEP
		while step <= RESCUE_REACH + 0.001:
			for way in pass_ways:
				var to := at + way * (step + RESCUE_GAP)
				if not layout.is_free(to, body_radius):
					continue
				query.transform = Transform3D(base.basis, base.origin + Vector3(to.x - at.x, 0.0, to.y - at.y))
				if space.intersect_shape(query, 1).is_empty():
					return to
			step += RESCUE_STEP
	return Vector2.INF


## Its body's own collision shape (the first CollisionShape3D child).
func _body_shape() -> CollisionShape3D:
	for child in get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
			return child
	return null


## Plan 26: a body met in this frame's move (an enemy, the hero).
func _touched_a_body() -> bool:
	for index in get_slide_collision_count():
		if get_slide_collision(index).get_collider() is CharacterBody3D:
			return true
	return false


## Plan 26 (the walls win): out of the walls and the things alone - its own
## recovery with only them in its mask (the pits' edges too while it walks).
func _out_of_world() -> void:
	var mask := collision_mask
	collision_mask = Layers.WORLD | (mask & Layers.RAIL)
	move_and_collide(Vector3.ZERO)
	collision_mask = mask


func _remember_frame() -> void:
	_wall_history.append(PackedFloat32Array([
		global_position.x, global_position.z, _knockback.length(), 1.0 if _thrown else 0.0,
		1.0 if _holder != null else 0.0, 1.0 if _stun_left > 0.0 else 0.0,
		1.0 if _spawn_left > 0.0 else 0.0, _last_separation,
	]))
	if _wall_history.size() > WALL_HISTORY:
		_wall_history.pop_front()


## Plan 26, A3: the put-back's line - who, from, to, why (its middle in a wall or
## its body pressed in), how deep (its radius less the room's clearance there),
## and its last half second: the strongest push, a throw, a hold, a stun, an
## entry, the neighbours' strongest press, how far it went.
func _unstuck_info(layout: RoomLayout, at: Vector2, open: Vector2) -> Dictionary:
	var push := 0.0
	var press := 0.0
	var flags := {"thrown": false, "held": false, "stunned": false, "entering": false}
	for frame in _wall_history:
		push = maxf(push, frame[2])
		press = maxf(press, frame[7])
		flags["thrown"] = bool(flags["thrown"]) or frame[3] > 0.5
		flags["held"] = bool(flags["held"]) or frame[4] > 0.5
		flags["stunned"] = bool(flags["stunned"]) or frame[5] > 0.5
		flags["entering"] = bool(flags["entering"]) or frame[6] > 0.5
	var went := 0.0
	if not _wall_history.is_empty():
		var first := _wall_history[0]
		went = Vector2(first[0], first[1]).distance_to(at)
	var script := get_script() as Script
	var info := {
		"who": "%s/%s" % [script.get_global_name() if script != null else get_class(), role],
		"elite": is_elite,
		"from": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)],
		"to": [snappedf(open.x, 0.01), snappedf(open.y, 0.01)],
		"why": "middle" if not layout.is_free(at, 0.0) else "pressed",
		"depth": snappedf(body_radius - _clearance(layout, at), 0.01),
		"push_max": snappedf(push, 0.1), "press_max": snappedf(press, 0.1),
		"went": snappedf(went, 0.01),
	}
	info.merge(flags)
	return info


## How far `at` stands from the room's walls and things (RoomLayout's geometry): 0 inside one.
static func _clearance(layout: RoomLayout, at: Vector2) -> float:
	var room := layout.bounds()
	if not room.has_point(at):
		return 0.0
	var least := minf(minf(at.x - room.position.x, room.end.x - at.x), minf(at.y - room.position.y, room.end.y - at.y))
	for index in layout.obstacles.size():
		if layout.is_broken(index):
			continue
		var rect := layout.obstacles[index]
		var nearest := at.clamp(rect.position, rect.end)
		least = minf(least, nearest.distance_to(at))
	return least


## Plan 26, A3: its body's shape WALL_PRESS narrower, where it stands, meets the
## walls (Layers.WORLD): it is pressed into them deeper than that.
func _pressed_into_walls() -> bool:
	if not is_inside_tree():
		return false
	if _press_probe == null:
		var own: CollisionShape3D = null
		for child in get_children():
			if child is CollisionShape3D:
				own = child
				break
		if own == null or own.shape == null:
			return false
		_press_probe = own.shape.duplicate()
		if _press_probe is CapsuleShape3D:
			var capsule := _press_probe as CapsuleShape3D
			capsule.radius = maxf(capsule.radius - WALL_PRESS, 0.05)
			capsule.height = maxf(capsule.height - WALL_PRESS * 2.0, capsule.radius * 2.0)
		elif _press_probe is CylinderShape3D:
			var cylinder := _press_probe as CylinderShape3D
			cylinder.radius = maxf(cylinder.radius - WALL_PRESS, 0.05)
			cylinder.height = maxf(cylinder.height - WALL_PRESS * 2.0, 0.1)
		elif _press_probe is SphereShape3D:
			var sphere := _press_probe as SphereShape3D
			sphere.radius = maxf(sphere.radius - WALL_PRESS, 0.05)
		else:
			return false
		set_meta(&"press_shape_at", own.transform)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _press_probe
	query.transform = global_transform * (get_meta(&"press_shape_at") as Transform3D)
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## The way across the floor this enemy steps off a body at its very centre: fixed by its id.
func unstack_direction() -> Vector3:
	var angle := fposmod(float(get_instance_id() % 7919) * 2.39996, TAU)
	return Vector3(cos(angle), 0.0, sin(angle))


## Push away from enemies closer than `enemy/separation_radius`.
func _separation() -> Vector3:
	var radius := tune(&"enemy/separation_radius")
	if radius <= 0.0:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._blocks():
			continue
		var away := flat(global_position) - flat(other.global_position)
		var distance := away.length()
		if distance >= radius:
			continue
		if distance < 0.001:
			# Same spot: split along X in a stable order instead of dividing by zero.
			away = Vector3.RIGHT if get_instance_id() > other.get_instance_id() else Vector3.LEFT
		push += away.normalized() * (1.0 - distance / radius)
	return push.limit_length(1.0) * tune(&"enemy/separation_speed")


func _on_damaged(hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_MELEE or hit.kind == HitInfo.KIND_THROW or hit.kind == HitInfo.KIND_DRUM:
		_last_kind = hit.kind
		_last_source = hit.source
	if hit.knockback > 0.0 and not hit.direction.is_zero_approx():
		_push_kind = hit.kind
		_push_source = hit.source
		# §8яа.8а: «отброшен» by the strong strike only.
		_strike_push = hit.tag == Strike.TAG
	# The strong strike pushes with its own scale (rules §8в.1: the brute ×0.5).
	_push(hit.direction * hit.knockback, _strike_knockback_scale() if hit.tag == Strike.TAG else _knockback_scale())
	if flash_mesh != null:
		flash_mesh.material_override = _flash_material
		_flash_left = FLASH_SEC
	_on_hit_taken(hit)
	Events.enemy_hit.emit(self, hit)


func _on_died(hit: HitInfo) -> void:
	_holder = null
	_thrown = false
	Events.enemy_died.emit(self, hit)
	_die(hit)

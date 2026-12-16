## Rules §8яо.4-5 (task 34, the author's tasks/34.md: «плюс два улучшения забега
## на рывок»): the run's two dash upgrades, each taken once (Upgrades CHRONOTRAIL,
## HARD_LANDING: taken, their switch knobs chronotrail/on, hard_landing/on 1).
## - «Хронослед»: behind every dash, along its whole way, a strip of distorted
##   time for chronotrail/sec 3 s, chronotrail/width wide - the air over it
##   ripples, its bands slide (chronotrail.gdshader, the poster's interference);
##   every enemy standing in it takes chronotrail/dps a second (every TICK, the
##   drum's strikes' way: ModuleEffects.strike). With «Шлейф» (§8м.4, MetaTrail)
##   both lie on the way: that one slows, this one hurts.
##   Task 67: from the card's level 2 those in it walk chronotrail/slow slower
##   (Enemy.slow, MetaTrail.slows' enemies: no boss, no elite); level 3
##   (chronotrail/shots 1) the enemies' shots flying through it too, as much
##   (WorldTime.slow_here: a rivet, a knife, a bottle, the keys, a billet).
## - «Жёсткая посадка»: where a dash ends a blow over hard_landing/radius 2.5 m -
##   hard_landing/share of a fist's blow now (task 67: a third at level 1, a half
##   from 2), a short push hard_landing/push (ModuleEffects.wave_at, as «Кинетик»'s);
##   with «Кинетик» (its wave where the dash began) the dash strikes at both ends.
##   Task 67: at level 3 the floor cracks - those in it stunned hard_landing/stun s.
## The cards lay their numbers at their level (Upgrades.apply: SET on these knobs).
## - «Туполинский разгон» (§8яс.11, task 44.5 - both steps; the critic's model):
##   while he dashes every enemy within tupolin/reach of him takes tupolin/hit of a
##   fist's blow once a dash (its knob the power's number, Upgrades.apply's: 0 off;
##   no crit - an added blow), no push; a fist's blow (KIND_MELEE, Guards.FIST_TAGS:
##   armour and a shield take it as a punch - the lead, no breach for free).
## The lead after 145fc2fb: upgrade/power on them too, their knobs the numbers at
## its default (§8ян.7: 1.5) - the dps and the share × power / 1.5 (trail_dps(),
## landing_share()): §8яо's at the default, ×2/3 at power 1, more as it goes up.
## Stage.add_drum lays it beside the drum's effects; game time only.
extends Node3D

const TUNING: Dictionary[StringName, float] = {
	&"chronotrail/on": 0.0,
	&"chronotrail/sec": 3.0,
	&"chronotrail/dps": 10.0,
	&"chronotrail/width": 1.4,
	&"chronotrail/slow": 0.0,
	## Task 67: 1 - the enemies' shots in a strip slowed by chronotrail/slow too (level 3).
	&"chronotrail/shots": 0.0,
	&"hard_landing/on": 0.0,
	&"hard_landing/radius": 2.5,
	&"hard_landing/share": 1.0 / 3.0,
	&"hard_landing/stun": 0.0,
	&"hard_landing/push": 6.0,
	&"tupolin/hit": 0.0,
	&"tupolin/reach": 0.5,
}
const TUPOLIN_TAG := &"tupolin"
const TRAIL_TAG := &"chronotrail"
const LANDING_TAG := &"hard_landing"
const SHADER := preload("res://run/chronotrail.gdshader")
const DASH_BLAST := preload("res://art/dash_blast_look.gd")
## The strip's air: this high over the floor (the enemies' bodies seen through it).
const HIGH := 1.0
## Shorter than this a dash leaves a strip this long (a dash into a wall).
const MIN_LENGTH := 0.3
## Its hurt dealt every this many seconds (dps × TICK each).
const TICK := 0.25
## The share of its life it shows whole, then fades.
const HOLD_SHARE := 0.6
## Task 67: the enemies' shots a strip slows (Rivet's - the knives too -, FireBottle's,
## BossKeysThrow's, BrigadeBillet's groups), by a physics tick: they cross it fast.
const SHOT_GROUPS: Array[StringName] = [&"rivets", &"fire_bottles", &"boss_keys_thrown", &"brigade_billets"]
## A shot's slow lasts this past its last tick in a strip.
const SHOT_HOLD := 0.05
## A shot's body against a strip's edge.
const SHOT_RADIUS := 0.2


## A strip of one dash: from its start to where the hero is (growing) or came out.
class Strip:
	extends MeshInstance3D

	var from: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3.ZERO
	var width: float = 1.0
	var growing: bool = true
	var life: float = 3.0
	var left: float = 3.0
	var _material: ShaderMaterial

	func _init() -> void:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mesh = box
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		material_override = _material
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func stretch(p_to: Vector3) -> void:
		to = Vector3(p_to.x, 0.0, p_to.z)
		var along := to - from
		var length := maxf(along.length(), MIN_LENGTH)
		var direction := along.normalized() if along.length() > 0.01 else Vector3.FORWARD
		var basis := Basis.looking_at(direction, Vector3.UP).scaled_local(Vector3(width, HIGH, length))
		var middle := (from + to) * 0.5 if along.length() >= MIN_LENGTH else from + direction * MIN_LENGTH * 0.5
		global_transform = Transform3D(basis, middle + Vector3(0.0, HIGH * 0.5, 0.0))

	## True when a body of `radius` standing at `point` is in it.
	func touches(point: Vector3, radius: float) -> bool:
		var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
		var length := maxf(along.length(), MIN_LENGTH)
		var direction := along.normalized() if along.length() > 0.01 else Vector3.FORWARD
		var offset := Vector3(point.x - from.x, 0.0, point.z - from.z)
		var at := offset.dot(direction)
		if at < -radius or at > length + radius:
			return false
		return absf(offset.dot(Vector3(-direction.z, 0.0, direction.x))) <= width * 0.5 + radius

	## Its life on by `delta`; true when it is over.
	func advance(delta: float) -> bool:
		var fade := 1.0
		if not growing:
			left -= delta
			if left <= 0.0:
				return true
			var gone := 1.0 - left / maxf(life, 0.001)
			fade = 1.0 - clampf((gone - HOLD_SHARE) / maxf(1.0 - HOLD_SHARE, 0.001), 0.0, 1.0)
		_material.set_shader_parameter(&"fade", fade)
		return false


var _player: Node3D
var _effects: ModuleEffects
var _strips: Array[Strip] = []
var _growing: Strip
var _hurt_in: float = 0.0
## The enemies «Туполин» has struck in this dash.
var _rammed: Dictionary[int, bool] = {}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## Each taken this run (Upgrades.apply's switch).
static func trail_on() -> bool:
	return tuned(&"chronotrail/on") > 0.5


static func landing_on() -> bool:
	return tuned(&"hard_landing/on") > 0.5


## The hero whose dashes these are; the drum's effects that strike for him.
func setup(player: Node3D, effects: ModuleEffects) -> void:
	_player = player
	_effects = effects


func _ready() -> void:
	name = "DashUpgrades"
	for key: StringName in TUNING:
		tuned(key)
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.tier_room_started.connect(func(_info: Dictionary) -> void: reset())
	Events.tier_room_started.connect(func(_info: Dictionary) -> void: _warm.call_deferred())


func _physics_process(delta: float) -> void:
	advance(delta)
	_ram_through()


## Task 70.4: the landing's look drawn once, clear, while the card is taken (engineering §7).
func _warm() -> void:
	if landing_on() and is_instance_valid(_player) and is_instance_valid(_effects) and _effects.is_inside_tree():
		DASH_BLAST.warm(_effects, _player.global_position)


## No strips (a room begins).
func reset() -> void:
	for strip in _strips:
		if is_instance_valid(strip):
			strip.queue_free()
	_strips.clear()
	_growing = null


## The strips now, the growing one too (for tests).
func strips() -> Array[Strip]:
	var out: Array[Strip] = []
	for strip in _strips:
		if is_instance_valid(strip):
			out.append(strip)
	return out


## The strips on by `delta` seconds of the game; who stands in one hurt each TICK.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	if _growing != null:
		if is_instance_valid(_player) and _player.has_method(&"is_dashing") and not _player.call(&"is_dashing"):
			_lay()
		elif is_instance_valid(_player):
			_growing.stretch(_player.global_position)
	var gone: Array[Strip] = []
	for strip in _strips:
		if not is_instance_valid(strip) or strip.advance(delta):
			gone.append(strip)
	for strip in gone:
		_strips.erase(strip)
		if is_instance_valid(strip):
			strip.queue_free()
	if _strips.is_empty():
		_hurt_in = 0.0
		return
	_slow_shots()
	_hurt_in -= delta
	if _hurt_in <= 0.0:
		_hurt_in += TICK
		_hurt_standing()


func _hurt_standing() -> void:
	if not is_instance_valid(_effects):
		return
	var amount := trail_dps() * TICK
	var slow := clampf(tuned(&"chronotrail/slow"), 0.0, 1.0)
	for node in _effects.targets():
		var enemy := node as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead():
			continue
		for strip in _strips:
			if is_instance_valid(strip) and strip.touches(enemy.global_position, enemy.body_radius):
				_effects.strike(enemy, amount, Vector3.ZERO, 0.0, TRAIL_TAG)
				if slow > 0.0 and MetaTrail.slows(enemy):
					enemy.slow(TICK * 2.0, 1.0 - slow)
				break


## Task 67 (level 3): the enemies' shots inside a strip now run chronotrail/slow slower.
func _slow_shots() -> void:
	var slow := clampf(tuned(&"chronotrail/slow"), 0.0, 1.0)
	if tuned(&"chronotrail/shots") < 0.5 or slow <= 0.0 or not is_inside_tree():
		return
	for group in SHOT_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			var shot := node as Node3D
			if shot == null or shot.is_queued_for_deletion():
				continue
			for strip in _strips:
				if is_instance_valid(strip) and strip.touches(shot.global_position, SHOT_RADIUS):
					WorldTime.slow_here(shot, 1.0 - slow, SHOT_HOLD)
					break


func _on_dashed() -> void:
	_rammed.clear()
	if not trail_on() or not is_instance_valid(_player) or not is_inside_tree():
		return
	if _growing != null:
		_lay()
	var strip := Strip.new()
	strip.name = "ChronoStrip"
	strip.width = maxf(tuned(&"chronotrail/width"), 0.05)
	strip.life = maxf(tuned(&"chronotrail/sec"), 0.05)
	strip.left = strip.life
	strip.from = Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	add_child(strip)
	strip.stretch(_player.global_position)
	_strips.append(strip)
	_growing = strip


func _on_dash_ended() -> void:
	if _growing != null:
		_lay()
	if landing_on() and is_instance_valid(_player) and is_instance_valid(_effects):
		var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		var radius := tuned(&"hard_landing/radius")
		_effects.wave_at(at, radius, landing_damage(), tuned(&"hard_landing/push"), LANDING_TAG, false)
		# Task 70.4: a blow into the floor - its cracks the more at level 3, which stuns.
		DASH_BLAST.landing(_effects, at, radius, tuned(&"hard_landing/stun") > 0.0)
		_crack(at)


## Task 67: «Жёсткая посадка» at level 3 - those within its radius of `at` stunned.
func _crack(at: Vector3) -> void:
	var seconds := tuned(&"hard_landing/stun")
	if seconds <= 0.0:
		return
	var radius := tuned(&"hard_landing/radius")
	for node in _effects.targets():
		var enemy := node as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead():
			continue
		if Vector3(enemy.global_position.x, 0.0, enemy.global_position.z).distance_to(at) <= radius + enemy.body_radius:
			enemy.stun(seconds)


## «Жёсткая посадка»'s blow: its share of a fist's blow now (its damage × its scale).
static func landing_damage() -> float:
	var fist := Tuning.f(&"fists/damage", Fists.TUNING[&"fists/damage"]) * Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"])
	return landing_share() * fist


## The power's share of its default (upgrade/power / 1.5): 1 at the default.
static func power_share() -> float:
	return maxf(Upgrades.tuned(Upgrades.POWER), 0.0) / Upgrades.TUNING[Upgrades.POWER]


## «Хронослед»'s hurt a second and «Жёсткая посадка»'s share of a fist by the power.
static func trail_dps() -> float:
	return maxf(tuned(&"chronotrail/dps"), 0.0) * power_share()


static func landing_share() -> float:
	return maxf(tuned(&"hard_landing/share"), 0.0) * power_share()


## «Туполин»: while he dashes, those within reach of him not yet struck in it - its share of a fist.
func _ram_through() -> void:
	var share := tuned(&"tupolin/hit")
	if share <= 0.0 or not is_instance_valid(_player) or not is_instance_valid(_effects):
		return
	if not _player.has_method(&"is_dashing") or not _player.call(&"is_dashing"):
		return
	var fist := Tuning.f(&"fists/damage", Fists.TUNING[&"fists/damage"]) * Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"])
	var at := Vector3(_player.global_position.x, 0.0, _player.global_position.z)
	for node in _effects.targets():
		var enemy := node as Enemy
		if enemy == null or _rammed.has(enemy.get_instance_id()) or enemy.health == null or enemy.health.is_dead():
			continue
		var to := Vector3(enemy.global_position.x, 0.0, enemy.global_position.z) - at
		if to.length() <= enemy.body_radius + Player.BODY_RADIUS + tuned(&"tupolin/reach") and enemy.hurtbox != null:
			_rammed[enemy.get_instance_id()] = true
			var away := to.normalized() if to.length() > 0.01 else Vector3.ZERO
			enemy.hurtbox.take_hit(PlayerDamage.hit(share * fist, HitInfo.KIND_MELEE, _player, away, 0.0, TUPOLIN_TAG))


## The growing strip laid where the hero came out; its life begins.
func _lay() -> void:
	if is_instance_valid(_growing) and is_instance_valid(_player):
		_growing.stretch(_player.global_position)
		_growing.growing = false
	_growing = null

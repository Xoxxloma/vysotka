## A hazard of a room to throw enemies into (task 3, rules §2.16-19, D-040),
## all but the chute hatch (EnvTargets builds that as a pit). An enemy thrown
## into one, or knocked into one faster than `shaft/min_speed`, sets it off:
## - a switchboard on a wall: the enemy is out (a shock), the enemies within
##   `env/panel_stun_radius` are stunned `env/panel_stun`, and the hero's decoy
##   within `env/panel_hero_reach` takes `env/panel_hero_damage`; then it rests
##   `env/recharge`;
## - a steam pipe on a wall: the enemy takes `env/pipe_damage` and is stunned
##   `env/pipe_stun`; then it rests `env/recharge`. Besides, every
##   `env/pipe_period` it hisses `env/pipe_hiss` (a red strip on the floor) and
##   blows a jet of steam `env/pipe_jet_length` along the floor for
##   `env/pipe_jet_sec`, `env/pipe_jet_damage` every JET_TICK to everyone in it;
## - a barrel standing on the floor: it explodes, `env/barrel_damage` and a push
##   of `env/barrel_knockback` away from it to everyone within
##   `env/barrel_radius`; it is gone.
## Never the brute (rules §2.17). Harmless to walk past, in nobody's way. Task 44
## (§2.17, the author: «убрать урон от окружения по ГГ»): none of them hurts the
## hero - the barrel's blast pushes him away as ever (no hit: no i-frames, no
## flash, no casing spent); a fall (§2.13) is no hazard of these.
##
## It reads as the shaft does (§2.19): the shaft's white and black edge round
## it, and an idle effect while it works — the panel sparks, the pipe steams,
## the barrel's fuse glows; spent, the panel and the pipe go quiet.
##
## A kill it makes is a hit of the kind and the source of whatever sent the
## enemy flying, tagged with the hazard (TAGS); then Events.env_took(enemy, what).
class_name EnvTarget
extends Node3D

const GROUP := &"env_targets"
const KIND_PANEL := &"panel"
const KIND_PIPE := &"pipe"
const KIND_HATCH := &"hatch"
const KIND_BARREL := &"barrel"
## The gallery's edge and its pits (RoomLayout.drops): a fall, the brute's too.
const KIND_EDGE := &"edge"
## Rules §8с.5 (task 21): the workshops' press (MachinePress, its own node).
const KIND_PRESS := &"press"
## Task 105.3 (tier4.md §1.0): tier 4's machines over the floor, their own nodes
## (rooms/palace/): the chandelier's fall, the fly batten's.
const KIND_CHANDELIER := &"chandelier"
const KIND_BATTEN := &"batten"
## The tag of a hit a hazard deals, by the hazard.
const TAGS: Dictionary[StringName, StringName] = {
	KIND_PANEL: &"env_panel",
	KIND_PIPE: &"env_pipe",
	KIND_HATCH: &"env_hatch",
	KIND_BARREL: &"env_barrel",
	KIND_EDGE: &"env_edge",
	KIND_PRESS: &"env_press",
	KIND_CHANDELIER: &"env_chandelier",
	KIND_BATTEN: &"env_batten",
}
## A body this near its place (beyond its radius) touches it.
const REACH := 0.7
const BARREL_REACH := 0.5
## The jet of the pipe: how wide, how often it hurts.
const JET_WIDTH := 1.1
const JET_TICK := 0.5
## The jet's zone on the floor is told by its red edge alone (the critic's review
## of the run 1: a red strip read as an interface), and only in the warning
## before the jet (task 5); the jet itself is steam (SteamJet), the world's white-grey.
const JET_EDGE := 0.08
## The colour of the grey stand-ins and of the effects: no signal colour (§10.8).
const COLOR_BODY := Color(0.46, 0.48, 0.52)
const COLOR_SPARK := Color(1.0, 0.96, 0.78)
const COLOR_STEAM := Color(0.92, 0.94, 0.96)
## The edge round it: bars this wide, standing this far off the wall.
const EDGE_BAR := 0.09
const EDGE_DEPTH := 0.03
## A barrel's edge lies on the floor round it, this wide (the barrel is a barrel
## of the junk no more: only a hazard wears its look, task 3).
const BARREL_EDGE := 1.1
const SPARKS := 5
const SPARK_SEC := 0.07
const PUFFS := 3
const PUFF_SEC := 1.4
const PUFF_RISE := 1.2
const BURST_SEC := 0.35
const MAX_VICTIMS := 32
## Task 51.6: how a barrel's blast looks and what it leaves (barrel_blast.gd).
const BLAST := preload("res://rooms/barrel_blast.gd")
## Task 71 S11: tier 3's looks of the same hazards (office_hazards.gd).
const OFFICE_HAZARDS := preload("res://rooms/office_hazards.gd")
## Task 105.3: tier 4's (palace_hazards.gd).
const PALACE_HAZARDS := preload("res://rooms/palace/palace_hazards.gd")

var kind: StringName = KIND_PANEL
## The model it wears instead of its kind's own (the kitchen's gas cylinder); "": its kind's.
var model_override: String = ""
## Its place: a point on the inner face of the wall (on the floor for a barrel),
## and the way into the room.
var point: Vector2 = Vector2.ZERO
var inward: Vector2 = Vector2(0.0, 1.0)
## Task 105.3 (tier4.md §1.0): a panel that is a part of a thing of tier 4 - a
## live section of the footlights, a fallen chandelier: no body of its own (its
## host draws it and its sparks, is_ready() tells it when), a body touches it
## within `reach` of the segment `span` long along its wall (0: of its point).
var bare: bool = false
var reach: float = REACH
var span: float = 0.0
static var _bare_flash: SphereMesh

var _size: Vector3 = Vector3.ONE
var _lift: float = 0.0
## Rules §8г.1: how much it grew as a prop (PropScale) - its body and its reach.
var _scale: float = 1.0
var _spent_left: float = 0.0
var _gone: bool = false
var _burst_left: float = 0.0
var _clock: float = 0.0
## The pipe's own clock through its period, and the next tick of its jet.
var _jet_clock: float = 0.0
var _jet_next: float = 0.0
var _jet_mark: Telegraph
var _steam: SteamJet
## Task 5 (rules §2а): heavy blows left before it breaks and goes off; -1 not counted yet.
var _hits_left: int = -1
var _burst: MeshInstance3D
var _body: Node3D
var _edge: Node3D
var _sparks: Array[MeshInstance3D] = []
var _spark_left: PackedFloat32Array = PackedFloat32Array()
var _puffs: Array[MeshInstance3D] = []
var _puff_materials: Array[StandardMaterial3D] = []
var _rng := RandomNumberGenerator.new()


## True when `tag` is the tag of a hit of the surroundings (a hatch too).
static func is_env_tag(tag: StringName) -> bool:
	return TAGS.values().has(tag)


static func tuned(key: StringName) -> float:
	return EnvTargets.tuned(key)


## The hazard `kind` at `p_point`, facing `p_inward`. Call before add_child().
func setup(p_kind: StringName, p_point: Vector2, p_inward: Vector2) -> EnvTarget:
	kind = p_kind
	point = p_point
	inward = p_inward.normalized() if p_inward.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	return self


func _ready() -> void:
	name = "%s%d" % [String(kind).capitalize(), get_index()]
	add_to_group(GROUP)
	position = Vector3(point.x, 0.0, point.y)
	# Its +Z looks into the room, as the props' models do.
	rotation.y = atan2(inward.x, inward.y)
	_rng.seed = hash([kind, point])
	# The pipes of a room do not all blow at once.
	_jet_clock = _rng.randf_range(0.0, tuned(&"env/pipe_period"))
	if bare:
		_build_bare()
	else:
		_build()
	if kind == KIND_BARREL:
		# Engineering §7: its blast's materials made as the room is built, not in the fight.
		BLAST.warm(self)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_clock += delta
	if _burst_left > 0.0:
		_burst_left -= delta
		_burst.visible = _burst_left > 0.0
		_burst.scale = Vector3.ONE * (1.0 + (BURST_SEC - _burst_left) * (6.0 if kind == KIND_BARREL else 3.0))
	var live := is_ready()
	for index in _sparks.size():
		_spark_left[index] -= delta
		if _spark_left[index] <= 0.0:
			_spark_left[index] = _rng.randf_range(SPARK_SEC, SPARK_SEC * 4.0)
			_sparks[index].visible = live and _rng.randf() < 0.5
			if kind == KIND_BARREL:
				# The fuse on its top glows.
				_sparks[index].position = Vector3(_rng.randf_range(-0.08, 0.08), _size.y + 0.06, _rng.randf_range(-0.08, 0.08))
			else:
				_sparks[index].position = Vector3(
					_rng.randf_range(-_size.x, _size.x) * 0.45, _lift + _rng.randf_range(0.05, 0.95) * _size.y, _size.z + 0.04
				)
	var jetting := kind == KIND_PIPE and is_jetting()
	for index in _puffs.size():
		var phase := fposmod(_clock / PUFF_SEC + float(index) / PUFFS, 1.0)
		var puff := _puffs[index]
		# While it jets, the jet's steam (SteamJet) is its steam: no balls.
		puff.visible = live and not jetting
		puff.position = Vector3(0.0, _lift + _size.y * 0.55 + phase * PUFF_RISE, _size.z + 0.15 + phase * 0.35)
		puff.scale = Vector3.ONE * (0.4 + phase * 1.2)
		_puff_materials[index].albedo_color = Color(COLOR_STEAM, 0.45 * (1.0 - phase))
	if _steam != null:
		_steam.set_length(tuned(&"env/pipe_jet_length"))
		if jetting:
			_steam.show_steam(1.0, 1.0)
		elif is_hissing():
			# The hiss: steam leaks from the nozzle, a little further and further.
			_steam.show_steam(0.35, 0.1 + 0.2 * _jet_clock / maxf(tuned(&"env/pipe_hiss"), 0.01))
		else:
			_steam.show_steam(0.0, 0.0)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _spent_left > 0.0:
		_spent_left = maxf(_spent_left - delta, 0.0)
	if kind == KIND_PIPE:
		_tick_jet(delta)


## Works now: not spent, not gone.
func is_ready() -> bool:
	return _spent_left <= 0.0 and not _gone


## Seconds it stays spent.
func spent_left() -> float:
	return _spent_left


## Task 5 (rules §2а): a hazard breaks as a cover does - `break/cover_hits`
## heavy blows, an enemy thrown into it, the brute's charge - and goes off: the
## barrel blows up (§2.18), the pipe jets now (§2.17), the panel discharges
## (§2.16). A hatch and an edge never break. True while it can.
func is_breakable() -> bool:
	return (kind == KIND_PANEL or kind == KIND_PIPE or kind == KIND_BARREL) and is_ready()


## Heavy blows left before it breaks; 0 when it cannot now.
func hits_left() -> int:
	if not is_breakable():
		return 0
	return _hits_left if _hits_left > 0 else Breakable.cover_hits()


## A blow of the hero's: only a heavy one counts. True when it went off.
func strike(heavy: bool, cause: StringName = &"hit") -> bool:
	if not heavy or not is_breakable():
		return false
	_hits_left = hits_left() - 1
	if _hits_left > 0:
		return false
	go_off(cause)
	return true


## Broken: it goes off with its own blow, as when an enemy is thrown into it,
## on everyone in its reach - whoever broke it too (rules §2а.10: the brute
## charging into a panel takes its shock, the hero who punched a barrel open
## its blast).
func go_off(cause: StringName) -> void:
	if not is_breakable():
		return
	_hits_left = -1
	match kind:
		KIND_BARREL:
			_explode(HitInfo.KIND_AREA, null)
		KIND_PIPE:
			_spent_left = tuned(&"env/recharge")
			set_jet_clock(tuned(&"env/pipe_hiss"))
			_burst_left = BURST_SEC
		KIND_PANEL:
			_spent_left = tuned(&"env/recharge")
			_shock(null)
			_burst_left = BURST_SEC
	Events.thing_broken.emit(self, &"hazard", cause)


## The pipe hisses: its jet comes next.
func is_hissing() -> bool:
	return kind == KIND_PIPE and _jet_clock < tuned(&"env/pipe_hiss")


## The pipe blows its jet now.
func is_jetting() -> bool:
	var hiss := tuned(&"env/pipe_hiss")
	return kind == KIND_PIPE and _jet_clock >= hiss and _jet_clock < hiss + tuned(&"env/pipe_jet_sec")


## Sets the pipe's period clock (tests).
func set_jet_clock(seconds: float) -> void:
	_jet_clock = seconds
	_jet_next = tuned(&"env/pipe_hiss")
	while _jet_next <= seconds and _jet_next < tuned(&"env/pipe_hiss") + tuned(&"env/pipe_jet_sec"):
		_jet_next += JET_TICK


## True when `enemy`'s body touches the hazard.
func touches(enemy: Enemy) -> bool:
	var at := Vector2(enemy.global_position.x, enemy.global_position.z)
	var place := Vector2(global_position.x, global_position.z)
	if span > 0.0:
		# Task 105.3: along its segment (a section of the footlights).
		var along := Vector2(global_basis.x.x, global_basis.x.z).normalized() * span * 0.5
		place = Geometry2D.get_closest_point_to_segment(at, place - along, place + along)
	var near := (BARREL_REACH if kind == KIND_BARREL else reach) * _scale
	return at.distance_to(place) <= enemy.body_radius + near


## True when it would set off on `enemy` now: ready, and not the brute (§2.17).
func accepts(enemy: Enemy) -> bool:
	return is_ready() and not enemy.stops_thrown() and enemy.health != null and not enemy.health.is_dead()


## Sets the hazard off on `enemy` (its flight already ended): true when it did.
## `blame_kind`, `blame_source`: what sent it flying.
func take(enemy: Enemy, blame_kind: StringName, blame_source: Node) -> bool:
	if not accepts(enemy):
		return false
	# Its flight ends here: what the hazard does comes instead of the landing.
	enemy.end_flight()
	if kind != KIND_BARREL:
		# A barrel's blast is its own look (BLAST), no puff.
		_burst_left = BURST_SEC
		_burst.visible = true
	Events.env_took.emit(enemy, kind)
	match kind:
		KIND_PANEL:
			_spent_left = tuned(&"env/recharge")
			_shock(enemy)
			var out := HitInfo.make(enemy.health.hp + enemy.health.max_hp, blame_kind, blame_source, Vector3.ZERO, 0.0, TAGS[kind])
			out.true_damage = true
			enemy.health.invulnerable = false
			enemy.health.apply_hit(out)
		KIND_PIPE:
			_spent_left = tuned(&"env/recharge")
			enemy.hurtbox.take_hit(HitInfo.make(tuned(&"env/pipe_damage"), blame_kind, blame_source, Vector3.ZERO, 0.0, TAGS[kind]))
			if not enemy.health.is_dead():
				enemy.stun(tuned(&"env/pipe_stun"))
		KIND_BARREL:
			_explode(blame_kind, blame_source)
	return true


## The shock round the panel: neighbours stunned, the player right by it hurt.
func _shock(taken: Enemy) -> void:
	Events.sfx.emit(&"panel_shock", global_position)  # Task 47.7b, No. 59.
	var here := Vector2(global_position.x, global_position.z)
	var radius := tuned(&"env/panel_stun_radius")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other == taken or not other.is_active():
			continue
		if Vector2(other.global_position.x, other.global_position.z).distance_to(here) <= radius:
			other.stun(tuned(&"env/panel_stun"))
	for box in _hurtboxes(Layers.PLAYER_HURTBOX, tuned(&"env/panel_hero_reach")):
		if not box.get_parent() is Player:
			box.take_hit(HitInfo.make(tuned(&"env/panel_hero_damage"), HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, TAGS[kind]))


## The barrel blows: everyone within reach hurt and pushed away; it is gone.
func _explode(blame_kind: StringName, blame_source: Node) -> void:
	Events.sfx.emit(&"barrel_blast", global_position)  # Task 47.7b, No. 62.
	_gone = true
	_body.visible = false
	if _edge != null:
		_edge.visible = false
	# Task 51.6 (the author: «после взрыва красная точка над ним остаётся»): nothing
	# of it stays in the air - its fuse's glow out now, the red beacon that stood on
	# it (NeonLook's, the room's look's own node) gone with it; then its blast.
	for spark in _sparks:
		spark.visible = false
	NeonLook.drop_beacons(self, global_position)
	BLAST.play(self, tuned(&"env/barrel_radius"), _size)
	var here := global_position
	var radius := tuned(&"env/barrel_radius")
	for box in _hurtboxes(Layers.PLAYER_HURTBOX | Layers.ENEMY_HURTBOX, radius):
		var owner := box.get_parent() as Node3D
		var away := Enemy.flat(owner.global_position - here)
		var direction := away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD
		if owner is Player:
			(owner as Player).apply_knockback(direction * tuned(&"env/barrel_knockback"))
			continue
		var hero := owner is not Enemy
		box.take_hit(HitInfo.make(
			tuned(&"env/barrel_damage"), HitInfo.KIND_AREA if hero else blame_kind, null if hero else blame_source,
			direction, tuned(&"env/barrel_knockback"), TAGS[kind]
		))


func _tick_jet(delta: float) -> void:
	var period := maxf(tuned(&"env/pipe_period"), 0.1)
	var hiss := tuned(&"env/pipe_hiss")
	var jet := tuned(&"env/pipe_jet_sec")
	_jet_clock += delta
	if _jet_clock >= period:
		_jet_clock -= period
		_jet_next = hiss
		Events.sfx.emit(&"pipe_hiss", global_position)  # Task 47.7b, No. 60: the warning.
	if _jet_clock >= hiss and _jet_clock - delta < hiss:
		Events.sfx.emit(&"pipe_jet", global_position)  # No. 61: the jet.
	if _jet_clock < hiss:
		_jet_next = hiss
	while _jet_next <= _jet_clock + 0.00001 and _jet_next < hiss + jet - 0.00001:
		_blow()
		_jet_next += JET_TICK
	if _jet_mark != null:
		# Task 5 (rules §10.8, D-042): the edge only in the warning before the jet;
		# during the jet the steam alone (the author took the edge for a debug frame).
		if is_hissing():
			var edges := jet_edges()
			_jet_mark.show_lines(edges[0], edges[1], JET_EDGE, Telegraph.ALPHA_STRONG)
		else:
			_jet_mark.clear()


## The red edge of the jet's zone on the floor, as strips for Telegraph.show_lines
## ([starts, ends]): its two sides and its far end, JET_EDGE wide, their outer
## sides on the zone's border (the zone `_blow` hurts in); none across its middle.
func jet_edges() -> Array[PackedVector3Array]:
	var along := Enemy.flat(global_basis.z).normalized()
	var side := Vector3(-along.z, 0.0, along.x)
	var start := Enemy.flat(global_position) + along * 0.2
	var end := Enemy.flat(global_position) + along * (tuned(&"env/pipe_jet_length") - JET_EDGE * 0.5)
	var off := side * (JET_WIDTH - JET_EDGE) * 0.5
	var starts := PackedVector3Array([start - off, start + off, end - side * JET_WIDTH * 0.5])
	var ends := PackedVector3Array([end - off + along * JET_EDGE * 0.5, end + off + along * JET_EDGE * 0.5, end + side * JET_WIDTH * 0.5])
	return [starts, ends]


## The steam of its jet (a pipe's; null for the others).
func steam() -> SteamJet:
	return _steam


## One tick of the jet on everyone in it.
func _blow() -> void:
	var along := Enemy.flat(global_basis.z).normalized()
	var start := Enemy.flat(global_position)
	var length := tuned(&"env/pipe_jet_length")
	for box in _hurtboxes(Layers.PLAYER_HURTBOX | Layers.ENEMY_HURTBOX, length + 1.0):
		var owner := box.get_parent() as Node3D
		if owner is Player or (owner is Enemy and not (owner as Enemy).is_active()):
			continue
		var offset := Enemy.flat(owner.global_position) - start
		var ahead := offset.dot(along)
		if ahead < 0.0 or ahead > length or absf(offset.dot(Vector3(-along.z, 0.0, along.x))) > JET_WIDTH * 0.5:
			continue
		box.take_hit(HitInfo.make(tuned(&"env/pipe_jet_damage"), HitInfo.KIND_AREA, null, along, 0.0, TAGS[kind]))


## Hurtboxes on `mask` whose owner stands within `radius` (flat) of the hazard.
func _hurtboxes(mask: int, radius: float) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var shape := SphereShape3D.new()
	shape.radius = radius + 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(global_position.x, 1.0, global_position.z))
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var here := Vector2(global_position.x, global_position.z)
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_VICTIMS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var box: Hurtbox = collider
		var owner := box.get_parent() as Node3D
		if owner == null or out.has(box):
			continue
		if Vector2(owner.global_position.x, owner.global_position.z).distance_to(here) <= radius:
			out.append(box)
	return out


func _build() -> void:
	match kind:
		KIND_PANEL:
			_size = Vector3(0.6, 0.8, 0.2)
			_lift = 0.9
		KIND_PIPE:
			_size = Vector3(0.6, 2.6, 0.5)
			_lift = 0.0
		_:
			_size = Vector3(0.6, 0.9, 0.6) if model_override == "" else Vector3(0.38, 1.25, 0.38)
			_lift = 0.0
	var model_name: String = {KIND_PANEL: "electrical_panel", KIND_PIPE: "pipe_cluster", KIND_BARREL: "barrel"}[kind]
	if model_override != "":
		model_name = _office_size(model_override)
	# Rules §8г.1: a hazard is a prop - its body and its reach grow, its threshold stays.
	_scale = PropScale.of_model(model_name)
	_size *= _scale
	_body = _model(model_name, _size)
	if _body == null:
		_body = _stand_in(model_name)
	_body.position = Vector3(0.0, _lift, 0.0 if kind == KIND_BARREL else _size.z * 0.5)
	add_child(_body)
	# Task 4: a hazard reads as a thing (it sparks, it hisses, its fuse glows),
	# no striped frame round it; without its model the grey stand-in keeps one.
	if _body.name == "Stand-in":
		var framed := Vector2(BARREL_EDGE, BARREL_EDGE) if kind == KIND_BARREL else Vector2(_size.x, _size.y)
		_edge = EnvTargets.striped_frame(framed, EDGE_BAR, EDGE_DEPTH)
		_edge.name = "Edge"
		if kind == KIND_BARREL:
			_edge.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
			_edge.position = Vector3(0.0, EDGE_DEPTH * 0.5, 0.0)
		else:
			_edge.position = Vector3(0.0, _lift + _size.y * 0.5, EDGE_DEPTH * 0.5)
		add_child(_edge)
	if kind == KIND_PANEL or kind == KIND_BARREL:
		var spark_material := _glow(COLOR_SPARK)
		for index in (SPARKS if kind == KIND_PANEL else 2):
			var dot := SphereMesh.new()
			dot.radius = 0.035 if kind == KIND_PANEL else 0.05
			dot.height = dot.radius * 2.0
			dot.material = spark_material
			var spark := MeshInstance3D.new()
			spark.name = "Spark%d" % index
			spark.mesh = dot
			spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spark.visible = false
			add_child(spark)
			_sparks.append(spark)
			_spark_left.append(0.0)
	if kind == KIND_PIPE:
		for index in PUFFS:
			var material := _glow(COLOR_STEAM)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var ball := SphereMesh.new()
			ball.radius = 0.2
			ball.height = 0.4
			ball.material = material
			var puff := MeshInstance3D.new()
			puff.name = "Steam%d" % index
			puff.mesh = ball
			puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(puff)
			_puffs.append(puff)
			_puff_materials.append(material)
		_jet_mark = Telegraph.new()
		_jet_mark.name = "JetMark"
		add_child(_jet_mark)
		_steam = SteamJet.new().setup(_size.z, tuned(&"env/pipe_jet_length"), JET_WIDTH)
		add_child(_steam)
	var flash := _glow(COLOR_SPARK if kind != KIND_PIPE else COLOR_STEAM)
	flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash.albedo_color.a = 0.7
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.35
	puff_mesh.height = 0.7
	puff_mesh.material = flash
	_burst = MeshInstance3D.new()
	_burst.name = "Burst"
	_burst.mesh = puff_mesh
	_burst.position = Vector3(0.0, _lift + _size.y * 0.5, 0.0 if kind == KIND_BARREL else 0.6)
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.visible = false
	add_child(_burst)


static func _glow(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	return material


## The prop's model brought to `size` (its height), its back to the wall; null
## without the model (a clone without Git LFS).
static func _model(model_name: String, size: Vector3) -> Node3D:
	var scene := ObstacleLook.scene_of(model_name)
	if scene == null:
		return null
	var box := ObstacleLook.bounds_of(model_name)
	var scale := minf(size.y / maxf(box.size.y, 0.001), size.x / maxf(box.size.x, 0.001))
	var model := scene.instantiate() as Node3D
	model.scale = Vector3.ONE * scale
	model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	var holder := Node3D.new()
	holder.name = "Model"
	holder.add_child(model)
	return holder


## Task 71 S11: tier 3's look `model` (a server cabinet, a cooler, a pile of
## paper: office_hazards.gd) its own body and height - task 105.3 tier 4's
## too (palace_hazards.gd); `model` back.
func _office_size(model: String) -> String:
	var office := OFFICE_HAZARDS.look_of(model)
	if office.is_empty():
		office = PALACE_HAZARDS.look_of(model)
	if not office.is_empty():
		_size = office[0]
		_lift = office[1]
	return model


## The body of `model` with no file: tier 3's or 4's stand-in of its own, else grey.
func _stand_in(model: String) -> Node3D:
	var office := OFFICE_HAZARDS.stand_in(model, _size)
	if office == null:
		office = PALACE_HAZARDS.stand_in(model, _size)
	return office if office != null else _box(_size)


## Task 105.3: a bare one - no model, no sparks (its host's); its flash only.
func _build_bare() -> void:
	_size = Vector3(maxf(span, 0.2), 0.4, 0.2)
	_lift = 0.0
	_body = Node3D.new()
	_body.name = "Bare"
	add_child(_body)
	# Made in the fight (a chandelier falls): its flash's mesh and material made
	# once, kept for the game (engineering §7).
	if _bare_flash == null:
		var flash := _glow(COLOR_SPARK)
		flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flash.albedo_color.a = 0.7
		_bare_flash = SphereMesh.new()
		_bare_flash.radius = 0.35
		_bare_flash.height = 0.7
		_bare_flash.material = flash
	var puff_mesh := _bare_flash
	_burst = MeshInstance3D.new()
	_burst.name = "Burst"
	_burst.mesh = puff_mesh
	_burst.position = Vector3(0.0, 0.4, 0.0)
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.visible = false
	add_child(_burst)


static func _box(size: Vector3) -> Node3D:
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_BODY
	material.roughness = 0.7
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = Vector3(0.0, size.y * 0.5, 0.0)
	var holder := Node3D.new()
	holder.name = "Stand-in"
	holder.add_child(mesh)
	return holder

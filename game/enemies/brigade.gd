## Rules §8у (task 21, idea 5; D-062): «Бригада коммунистического труда», tier
## 2's boss - five worker robots on one chain (BrigadeWorker; the foreman the
## middle one), one bar of health «Бригада» `t2boss/hp` for them all: a hit on any
## of them goes to it (§8у.13, the critic's blocker: one action of the hero's -
## a swing, a shot, a blast, a throw - takes from the bar once, the most it did
## to any of those it touched). The wave director and the run see one enemy: this
## root (its Health; setup(), spawn_in()). The chain between them (BrigadeChain)
## by the formation; slice A: they stand in a line across the hero's way.
class_name Brigade
extends Node3D

## Its bar changed: its share of health left (0..1).
signal bar_changed(share: float)

const SCENE := "res://enemies/brigade.tscn"
const ROLE := &"brigade"
const COUNT := 5
## The foreman: the middle one of the chain.
const FOREMAN_AT := 2
## §8у.13: hits of one kind and tag within this make one action (a throw, a ram
## sweeping over ticks); a hit on a body already hit in it opens a new one.
const ACTION_SEC := 0.25
## The bar's title in the HUD (the strings table).
const BAR_TITLE := &"HUD_BRIGADE"
## Its knobs' defaults (§8у.13: 2600 health).
const TUNING: Dictionary[StringName, float] = {
	&"t2boss/hp": 2600.0,
	&"t2boss/chain_damage": 20.0,
	&"t2boss/chain_knockback": 9.0,
	&"t2boss/line_gap": 3.0,
}

## The five, the foreman at FOREMAN_AT.
var workers: Array[BrigadeWorker] = []
## The chain's pieces now.
var chains: Array[BrigadeChain] = []
var health: Health
var target: Node3D
var nav: RoomNav
## The actions on the bar: {kind, tag, at (s), frame, most, hit: {id: true}}.
var _actions: Array[Dictionary] = []
var _time: float = 0.0
var _hud: Node


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	health = get_node(^"Health") as Health
	health.max_hp = tuned(&"t2boss/hp")
	health.hp = health.max_hp
	health.changed.connect(func(_hp: float, _max: float) -> void:
		bar_changed.emit(share())
		_tell_bar())
	health.died.connect(_on_died)
	var scene := load(BrigadeWorker.SCENE) as PackedScene
	for index in COUNT:
		var worker := scene.instantiate() as BrigadeWorker
		worker.name = "Foreman" if index == FOREMAN_AT else "Worker%d" % index
		worker.foreman = index == FOREMAN_AT
		if target != null:
			worker.setup(target, nav)
		worker.position = _line_slot(index)
		add_child(worker)
		worker.health.damaged.connect(_on_worker_hit.bind(worker))
		workers.append(worker)
	for index in COUNT - 1:
		chains.append(_chain(workers[index], workers[index + 1], tuned(&"t2boss/line_gap")))
	_hud = get_tree().get_first_node_in_group(GameHud.GROUP)
	_tell_bar()
	# Moved by its spawner (out and in again): its bar told again.
	tree_entered.connect(_tell_bar)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", "", -1.0)


## The HUD's bar «Бригада» (GameHud), hidden once it is down.
func _tell_bar() -> void:
	if is_instance_valid(_hud):
		_hud.call(&"set_boss_bar", Strings.of(BAR_TITLE), share() if is_active() else -1.0)


## The spawner's (WaveDirector): the hero it is after and the room's way-finding.
func setup(p_target: Node3D, p_nav: RoomNav) -> void:
	target = p_target
	nav = p_nav
	for worker in workers:
		worker.setup(p_target, p_nav)


## The spawner's: it comes in at once (its entrance is the room's), in the
## middle of the room (the nearest open spot to it), its workers with it.
func spawn_in(_duration: float) -> void:
	if nav == null:
		return
	var middle := nav.nearest_open(nav.bounds().get_center())
	global_position = Vector3(middle.x, global_position.y, middle.y)


## True while it stands (its bar not out).
func is_active() -> bool:
	return health != null and health.hp > 0.0


## Its share of health left.
func share() -> float:
	return health.hp / health.max_hp if health != null and health.max_hp > 0.0 else 0.0


## The foreman.
func foreman() -> BrigadeWorker:
	return workers[FOREMAN_AT] if workers.size() > FOREMAN_AT else null


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_active():
		return
	_stand_in_line()


## Slice A: in a line across the way to the hero, facing him.
func _stand_in_line() -> void:
	var toward := Vector3.FORWARD
	if is_instance_valid(target):
		var flat := target.global_position - global_position
		flat.y = 0.0
		if flat.length() > 0.1:
			toward = flat.normalized()
	var across := toward.cross(Vector3.UP).normalized()
	var gap := tuned(&"t2boss/line_gap")
	for index in workers.size():
		var worker := workers[index]
		worker.goal = global_position + across * (float(index) - float(COUNT - 1) * 0.5) * gap
		worker.speed = 2.0
		worker.look_at_way = toward
	for chain in chains:
		chain.moving = false


func _line_slot(index: int) -> Vector3:
	return Vector3((float(index) - float(COUNT - 1) * 0.5) * tuned(&"t2boss/line_gap"), 0.0, 0.0)


func _chain(from: BrigadeWorker, to: BrigadeWorker, length: float) -> BrigadeChain:
	var chain := BrigadeChain.new()
	chain.name = "Chain_%s_%s" % [from.name, to.name]
	chain.a = from
	chain.b = to
	chain.length = length
	chain.damage = tuned(&"t2boss/chain_damage")
	chain.knockback = tuned(&"t2boss/chain_knockback")
	chain.source = self
	add_child(chain)
	return chain


## §8у.13: a hit on `worker` - its body topped up, the bar taking what this hit
## adds to the most of its action.
func _on_worker_hit(hit: HitInfo, worker: BrigadeWorker) -> void:
	worker.refill()
	if not is_active():
		return
	var amount := bar_amount(hit, worker)
	if amount > 0.0:
		health.apply_hit(HitInfo.make(amount, hit.kind, hit.source, hit.direction, 0.0, hit.tag))


## What a hit of `hit.amount` on `worker` takes from the bar (§8у.13): its
## action (one kind and tag in this physics frame, or within ACTION_SEC, no body
## twice) takes its most once.
func bar_amount(hit: HitInfo, worker: Node) -> float:
	var frame := Engine.get_physics_frames()
	var id := worker.get_instance_id()
	var found: Dictionary = {}
	for action in _actions:
		var same: bool = StringName(action["kind"]) == hit.kind and StringName(action["tag"]) == hit.tag
		var near: bool = int(action["frame"]) == frame or (hit.kind != HitInfo.KIND_MELEE and _time - float(action["at"]) <= ACTION_SEC)
		if same and near and not (action["hit"] as Dictionary).has(id):
			found = action
			break
	if found.is_empty():
		found = {"kind": hit.kind, "tag": hit.tag, "at": _time, "frame": frame, "most": 0.0, "hit": {}}
		_actions.append(found)
	(found["hit"] as Dictionary)[id] = true
	var adds := maxf(hit.amount - float(found["most"]), 0.0)
	found["most"] = maxf(float(found["most"]), hit.amount)
	# The old actions go (a second is enough).
	_actions = _actions.filter(func(action: Dictionary) -> bool: return _time - float(action["at"]) <= 1.0)
	return adds


func _on_died(_hit: HitInfo) -> void:
	_tell_bar()
	for chain in chains:
		chain.moving = false
	for worker in workers:
		worker.goal = worker.global_position
		worker.speed = 0.0

## «Синтез Корчатова» (rules §8яб.2, §8яб.8): a core thrown at the aim point (throw_flight.gd), in the air
## `mod/synth_flight` s with its blast's circle and timer on the floor from the throw (§8яд section 2); down, it
## draws the enemies within `mod/synth_pull_radius` for `mod/synth_pull_sec` (at `mod/synth_pull` m/s at the rim,
## a third of it at the middle; one the pulls move at half - Traits.HALF_PULL - at half; none no pull moves), then
## blasts: `mod/synth_damage` and a throw away within `mod/synth_radius`. Always overclocked (ModuleDb): its numbers
## its own. Its look: throw_look.gd, ChamberFx.
extends ModuleEffect

const THROWS := preload("res://drum/throw_flight.gd")
const LOOK := preload("res://drum/throw_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"mod/synth_flight": 0.5,
	&"mod/synth_pull_radius": 6.0,
	&"mod/synth_pull": 6.0,
	&"mod/synth_pull_sec": 1.5,
	&"mod/synth_radius": 5.0,
	&"mod/synth_damage": 60.0,
	&"mod/synth_knockback": 16.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"mod/synth_radius": Knob.REACH,
	&"mod/synth_pull_radius": Knob.REACH,
}
## What it throws (its landing's kind, ModuleEffect.landed).
const THROW_KIND := &"core"
## The pull at the core's middle: this share of its speed at the rim; nearer than NEAR it pulls no more.
const MIDDLE_SHARE := 0.33
const NEAR := 0.3
## One the pulls move at half (Traits.HALF_PULL) comes at this share.
const HALF := 0.5
## The core lies this high on the floor.
const LYING := 0.22
## Its sounds (SfxPlayer): the pull as it lands, the blast.
const PULL_SOUND := &"synth_shot"
const BLAST_SOUND := &"synth_blast"

## The cores in the air, and down drawing.
var _throws: Array[Core] = []
var _cores: Array[Core] = []
## Game seconds of its own (the core's pulse).
var _clock: float = 0.0


## A core thrown: its flight, then where it lies, its time left, its shot (scales, metres), its body and its timer.
class Core:
	extends RefCounted
	var thrown: THROWS.Thrown
	var at: Vector3 = Vector3.ZERO
	var left: float = 0.0
	var shot: Shot
	var node: MeshInstance3D
	var timer: Node3D


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	var flight := _tune(shot, &"mod/synth_flight")
	var core := Core.new()
	core.shot = shot
	core.thrown = THROWS.Thrown.launch(shot, THROW_KIND, flight, true)
	core.node = core.thrown.node
	core.at = core.thrown.to
	core.timer = LOOK.SynthTimer.make(core.at, _tune(shot, &"mod/synth_radius"), maxf(flight, THROWS.MIN_FLIGHT) + _tune(shot, &"mod/synth_pull_sec"))
	shot.stage.add_child(core.timer)
	_throws.append(core)


func advance(delta: float) -> void:
	_clock += delta
	for index: int in range(_throws.size() - 1, -1, -1):
		var core := _throws[index]
		if not core.thrown.step(delta):
			continue
		_throws.remove_at(index)
		_land(core)
	for index: int in range(_cores.size() - 1, -1, -1):
		_advance_core(index, _cores[index], delta)


## The cores in the air and those down go with the last room, unblown.
func new_room() -> void:
	for core: Core in _throws + _cores:
		if is_instance_valid(core.node):
			core.node.queue_free()
		# Its timer frees itself as its time runs out, up to a frame before the core blows.
		if is_instance_valid(core.timer):
			core.timer.queue_free()
	_throws.clear()
	_cores.clear()


## While a core flies: its landing's point (its circle is its timer's, there from the throw).
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for core: Core in _throws:
		core.thrown.add_mark(out, 0.0)
	return out


## §8яб.2: whether a core draws `enemy` (not one of Traits.NO_PULL).
func drawn(enemy: Actor) -> bool:
	return not enemy.has_trait(Traits.NO_PULL)


## Down: it starts drawing, its body left on the floor.
func _land(core: Core) -> void:
	var shot := core.shot
	var at := core.at
	landed.emit(THROW_KIND, at)
	Events.sfx.emit(PULL_SOUND, Vector3.INF)
	if is_instance_valid(core.node):
		core.node.global_position = at + Vector3(0.0, LYING, 0.0)
	core.left = _tune(shot, &"mod/synth_pull_sec")
	_cores.append(core)
	shot.traces.ring(at, _tune(shot, &"mod/synth_pull_radius"), ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 1.0)
	# Rules §8яб.8, §8яд.5в: white streaks drawn into the core while it pulls.
	ChamberFx.funnel(shot.stage, at, _tune(shot, &"mod/synth_pull_radius"), _tune(shot, &"mod/synth_pull_sec"))


func _advance_core(index: int, core: Core, delta: float) -> void:
	var shot := core.shot
	core.left -= delta
	if core.left > 0.0:
		_draw_to(shot, core.at)
		if is_instance_valid(core.node):
			LOOK.pulse(core.node, clampf(1.0 - core.left / maxf(_tune(shot, &"mod/synth_pull_sec"), 0.01), 0.0, 1.0), _clock)
		return
	_cores.remove_at(index)
	if is_instance_valid(core.node):
		core.node.queue_free()
	# §8яд: its timer goes with it.
	if is_instance_valid(core.timer):
		core.timer.queue_free()
	_blast(shot, core.at)
	# Rules §8яд.5в: its blast - a mini atomic one, white and grey.
	ChamberFx.synth_blast(shot.stage, core.at, _tune(shot, &"mod/synth_radius"))
	Events.sfx.emit(BLAST_SOUND, Vector3.INF)
	blasted.emit(core.at)


## §8яб.2: the enemies round the core drawn to it, stronger at the rim.
func _draw_to(shot: Shot, at: Vector3) -> void:
	var reach := _tune(shot, &"mod/synth_pull_radius")
	for enemy: Actor in shot.targets():
		if enemy is not Enemy or not drawn(enemy):
			continue
		var to := Shot.flat(at) - Shot.flat(enemy.global_position)
		if to.length() > reach or to.length() < NEAR:
			continue
		var speed := _tune(shot, &"mod/synth_pull") * lerpf(MIDDLE_SHARE, 1.0, to.length() / maxf(reach, 0.01))
		if enemy.has_trait(Traits.HALF_PULL):
			speed *= HALF
		(enemy as Enemy).pull(to.normalized() * speed)


## The blast at `centre`: everyone within its radius hurt and thrown away from it.
func _blast(shot: Shot, centre: Vector3) -> void:
	var middle := Shot.flat(centre)
	var radius := _tune(shot, &"mod/synth_radius")
	var damage := _tune(shot, &"mod/synth_damage")
	var knockback := _tune(shot, &"mod/synth_knockback")
	for enemy: Actor in shot.targets():
		var offset := Shot.flat(enemy.global_position) - middle
		if offset.length() > radius:
			continue
		var away := shot.aim() if offset.length() < Shot.POINT_BLANK else offset.normalized()
		shot.strike(enemy, damage, away, knockback)
	shot.traces.ring(middle, radius, ChamberFx.FLASH_WHITE, Shot.TRACES.TRACE_SEC, 0.2)


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, TUNING[key])

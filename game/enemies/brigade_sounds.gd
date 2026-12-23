## The Brigade's moments heard where it stands (§13.8, the ids of EnemySfx): the march's loop while a formation
## runs, a regroup, the chain taut, a break, the klaxon of a phase, the bell of the plan, a billet's toss, a stunned
## worker, its collapse - asked on the bus (Events.sfx, sfx_loop) by its own signals. Wired as it comes into a room
## (its first break silent). No class_name: preload("res://enemies/brigade_sounds.gd").
extends RefCounted


static func listen(brigade: Brigade) -> void:
	var march := func(on: bool) -> void: Events.sfx_loop.emit(&"brigade_march_loop", brigade, on)
	var at := func() -> Vector3: return brigade.global_position if is_instance_valid(brigade) else Vector3.ZERO
	brigade.formation_started.connect(func(_form: Brigade.Form) -> void:
		march.call(false)
		Events.sfx.emit(&"brigade_regroup", at.call()))
	brigade.formation_run.connect(func(_form: Brigade.Form) -> void:
		Events.sfx.emit(&"chain_taut", at.call())
		march.call(true))
	brigade.formation_torn.connect(func() -> void: march.call(false))
	brigade.break_started.connect(func(_seconds: float) -> void:
		march.call(false)
		Events.sfx.emit(&"brigade_break", at.call()))
	brigade.phase_changed.connect(func(_phase: int) -> void: Events.sfx.emit(&"brigade_klaxon", at.call()))
	brigade.plan_done.connect(func() -> void: Events.sfx.emit(&"shift_bell", at.call()))
	# Its billet thrown as the shooter's bottle (its break - the bottle's, BottleLook).
	brigade.threw.connect(func(billet: BrigadeBillet) -> void: Events.sfx.emit(&"bottle_throw", billet.global_position if is_instance_valid(billet) and billet.is_inside_tree() else at.call()))
	brigade.worker_stunned.connect(func(worker: Node3D) -> void: Events.sfx.emit(&"robot_power_down", worker.global_position))
	brigade.health.died.connect(func(_hit: HitInfo) -> void:
		march.call(false)
		Events.sfx.emit(&"brigade_collapse", at.call()))

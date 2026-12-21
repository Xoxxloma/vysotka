## Task 71: a clerk of «Отдел» (tier 3's crowd) on its own model. The three of the
## concept are three models of one rig (assets/characters/department: terminal.glb,
## projector.glb, tablets.glb, each with its floor at the origin), each its own
## folder here - department_terminal, department_projector, department_tablets.
## Task 94 (the author: «тройку разобьем на одиночек и у них будет три модели вместо
## одной»; the lead: «облик каждый раз случайный»): `clerk` (0-2) picks the model
## before it loads; -1 (as spawned by default) - one of the three at random, the
## same numbers on each. Its attack is the model's Department_Strike: the windup,
## the lunge at 1.08 s (frame 27 at 25 fps, tools/models/department.py), back by 2 s.
class_name DepartmentLook
extends Tier3Look

const CLERKS: Array[StringName] = [&"department_terminal", &"department_projector", &"department_tablets"]
const STRIKE_CLIP := "Department_Strike"
const HIT_SEC := 1.08

## Which of the three (CLERKS); -1: one of them at random.
@export var clerk: int = -1


func _ready() -> void:
	if clerk < 0 or clerk >= CLERKS.size():
		# A look's chance (the global one): no part of the run's draws.
		clerk = randi() % CLERKS.size()
	model_name = CLERKS[clerk]
	super._ready()


func _run_path() -> String:
	return RUN_FAST


func _own_attack() -> String:
	return STRIKE_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(HIT_SEC, clip.length) if clip != null else 0.0


## A clerk is a creep (task 94): its windup (Creep.windup_left()) shows on the
## strike's clip; its lunge is called by Department itself (strike).
func _drive(delta: float) -> void:
	if host != null and has_model() and mode == Mode.MOVE and host.has_method(&"windup_left"):
		var left := float(host.call(&"windup_left"))
		if left > 0.0:
			windup(left)
	super._drive(delta)

## Task 71: a clerk of «Отдел» (tier 3's crowd; design.md §8ям, п. 4: they walk in
## threes and strike at once) on its own model. The three of the concept are three
## models of one rig (assets/characters/department: terminal.glb, projector.glb,
## tablets.glb, each with its floor at the origin), each its own folder here -
## department_terminal, department_projector, department_tablets: a trio is three
## enemies, one of each. Its host's squad_index() (0-2, when it has one at entry),
## else `clerk` (0-2) picks the model before it loads; -1 (as spawned by default)
## takes the next in turn, so three spawned together are the three. Its attack is the model's Department_Strike: the shared windup, the lunge
## at 1.08 s (frame 27 at 25 fps, tools/models/department.py), back by 2 s.
class_name DepartmentLook
extends Tier3Look

const CLERKS: Array[StringName] = [&"department_terminal", &"department_projector", &"department_tablets"]
const STRIKE_CLIP := "Department_Strike"
const HIT_SEC := 1.08

## Which of the three (CLERKS); -1: the next in turn.
@export var clerk: int = -1

static var _next_clerk: int = 0


func _ready() -> void:
	# Its place in its trio (Department.squad_index(), game-developer B's S3) when known.
	var body := _find_host()
	if body != null and body.has_method(&"squad_index"):
		var index := int(body.call(&"squad_index"))
		if index >= 0:
			clerk = index % CLERKS.size()
	if clerk < 0 or clerk >= CLERKS.size():
		clerk = _next_clerk
		_next_clerk = (_next_clerk + 1) % CLERKS.size()
	model_name = CLERKS[clerk]
	super._ready()


func _run_path() -> String:
	return RUN_FAST


func _own_attack() -> String:
	return STRIKE_CLIP


func _hit_at(clip: Animation) -> float:
	return minf(HIT_SEC, clip.length) if clip != null else 0.0


## A clerk alone is a creep (S3): its own windup (Creep.windup_left()) shows on the
## strike's clip as the squad's does; the squad's windup and every lunge are called
## by Department itself (windup, strike).
func _drive(delta: float) -> void:
	if host != null and has_model() and mode == Mode.MOVE and host.has_method(&"windup_left"):
		var left := float(host.call(&"windup_left"))
		if left > 0.0:
			windup(left)
	super._drive(delta)

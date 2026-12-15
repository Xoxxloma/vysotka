## The runner (task 38, the lead after dev2's find): a test that ends with the tree
## paused inside a physics tick has its cleanup at the idle frame. A cleanup's
## unpause inside the tick let the step run with the tick's flush of the bodies'
## states skipped (the physics server stopped while paused): Godot Physics put
## each awake RigidBody3D in its state query list a second time - «Condition
## "p_elem->_root" is true» (self_list.h:46) once a body, and the tests' step fails
## on an ERROR. test_integ_look22 after test_host27c: its cleanup unpaused with the
## Host copy's floor chips still flying under the root. The game unpauses from its
## UI, between the ticks: never there.
extends TestCase


## The engine's errors while this file runs.
class Errors:
	extends Logger

	var seen := PackedStringArray()
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		seen.append("%s:%d %s" % [file, line, code])
		_lock.unlock()


var _errors: Errors
var _body: RigidBody3D


func cleanup() -> void:
	tree.paused = false
	super()


## Another's body awake in the world (as the copy's chips, not this test's: it
## outlives the cleanup), the tree paused from an idle frame, the test's end
## inside a physics tick.
func test_paused_at_its_end_a_body_awake() -> bool:
	_errors = Errors.new()
	OS.add_logger(_errors)
	_body = RigidBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	_body.add_child(shape)
	tree.root.add_child(_body)
	_body.linear_velocity = Vector3(1.0, 3.0, 0.0)
	await physics_frames(3)
	await frames(1)
	tree.paused = true
	await frames(3)
	await physics_frames(1)
	check(tree.paused and Engine.is_in_physics_frame(), "control: paused, inside a physics tick")
	check(not _body.sleeping, "control: the body awake")
	return true


## Its cleanup unpaused: no error of the engine's.
func test_its_cleanup_unpaused_no_error() -> bool:
	await physics_frames(2)
	var seen := Array(_errors.seen if _errors != null else PackedStringArray())
	var doubled := seen.filter(func(text: String) -> bool: return text.contains("p_elem->_root"))
	check(_errors != null, "control: the errors heard")
	check(doubled.is_empty(), "no «p_elem->_root» once a body: %s" % [doubled])
	if _errors != null:
		OS.remove_logger(_errors)
	if is_instance_valid(_body):
		_body.queue_free()
	return true

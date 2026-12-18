extends TestCase
## Task 78.1 (docs/tasks/78_difficulty_length.md, «Что решено»; the author: «можно
## попробовать»): a plain punch cuts only the first `creep/cut_share` 0.5 of the
## creep's windup; after it, and in the lunge, the attack goes on - the third of a
## series, the strike out of a dash, the strong strike cut it whatever the share. As
## the windup can no longer be cut its zone lights up, its red the same. 1 - any
## punch cuts, nothing lights, as before. The shock-worker and «Отдел» share it.
## TestCase pins the share 1 (the old rule): the knob is set here.

const SCENES: Dictionary[StringName, PackedScene] = {
	&"creep": preload("res://enemies/creep.tscn"),
	&"shock": preload("res://enemies/shock.tscn"),
	&"department": preload("res://enemies/department.tscn"),
}
const HP_KEYS: Dictionary[StringName, StringName] = {&"creep": &"creep/hp", &"shock": &"shock/hp", &"department": &"dept/hp"}
const SOURCE := &"test_creep_cut78"
## The rule's numbers (the task): the share and the plain zone's fill.
const SHARE := 0.5
const PLAIN_FILL := 0.3


## Stand-in for the player: a body with Health and a Hurtbox the creep attacks.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		add_to_group(&"player")
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100000.0
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		hurtbox.add_child(collider)
		add_child(hurtbox)


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A creep of `kind` that keeps attacking a target 1.6 m away and does not die of
## punches nor turn hard (its poise off: the rule here is the share alone).
func _creep(kind: StringName, share: float) -> Creep:
	_knob(HP_KEYS[kind], 100000.0)
	_knob(&"creep/poise_staggers", 0.0)
	_knob(&"creep/cut_share", share)
	var target := TargetStub.new()
	target.position = Vector3(0.0, 0.0, -1.6)
	add_node(target)
	var creep := SCENES[kind].instantiate() as Creep
	creep.setup(target, null)
	add_node(creep)
	return creep


func _hit(creep: Creep, tag: StringName = &"", push: bool = false) -> void:
	var hit := HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, tag)
	hit.strike_push = push
	creep.hurtbox.take_hit(hit)


## Waits for a fresh windup, then `share` of it gone by (by the creep's own windup).
func _into_windup(creep: Creep, share: float) -> bool:
	for i in 240:
		if creep.state == Creep.State.WINDUP and not creep.is_stunned() and creep.windup_left() > creep.tune(&"creep/windup") - 0.02:
			break
		await physics_frames(1)
	if creep.state != Creep.State.WINDUP:
		return false
	var total := creep.tune(&"creep/windup")
	while creep.state == Creep.State.WINDUP and total - creep.windup_left() < share * total:
		await physics_frames(1)
	return creep.state == Creep.State.WINDUP


func _into_lunge(creep: Creep) -> bool:
	for i in 240:
		if creep.state == Creep.State.LUNGE:
			return true
		await physics_frames(1)
	return false


## The fills drawn by the creep's telegraph now (the alphas of its surfaces' colours, red ones).
func _fills(creep: Creep) -> Array[float]:
	var out: Array[float] = []
	var mesh := creep.telegraph.mesh as ImmediateMesh
	for surface in mesh.get_surface_count():
		var colours: PackedColorArray = mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
		for colour in colours:
			check(colour.r > 0.5 and colour.g < 0.4 and colour.b < 0.4, "the zone's colour the red of danger: %s" % colour)
			if not out.has(snappedf(colour.a, 0.01)):
				out.append(snappedf(colour.a, 0.01))
	return out


func test_the_knobs() -> bool:
	var creep := _creep(&"creep", 1.0)
	await physics_frames(1)
	check(Tuning.has_key(&"creep/cut_share"), "creep/cut_share registered")
	check_near(Tuning.default_of(&"creep/cut_share"), SHARE, "78.1: the share 0.5 by default")
	check(Tuning.has_key(&"creep/lit_fill"), "creep/lit_fill registered")
	check(Tuning.default_of(&"creep/lit_fill") > PLAIN_FILL + 0.1, "the lit fill brighter than the plain zone's %.2f: %.2f" % [PLAIN_FILL, Tuning.default_of(&"creep/lit_fill")])
	check(creep != null, "control: a creep")
	return true


## 0.5: a plain punch early in the windup cuts it; late, it does not - the blow comes.
func test_a_plain_punch_cuts_only_the_first_half() -> bool:
	for kind: StringName in SCENES:
		var early := _creep(kind, SHARE)
		check(await _into_windup(early, 0.15), "%s: control - in its windup" % kind)
		_hit(early)
		check(early.is_stunned() and early.state != Creep.State.WINDUP, "%s: a plain punch at 15 %% of the windup cuts it (state %d)" % [kind, early.state])
		var late := _creep(kind, SHARE)
		check(await _into_windup(late, 0.7), "%s: control - 70 %% of its windup" % kind)
		var hp := late.health.hp
		_hit(late)
		check(late.health.hp < hp, "%s: the punch's damage goes through" % kind)
		check(not late.is_stunned() and late.state == Creep.State.WINDUP, "%s: a plain punch at 70 %% does not cut it (state %d)" % [kind, late.state])
		check(await _into_lunge(late), "%s: the lunge comes" % kind)
		_hit(late)
		check(not late.is_stunned() and late.state == Creep.State.LUNGE, "%s: a plain punch in the lunge does not cut it" % kind)
	return true


## Late in the windup the heavy blows cut it all the same.
func test_the_heavy_blows_cut_it_always() -> bool:
	var blows := {
		"the third of a series": [Fists.FINISHER_TAG, false],
		"the strike out of a dash": [Fists.DASH_STRIKE_TAG, false],
		"the strong strike": [Strike.TAG, false],
		"«Наскок»'s push": [&"", true],
	}
	for kind: StringName in [&"creep", &"shock"]:
		for name: String in blows:
			var creep := _creep(kind, SHARE)
			check(await _into_windup(creep, 0.8), "%s: control - 80 %% of its windup" % kind)
			_hit(creep, blows[name][0], blows[name][1])
			check(creep.is_stunned() and creep.state != Creep.State.WINDUP, "%s: %s cuts it late" % [kind, name])
	return true


## 1 - as before: any punch late in the windup and in the lunge cuts; nothing lights.
func test_one_is_the_old_rule() -> bool:
	var late := _creep(&"creep", 1.0)
	check(await _into_windup(late, 0.9), "control: 90 % of the windup")
	check(not late.is_locked(), "1: never locked")
	_hit(late)
	check(late.is_stunned(), "1: a plain punch at 90 % cuts it")
	var lunging := _creep(&"creep", 1.0)
	check(await _into_lunge(lunging), "control: its lunge")
	_hit(lunging)
	check(lunging.is_stunned(), "1: a plain punch in the lunge cuts it")
	return true


## As the windup locks its zone lights up - brighter, the same red; before, the plain fill.
func test_the_zone_lights_up_as_it_locks() -> bool:
	for kind: StringName in SCENES:
		var creep := _creep(kind, SHARE)
		check(await _into_windup(creep, 0.2), "%s: control - 20 %% of its windup" % kind)
		check(not creep.is_locked(), "%s: not locked at 20 %%" % kind)
		var before := _fills(creep)
		var lit := Tuning.f(&"creep/lit_fill", 0.6)
		check(before.has(snappedf(PLAIN_FILL, 0.01)) and not before.has(snappedf(lit, 0.01)), "%s: the plain fill before the lock: %s" % [kind, before])
		while creep.state == Creep.State.WINDUP and creep.tune(&"creep/windup") - creep.windup_left() < 0.6 * creep.tune(&"creep/windup"):
			await physics_frames(1)
		check(creep.is_locked(), "%s: locked past half of its windup" % kind)
		var after := _fills(creep)
		check(after.has(snappedf(lit, 0.01)), "%s: the lit fill %.2f drawn: %s" % [kind, lit, after])
	return true

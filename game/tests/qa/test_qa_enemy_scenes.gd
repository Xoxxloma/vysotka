## docs/engineering.md §2.6 and docs/ARCHITECTURE.md «Слои физики», «Урон: один путь»: every enemy's
## scene has one build - the Enemy's body on the enemies' body layer with its shape, its Health, its
## Hurtbox on the enemies' hurtbox layer feeding that Health, the Visual the enemy turns and flashes.
## A scene of enemies/ made after enemies/enemy_base.tscn inherits it; the scenes made before it
## (OLD_SCENES) keep the same build on their own, their known departures in DEPARTURES.
extends TestCase

const DIR := "res://enemies/"
const BASE := "res://enemies/enemy_base.tscn"
const ENEMY_SCRIPT := preload("res://enemies/enemy.gd")
## ARCHITECTURE.md «Слои физики»: bit 3 enemy_body, bit 5 enemy_hurtbox; a hurtbox looks for nothing.
const ENEMY_BODY := 1 << 2
const ENEMY_HURTBOX := 1 << 4
## The parts of the build, each checked on its own.
const PARTS: Array[StringName] = [&"body", &"shape", &"health", &"hurtbox", &"visual"]
## The scenes of enemies/ made before the base: they keep the build without inheriting it. The list
## only shrinks - a scene moved onto the base or deleted goes out of it.
const OLD_SCENES: Array[String] = [
	"ballerina.tscn", "bell_singer.tscn", "boss.tscn", "brigade.tscn", "brigade_worker.tscn",
	"brute.tscn", "chief.tscn", "copier.tscn", "corps_ballet.tscn", "courier.tscn", "creep.tscn",
	"department.tscn", "dummy.tscn", "fixer.tscn", "fused.tscn", "host.tscn", "host_antenna.tscn",
	"host_copy.tscn", "house_core.tscn", "inspector.tscn", "jumper.tscn", "kadrovik.tscn",
	"kamikaze.tscn", "loader.tscn", "nomenklatura.tscn", "phantom_creep.tscn", "phantom_shooter.tscn",
	"piano.tscn", "roof_antenna.tscn", "shock.tscn", "shooter.tscn", "shredder.tscn", "support.tscn",
	"trumpeter.tscn", "typist.tscn", "violinist.tscn", "welder.tscn",
]
## The old scenes' departures from the build, meant by their rules (docs/qa/acceptance.md, 111 (3.4)):
## scene -> part -> why. Each must still depart: one that keeps the build goes out of the list.
const DEPARTURES: Dictionary[String, Dictionary] = {
	"host.tscn": {
		&"body": "§8яе.2: the Host is a hologram - no body on any layer",
		&"shape": "§8яе.2: nothing walks into the hologram - no body shape",
		&"hurtbox": "§8яе.2: blows and shots go through him - his hurtbox off every layer",
	},
	"dummy.tscn": {
		&"visual": "the training dummy: its mesh and HP label at its root, nothing turns or rises",
	},
}


## The base itself: Enemy's own script on the root, inheriting nothing, every part of the build.
func test_the_base_has_the_enemy_s_build() -> bool:
	check(ResourceLoader.exists(BASE), "%s is there" % BASE)
	if not ResourceLoader.exists(BASE):
		return true
	check(_bases(BASE).is_empty(), "the base inherits no scene")
	var node := (load(BASE) as PackedScene).instantiate()
	check((node.get_script() as Script) == ENEMY_SCRIPT, "the base's root runs Enemy's own script")
	var enemy := node as Enemy
	if enemy != null:
		for part in PARTS:
			var wrong := _part(enemy, part)
			check(wrong.is_empty(), "the base's %s: %s" % [part, wrong])
	node.free()
	return true


## §2.6: every Enemy scene of enemies/ has the build, part by part; the old scenes' DEPARTURES depart
## still. The Brigade is no Enemy (a crew's leader node) and has no build to keep.
func test_every_enemy_scene_has_the_build() -> bool:
	var enemies := 0
	for file in _scenes():
		var node := (load(DIR + file) as PackedScene).instantiate()
		var enemy := node as Enemy
		if enemy != null:
			enemies += 1
			var meant: Dictionary = DEPARTURES.get(file, {})
			for part in PARTS:
				var wrong := _part(enemy, part)
				if meant.has(part):
					check(not wrong.is_empty(), "%s %s keeps the build now - take it out of DEPARTURES (%s)" % [file, part, meant[part]])
				else:
					check(wrong.is_empty(), "%s %s: %s" % [file, part, wrong])
		node.free()
	for file: String in DEPARTURES:
		check(_scenes().has(file), "DEPARTURES names %s, a scene of enemies/" % file)
	check(enemies >= 30, "the enemies' scenes were read (%d)" % enemies)
	return true


## §2.6: a scene not among OLD_SCENES inherits the base (itself or through a scene that does); the
## list names only scenes there. The inheritance read here sees the phantom's creep under it.
func test_a_new_enemy_scene_inherits_the_base() -> bool:
	var phantom := _bases(DIR + "phantom_creep.tscn")
	check(phantom.has(DIR + "creep.tscn") and not phantom.has(BASE), "phantom_creep inherits creep, not the base: %s" % [phantom])
	var scenes := _scenes()
	for file in OLD_SCENES:
		check(scenes.has(file), "OLD_SCENES names %s, a scene of enemies/ - take a gone one out" % file)
	for file in scenes:
		if file == BASE.get_file() or OLD_SCENES.has(file):
			continue
		check(_bases(DIR + file).has(BASE), "%s is new: it inherits %s (§2.6), it inherits %s" % [file, BASE, _bases(DIR + file)])
	return true


# --- the build ------------------------------------------------------------------------------------

## What is wrong with `part` of the build on `enemy` ("" when nothing).
static func _part(enemy: Enemy, part: StringName) -> String:
	match part:
		&"body":
			return _body(enemy)
		&"shape":
			return _shape(enemy)
		&"health":
			return "" if enemy.get_node_or_null(^"Health") is Health else "no Health child"
		&"hurtbox":
			return _hurtbox(enemy)
		&"visual":
			return _visual(enemy)
	return "no such part"


## The body on the enemies' body layer, colliding as the base's does.
static func _body(enemy: Enemy) -> String:
	var wrong := PackedStringArray()
	if enemy.collision_layer != ENEMY_BODY:
		wrong.append("layer %d, not enemy_body %d" % [enemy.collision_layer, ENEMY_BODY])
	var mask := _base_mask()
	if enemy.collision_mask != mask:
		wrong.append("mask %d, not the base's %d" % [enemy.collision_mask, mask])
	return "; ".join(wrong)


## The body's capsule (a CollisionShape3D child), its radius the enemy's body_radius.
static func _shape(enemy: Enemy) -> String:
	var holder := enemy.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if holder == null or holder.disabled:
		return "no body shape"
	var capsule := holder.shape as CapsuleShape3D
	if capsule == null:
		return "body shape %s, not a capsule" % (holder.shape.get_class() if holder.shape != null else "none")
	if not is_equal_approx(capsule.radius, enemy.body_radius):
		return "capsule radius %.3f, body_radius %.3f" % [capsule.radius, enemy.body_radius]
	return ""


## The Hurtbox on the enemies' hurtbox layer, looking for nothing, struck (monitorable), with a shape,
## feeding the enemy's own Health.
static func _hurtbox(enemy: Enemy) -> String:
	var box := enemy.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return "no Hurtbox child"
	var wrong := PackedStringArray()
	if box.collision_layer != ENEMY_HURTBOX:
		wrong.append("layer %d, not enemy_hurtbox %d" % [box.collision_layer, ENEMY_HURTBOX])
	if box.collision_mask != 0 or box.monitoring:
		wrong.append("looks for bodies (mask %d, monitoring %s)" % [box.collision_mask, box.monitoring])
	if not box.monitorable:
		wrong.append("not monitorable: no attack finds it")
	var holder := box.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if holder == null or holder.shape == null or holder.disabled:
		wrong.append("no shape")
	if box.health == null or box.health != enemy.get_node_or_null(^"Health"):
		wrong.append("feeds no Health of its enemy")
	return "; ".join(wrong)


## The Visual (a Node3D child) is the enemy's `visual`, and the mesh that flashes is inside it.
static func _visual(enemy: Enemy) -> String:
	var visual := enemy.get_node_or_null(^"Visual") as Node3D
	if visual == null:
		return "no Visual child"
	if enemy.visual != visual:
		return "its visual is not the Visual child"
	if enemy.flash_mesh == null or not visual.is_ancestor_of(enemy.flash_mesh):
		return "its flash_mesh is not inside Visual"
	return ""


static func _base_mask() -> int:
	var node := (load(BASE) as PackedScene).instantiate() as CollisionObject3D
	var mask := node.collision_mask if node != null else -1
	if node != null:
		node.free()
	return mask


# --- scenes -----------------------------------------------------------------------------------------

## The scenes `path` inherits, the nearest first (empty: it inherits none).
static func _bases(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var packed := load(path) as PackedScene
	while packed != null and packed.get_state().get_node_count() > 0:
		packed = packed.get_state().get_node_instance(0)
		if packed != null:
			out.append(packed.resource_path)
	return out


static func _scenes() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(DIR):
		if file.get_extension() == "tscn":
			out.append(file)
	out.sort()
	return out

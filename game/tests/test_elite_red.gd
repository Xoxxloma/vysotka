## Rules §7 (D-043, task 6), the elite: an ordinary role, 1.2 times as big, twice
## the health, hitting 1.3 times as hard (every damage of its role, and the
## shooter's bottle and fire); no gold any more - its body's red glows brighter,
## its augmentation glows red, its spot under the feet is a deeper red, bigger;
## «ЭЛИТА» when it comes.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")

var _captions: Array[String] = []


func cleanup() -> void:
	super.cleanup()
	if Events.caption_requested.is_connected(_on_caption):
		Events.caption_requested.disconnect(_on_caption)


func _on_caption(text: String, _kind: StringName) -> void:
	_captions.append(text)


func _spawn(scene: PackedScene, elite: bool, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	if elite:
		enemy.make_elite()
	enemy.position = at
	add_node(enemy)
	return enemy


func test_an_elite_is_bigger_stronger_and_hits_harder() -> bool:
	_captions = []
	Events.caption_requested.connect(_on_caption)
	var plain := _spawn(CREEP_SCENE, false, Vector3(-3.0, 0.0, 0.0))
	var elite := _spawn(CREEP_SCENE, true, Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	check_near(elite.visual.scale.x, 1.2, "§7 1.2 times as big", 0.001)
	check_near(elite.health.max_hp, plain.health.max_hp * 2.0, "twice the health", 0.001)
	check_near(elite.tune(&"creep/damage"), plain.tune(&"creep/damage") * 1.3, "§7 its blow 1.3 times as hard", 0.001)
	check_near(elite.tune(&"creep/speed"), plain.tune(&"creep/speed"), "its speed its role's", 0.001)
	check_near(elite.tune(&"enemy/wall_slam_damage"), plain.tune(&"enemy/wall_slam_damage"), "what it takes from a wall not scaled", 0.001)
	check_near(Enemy.damage_scale_of(elite), 1.3, "its bottle and fire scaled too", 0.001)
	check_near(Enemy.damage_scale_of(plain), 1.0, "an ordinary one's not", 0.001)
	check_near(Enemy.damage_scale_of(null), 1.0, "nobody's not", 0.001)
	check(_captions.has("ЭЛИТА"), "«ЭЛИТА» when it comes")
	return true


func test_an_elite_wears_more_red_and_no_gold() -> bool:
	var plain := _spawn(SHOOTER_SCENE, false, Vector3(-3.0, 0.0, 0.0))
	var elite := _spawn(SHOOTER_SCENE, true, Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	var body := elite.flash_mesh.material_override as StandardMaterial3D if elite.flash_mesh != null else null
	check(body != null, "control: the elite's body material")
	if body != null:
		check(body.emission_enabled and body.emission.is_equal_approx(Palette.DANGER), "§7 its body glows red")
		check(body.emission_energy_multiplier >= Enemy.ELITE_GLOW - 0.001, "brighter than an ordinary one")
		check(not body.albedo_color.is_equal_approx(Palette.ALLY) and not body.emission.is_equal_approx(Palette.ALLY), "§7 no gold any more (gold is ours, art bible §2)")
	var bar := elite.visual.find_child("Augmentation", true, false) as MeshInstance3D
	check(bar != null, "control: its augmentation")
	if bar != null:
		var glow := (bar.mesh as BoxMesh).material as StandardMaterial3D
		check(glow.albedo_color.is_equal_approx(Palette.DANGER), "the augmentation glows red")
	var elite_look := elite.find_children("*", "CharacterVisual", true, false)
	var plain_look := plain.find_children("*", "CharacterVisual", true, false)
	if elite_look.is_empty() or (elite_look[0] as CharacterVisual).spot == null:
		check(true, "no art in this clone: no spot to look at")
		return true
	var elite_visual := elite_look[0] as CharacterVisual
	var plain_visual := plain_look[0] as CharacterVisual
	check(elite_visual.spot_color.is_equal_approx(CharacterVisual.SPOT_COLOR_ELITE), "§7 its spot a deeper red")
	check(elite_visual.spot_color.r > elite_visual.spot_color.g * 20.0, "red, not gold: %s" % elite_visual.spot_color)
	check(elite_visual.spot_color.s >= CharacterVisual.SPOT_COLOR_ENEMY.s, "more saturated than an ordinary one's")
	check(elite_visual.spot.size.x >= plain_visual.spot.size.x * CharacterVisual.ELITE_SPOT_SCALE * 0.99, "bigger: %.2f against %.2f" % [elite_visual.spot.size.x, plain_visual.spot.size.x])
	check(elite_visual.spot_strength >= CharacterVisual.ELITE_SPOT_STRENGTH, "and stronger")
	return true

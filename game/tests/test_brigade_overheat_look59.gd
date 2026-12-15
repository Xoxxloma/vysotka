## Task 59 polish (rules §8яц.1; the lead on the first frames: the steam «жидковатый»,
## the sag - death_knee's frame at 30 % - «опускает руки не у всех»). The look of the
## Brigade's overheat, on each of the five (the overheat's counter stopped, its look
## set by hand - BrigadeLook.set_heat):
## - they sink: the hips 0.2 m lower at least than standing, both hands under the hips
##   and by the body as standing - not up at the head or out to the side (red on
##   b7ccf088: the hands over the hips);
## - the steam neutral white (no teal, no signal colour), a dense jet in it, its puffs
##   growing as they rise (a Curve keeps its points in its range: the growth was cut to
##   ×1), none before the first formation;
## - the wake: upright again, the jet cut.
extends TestCase

const SAG_DOWN := 0.2
## A hand no further out from the hips than standing and this (m).
const HAND_OUT := 0.15

var _hero: Node3D


func _brigade() -> Brigade:
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = Vector3(6.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	brigade.held = true
	return brigade


func _looks(brigade: Brigade) -> Array[BrigadeLook]:
	var out: Array[BrigadeLook] = []
	for worker in brigade.workers:
		var look := worker.visual.get_node_or_null(^"Look") as BrigadeLook if worker.visual != null else null
		if look != null and look.has_model():
			out.append(look)
	return out


## The bone's place in the world (the drawn pose: no modifier on these skeletons).
func _at(look: BrigadeLook, bone: String) -> Vector3:
	var index := look.skeleton.find_bone(MixamoClip.BONE_PREFIX + bone)
	return look.skeleton.global_transform * look.skeleton.get_bone_global_pose(index).origin


func test_they_sink_with_their_arms_down_in_white_steam_and_wake() -> bool:
	var brigade := _brigade()
	await frames(2)
	brigade.overheat.set_physics_process(false)
	var looks := _looks(brigade)
	check_eq(looks.size(), 5, "control: the five on their models")
	if looks.size() != 5:
		return true
	for look in looks:
		check(look.heat() <= 0.0, "%s: no steam before the first formation" % look.model_name)
	await seconds(0.4)
	var standing: Array[float] = []
	var hands_out: Array[float] = []
	for look in looks:
		var hips := _at(look, "Hips")
		standing.append(hips.y)
		var most := 0.0
		for hand in ["LeftHand", "RightHand"]:
			var at := _at(look, hand)
			most = maxf(most, Vector2(at.x - hips.x, at.z - hips.z).length())
		hands_out.append(most)
	for look in looks:
		look.set_heat(1.0, true)
	await seconds(BrigadeLook.SAG_SEC + 0.3)
	for i in looks.size():
		var look := looks[i]
		var hips := _at(look, "Hips")
		check(look.is_sagging(), "%s %d: sagging" % [look.model_name, i])
		check(standing[i] - hips.y >= SAG_DOWN, "%s %d: sunk %.2f m (%.2f at least)" % [look.model_name, i, standing[i] - hips.y, SAG_DOWN])
		for hand in ["LeftHand", "RightHand"]:
			var at := _at(look, hand)
			check(at.y < hips.y, "%s %d: its %s under its hips (%.2f m over them)" % [look.model_name, i, hand, at.y - hips.y])
			var out := Vector2(at.x - hips.x, at.z - hips.z).length()
			check(out <= hands_out[i] + HAND_OUT, "%s %d: its %s by its body, %.2f m out (standing %.2f)" % [look.model_name, i, hand, out, hands_out[i]])
		var jet := look.get_node_or_null(^"Jet") as CPUParticles3D
		var steam := look.get_node_or_null(^"Steam") as CPUParticles3D
		check(jet != null and jet.emitting and steam != null and steam.emitting, "%s %d: steam and its jet on" % [look.model_name, i])
		if jet == null:
			continue
		for each: CPUParticles3D in [jet, steam]:
			var colour := each.color * each.color_ramp.sample(0.3)
			check(absf(colour.r - colour.g) < 0.02 and absf(colour.g - colour.b) < 0.02 and colour.r > 0.9, "%s: neutral white, %s" % [each.name, colour])
			check(each.scale_amount_curve.sample(1.0) > 1.5, "%s: its puffs grow as they rise, x%.2f" % [each.name, each.scale_amount_curve.sample(1.0)])
	for look in looks:
		look.set_heat(0.0, false)
	await seconds(0.6)
	for i in looks.size():
		var look := looks[i]
		check(not look.is_sagging(), "%s %d: the wake - upright" % [look.model_name, i])
		check(absf(_at(look, "Hips").y - standing[i]) < 0.1, "%s %d: its hips back up" % [look.model_name, i])
		check(look.heat() <= 0.0 and not (look.get_node(^"Jet") as CPUParticles3D).emitting, "%s %d: the jet cut" % [look.model_name, i])
	brigade.queue_free()
	return true

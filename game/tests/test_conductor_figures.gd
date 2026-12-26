## The Conductor's hands between his blows (art/conductor_figures.gd): figure after figure to the bars of the waltz,
## each blow drawn from any of them in time.
extends TestCase

const SCENE := preload("res://enemies/conductor.tscn")
const LOOK := preload("res://art/conductor_look.gd")
const FIGURES := preload("res://art/conductor_figures.gd")
const HEIGHT := 3.2
## The warnings his blows may come from: on the floor all six burn, on his podium three, two pairs or one.
const DUEL: Dictionary[LOOK.Pose, StringName] = {
	LOOK.Pose.LUNGE: &"conductor/lunge_warn", LOOK.Pose.CADENZA: &"conductor/cadence_warn",
	LOOK.Pose.FORTE: &"conductor/forte_warn_final",
}
const PODIUM: Dictionary[LOOK.Pose, StringName] = {
	LOOK.Pose.WAVE: &"conductor/legato_warn", LOOK.Pose.FANFARE: &"conductor/fanfare_warn",
	LOOK.Pose.TIMPANI: &"conductor/timpani_warn",
}
## A drawn pose is reached this near (m; as he draws, his breath sways him by some 0.08), and unlike every figure by
## this much (m).
const NEAR := 0.15
const UNLIKE := 0.5
## No baton's hand goes further in a frame of 1/60 s as he flows or draws a blow (m): 9 m/s.
const STEP := 0.15
const SETTLE := 1.4

var _body: Conductor
var _look: LOOK
var _lead: MusicLead
## The hands a frame ago, the longest step of one since, what he did then and does now.
var _was: Array[Vector3] = []
var _longest: float = 0.0
var _longest_in: String = ""
var _now: String = ""


func _stage() -> void:
	_body = SCENE.instantiate() as Conductor
	_body.set_physics_process(false)
	add_node(_body)
	_look = _body.get_node(^"Visual/Look") as LOOK
	_lead = MusicLead.new()
	_lead.place = 1.0
	_look.hear(_lead, 1)
	await seconds(SETTLE)


## The waltz goes on by as many bars as a figure lasts; the hands come to the next.
func _next_figure() -> void:
	_lead.place += FIGURES.BAR * FIGURES.BARS[1].x
	await seconds(SETTLE)


## The six hands' places in his own frame.
func _hands() -> Array[Vector3]:
	var frame := (_look.get_parent() as Node3D).global_transform.affine_inverse()
	var out: Array[Vector3] = []
	for rod in _look.batons.rods:
		out.append(frame * rod.global_position)
	return out


## The ends of the six batons there.
func _ends() -> Array[Vector3]:
	var frame := (_look.get_parent() as Node3D).global_transform.affine_inverse()
	var out: Array[Vector3] = []
	for tip in _look.batons.tips:
		out.append(frame * tip.global_position)
	return out


static func _furthest(one: Array[Vector3], two: Array[Vector3]) -> float:
	var out := 0.0
	for index in one.size():
		out = maxf(out, one[index].distance_to(two[index]))
	return out


func test_the_figures_go_by_the_bars_of_the_waltz() -> bool:
	await _stage()
	for pairs: int in FIGURES.FIGURES:
		_look.set_pairs(pairs)
		await seconds(SETTLE)
		var seen: Dictionary[StringName, bool] = {}
		for count in FIGURES.FIGURES[pairs].size():
			var figure := _look.arms.figures.figure
			seen[figure] = true
			var stood := _ends()
			await seconds(FIGURES.BAR)
			check(_furthest(stood, _ends()) < NEAR, "%d pairs, %s: it stands while its bars last" % [pairs, figure])
			await _next_figure()
			check(_furthest(stood, _ends()) > UNLIKE, "%d pairs: after %s another one" % [pairs, figure])
		check_eq(seen.size(), FIGURES.FIGURES[pairs].size(), "%d pairs: every figure of theirs came" % pairs)
	return true


func test_with_no_music_he_keeps_his_own_count() -> bool:
	await _stage()
	_lead.place = -1.0
	await seconds(SETTLE)
	var figure := _look.arms.figures.figure
	await seconds(FIGURES.BAR * FIGURES.BARS[1].x)
	check(_look.arms.figures.figure != figure, "the next figure after its bars")
	return true


func test_a_hand_with_its_light_out_takes_no_part() -> bool:
	await _stage()
	for pairs: int in [2, 1, 0]:
		_look.set_pairs(pairs)
		await seconds(SETTLE)
		var hung := _hands()
		for index in (3 - pairs) * 2:
			check(hung[index].y < HEIGHT * 0.65, "%d pairs burn: the hand %d hangs: %.2f" % [pairs, index, hung[index].y])
		await _next_figure()
		var now := _hands()
		for index in (3 - pairs) * 2:
			check(now[index].distance_to(hung[index]) < NEAR, "and stays as the others change")
	return true


func test_every_blow_is_drawn_from_every_figure_in_time() -> bool:
	await _stage()
	var figures: Array[Array] = []
	for count in FIGURES.FIGURES[3].size():
		figures.append(_ends())
		await _next_figure()
	for kind: LOOK.Pose in DUEL:
		_look.pose(kind, 2.0, 1)
		await seconds(2.0)
		var drawn := _ends()
		for index in figures.size():
			var apart := _furthest(drawn, figures[index] as Array[Vector3])
			check(apart > UNLIKE * HEIGHT * 0.5, "pose %d is like no figure: %.2f m from the figure %d" % [kind, apart, index])
		await _in_time(DUEL, kind, drawn, 3)
	return true


func test_the_podium_s_blows_are_drawn_in_time_by_the_pairs_that_burn() -> bool:
	await _stage()
	_look.set_conducting(true)
	for pairs: int in [3, 2, 1]:
		_look.set_pairs(pairs)
		for kind: LOOK.Pose in PODIUM:
			_look.pose(kind, 2.0, 1)
			await seconds(2.0)
			await _in_time(PODIUM, kind, _ends(), pairs)
	return true


## The blow `kind` drawn from each figure of `pairs`: at its warning's end his batons stand where `drawn` has them.
func _in_time(warnings: Dictionary[LOOK.Pose, StringName], kind: LOOK.Pose, drawn: Array[Vector3], pairs: int) -> void:
	for count in FIGURES.FIGURES[pairs].size():
		_look.rest()
		await _next_figure()
		var warn := _body.tune(warnings[kind])
		_look.pose(kind, warn, 1)
		await seconds(warn)
		var off := _furthest(drawn, _ends())
		check(off < NEAR, "pose %d out of %s in %.1f s: %.2f m off" % [kind, _look.arms.figures.figure, warn, off])


func test_no_hand_jumps() -> bool:
	await _stage()
	_was = _hands()
	_longest = 0.0
	tree.process_frame.connect(_watch)
	var warnings: Dictionary[LOOK.Pose, StringName] = {}
	warnings.assign(DUEL.merged(PODIUM))
	for pairs: int in [3, 2, 1]:
		_look.set_pairs(pairs)
		for kind: LOOK.Pose in warnings:
			# The next figure cut short half way by the blow, the blow by the next figure.
			_now = "%d pairs, pose %d" % [pairs, kind]
			_lead.place += FIGURES.BAR * FIGURES.BARS[1].x
			await seconds(0.3)
			_look.pose(kind, _body.tune(warnings[kind]), 1)
			await seconds(0.3)
			_look.rest()
			await seconds(0.2)
		_look.pose(LOOK.Pose.OPEN, 1.0)
		await seconds(0.3)
		_look.rest()
	tree.process_frame.disconnect(_watch)
	check(_longest < STEP, "the longest step of a hand in a frame: %.3f m (%s)" % [_longest, _longest_in])
	return true


func _watch() -> void:
	var hands := _hands()
	var step := _furthest(hands, _was)
	if step > _longest:
		_longest = step
		_longest_in = _now
	_was = hands

## Acceptance, task 51 point 3 (docs/tasks/51_playtest_task50.md; rules §8яв's welder, §8як.14 with
## the lead's 3b, the Numbers table's `feel/player_hit_gap`), the author on build task-50: «враги на
## втором уровне с лазерами кажется будто бы чуть чуть имбалансные, очень много сносят и еще и
## замедляют». The lead's rule:
## - the welder's beam 16 a second (`welder/damage`; 20 before) - 32 over its 2 s;
## - the beam itself never slowed the hero: the freeze frame did, at every tick of the beam (0.1 s).
##   Now a blow on the hero freezes and shakes no more often than once in `feel/player_hit_gap` 0.6 s of
##   the wall's clock; a blow inside the window harms as ever. So in 2 s of the beam the hero's freeze
##   frames are four at most (0, 0.6, 1.2, 1.8 s), and the game runs on;
## - `feel/player_hit_gap` 0 - a freeze at every blow, as before.
## (The fixer's field 30 % - `fixer/slow` - is test_qa_enemies21's.)
## In the real game (main.tscn): a real welder burns a hero who stands in its beam, the freeze frames
## as the game has them (no hit-stop knob of the tests). Read by the code's names: Welder.is_beaming(),
## its hits' tag `beam`; FeelDirector.is_hit_stopped().
extends "res://tests/qa/qa_fight51.gd"

const WELDER := "res://enemies/welder.tscn"
const BEAM_SEC := 2.0
const PER_SEC := 16.0
const GAP := 0.6
## The freeze of a blow on the hero (the Numbers table: feel/player_hit_stop 0.12 s).
const STOP := 0.12
## 2 s of the wall's clock at the runner's 60 frames a second.
const WINDOW_FRAMES := 120


## The hero's beam hits since `from` (an index into player_hits).
func _beam_hits(from: int) -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for i in range(from, player_hits.size()):
		if player_hits[i].tag == &"beam":
			out.append(player_hits[i])
	return out


## Waits for the welder's next beam to touch the hero (at most `limit` s of frames); true when it did.
func _wait_for_the_beam(limit: float) -> bool:
	var from := player_hits.size()
	for i in int(limit * 60.0):
		if not _beam_hits(from).is_empty():
			return true
		await physics_frames(1)
	return false


## From the beam's first blow: WINDOW_FRAMES frames (2 s of the wall's clock) - [the freezes begun,
## the game's seconds passed, the beam's blows].
func _two_seconds_in_the_beam(feel: FeelDirector) -> Array:
	var from := player_hits.size()
	# The blow that woke this window froze the game already.
	var stops := 1 if feel.is_hit_stopped() else 0
	var was := feel.is_hit_stopped()
	var started := clock.now
	for i in WINDOW_FRAMES:
		await physics_frames(1)
		var now := feel.is_hit_stopped()
		if now and not was:
			stops += 1
		was = now
	return [stops, clock.now - started, _beam_hits(from).size()]


func test_in_the_welder_s_beam_four_freeze_frames_in_two_seconds_at_most() -> bool:
	await _setup(51301, {}, true)
	var way := _open_way(5.0)
	check(way != Vector3.ZERO, "control: 5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await finish()
		return true
	check_near(Tuning.default_of(&"feel/player_hit_gap"), GAP, "task 51.3b `feel/player_hit_gap` 0.6 by default")
	var feel: FeelDirector = main.get_node(^"FeelDirector")
	var welder := await _enemy_of(WELDER, _centre + way * 5.0, true)
	check_near(Tuning.default_of(&"welder/damage"), PER_SEC, "task 51.3 `welder/damage` 16 by default")
	place_player(_centre)
	check(await _wait_for_the_beam(8.0), "control: the welder's beam on the hero")
	var from := player_hits.size() - 1
	var hp := player.health.hp + player_hits[from].amount
	var seen: Array = await _two_seconds_in_the_beam(feel)
	check(bool(welder.call(&"is_beaming")), "control: 2 s of the wall's clock later the same beam still burns (its 2 s stretched by the freezes)")
	check(int(seen[0]) >= 2 and int(seen[0]) <= 4, "task 51.3b in the welder's beam 2 s: the hero's freeze frames four at most (once in 0.6 s): %d" % int(seen[0]))
	check(float(seen[1]) >= 2.0 - 4.0 * STOP - 0.1, "task 51.3b the beam does not slow the game: %.2f s of the game in 2 s of the clock (four freezes of 0.12 s at most)" % float(seen[1]))
	check(int(seen[2]) >= 13, "task 51.3b the blows inside the window harm as ever: %d blows of the beam in the 2 s" % int(seen[2]))
	# The whole beam: 16 a second over its 2 s.
	var until := clock.now + 2.0
	while bool(welder.call(&"is_beaming")) and clock.now < until:
		await physics_frames(1)
	var blows := _beam_hits(from)
	var total := 0.0
	for hit in blows:
		total += hit.amount
	check_near(total, PER_SEC * BEAM_SEC, "task 51.3 the welder's beam 16 a second: 32 over its 2 s (%d blows)" % blows.size(), PER_SEC * 0.1 + 0.01)
	check_near(hp - player.health.hp, total, "control: the hero lost what the beam dealt", 0.01)
	# The knob at 0: a freeze at every blow, as before task 51 - the measure sees the difference.
	knob(&"feel/player_hit_gap", 0.0)
	place_player(_centre)
	check(await _wait_for_the_beam(8.0), "control: the welder's next beam on the hero")
	var before: Array = await _two_seconds_in_the_beam(feel)
	check(int(before[0]) >= 7, "task 51.3b `feel/player_hit_gap` 0: a freeze at every blow, as it was: %d in 2 s" % int(before[0]))
	check(float(before[1]) < float(seen[1]) - 0.3, "task 51.3b ... and the game slower by it: %.2f s against %.2f s" % [float(before[1]), float(seen[1])])
	unknob(&"feel/player_hit_gap")
	await finish()
	return true

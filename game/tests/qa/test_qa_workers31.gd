## Acceptance, rules 8yal.2-3 (task 31, the author on build task-30: «дальник с горелкой вообще непонятно что
## стреляет», «что делает длинный высокий крип, вообще непонятно»; his answers «луч, но читаемый», «метка
## + сам бьёт»). Over 8ya-v.1 (the old numbers till game-developer's code holds the new ones - each part
## switched by its own default in the code):
## 8yal.2, the welder: the rest between beams 2 s (was 3; the knob welder/cooldown - game-developer keeps
##   its name, the rule calls it welder/rest); the rest as before - the warning 0.6 s, the beam 2 s.
## 8yal.3, the inspector: a mark every 4 s (inspector/period, was 6); he keeps 5-6 m (inspector/keep_min,
##   keep_max; was 8-10); the first mark of the run brings the hint HINT_INSPECTOR, once; his own stamp's
##   blow close up - 15 damage and a knock-back, the rest 2 s after a blow (with its warning 0.6 s: a blow
##   every 2.6 s while the hero stands by him), nothing past 2.2 m.
## In the game (main.tscn), an open room 28 x 20 m laid by hand; the hero standing still (no key held),
## his health out of reach of the beam and the blows.
extends "res://tests/qa/qa_base.gd"

const WELDER := "res://enemies/welder.tscn"
const INSPECTOR := "res://enemies/inspector.tscn"
const WELDER_31 := "&\"welder/cooldown\": 2.0"
const PERIOD_31 := "&\"inspector/period\": 4.0"
const KEEP_31 := "&\"inspector/keep_min\": 5.0"
const HINT := "&\"HINT_INSPECTOR\""
## game-developer's marker of the inspector's own blow, and its hit's tag.
const BLOW_31 := "&\"inspector/blow_damage\":"
const BLOW_TAG := &"stamp_blow"
const WARN := 0.6
const BEAM := 2.0
const REST_OLD := 3.0
const REST := 2.0
const PERIOD_OLD := 6.0
const PERIOD := 4.0
## 8yal.3 «метка раз в 4 с» - from a mark to the next, 4.0 s, his wind-up 0.5 s inside them (the lead, 9 Dec).
## Before it, 8ya-v.1's reading in the code: the mark right after the wind-up, the period counted after it -
## stamp to stamp the period + 0.5 s.
const STAMP_WINDUP := 0.5
const KEEP_OLD := Vector2(8.0, 10.0)
const KEEP := Vector2(5.0, 6.0)
const BLOW_DAMAGE := 15.0
const BLOW_REACH := 2.2
const BLOW_REST := 2.0
const BLOW_WARN := 0.6
const HERO := Vector3(0.0, 0.0, 3.0)
const KNOBS := {
	&"player/max_hp": 100000.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"player/hurt_invuln": 0.0,
}


## 8yal.2: two rests of the welder by the hero standing 5 m off in the open - from a beam's end to the next
## warning; the warning and the beam as before.
func test_the_welder_rests_2_s_between_beams() -> bool:
	var new_rule := code_holds(WELDER_31)
	var rest := REST if new_rule else REST_OLD
	var tag := "§8ял.2" if new_rule else "§8яв.1 (before 8ял.2)"
	await _start(31201)
	var welder := _enemy(WELDER, HERO + Vector3(0.0, 0.0, -5.0))
	var warned: Array[float] = []
	var beamed: Array[float] = []
	var ended: Array[float] = []
	var was_warning := false
	var was_beaming := false
	var until := clock.now + 20.0
	while clock.now < until and ended.size() < 3 and is_instance_valid(welder):
		await physics_frames(1)
		var warning := bool(welder.call(&"is_warning"))
		var beaming := bool(welder.call(&"is_beaming"))
		if warning and not was_warning:
			warned.append(clock.now)
		if beaming and not was_beaming:
			beamed.append(clock.now)
		if was_beaming and not beaming:
			ended.append(clock.now)
		was_warning = warning
		was_beaming = beaming
	check(ended.size() >= 3, "control: three beams of the welder in 20 s: warned %d, beamed %d, ended %d" % [warned.size(), beamed.size(), ended.size()])
	for n in mini(ended.size(), beamed.size()):
		check_near(ended[n] - beamed[n], BEAM, "%s the beam 2 s as before (beam %d)" % [tag, n + 1], 2.0 * TICK)
	for n in mini(beamed.size(), warned.size()):
		check_near(beamed[n] - warned[n], WARN, "%s the warning 0.6 s as before (beam %d)" % [tag, n + 1], 2.0 * TICK)
	for n in ended.size():
		var next := -1.0
		for at in warned:
			if at > ended[n]:
				next = at
				break
		if next >= 0.0:
			check_near(next - ended[n], rest, "%s the rest between beams %.0f s (after beam %d)" % [tag, rest, n + 1], 3.0 * TICK)
	await finish()
	return true


## 8yal.3: his marks every 4 s (the stamps counted) on the hero in his sight, and the 5-6 m he keeps;
## the hint at the first mark of the run, not at the next.
func test_the_inspector_marks_every_4_s_from_5_6_m() -> bool:
	var period := PERIOD if code_holds(PERIOD_31) else PERIOD_OLD
	var keep := KEEP if code_holds(KEEP_31) else KEEP_OLD
	var hinted := code_holds(HINT)
	await _start(31202)
	var inspector := _enemy(INSPECTOR, HERO + Vector3(0.0, 0.0, -7.0))
	# Not the room's last enemy (§8яз: the last keeps no distance): a creep standing in a far corner.
	spawn(&"creep", arena.to_global(Vector3(12.0, 0.0, -8.0)))
	var stamps: Array[float] = []
	var seen := int(inspector.get(&"stamps"))
	var hint_text := ui_text(&"HINT_INSPECTOR") if hinted else ""
	var hint_first := false
	var hint_later := false
	var distances: Array[float] = []
	var started := clock.now
	var until := started + 3.0 * period + 1.5
	while clock.now < until and is_instance_valid(inspector):
		await physics_frames(1)
		var now := int(inspector.get(&"stamps"))
		if now > seen:
			stamps.append(clock.now)
			seen = now
		if hinted and not hint_text.is_empty():
			var shown := _shows(hint_text)
			if stamps.size() == 1 and shown:
				hint_first = true
			if stamps.size() >= 2 and clock.now > stamps[1] + 0.2 and shown:
				hint_later = true
		# His distance once settled (from 3 s on), at every frame.
		if clock.now > started + 3.0:
			distances.append(flat_distance(inspector.global_position, player.global_position))
	var tag := "§8ял.3" if period == PERIOD else "§8яв.1 (before 8ял.3)"
	check(stamps.size() >= 2, "control: two stamps of the inspector: %d" % stamps.size())
	for n in range(1, stamps.size()):
		if period == PERIOD:
			check_near(stamps[n] - stamps[n - 1], PERIOD, "§8ял.3 a mark every 4 s from mark to mark, the wind-up inside (stamp %d)" % (n + 1), 3.0 * TICK)
		else:
			check_near(stamps[n] - stamps[n - 1], period + STAMP_WINDUP, "%s a mark every %.0f s after his wind-up 0.5 s (stamp %d)" % [tag, period, n + 1], 3.0 * TICK)
	if not distances.is_empty():
		var low: float = distances.min()
		var high: float = distances.max()
		var keep_tag := "§8ял.3" if keep == KEEP else "§8яв.1 (before 8ял.3)"
		check(low >= keep.x - 0.4 and high <= keep.y + 0.4, "%s he keeps %.0f-%.0f m from the hero: %.2f-%.2f m" % [keep_tag, keep.x, keep.y, low, high])
	if hinted:
		check(hint_first, "§8ял.3 the first mark of the run: the hint «%s»" % hint_text)
		check(not hint_later, "§8ял.3 the hint at the first mark only, not at the next")
	else:
		pending("rules 8ял.3: HINT_INSPECTOR at the first mark - awaits `%s` in the game's code" % HINT)
	await finish()
	return true


## 8yal.3: his own blow close up - the hero standing 1.6 m in front of him (his marks off, the first one too:
## a marked hero takes every worker's blow in 8 m x1.25, his own as well - game-developer: blow 3 was 18.75):
## 15 damage and a knock-back; put back after each, the next blow 2.6 s after (the rest 2 s and the warning
## 0.6 s); the hero 2.6 m off - no blow.
func test_the_inspector_strikes_with_his_stamp_close_up() -> bool:
	if not awaits_text(BLOW_31, "rules 8ял.3: the inspector's own blow"):
		return true
	await _start(31203, {&"inspector/period": 1000.0, &"inspector/first": 1000.0})
	var inspector := _enemy(INSPECTOR, HERO + Vector3(0.0, 0.0, -1.6))
	var hits: Array[float] = []
	var damage: Array[float] = []
	var pushed: Array[float] = []
	var from_hits := player_hits.size()
	var until := clock.now + 9.0
	while clock.now < until and hits.size() < 3 and is_instance_valid(inspector):
		await physics_frames(1)
		if player_hits.size() > from_hits:
			var hit: HitInfo = player_hits[-1]
			from_hits = player_hits.size()
			# His blow's hits only (game-developer: the tag stamp_blow).
			if hit.tag != BLOW_TAG:
				continue
			hits.append(clock.now)
			damage.append(hit.amount)
			await physics_frames(8)
			pushed.append(flat_distance(player.global_position, inspector.global_position))
			# Back in front of him for the next.
			var back := inspector.global_position + (player.global_position - inspector.global_position).normalized() * 1.6
			place_player(Vector3(back.x, 0.0, back.z))
	check(hits.size() >= 2, "control: two blows of his in 9 s standing by him: %d" % hits.size())
	for n in damage.size():
		check_near(damage[n], BLOW_DAMAGE, "§8ял.3 his blow 15 damage (blow %d)" % (n + 1), 0.01)
	for n in pushed.size():
		check(pushed[n] > 1.6 + 0.5, "§8ял.3 his blow knocks the hero back: %.2f m from him after it (blow %d)" % [pushed[n], n + 1])
	for n in range(1, hits.size()):
		check_near(hits[n] - hits[n - 1], BLOW_REST + BLOW_WARN, "§8ял.3 the next blow 2.6 s after (rest 2 s + warning 0.6 s): blow %d" % (n + 1), 0.15)
	# Out of his reach: 2.6 m off, he does not strike for 3 s.
	place_player(inspector.global_position + Vector3(0.0, 0.0, BLOW_REACH + 0.4))
	var before := player_hits.size()
	await game_seconds(3.0)
	check(player_hits.size() == before, "§8ял.3 no blow at 2.6 m (his reach 2.2 m): %d hits" % (player_hits.size() - before))
	await finish()
	return true


func _start(run_seed: int, more: Dictionary = {}) -> void:
	await start_main(run_seed, KNOBS.merged(more, true))
	no_hit_stop()
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(5)
	var layout := RoomLayout.new()
	layout.id = &"qa_workers31"
	layout.size = Vector2(28.0, 20.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	place_player(arena.to_global(HERO))
	await physics_frames(1)
	arena.build(layout)
	await physics_frames(3)
	place_player(arena.to_global(HERO))
	await physics_frames(3)


## A hunting enemy of the scene `path` at `at` (the room's coordinates).
func _enemy(path: String, at: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	enemy.setup(player, arena.nav)
	enemy.position = arena.to_global(at)
	waves.add_child(enemy)
	if waves.has_method(&"_track"):
		waves.call(&"_track", enemy)
	return enemy


## Whether the screen shows `text` (its first 12 letters) in a visible label.
func _shows(text: String) -> bool:
	var head := text.substr(0, 12)
	for shown in visible_texts(main):
		if shown.contains(head):
			return true
	return false

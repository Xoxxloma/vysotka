## Rules §13.11, §13.4: every set of fight tracks and every boss's track sounds as the game's music does (its file
## looped, at the fight's loudness, hurt above its loud part); tier 4's own set: the overture or the aria for the
## whole tier, in turn from run to run, its crowd track in a crowded room, the waltz in its boss's hall.
extends TestCase

const Contracts := preload("res://tests/stubs/contracts.gd")
const SOURCE := &"test_music_sets"
const TIER := 4
const OVERTURE := &"tier4_fight"
const ARIA := &"tier4_fight_aria"
const CROWD := &"tier4_crowd"
const WALTZ := &"conductor_boss"
const SEEDS := 40
## §13.4: hurt's loudest 100 ms at least this far over a track's loud tenth, the dip on (dB).
const HURT_OVER := 5.0
## §13.4: with no dip at all it stands out by its own band - in its best third octave this far over the loud tenth (dB).
const BAND_OVER := 1.5
## The tracks that begin quietly: the second each goes on from at its later turns, on a whole bar.
const QUIET_STARTS: Dictionary[StringName, float] = {
	&"tier3_fight_clockwork": 32 * 60.0 / 146.0, &"chief_boss": 64 * 60.0 / 168.0, &"kadrovik_boss": 32 * 60.0 / 124.0,
}
## A turn never goes on this far under the track (dB).
const QUIET_START_DB := 4.5
## A loop's seam with no click: its last tenth of a second under this peak (linear).
const SEAM := 0.02
## The waltz's bar (174 beats a minute, three a bar), the bars it plays before its first wrap and the bar it wraps to.
const WALTZ_BAR := 180.0 / 174.0
const WALTZ_BARS := 136
const WALTZ_FROM_BAR := 12
## No hole at its seam: every 20 ms within this of the two seconds around it (dB).
const HOLE_DB := 12.0
## His last stage moves the waltz on in a frame of the fight: no longer than this (ms), the best of so many tries.
const MOVE_MS := 10.0
const MOVE_TRIES := 5
## A track so far under itself is out (dB).
const QUIET_DB := 16.0


func cleanup() -> void:
	super()
	Tuning.remove_modifiers(SOURCE)
	MusicVariants.forget()


func _run(run_seed: int, level: int = TIER) -> RunState:
	var run := RunState.start(run_seed)
	run.level = level
	return run


func _fight_of(level: int, type: StringName, more: Dictionary = {}) -> StringName:
	var info := {"level": level, "type": type}
	info.merge(more)
	return MusicDirector.track_for(false, true, null, Contracts.room(info))


## The sets' tracks and the bosses'.
func _tracks() -> Array[StringName]:
	var out := MusicVariants.all()
	for id: StringName in TierDef.BOSSES:
		var track := TierDef.boss_def(id).track
		if track != &"":
			out.append(track)
	return out


## Its import's loop: an MP3's or an OGG's.
func _is_looped(stream: AudioStream) -> bool:
	if stream is AudioStreamOggVorbis:
		return (stream as AudioStreamOggVorbis).loop
	return stream is AudioStreamMP3 and (stream as AudioStreamMP3).loop


func test_every_track_is_there_looped_measured_and_under_hurt() -> bool:
	var lufs: Dictionary[StringName, float] = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	var loud: Dictionary[StringName, float] = SfxPlayer.LEVEL_TABLE.MUSIC_LOUD
	var cues: Dictionary[StringName, float] = SfxPlayer.LEVEL_TABLE.CUE_PEAK
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await frames(1)
	var hurt := cues[&"hurt"] + audio.files.heard_db(&"hurt")
	var margins: PackedStringArray = []
	for id: StringName in _tracks():
		check(MusicDirector.is_there(id), "§13.11 `%s`: its file" % id)
		var stream := load(MusicVariants.path_of(id)) as AudioStream
		check(_is_looped(stream), "`%s` looped (its import)" % id)
		check(lufs.has(id) and loud.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		if not lufs.has(id) or not loud.has(id):
			continue
		var level := MusicDirector.level_db(id)
		check_near(lufs[id] + level, MusicDirector.tuned(&"music/fight_lufs"), "`%s` at the fight's loudness" % id, 0.01)
		var over := hurt - (loud[id] + level + MusicDirector.tuned(&"music/hurt_duck_db"))
		check(over >= HURT_OVER, "§13.4 hurt %.1f dB over `%s`'s loud tenth" % [over, id])
		margins.append("%s %+.1f" % [id, over])
	print("NOTE hurt over the tracks with the dip: %s" % ", ".join(margins))
	return true


## A blow on him that comes with no dip (one more in a series) is heard over the music by its own band.
func test_hurt_stands_out_of_every_track_by_its_own_band() -> bool:
	var band: Dictionary[StringName, float] = SfxPlayer.LEVEL_TABLE.CUE_BAND
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await frames(1)
	var margins: PackedStringArray = []
	for id: StringName in _tracks() + [MusicDirector.CHIEF] as Array[StringName]:
		check(band.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		if not band.has(id):
			continue
		var over := band[id] + audio.files.heard_db(&"hurt") - MusicDirector.level_db(id)
		check(over >= BAND_OVER, "§13.4 hurt's own band %.1f dB over `%s`'s loud tenth, no dip" % [over, id])
		margins.append("%s %+.1f" % [id, over])
	print("NOTE hurt's own band over the tracks, no dip: %s" % ", ".join(margins))
	return true


## A quiet beginning plays once: at each later turn the track goes on from the bar its fight's part begins at, and
## the room after one that left it in its last seconds begins there too.
func test_a_quiet_beginning_plays_once() -> bool:
	var rate := AudioServer.get_mix_rate()
	for id: StringName in QUIET_STARTS:
		var stream := load(MusicVariants.path_of(id)) as AudioStreamMP3
		var turn := MusicDirector.turn_of(stream)
		var length := MusicDirector.round_of(stream)
		check_near(turn, QUIET_STARTS[id], "§13.11 `%s` goes on from its fight's part" % id, 0.001)
		check_near(fposmod((length - turn) * stream.bpm / 60.0 + 0.5, stream.bar_beats), 0.5, "whole bars from there to its turn", 0.01)
		var playback := stream.instantiate_playback()
		playback.start(length - 2.0)
		playback.mix_audio(1.0, int(2.0 * rate))
		var power := 0.0
		for frame: Vector2 in playback.mix_audio(1.0, int(6.0 * rate)):
			power += frame.length_squared()
		check_eq(playback.get_loop_count(), 1, "control: `%s` round once" % id)
		check_near(playback.get_playback_position(), turn + 6.0, "the engine goes on from there", 0.1)
		var under := float(SfxPlayer.LEVEL_TABLE.MUSIC_LUFS[id]) - 10.0 * log(power / (6.0 * rate)) / log(10.0)
		check(under < QUIET_START_DB, "§13.11 `%s`: its later turn begins %.1f dB under the track" % [id, under])
		MusicEntry.forget()
		MusicEntry.keep(id, length - 3.0, Vector2(turn, length), 30.0)
		check_near(MusicEntry.enter(id), turn, "a room after the last seconds: from there", 0.01)
	return true


## Each of tier 4's fight tracks goes out before its end: the loop begins it anew out of silence.
func test_tier_4_s_loops_begin_out_of_silence() -> bool:
	for id: StringName in [OVERTURE, ARIA, CROWD]:
		var stream := (load(MusicVariants.path_of(id)) as AudioStreamMP3).duplicate() as AudioStreamMP3
		stream.loop = false
		var playback := stream.instantiate_playback()
		playback.start(stream.get_length() - 0.1)
		var peak := 0.0
		for frame: Vector2 in playback.mix_audio(1.0, int(0.1 * AudioServer.get_mix_rate())):
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		check(peak < SEAM, "§13.11 `%s`: its last 0.1 s silent (peak %.3f)" % [id, peak])
	return true


## No fight's track leaves the fight without music as it goes round: over its seam no second and a half this far
## (QUIET_DB) under the track. Tier 4's own go out before their end by the rule above.
func test_a_fight_s_track_goes_round_with_no_hole() -> bool:
	var rate := AudioServer.get_mix_rate()
	var span := int(0.5 * rate)
	for id: StringName in MusicDirector.all_tracks():
		if id in [OVERTURE, ARIA, CROWD, MusicDirector.MENU, MusicDirector.SHELTER, MusicDirector.INTRO]:
			continue
		var stream := load(MusicVariants.path_of(id)) as AudioStream
		var playback := stream.instantiate_playback()
		playback.start(MusicDirector.round_of(stream) - 10.0)
		var heard := playback.mix_audio(1.0, int(14.0 * rate))
		check_eq(playback.get_loop_count(), 1, "control: `%s` round once" % id)
		var quiet := 0.0
		var longest := 0.0
		for from: int in range(0, heard.size() - span + 1, span):
			var power := 0.0
			for frame: Vector2 in heard.slice(from, from + span):
				power += frame.length_squared()
			var level := 10.0 * log(maxf(power / span, 1e-12)) / log(10.0)
			quiet = quiet + 0.5 if level < float(SfxPlayer.LEVEL_TABLE.MUSIC_LUFS[id]) - QUIET_DB else 0.0
			longest = maxf(longest, quiet)
		check(longest <= 1.5, "§13.4 `%s`: %.1f s of silence as it goes round" % [id, longest])
	return true


## The waltz has no end to hear: from its last bar on to a bar within it, on the beat, with no silence and no click.
func test_the_waltz_goes_round_with_no_seam() -> bool:
	var stream := load(MusicVariants.path_of(WALTZ)) as AudioStreamOggVorbis
	var length := MusicDirector.round_of(stream)
	check_near(length, WALTZ_BARS * WALTZ_BAR, "§13.11 the waltz: 136 bars", 0.005)
	check_near(MusicDirector.turn_of(stream), WALTZ_FROM_BAR * WALTZ_BAR, "it goes on from bar 12", 0.005)
	var rate := AudioServer.get_mix_rate()
	var playback := stream.instantiate_playback()
	playback.start(length - 1.0)
	var heard := playback.mix_audio(1.0, int(2.0 * rate))
	check_eq(playback.get_loop_count(), 1, "control: round once")
	var block := int(0.02 * rate)
	var quietest := INF
	var whole := 0.0
	for from: int in range(0, heard.size() - block, block):
		var power := 0.0
		for frame: Vector2 in heard.slice(from, from + block):
			power += frame.length_squared()
		quietest = minf(quietest, power / block)
		whole += power
	var hole := linear_to_db(sqrt(whole / heard.size())) - linear_to_db(sqrt(quietest))
	check(hole < HOLE_DB, "no hole: the quietest 20 ms %.1f dB under the two seconds" % hole)
	var at_seam := 0.0
	var elsewhere := 0.0
	for index: int in range(1, heard.size()):
		var step := heard[index].distance_to(heard[index - 1])
		if absi(index - int(rate)) < block:
			at_seam = maxf(at_seam, step)
		else:
			elsewhere = maxf(elsewhere, step)
	check(at_seam <= elsewhere, "no click: the largest step at the seam %.3f, elsewhere %.3f" % [at_seam, elsewhere])
	return true


## The last stage moves the waltz to its second part in the middle of the fight: the frame does not wait for it.
func test_the_waltz_is_moved_at_once() -> bool:
	var playback := (load(MusicVariants.path_of(WALTZ)) as AudioStream).instantiate_playback()
	var at := Tuning.f(&"conductor/music_finale_at", Conductor.TUNING[&"conductor/music_finale_at"])
	playback.start(0.0)
	var best := INF
	for _try: int in MOVE_TRIES:
		playback.seek(0.0)
		var from := Time.get_ticks_usec()
		playback.seek(at)
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	check_near(playback.get_playback_position(), at, "control: moved", 0.1)
	check(best < MOVE_MS, "to %.0f s in %.1f ms" % [at, best])
	return true


## A track saved as an OGG turns back at its import's whole bars as an MP3 does.
func test_an_ogg_turns_at_its_bars_too() -> bool:
	var stream := (load(MusicVariants.path_of(WALTZ)) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.bpm = 174.0
	stream.beat_count = 300
	check_near(MusicDirector.round_of(stream), 100 * WALTZ_BAR, "a hundred bars", 0.001)
	return true


func test_tier_4_plays_the_overture_and_the_aria_in_turn() -> bool:
	var last := &""
	for run_seed: int in range(1, SEEDS + 1):
		var run := _run(run_seed)
		var id := MusicVariants.enter(run)
		check([OVERTURE, ARIA].has(id), "§13.11 seed %d: one of tier 4's two (`%s`)" % [run_seed, id])
		check(id != last, "seed %d: not the one of the run before (`%s`)" % [run_seed, id])
		for room: int in 6:
			check_eq(MusicVariants.enter(run), id, "seed %d: one for the whole tier" % run_seed)
		check_eq(_fight_of(TIER, Tiers.FIGHT, {"music": id}), id, "its fight plays it")
		last = id
	var met := {}
	for run_seed: int in range(1, SEEDS + 1):
		MusicVariants.forget()
		var id := MusicVariants.enter(_run(run_seed))
		met[id] = true
		MusicVariants.forget()
		check_eq(MusicVariants.enter(_run(run_seed)), id, "seed %d, a new launch: the same track" % run_seed)
	check_eq(met.size(), 2, "over the seeds both met (%s)" % met)
	return true


## Tier 4's pick leaves tiers 1-2's as they are: the same runs with it and without.
func test_tier_4_leaves_the_tiers_before_as_they_were() -> bool:
	var picks: Array[Array] = [[], []]
	for with_it: int in 2:
		MusicVariants.forget()
		for run_seed: int in range(1, SEEDS + 1):
			var run := _run(run_seed, 1)
			for level: int in ([1, 2, 3, 4] if with_it == 1 else [1, 2, 3]):
				run.level = level
				var id := MusicVariants.enter(run)
				if level < TIER:
					picks[with_it].append(id)
	check_eq(picks[1], picks[0], "§13.11 tiers 1-3's tracks with tier 4 after them and without")
	return true


func test_a_crowded_room_of_tier_4_plays_its_crowd_track() -> bool:
	var run := _run(5)
	var plain := MusicVariants.enter(run)
	check_eq(MusicVariants.enter(run, true), CROWD, "§13.11 a crowded room of tier 4: its crowd track")
	check_eq(MusicVariants.enter(run), plain, "the next ordinary one: the tier's again")
	check_eq(_fight_of(TIER, Tiers.FIGHT, {"music": CROWD, "crowd": true}), CROWD, "its fight plays it")
	check_eq(_fight_of(TIER, Tiers.FIGHT, {"music": CROWD}), OVERTURE, "an ordinary room naming it: the tier's first")
	Tuning.add_modifier(SOURCE, &"music/crowd_track", Tuning.Op.SET, 0.0)
	check_eq(MusicVariants.enter(run, true), plain, "`music/crowd_track` 0: the ordinary one")
	return true


func test_tier_4_s_boss_plays_the_waltz_the_roof_as_before() -> bool:
	var boss := Tiers.def(TIER).boss
	check_eq(_fight_of(TIER, Tiers.BOSS, {"music": OVERTURE, "crowd": true, "boss_track": boss.track}), WALTZ, "§13.11 tier 4's boss's hall: the waltz")
	var roof := Tiers.roof_level()
	check_eq(_fight_of(roof, Tiers.BOSS, {"boss_track": Tiers.def(roof).boss.track}), &"tier2_fight", "the roof: tier2_fight, as before")
	check(not MusicVariants.is_fight(WALTZ), "the waltz begins at its start every time (no place kept)")
	return true

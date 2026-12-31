## A track's own swells taken back by its place (audio/music_swells.gd): a row goes to its track's end, it moves by
## degrees, the track is as loud on the whole; a track with no row sounds as it is recorded.
extends TestCase

const SWELLS := preload("res://audio/music_swells.gd")
## More than this a second would be heard as a move of the volume (dB).
const SOFT := 0.2


func test_a_row_evens_its_track_by_degrees() -> bool:
	for id: StringName in SWELLS.BACK_DB:
		check(MusicDirector.all_tracks().has(id), "%s is a track of the game" % id)
		var stream := load(MusicVariants.path_of(id)) as AudioStream
		var length := MusicDirector.round_of(stream)
		check(SWELLS.BACK_DB[id].size() * SWELLS.STEP_SEC >= length, "%s: its row reaches its end, %.0f s" % [id, length])
		for index in SWELLS.BACK_DB[id].size():
			var there: float = SWELLS.BACK_DB[id][index]
			check_near(SWELLS.back_db(id, index * SWELLS.STEP_SEC), there, "%s: what its row says at %d" % [id, index], 0.001)
		var most := 0.0
		var sum := 0.0
		for second in floori(length):
			most = maxf(most, absf(SWELLS.back_db(id, second + 1.0) - SWELLS.back_db(id, second)))
			sum += SWELLS.back_db(id, second)
		check(most <= SOFT, "%s: it moves softly: %.2f dB a second" % [id, most])
		check(absf(sum / length) < 0.5, "%s: as loud on the whole: %.2f dB" % [id, sum / length])
		var turn := absf(SWELLS.back_db(id, length) - SWELLS.back_db(id, MusicDirector.turn_of(stream)))
		check(turn <= 1.5, "%s: its round is not heard: %.2f dB" % [id, turn])
	return true


func test_the_rest_sound_as_they_are() -> bool:
	check_eq(SWELLS.back_db(MusicDirector.MENU, 30.0), 0.0, "the menu's theme")
	return true

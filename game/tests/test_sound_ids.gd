## A sound a script names in a constant (`SOUND`, `…_SOUND`) is one the game has: a name with no row of the sounds'
## tables plays nothing and says nothing. Read off the scripts' constants. A name written straight into an emit is not
## a constant: this does not see it.
extends TestCase

## The tests' own names are no sounds of the game.
const NOT_THE_GAME: Array[String] = ["res://tests", "res://art_test"]


func _scripts(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		var path := folder.path_join(inner)
		if not inner.begins_with(".") and not NOT_THE_GAME.has(path):
			out.append_array(_scripts(path))
	return out


func test_every_sound_named_by_a_constant_is_in_the_tables() -> bool:
	var named := 0
	for path in _scripts("res://"):
		var constants := (load(path) as Script).get_script_constant_map()
		for key: String in constants:
			if not key.ends_with("SOUND") or constants[key] is not StringName:
				continue
			named += 1
			var id: StringName = constants[key]
			check(not SfxPlayer.entry(id).is_empty() or SfxSynth.SOUNDS.has(id),
					"%s: %s `%s` has a row of the sounds" % [path.trim_prefix("res://"), key, id])
	check(named > 0, "control: sounds named by constants")
	return true

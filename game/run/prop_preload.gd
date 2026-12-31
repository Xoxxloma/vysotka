## Rules §8н.6: at a run's start and on the stairs to each next tier what its rooms ask for - the props' models and
## pictures, the characters, the posters, the floors, the cards' pictures, the tier's music - is asked of the loader's
## threads and held, so neither a room's build nor a choice of cards freezes reading it from disk; what another tier
## alone asks for (TIER_ART) is let go: the whole house's art at once is twice the video memory of a tier's.
## Nothing headless: no test timing changes.
class_name PropPreload
extends RefCounted

const PROPS_DIR := "res://art/props"
const FLOOR_DIR := "res://art/textures/floor"
const HOLOGRAM := "res://art/characters/holo_ad/exo_red.fbx"
## Rules §8ю.4: every character's models and clips - the Trio's (her room's build
## ~330 ms of them), tier 2's, the Brigade's, the roof's as they come.
const CHARACTERS_DIR := "res://art/characters"
const MODELS: PackedStringArray = ["glb", "fbx"]
## Folders deep under a character's (anims/mixamo, brute/armor).
const CHARACTER_DEPTH := 3
const TIER_ART := preload("res://run/tier_art.gd")
const SLOGAN := preload("res://art/poster_slogan.gd")
## A character's clips, under its folder: any other's may play them, and they are no pictures - never let go.
const CLIPS := "/anims/"
## The cards' pictures: a choice shows three at once, each some 9 ms from the disk.
const CARD_DIRS: PackedStringArray = [CardKind.POSTER_DIR, CardKind.ICON_DIR]
## The signs painted before the doors as a room is won.
const DOOR_SIGNS := "res://art/ui/door_stencils"
const PICTURES: PackedStringArray = ["png", "jpg", "webp"]

## The paths asked for (false: loading still as their tier was left - taken off the threads once done, not held), and
## the resources held once loaded.
static var _asked: Dictionary[String, bool] = {}
static var _held: Dictionary[String, Resource] = {}


## The art of the tier a run begins on (enter): the number asked now.
static func start(force: bool = false) -> int:
	return enter(Tiers.start_tier(), force)


## Asks for the art of level `level` (paths_for) not asked yet and lets go of the other tiers': the number asked now.
## Nothing headless without `force`.
static func enter(level: int, force: bool = false) -> int:
	if DisplayServer.get_name() == "headless" and not force:
		return 0
	# The paper posters' pictures in the worker threads too (PosterLook); the lit ones' slogans' letters.
	PosterLook.bake_pictures()
	SLOGAN.warm(PosterLook.LIT)
	return take(paths_for(level))


## Holds `wanted` alone from now on: what is held of the rest is let go, what of it is not asked yet asked - the
## number asked now.
static func take(wanted: PackedStringArray) -> int:
	_let_go(wanted)
	return request(wanted)


## Asks the loader's threads for `wanted` (those not asked yet, that exist):
## the number asked now.
static func request(wanted: PackedStringArray) -> int:
	var count := 0
	for path in wanted:
		if _asked.has(path):
			_asked[path] = true
			continue
		if not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path, "", true) == OK:
			_asked[path] = true
			count += 1
	return count


## Holds what has finished loading (a room's start calls it): the number held.
static func collect() -> int:
	PosterLook.collect_pictures()
	for path: String in _asked.keys():
		if _held.has(path):
			continue
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var loaded := ResourceLoader.load_threaded_get(path)
			if _asked[path]:
				_held[path] = loaded
			else:
				_asked.erase(path)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_asked.erase(path)
	return _held.size()


## True once every path asked for is held.
static func is_done() -> bool:
	collect()
	return _held.size() >= asked()


static func asked() -> int:
	return _asked.values().count(true)


static func held() -> int:
	return _held.size()


## What level `level` asks for: paths() without the folders of the other tiers (TIER_ART), and its fights' music.
static func paths_for(level: int) -> PackedStringArray:
	var props := TIER_ART.foreign_props(level)
	var characters := TIER_ART.foreign_characters(level)
	var out := PackedStringArray()
	for path in paths():
		if path.begins_with(PROPS_DIR) and props.has(_folder(path, PROPS_DIR)):
			continue
		if path.begins_with(CHARACTERS_DIR) and not path.contains(CLIPS) and characters.has(_folder(path, CHARACTERS_DIR)):
			continue
		out.append(path)
	var music := MusicVariants.set_of(level)
	for track: StringName in music.plain + [music.crowd]:
		if MusicVariants.is_there(track):
			out.append(MusicVariants.path_of(track))
	return out


## What of the held is not of `wanted` is held no more, here and by the models' own shelves.
static func _let_go(wanted: PackedStringArray) -> void:
	var keep: Dictionary[String, bool] = {}
	for path in wanted:
		keep[path] = true
	for path: String in _asked.keys():
		if keep.has(path):
			continue
		if _held.erase(path):
			_asked.erase(path)
		else:
			_asked[path] = false
		PropModels.let_go(path)
		ArtModel.let_go(path)
		PropLight.let_go(path)
		KitItem.let_go(path)


static func _folder(path: String, dir: String) -> String:
	return path.trim_prefix(dir + "/").get_slice("/", 0)


## What a room's build and a choice of cards read: each prop's model and pictures, the posters, the
## floors, the hologram's figure, the cards' pictures, the doors' signs.
static func paths() -> PackedStringArray:
	var out := PackedStringArray()
	for entry in ResourceLoader.list_directory(PROPS_DIR):
		if not entry.ends_with("/"):
			continue
		var dir := PROPS_DIR.path_join(entry.trim_suffix("/"))
		for file in ResourceLoader.list_directory(dir):
			if file == "model.glb" or PICTURES.has(file.get_extension().to_lower()):
				out.append(dir.path_join(file))
	for dir: String in [FLOOR_DIR, DOOR_SIGNS] + Array(CARD_DIRS):
		for file in ResourceLoader.list_directory(dir):
			if PICTURES.has(file.get_extension().to_lower()):
				out.append(dir.path_join(file))
	_models_under(CHARACTERS_DIR, out, CHARACTER_DEPTH + 1)
	if not out.has(HOLOGRAM):
		out.append(HOLOGRAM)
	# The Trio's scene: her room loads it.
	out.append(Roles.BOSS_SCENE)
	return out


static func _models_under(dir: String, out: PackedStringArray, depth: int) -> void:
	for entry in ResourceLoader.list_directory(dir):
		if entry.ends_with("/"):
			if depth > 0:
				_models_under(dir.path_join(entry.trim_suffix("/")), out, depth - 1)
		elif MODELS.has(entry.get_extension().to_lower()):
			out.append(dir.path_join(entry))

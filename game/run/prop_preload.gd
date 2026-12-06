## Rules §8н.6 (task 19, the rooms' transitions; the lead's B): the frozen frame
## of a room's build was the props' models read from the disk (the first room of
## each a quarter to half a second), the posters' and the floors' pictures read
## again each room (nothing held them between rooms). At a run's start, once a
## run of the game, every prop's model and picture, the posters, the floors and
## the hologram's figure are asked of the loader's threads, and held when
## loaded: a room's build finds them in memory, a build in the middle of their
## loading waits only for its own. None of it headless (the tests, the gate):
## nothing of their timing changes.
class_name PropPreload
extends RefCounted

const PROPS_DIR := "res://art/props"
const FLOOR_DIR := "res://art/textures/floor"
const HOLOGRAM := "res://art/characters/holo_ad/exo_red.fbx"
## Rules §8ю.4 (task 21): every character's models and clips - the Trio's (her
## room's build ~330 ms of them), tier 2's, the Brigade's, the roof's as they come.
const CHARACTERS_DIR := "res://art/characters"
const MODELS: PackedStringArray = ["glb", "fbx"]
## Folders deep under a character's (anims/mixamo, brute/armor).
const CHARACTER_DEPTH := 3
const PICTURES: PackedStringArray = ["png", "jpg", "webp"]

## The paths asked for, and the resources held once loaded.
static var _asked: Dictionary[String, bool] = {}
static var _held: Dictionary[String, Resource] = {}


## Asks for every path (paths()) not asked yet: the number asked now. Nothing
## headless, nothing with `force` false the second time.
static func start(force: bool = false) -> int:
	if DisplayServer.get_name() == "headless" and not force:
		return 0
	# The paper posters' pictures in the worker threads too (PosterLook).
	PosterLook.bake_pictures()
	return request(paths())


## Asks the loader's threads for `wanted` (those not asked yet, that exist):
## the number asked now.
static func request(wanted: PackedStringArray) -> int:
	var count := 0
	for path in wanted:
		if _asked.has(path) or not ResourceLoader.exists(path):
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
			_held[path] = ResourceLoader.load_threaded_get(path)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_asked.erase(path)
	return _held.size()


## True once every path asked for is held.
static func is_done() -> bool:
	collect()
	return _held.size() >= _asked.size()


static func asked() -> int:
	return _asked.size()


static func held() -> int:
	return _held.size()


## What a room's build reads: each prop's model and pictures, the posters, the
## floors, the hologram's figure.
static func paths() -> PackedStringArray:
	var out := PackedStringArray()
	for entry in ResourceLoader.list_directory(PROPS_DIR):
		if not entry.ends_with("/"):
			continue
		var dir := PROPS_DIR.path_join(entry.trim_suffix("/"))
		for file in ResourceLoader.list_directory(dir):
			if file == "model.glb" or PICTURES.has(file.get_extension().to_lower()):
				out.append(dir.path_join(file))
	for file in ResourceLoader.list_directory(FLOOR_DIR):
		if PICTURES.has(file.get_extension().to_lower()):
			out.append(FLOOR_DIR.path_join(file))
	_models_under(CHARACTERS_DIR, out, CHARACTER_DEPTH + 1)
	if not out.has(HOLOGRAM):
		out.append(HOLOGRAM)
	# The Trio's scene: RunDirector loads it at her room.
	out.append(RunDirector.BOSS_SCENE_PATH)
	return out


static func _models_under(dir: String, out: PackedStringArray, depth: int) -> void:
	for entry in ResourceLoader.list_directory(dir):
		if entry.ends_with("/"):
			if depth > 0:
				_models_under(dir.path_join(entry.trim_suffix("/")), out, depth - 1)
		elif MODELS.has(entry.get_extension().to_lower()):
			out.append(dir.path_join(entry))

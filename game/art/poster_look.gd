## Rules §8е.6в (R-77, the author: «плакаты можно так»): a room's posters. Its
## main thing one lit poster (LightPoster) or the ad hologram (§8д.17, R-70: the
## house's rooms but the boss's arena, by holo/chance; the author, 5 December:
## «ок делай») - in the hologram's room no lit poster (hologram_spot()); 1-2
## paper ones, torn or faded; in the ventilation (the net of ducts, the
## chamber: R-58) no lit poster, a scrap of paper at most. On the wall's mounts
## (layout.mounts), clear of the room's boards and the wall kits left there (the
## eye, the cables), over what stands under the mount; a north wall first (a
## side wall the camera sees edge on), a lit one as near the room's middle as
## it goes. The camera (R-64: RoomMounts' eyes) sees each one's lower corners -
## the mounts are seen at a sign's height, a poster comes lower.
class_name PosterLook
extends RefCounted

## The early posters of the tier (game/art/props/posters/).
const LIT: Array[String] = ["poster_worker_aug_1.png", "poster_tower_1.png", "poster_family_1.png"]
const PAPER: Array[String] = ["poster_tower_torn_1.png", "poster_family_torn_1.png", "poster_tower_1.png", "poster_family_1.png", "poster_worker_aug_1.png"]
const TORN: Array[String] = ["poster_tower_torn_1.png", "poster_family_torn_1.png"]
## A lit poster's wall (its box, its tube round it) and its height's middle.
const LIT_WIDTH := 1.6
const LIT_MIDDLE := 1.95
const LIT_TOP_CLEAR := 0.1
## A paper one: its height (a scrap's in the ventilation), its middle, its wall.
const PAPER_HEIGHT := 1.0
const SCRAP_HEIGHT := 0.6
const PAPER_MIDDLE := 1.55
const PAPER_CLEAR := 0.3
## The wall kits that stay there (no mount cuts them out, their neon gone).
const WALL_KITS: Array[String] = ["upravdom_eye", "wall_cables"]
## The ad hologram (R-72) stands in its rooms (the author, 5 December: «ок
## делай»); false: a lit poster in its place, as before it was made.
const HOLOGRAM_AD := true
## Where on a mount a poster is tried, at most, before the next mount.
const TRIES := 6

## A paper poster's picture this wide (on the screen it is some 40 px): its red
## muted as the lit one's (R-77: red the signal's), the whole ones faded. A
## plain material: test_qa_colors reads it.
const PAPER_PIXELS := 256
const FADES: Array[float] = [0.4, 0.55]
## The red of a picture turned this hue: rust (test_qa_colors' red ends at 0.04).
const RUST_HUE := 0.065
static var _pictures: Dictionary[String, Texture2D] = {}
## Rules §8н.6 (task 19, the rooms' transitions): the paper pictures (each ~25 ms
## of a room's build the first time) made in the worker threads at a run's
## start (bake_pictures), their textures made as a room starts (collect).
static var _baked: Dictionary[String, Image] = {}
static var _baking: Dictionary[String, bool] = {}
static var _bake_lock := Mutex.new()
static var _tasks: Array[int] = []


## Hangs `layout`'s posters under `look`, clear of `boards` (LedBoard.dress).
static func dress(layout: RoomLayout, look: Node3D, seed: int, boards: Array[LedBoard]) -> Array[Node3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var placed: Array[Node3D] = []
	var mounts := _free_mounts(layout, boards)
	var vent := layout.themes.has(&"vent")
	var eyes := RoomMounts._Eyes.new(layout)
	var holo := hologram_spot(layout, boards) if HOLOGRAM_AD else {}
	if not holo.is_empty():
		var mount: Dictionary = holo["mount"]
		_take(mounts, holo["wall"], mount["inward"], Hologram.WALL_RUN)
		var hologram := Hologram.new()
		hologram.seed = rng.randi()
		# Task 27: one of the ads by its seed, none another of the room shows.
		hologram.ad_id = HoloAds.pick(hologram.seed, HoloAds.taken_in(look))
		var at: Vector2 = holo["at"]
		# Built facing +Z, the camera, wherever its wall (R-70).
		hologram.position = Vector3(at.x, 0.0, at.y)
		look.add_child(hologram)
		placed.append(hologram)
	elif not vent:
		var lit := _lit(mounts, rng, eyes)
		if lit != null:
			look.add_child(lit)
			placed.append(lit)
	var papers := 1 if vent else rng.randi_range(1, 2)
	for i in papers:
		var paper := _paper(mounts, rng, vent, eyes)
		if paper != null:
			# Twin names are renamed by the tree: each its own.
			paper.name = "PaperPoster%d" % i
			look.add_child(paper)
			placed.append(paper)
	return placed


## R-77: where the room's ad hologram stands, when the room is the hologram's
## (§8д.17, R-70: a room of the house's rule - the flats, the stairs, a rest -
## not the boss's arena, holo/chance by its own seed, a place for it on a mount
## not a cold tube's, its wall's run clear of `boards` (the room's,
## LedBoard.dress), the eye and the cables as a poster is): Hologram.spots_on's
## {at, wall} and its "mount" (the free piece of it); {} for a poster's room. The
## same every call.
static func hologram_spot(layout: RoomLayout, boards: Array[LedBoard] = []) -> Dictionary:
	# §8яп.2: not the event's small room either - its presenter stood over its walls' cut, seen by its nearer camera.
	if NeonKits.rule_of(layout) != NeonKits.RULE_HOUSE or layout.id == RoomTemplates.TIER_BOSS or EventRoom.is_small(layout.id):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.dress_seed, "hologram"])
	if rng.randf() >= Hologram.chance():
		return {}
	var holes := PlaceLook.floor_holes(layout)
	var doors := PlaceLook.doorways(layout)
	var spots: Array[Dictionary] = []
	for mount in _free_mounts(layout, boards):
		for spot: Dictionary in Hologram.spots_on(layout, mount, holes, doors):
			spot["mount"] = mount
			spots.append(spot)
	if spots.is_empty():
		return {}
	return spots[rng.randi_range(0, spots.size() - 1)]


## `layout`'s mounts a poster or the hologram may take: not a cold tube's (the
## neon's place), the runs of `boards` and of the wall kits left there taken out.
static func _free_mounts(layout: RoomLayout, boards: Array[LedBoard]) -> Array[Dictionary]:
	var mounts: Array[Dictionary] = []
	for mount in layout.mounts:
		if int(mount.get("yields", -1)) < 0:
			mounts.append(mount.duplicate())
	for board in boards:
		_take(mounts, Vector2(board.position.x, board.position.z - LedBoard.WALL_OUT), Vector2(0.0, 1.0), board.length + 0.4)
	for item in layout.decor:
		if String(item.get("kind", "")) == "kit" and WALL_KITS.has(String(item.get("kit", ""))):
			var at: Vector2 = item["at"]
			var inward := layout.inward_normal(at)
			if inward != Vector2.ZERO:
				_take(mounts, at, inward, RoomMounts._width_of(String(item["kit"])) + 0.3)
	return mounts


static func _lit(mounts: Array[Dictionary], rng: RandomNumberGenerator, eyes: RoomMounts._Eyes) -> LightPoster:
	var fitting: Array[Dictionary] = []
	for mount in mounts:
		var above := float(mount.get("above", 0.0))
		var middle := maxf(LIT_MIDDLE, above + 0.1 + LightPoster.HEIGHT * 0.5 + LightPoster.FRAME)
		var top := middle + LightPoster.HEIGHT * 0.5 + LightPoster.FRAME + LIT_TOP_CLEAR
		if float(mount["width"]) >= LIT_WIDTH and float(mount.get("top", 0.0)) >= top:
			var row := mount.duplicate()
			row["middle"] = middle
			fitting.append(row)
	# A north wall first: it faces the camera.
	var north := fitting.filter(func(mount: Dictionary) -> bool: return StringName(mount["side"]) == RoomMounts.NORTH)
	var others := fitting.filter(func(mount: Dictionary) -> bool: return StringName(mount["side"]) != RoomMounts.NORTH)
	var found := _seen_spot(_by_middle(north, LIT_WIDTH) + _shuffled(others, rng), LIT_WIDTH, LightPoster.HEIGHT, rng, eyes, true)
	if found.is_empty():
		return null
	var mount: Dictionary = found["mount"]
	var at: Vector2 = found["at"]
	var poster := LightPoster.new()
	poster.name = "LightPoster"
	poster.poster = LIT[rng.randi_range(0, LIT.size() - 1)]
	poster.seed = rng.randi()
	var inward: Vector2 = mount["inward"]
	poster.position = Vector3(at.x, float(mount["middle"]), at.y)
	poster.rotation.y = atan2(inward.x, inward.y)
	_take(mounts, at, inward, LIT_WIDTH)
	return poster


static func _paper(mounts: Array[Dictionary], rng: RandomNumberGenerator, scrap: bool, eyes: RoomMounts._Eyes) -> MeshInstance3D:
	var height := SCRAP_HEIGHT if scrap else PAPER_HEIGHT
	var need := height * 0.75 + PAPER_CLEAR * 2.0
	var fitting: Array = []
	for mount in mounts:
		var middle := maxf(PAPER_MIDDLE, float(mount.get("above", 0.0)) + 0.05 + height * 0.5)
		if float(mount["width"]) >= need and float(mount.get("top", 0.0)) >= middle + height * 0.5 + 0.1:
			var row := mount.duplicate()
			row["middle"] = middle
			fitting.append(row)
	var north := fitting.filter(func(mount: Dictionary) -> bool: return StringName(mount["side"]) == RoomMounts.NORTH)
	var others := fitting.filter(func(mount: Dictionary) -> bool: return StringName(mount["side"]) != RoomMounts.NORTH)
	var found := _seen_spot(_shuffled(north, rng) + _shuffled(others, rng), need, height, rng, eyes)
	if found.is_empty():
		return null
	var mount: Dictionary = found["mount"]
	var at: Vector2 = found["at"]
	var file := TORN[rng.randi_range(0, TORN.size() - 1)] if scrap else PAPER[rng.randi_range(0, PAPER.size() - 1)]
	# The torn ones as they are, the whole ones faded.
	var texture := picture(file, 0.0 if TORN.has(file) else FADES[rng.randi_range(0, FADES.size() - 1)])
	if texture == null:
		return null
	var sheet := QuadMesh.new()
	sheet.size = Vector2(height * float(texture.get_width()) / float(texture.get_height()), height)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.roughness = 0.9
	var paper := MeshInstance3D.new()
	paper.mesh = sheet
	paper.material_override = material
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inward: Vector2 = mount["inward"]
	paper.position = Vector3(at.x, float(mount["middle"]) + rng.randf_range(0.0, 0.15), at.y) + Vector3(inward.x, 0.0, inward.y) * 0.015
	paper.rotation.y = atan2(inward.x, inward.y)
	paper.rotation.z = deg_to_rad(rng.randf_range(-3.0, 3.0))
	_take(mounts, at, inward, need)
	return paper


## The first of `mounts` (each with its "middle") with a spot `width` wide where
## the camera sees the lower corners of a thing `height` high hung there:
## {mount, at}; {} for none. `middle_first`: the spot nearest the room's middle
## tried first.
static func _seen_spot(mounts: Array, width: float, height: float, rng: RandomNumberGenerator, eyes: RoomMounts._Eyes, middle_first: bool = false) -> Dictionary:
	for mount: Dictionary in mounts:
		var inward: Vector2 = mount["inward"]
		var along := Vector2(inward.y, -inward.x)
		var low := float(mount["middle"]) - height * 0.5 + 0.1
		for i in TRIES:
			var at := _nearest_middle(mount, width) if middle_first and i == 0 else _spot(mount, width, rng)
			var seen := true
			for side: float in [-0.5, 0.5]:
				var corner := at + along * width * side * 0.8 + inward * 0.05
				if not eyes._sees(Vector3(corner.x, low, corner.y), -1):
					seen = false
					break
			if seen:
				return {"mount": mount, "at": at}
	return {}


## The point of `mount`'s line nearest the room's middle where `width` fits.
static func _nearest_middle(mount: Dictionary, width: float) -> Vector2:
	var room := maxf(float(mount["width"]) - width, 0.0)
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	var at: Vector2 = mount["at"]
	return at + along * clampf(-at.dot(along), -room * 0.5, room * 0.5)


## `mounts` by how near the room's middle a thing `width` wide comes on them.
static func _by_middle(mounts: Array, width: float) -> Array:
	var out := mounts.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _nearest_middle(a, width).length() < _nearest_middle(b, width).length())
	return out


static func _shuffled(rows: Array, rng: RandomNumberGenerator) -> Array:
	var out := rows.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = out[i]
		out[i] = out[j]
		out[j] = keep
	return out


## Paper poster `file`'s picture: PAPER_PIXELS wide, its red a dark rust (R-77:
## the red muted, the signal's alone), `fade` of the way to a pale grey. Made once.
static func picture(file: String, fade: float) -> Texture2D:
	var key := _picture_key(file, fade)
	collect_pictures()
	if _pictures.has(key):
		return _pictures[key]
	var image := _source_image(file)
	if image == null:
		return null
	_paper_pixels(image, fade)
	var made := ImageTexture.create_from_image(image)
	_pictures[key] = made
	return made


static func _picture_key(file: String, fade: float) -> String:
	return "%s %.2f" % [file, fade]


## Every paper picture (PAPER by its fades) not made yet: its source read here,
## its pixels in a worker thread. The number given to the workers.
static func bake_pictures() -> int:
	var count := 0
	for file in PAPER:
		var fades: Array[float] = [0.0]
		if not TORN.has(file):
			fades = FADES
		for fade in fades:
			var key := _picture_key(file, fade)
			if _pictures.has(key) or _baking.has(key):
				continue
			var image := _source_image(file)
			if image == null:
				continue
			_baking[key] = true
			_tasks.append(WorkerThreadPool.add_task(_bake.bind(key, image, fade), false, "paper poster"))
			count += 1
	return count


## The pictures the workers have finished made textures (the main thread's):
## the number made now.
static func collect_pictures() -> int:
	_bake_lock.lock()
	var done := _baked.duplicate()
	_baked.clear()
	_bake_lock.unlock()
	for key: String in done:
		if not _pictures.has(key):
			_pictures[key] = ImageTexture.create_from_image(done[key])
	# The finished tasks waited on (their pool's entries let go).
	for id in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	return done.size()


## True once `file` with `fade` has its texture (the tests).
static func has_picture(file: String, fade: float) -> bool:
	return _pictures.has(_picture_key(file, fade))


static func _bake(key: String, image: Image, fade: float) -> void:
	_paper_pixels(image, fade)
	_bake_lock.lock()
	_baked[key] = image
	_bake_lock.unlock()


## Paper poster `file`'s picture as read: PAPER_PIXELS wide, RGB.
static func _source_image(file: String) -> Image:
	var source := load(LightPoster.POSTERS_DIR.path_join(file)) as Texture2D
	if source == null:
		return null
	# A copy: without a window the texture gives the image it keeps, and two
	# fades of one file in two workers would change that one together.
	var image := source.get_image().duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGB8)
	image.resize(PAPER_PIXELS, roundi(float(PAPER_PIXELS) * image.get_height() / image.get_width()), Image.INTERPOLATE_BILINEAR)
	return image


## Its red a dark rust, `fade` of the way to a pale grey, the mipmaps made
## (thread-safe: the image alone).
static func _paper_pixels(image: Image, fade: float) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			# Red (the signal's band of hue) turned a dark rust, as on old paper.
			if (c.h < RUST_HUE or c.h > 0.94) and c.s >= 0.25:
				c = Color.from_hsv(RUST_HUE, c.s * 0.75, c.v * 0.8)
			var grey := c.r * 0.3 + c.g * 0.55 + c.b * 0.15
			image.set_pixel(x, y, c.lerp(Color(grey * 0.85 + 0.12, grey * 0.85 + 0.11, grey * 0.85 + 0.1), fade))
	image.generate_mipmaps()


## A point on `mount`'s line where `width` fits, drawn by `rng`.
static func _spot(mount: Dictionary, width: float, rng: RandomNumberGenerator) -> Vector2:
	var room := maxf(float(mount["width"]) - width, 0.0)
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	return (mount["at"] as Vector2) + along * rng.randf_range(-room * 0.5, room * 0.5)


## The wall `width` wide about `middle` taken out of every mount on its line;
## what is left of them shorter than RoomMounts.MIN_WIDTH goes.
static func _take(mounts: Array[Dictionary], middle: Vector2, inward: Vector2, width: float) -> void:
	var along := Vector2(inward.y, -inward.x)
	for mount: Dictionary in mounts.duplicate():
		var other: Vector2 = mount["at"]
		if not (mount["inward"] as Vector2).is_equal_approx(inward) or absf((other - middle).dot(inward)) > RoomMounts.ON_LINE:
			continue
		var centre := (other - middle).dot(along)
		var half := float(mount["width"]) * 0.5
		var low := centre - half
		var high := centre + half
		if high <= -width * 0.5 or low >= width * 0.5:
			continue
		mounts.erase(mount)
		for piece: Vector2 in [Vector2(low, -width * 0.5), Vector2(width * 0.5, high)]:
			if piece.y - piece.x >= RoomMounts.MIN_WIDTH:
				var rest := mount.duplicate()
				rest["at"] = middle + along * (piece.x + piece.y) * 0.5
				rest["width"] = piece.y - piece.x
				mounts.append(rest)

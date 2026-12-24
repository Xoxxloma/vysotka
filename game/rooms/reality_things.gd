## Rules §8н.11: the things of the real world in the house - a van's door in the vents, its wheel in a workshop, a drip
## where a coat rack would stand. After breakthrough 3 (a kit's own Kit.after_breakthrough) the run's rooms take one now
## and then, by a free piece of a wall the camera sees, lit and named by nothing. What a tier may hold is its row's
## (TierDef.reality); a new thing is a kit and its name there. No class_name: preload("res://rooms/reality_things.gd").
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
const TUNING: Dictionary[StringName, float] = {
	## How many a tier gets; the shares add up from tier to tier, so that a run has as many as its tiers times this.
	&"reality/per_tier": 1.1,
}
## The rooms that take one: the fights' and the rest (a boss's, an event's are set to the metre).
const ROOMS: Array[StringName] = Tiers.FIGHTING + [Tiers.REST]
## Free of the ends of its piece of wall, off the wall's line, and off the room's own small things.
const MARGIN := 0.15
const WALL_OFF := 0.02
const FROM_DECOR := 1.0
## A sign hung over it keeps this off its top.
const SIGN_GAP := 0.1
## The floor before it free this far: seen whole, and no trap.
const DEPTH := 2.0
## One a board's amber would dye (Kit.off_boards) keeps this off a board: off the door it hangs over, and off what is
## left of the wall for the second.
const FROM_BOARD := 3.0
## Out of this share of the room by its south wall: the camera, held by the room's bounds, sees it last there.
const SOUTH_OUT := 1.0 / 3.0
## Along its piece of wall it is looked for by this step.
const STEP := 0.4
## A solid one is this far off the spawns.
const FROM_SPAWN := 1.5
## The decor under the ceiling, in the walls' paint or in the floor: in nobody's way.
const NO_BODY: Array[String] = ["lamp", "wainscot", "aisle_line", "stencil", "duct_ribs"]


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## True when the run's room, a `type` one, is to take a thing: the tier's next is due by this room. The tier's rooms
## (`rooms` of them before the boss's) are cut into as many parts as it has things to give, each due in a room of the
## first half of its part: one that finds no wall for it leaves it to the next.
static func due(run: RunState, type: StringName, rooms: int) -> bool:
	if not ROOMS.has(type) or rooms <= 0:
		return false
	var laid := run.reality.values().count(run.level)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, &"reality"])
	var share := maxf(tuned(&"reality/per_tier"), 0.0)
	var from := rng.randf()
	var most := mini(floori(from + share * run.level) - floori(from + share * (run.level - 1)), rooms)
	if laid >= most:
		return false
	rng.seed = hash([run.run_seed, run.level, &"reality"])
	var part := float(rooms) / float(most)
	var room := 0
	for index in laid + 1:
		room = 1 + floori(part * (float(index) + rng.randf() * 0.5))
	return run.room >= room


## One thing of `names` (the tier's on the run's path) laid into `layout` by `room_seed`: one the breakthroughs so far
## let in (Assemblies.available), not `had` by the run. Its name; &"" none - nothing changed.
static func lay(layout: RoomLayout, names: Array[StringName], had: Array[StringName], room_seed: int) -> StringName:
	var open: Array[StringName] = []
	for name in names:
		if not had.has(name) and Assemblies.available(Assemblies.info(name)):
			open.append(name)
	if open.is_empty():
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = room_seed
	SHUFFLE.in_place(open, rng)
	for name in open:
		if _lay_one(layout, name, rng):
			return name
	return &""


static func _lay_one(layout: RoomLayout, name: StringName, rng: RandomNumberGenerator) -> bool:
	var size := _size_of(name)
	var framed: bool = Assemblies.info(name)["wall_in_frame"]
	var plain: bool = Assemblies.info(name)["off_boards"]
	var mounts := layout.mounts.filter(func(mount: Dictionary) -> bool:
		return _takes(mount, size) and (not framed or mount["side"] == RoomMounts.NORTH))
	SHUFFLE.in_place(mounts, rng)
	for mount: Dictionary in mounts:
		var inward: Vector2 = mount["inward"]
		var along := Vector2(inward.y, -inward.x)
		var middle: Vector2 = mount["at"]
		var width: float = mount["width"]
		var offsets: Array[float] = [0.0]
		var reach := (width - size.x) * 0.5 - MARGIN
		for step in range(1, floori(reach / STEP) + 1):
			offsets.append_array([step * STEP, -step * STEP])
		SHUFFLE.in_place(offsets, rng)
		for offset in offsets:
			var at := middle + along * offset
			if _fits(layout, name, at, inward, size) and not (plain and _by_a_door(layout, at, size.x)):
				_put(layout, mount, name, at, inward, size)
				if plain:
					_clear_wall(layout, at, FROM_BOARD + size.x * 0.5)
				return true
	return false


## A board hangs over a door of the north wall (LedBoard.dress) - none in the vents.
static func _by_a_door(layout: RoomLayout, at: Vector2, width: float) -> bool:
	if layout.themes.has(Kit.VENT):
		return false
	for door in layout.doors:
		if layout.inward_normal(door).is_equal_approx(Vector2.DOWN) and door.distance_to(at) < FROM_BOARD + width * 0.5:
			return true
	return false


## The north wall round `at`, `reach` each way, taken out of the room's free pieces: no board, sign or poster there.
static func _clear_wall(layout: RoomLayout, at: Vector2, reach: float) -> void:
	var left: Array[Dictionary] = []
	for mount in layout.mounts:
		var middle: Vector2 = mount["at"]
		var half: float = mount["width"] * 0.5
		if mount["side"] != RoomMounts.NORTH or absf(middle.y - at.y) > reach or absf(middle.x - at.x) >= half + reach:
			left.append(mount)
			continue
		for piece: Vector2 in [Vector2(middle.x - half, at.x - reach), Vector2(at.x + reach, middle.x + half)]:
			if piece.y - piece.x >= RoomMounts.MIN_WIDTH:
				var rest := mount.duplicate()
				rest["at"] = Vector2((piece.x + piece.y) * 0.5, middle.y)
				rest["width"] = piece.y - piece.x
				left.append(rest)
	layout.mounts = left


## A piece of wall (RoomMounts) for a thing `size` large: nothing against it, no cold tube's, its top over the thing's
## and the floor before it free.
static func _takes(mount: Dictionary, size: Vector3) -> bool:
	var above: float = mount.get("above", 0.0)
	var yields: int = mount.get("yields", -1)
	var top: float = mount["top"]
	var depth: float = mount["depth"]
	var width: float = mount["width"]
	return above <= 0.0 and yields < 0 and top >= size.y and depth >= DEPTH and width >= size.x + MARGIN * 2.0


## The thing `size` large fits with its back at `at` of a wall facing `inward`: off the room's bodies, holes, machines
## and small things; a solid one (Kit.block) keeps the ways of the fight and stands off the spawns.
static func _fits(layout: RoomLayout, name: StringName, at: Vector2, inward: Vector2, size: Vector3) -> bool:
	if at.y > layout.size.y * (0.5 - SOUTH_OUT):
		return false
	var rect := _floor_of(at, inward, Vector2(size.x, size.z))
	var solids := Assemblies.solids_of(layout)
	for solid in solids:
		# (Its wall may be a body itself: a duct's mass.)
		if solid.grow(-0.01).intersects(rect):
			return false
	for corner: Vector2 in [rect.position, rect.end, rect.get_center()]:
		if layout.on_machine(corner, MARGIN):
			return false
	for item in layout.decor:
		if NO_BODY.has(str(item.get("kind", ""))) or not item.has("at"):
			continue
		var thing: Vector2 = item["at"]
		if rect.grow(FROM_DECOR).has_point(thing):
			return false
	if Kit.block_of(name) == Vector2.ZERO:
		return true
	for spawn in layout.enemy_spawns + layout.fused_spots + PackedVector2Array([layout.player_spawn]):
		if rect.grow(FROM_SPAWN).has_point(spawn):
			return false
	return Assemblies.keeps_the_ways(rect, layout, solids)


## The signs over it hang above it (RoomMounts: "above").
static func _put(layout: RoomLayout, mount: Dictionary, name: StringName, at: Vector2, inward: Vector2, size: Vector3) -> void:
	var yaw := -rad_to_deg(atan2(inward.x, inward.y))
	if Kit.block_of(name) == Vector2.ZERO:
		PlaceKit.add_decor(layout, [[String(name), at + inward * WALL_OFF, yaw]])
	else:
		PlaceKit.add_kits(layout, [[String(name), at + inward * size.z * 0.5, yaw]])
	mount["above"] = size.y + SIGN_GAP


## The floor a thing `size` (along its wall, out of it) takes with its back at `at`.
static func _floor_of(at: Vector2, inward: Vector2, size: Vector2) -> Rect2:
	var along := Vector2(inward.y, -inward.x) * size.x * 0.5
	return Rect2(at - along, Vector2.ZERO).expand(at + along).expand(at - along + inward * size.y)


## How large kit `name` is: along its wall, high, out of the wall; a solid one's floor is its block.
static func _size_of(name: StringName) -> Vector3:
	var kit := Kit.scene_of(name).instantiate() as Kit
	var size := Vector3.ZERO
	for item: KitItem in kit.find_children("*", "KitItem"):
		size.x = maxf(size.x, (absf(item.position.x) + item.size.x * 0.5) * 2.0)
		size.y = maxf(size.y, item.position.y + item.size.y)
		size.z = maxf(size.z, item.position.z + item.size.z * 0.5)
	if kit.block != Vector2.ZERO:
		size = Vector3(kit.block.x, size.y, kit.block.y)
	kit.free()
	return size * PropScale.of_kit(name)

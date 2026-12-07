## Rules §8д.10-14 (task 13, D-048): the neon on the walls in assemblies - a few
## sources together instead of a lone sign. Eight of them, two variants each, all
## of things already there (the wall monitor, the Housekeeper's eye in its box,
## his notice screen, the old power's poster, the tubes of NeonLook) and Godot's
## geometry (cables, strips, brackets, stripes); no new models (§8д.14).
##
## | id | colour | of |
## | neon_upravdom | amber | the wall monitor with running lines, the eye's box, a bundle of cables, an LED strip |
## | neon_agit | cold white | the old power's poster, two lamps, a cable to a box on the wall |
## | neon_house_sign | cold white | the old house's sign on brackets, its wire |
## | neon_upravdom_sign | amber | a sign of the Housekeeper's on brackets, its wire |
## | neon_notice | amber | the notice screen (wall_notice), a lamp over it |
## | neon_cables | amber | bundles of cables with LEDs under the ceiling and down the wall |
## | neon_hazard | red | a beacon, yellow-and-black stripes on the wall (at a wall only) |
## | neon_vent | amber | LED strips along a duct, a blinking sensor |
##
## Each lights the wall and the floor before it with a spot of its colour (§8д.13)
## - the hazard's red never: red on the floor is an enemy's telegraph. The
## Housekeeper's eye alone (eye()) is the vents' third source (§8д.12).
## Built facing +Z, its back on the wall at z 0, its middle at x 0, on the floor.
class_name NeonKits
extends RefCounted

const UPRAVDOM := &"neon_upravdom"
const AGIT := &"neon_agit"
const HOUSE_SIGN := &"neon_house_sign"
const UPRAVDOM_SIGN := &"neon_upravdom_sign"
const NOTICE := &"neon_notice"
const CABLES := &"neon_cables"
const HAZARD := &"neon_hazard"
const VENT := &"neon_vent"
const KITS: Array[StringName] = [UPRAVDOM, AGIT, HOUSE_SIGN, UPRAVDOM_SIGN, NOTICE, CABLES, HAZARD, VENT]
const VARIANTS := 2
## The Housekeeper's eye alone (eye()): the vents' third source.
const EYE := &"upravdom_eye"
## The old power's hologram (§8д.15-19): hung first, over the count.
const HOLOGRAM := &"hologram"
## The rules of §8д.12 a room goes by (rule_of()), and their sources (R-62).
const RULE_HOUSE := &"house"
const RULE_DUCTS := &"ducts"
const RULE_TECH := &"tech"
const RULE_VENT_PATH := &"vent_path"
const SOURCES_RANGE: Dictionary[StringName, Vector2i] = {
	RULE_HOUSE: Vector2i(3, 5), RULE_DUCTS: Vector2i(2, 3), RULE_TECH: Vector2i(2, 3), RULE_VENT_PATH: Vector2i(2, 3),
}
const MAX_KITS := 3
## A sign's wall: its text's width and this much more (its brackets, its wire).
const SIGN_MARGIN := 0.8
## The rest of a mount shorter than this is no place for anything.
const MIN_PIECE := 1.0
## A gas cylinder this near a wall stands at it: its stripes on that wall.
const GAS_AT_WALL := 0.8
## R-62, R-67 (§8д.22): how many of a room's 3-5 sources each is - the screens,
## the signs, the posters, the lit cables; not the lamps, the eye's box, a
## blinking sensor or a beacon. The Housekeeper's corner: its monitor and its
## cables. The eye alone counts in the vents only (R-58).
const SOURCES: Dictionary[StringName, int] = {
	UPRAVDOM: 2, AGIT: 1, HOUSE_SIGN: 1, UPRAVDOM_SIGN: 1, NOTICE: 1, CABLES: 1, HAZARD: 0, VENT: 1, EYE: 1,
}
## The wall it takes (m) and how high it reaches (m): the places' width and top.
const WIDTH: Dictionary[StringName, float] = {
	UPRAVDOM: 2.4, AGIT: 2.0, HOUSE_SIGN: 3.0, UPRAVDOM_SIGN: 4.6, NOTICE: 1.8, CABLES: 2.6, HAZARD: 1.2, VENT: 2.4, EYE: 1.0,
}
const TOP: Dictionary[StringName, float] = {
	UPRAVDOM: 2.9, AGIT: 2.95, HOUSE_SIGN: 2.95, UPRAVDOM_SIGN: 2.95, NOTICE: 2.6, CABLES: 2.95, HAZARD: 2.7, VENT: 1.15, EYE: 1.1,
}
## The Housekeeper's signs (§8д.11; never over a way out, §8г.19): long ones in two lines.
const UPRAVDOM_TEXTS: Array[String] = ["ВЫХОДА НЕТ", "ЖИЛЬЦЫ ПОД\nЗАЩИТОЙ", "СОБЛЮДАЙТЕ\nГРАФИК"]
## The old house's signs by the room's place (§8д.11).
const HOUSE_TEXTS: Dictionary[StringName, Array] = {
	&"kitchen_v2": ["КУХНЯ"], &"corridor_kitchen": ["КУХНЯ"], &"pillar_hall_v2": ["КРАСНЫЙ\nУГОЛОК"],
	&"gallery_v2": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"], &"corridor_t": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"], &"corridor_l": ["ПРАЧЕЧНАЯ", "ЭТАЖ 3"],
}
const HOUSE_DEFAULT := "ЭТАЖ 3"
## The running lines of the Housekeeper's monitor: one-colour amber on black
## (art bible), written by the engine.
const SCREEN_LINES: Array[String] = [
	"УПРАВДОМ :: ЯРУС 1", "КВ.412  ДОЛГ  ПРОВЕРКА", "ДВИЖЕНИЕ: КОРИДОР Б", "РЕЖИМ ТИШИНЫ  23:00",
	"ЖИЛЕЦ 4-17  ОТМЕЧЕН", "ПОСТОРОННИЙ?  ПОИСК...", "ЛИФТ: ОТКАЗ", "СЧЁТЧИК 0412  НОРМА",
	"ДОСТУП: ЗАПРЕЩЁН", "ПОРЯДОК СОБЛЮДЁН", "КАМЕРА 7: НЕТ СИГНАЛА", "ОБХОД ЧЕРЕЗ 04:12",
]
## The Housekeeper's notices (neon_notice's screen), the same amber on black.
const NOTICE_LINES: Array[String] = [
	"ОБЪЯВЛЕНИЕ", "ВОДА: ОТКЛЮЧЕНИЕ 10-14", "ЖИЛЬЦАМ: ПРОПУСК ПРИ СЕБЕ", "ОБХОД КАЖДЫЙ ЧАС",
	"ЛИФТ НЕ РАБОТАЕТ", "ТИШИНА ПОСЛЕ 23:00", "СООБЩАЙТЕ О ПОСТОРОННИХ", "УПРАВДОМ БЛАГОДАРИТ",
]
## The notice screen is bigger than the monitor's and has fewer, larger lines:
## they read as lines from the camera, not dots (the lead's look at the sheet).
const NOTICE_SIZE := Vector2(1.3, 1.0)
const NOTICE_HEIGHT := 1.55
const NOTICE_ROWS := 4
const NOTICE_FONT := 30
## Sizes of the models put in (their height in the game): the wall monitor, the
## eye's box.
const MONITOR_HEIGHT := 1.15
const EYE_HEIGHT := 0.85
## The models' depth in their own units (they stand 0.95 high there): their back
## goes on the wall.
const MODEL_DEPTH := 0.49
const MODEL_UNIT := 0.95
## The monitor's screen: the glass of its CRT in the model's upper half - its
## middle this much of the model's height over the model's middle, its size in
## the model's height, on the glass's face.
const SCREEN_RAISE := 0.21
const SCREEN_SIZE := Vector2(0.56, 0.47)
const SCREEN_PIXELS := Vector2i(240, 200)
const SCREEN_FONT := 22
const SCREEN_ROWS := 7
const SCREEN_STEP_SEC := 0.45
## The light of an assembly: from this high and this far out, this far (to the
## floor before the wall, §8д.13), this strong.
const LIGHT_HEIGHT := 2.1
const LIGHT_OUT := 0.6
const LIGHT_REACH := 3.0
const LIGHT_ENERGY := 1.2
const CABLE_RADIUS := 0.022
const LED_STEP := 0.32
const LED_SIZE := 0.05
const STRIPE_SIZE := Vector2(0.9, 1.4)

const CRT_CODE := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D screen : source_color, filter_linear;
uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.25, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float violet = 0.0;
uniform float glow = 2.2;
uniform float seed = 0.0;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME + seed;
	uv.x += violet * 0.04 * sin(uv.y * 70.0 + t * 25.0);
	float ink = texture(screen, uv).r;
	float scan = 0.7 + 0.3 * sin(uv.y * 300.0);
	float flicker = 0.9 + 0.1 * step(0.5, hash(floor(t * 11.0) + seed));
	vec2 edge = abs(uv - 0.5) * 2.0;
	float vignette = 1.0 - 0.35 * dot(edge, edge);
	vec3 colour = mix(tint.rgb, glitch_tint.rgb, violet);
	ALBEDO = colour * (ink * glow + 0.04) * scan * flicker * vignette;
}
"""
const STRIPES_CODE := """
shader_type spatial;
render_mode cull_back;
void fragment() {
	float band = step(0.5, fract((UV.x + UV.y) * 4.0));
	ALBEDO = mix(vec3(0.02), vec3(0.85, 0.66, 0.08), band);
	ROUGHNESS = 0.8;
}
"""

static var _crt: Shader
static var _stripes: Shader


## The assembly `id`, variant `variant` (0 or 1), its sign's `text` where it has
## one; `seed` for its flicker. A Node3D "Neon_<id>" with its id, variant and
## sources as meta.
static func build(id: StringName, variant: int, seed: int, text: String = "") -> Node3D:
	var kit := Node3D.new()
	kit.name = String(id)
	kit.set_meta(&"neon_id", id)
	kit.set_meta(&"variant", variant)
	kit.set_meta(&"sources", SOURCES.get(id, 0))
	match id:
		UPRAVDOM:
			_upravdom(kit, variant, seed)
		AGIT:
			_agit(kit, variant, seed)
		HOUSE_SIGN:
			_sign(kit, variant, seed, text if not text.is_empty() else HOUSE_DEFAULT, NeonLook.COLD)
		UPRAVDOM_SIGN:
			_sign(kit, variant, seed, text if not text.is_empty() else UPRAVDOM_TEXTS[0], NeonLook.AMBER)
		NOTICE:
			_notice(kit, variant)
		CABLES:
			_cables(kit, variant, seed)
		HAZARD:
			_hazard(kit, variant, true, NeonLook.BEACON_HEIGHT)
		VENT:
			_vent(kit, variant, seed)
	if id != HAZARD:
		kit.add_child(_light(NeonLook.COLD if id == AGIT or id == HOUSE_SIGN else NeonLook.AMBER, LIGHT_HEIGHT if id != VENT else 1.0))
	return kit


## Rules §8д.12 (task 13): a room's neon on its wall's mounts (layout.mounts,
## RoomMounts) - 3-5 sources (R-62) in 2-3 assemblies, none twice; the posters
## and the agit stand on a north wall, the signs on a north or a side one (R-64);
## the ducts' places 2-3 sources of the vents' light, the cables and the
## Housekeeper's eye (R-58), the technical floor so and his corner by the pump
## room; no signs, posters, notices on the vents' path (layout.path). Over the
## count: a hazard's assembly by each board, pipe and gas cylinder (stripes when
## it is at a wall), a beacon on a post at each hole's corner as before. `seed`
## the room's (layout.dress_seed). Each kit hangs inside its mount, facing in;
## what was hung: [{id, variant, at, inward, sources, node}].
static func dress(layout: RoomLayout, look: Node3D, seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var placed: Array[Dictionary] = []
	_hazards(layout, look, rng, placed)
	var rule := rule_of(layout)
	var mounts: Array[Dictionary] = []
	for mount: Dictionary in layout.mounts:
		mounts.append(mount.duplicate())
	if rule == RULE_TECH:
		# His corner over the pump room (its mount over it), when there is one.
		for mount in mounts:
			if StringName(mount.get("over", &"")) == &"tech_pump_room" and _fits(UPRAVDOM, mount, ""):
				_hang(UPRAVDOM, "", mount, mounts, look, rng, placed)
				break
	var pool := candidates(rule)
	var low: int = SOURCES_RANGE[rule].x
	var high: int = SOURCES_RANGE[rule].y
	var target := rng.randi_range(low, high)
	var order := pool.duplicate()
	_shuffle(order, rng)
	var kits := placed.filter(func(row: Dictionary) -> bool: return row["id"] != HAZARD and row["id"] != HOLOGRAM).size()
	var total := sources_in(placed)
	for id: StringName in order:
		if total >= target or kits >= MAX_KITS:
			break
		var sources: int = SOURCES[id]
		if total + sources > high or _hung(placed, id):
			continue
		# R-69: a sign's text only where it fits whole - a shorter one of the
		# room's where the walls are narrow (the corridors' 1.9-2.9 m).
		var text := ""
		var fitting: Array = []
		for option: String in _texts_for(id, layout, rng):
			fitting = mounts.filter(func(mount: Dictionary) -> bool: return _fits(id, mount, option))
			# R-69: a cold north tube yields its wall only when nothing else holds it.
			var free := fitting.filter(func(mount: Dictionary) -> bool: return int(mount.get("yields", -1)) < 0)
			if not free.is_empty():
				fitting = free
			if not fitting.is_empty():
				text = option
				break
		if fitting.is_empty():
			continue
		var chosen: Dictionary = fitting[rng.randi_range(0, fitting.size() - 1)]
		_hang(id, text, chosen, mounts, look, rng, placed)
		_yield_tube(layout, chosen, mounts)
		kits += 1
		total += sources
	# Rules §8д.17, R-70: then the hologram - at most one, by chance, in the
	# house's rooms but the boss's arena; a cold tube's wall only if the neon
	# took none (its other tubes' mounts went then).
	if rule == RULE_HOUSE and layout.id != RoomTemplates.TIER_BOSS and rng.randf() < Hologram.chance():
		_hang_hologram(layout, mounts, look, rng, placed)
	return placed


static func _hang_hologram(layout: RoomLayout, mounts: Array[Dictionary], look: Node3D, rng: RandomNumberGenerator, placed: Array[Dictionary]) -> void:
	var holes := PlaceLook.floor_holes(layout)
	var doors := PlaceLook.doorways(layout)
	var free: Array = []
	var tubes: Array = []
	for mount in mounts:
		for spot: Dictionary in Hologram.spots_on(layout, mount, holes, doors):
			spot["mount"] = mount
			(tubes if int(mount.get("yields", -1)) >= 0 else free).append(spot)
	var spots := free if not free.is_empty() else tubes
	if spots.is_empty():
		return
	var spot: Dictionary = spots[rng.randi_range(0, spots.size() - 1)]
	var holo := Hologram.new()
	holo.seed = rng.randi()
	# Task 27: one of the ads by its seed, none another of the room shows.
	holo.ad_id = HoloAds.pick(holo.seed, HoloAds.taken_in(look))
	var at: Vector2 = spot["at"]
	# Facing the camera wherever its wall (R-70).
	holo.position = Vector3(at.x, 0.0, at.y)
	look.add_child(holo)
	var mount: Dictionary = spot["mount"]
	placed.append({"id": HOLOGRAM, "variant": 0, "at": spot["wall"], "inward": mount["inward"], "sources": 0, "node": holo, "text": "", "stands": at})
	_take(mounts, spot["wall"], mount["inward"], Hologram.WALL_RUN)
	_yield_tube(layout, mount, mounts)


## Which of the rules of §8д.12 a room goes by: the ducts' places, the technical
## floor, the vents' path elsewhere, the house (the flats, the stairs, a rest).
static func rule_of(layout: RoomLayout) -> StringName:
	if layout.themes.has(&"vent"):
		return RULE_DUCTS
	if layout.themes.has(&"tech"):
		return RULE_TECH
	if layout.path == TierPlan.VENT:
		return RULE_VENT_PATH
	return RULE_HOUSE


## The assemblies a room of `rule` may hang (§8д.10's «Где»).
static func candidates(rule: StringName) -> Array[StringName]:
	match rule:
		RULE_DUCTS, RULE_TECH:
			return [VENT, CABLES, EYE]
		RULE_VENT_PATH:
			return [CABLES, EYE]
	return [UPRAVDOM, AGIT, HOUSE_SIGN, UPRAVDOM_SIGN, NOTICE, CABLES]


## The sources (R-62) of what `placed` holds; the hazards none.
static func sources_in(placed: Array[Dictionary]) -> int:
	var total := 0
	for row in placed:
		total += int(row["sources"])
	return total


## The wall `id` takes (a sign by its text's width).
static func width_of(id: StringName, text: String) -> float:
	if (id == HOUSE_SIGN or id == UPRAVDOM_SIGN) and not text.is_empty():
		return float(NeonLook.word_mesh(text)[1]) + SIGN_MARGIN
	return WIDTH.get(id, 1.0)


static func _fits(id: StringName, mount: Dictionary, text: String) -> bool:
	var side := StringName(mount.get("side", &""))
	if id == AGIT and side != RoomMounts.NORTH:
		return false
	if (id == HOUSE_SIGN or id == UPRAVDOM_SIGN) and not [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(side):
		return false
	return float(mount.get("width", 0.0)) >= width_of(id, text) and float(mount.get("top", 0.0)) >= TOP.get(id, 3.0)


static func _hung(placed: Array[Dictionary], id: StringName) -> bool:
	for row in placed:
		if row["id"] == id:
			return true
	return false


## `id` hung inside `mount` at a place along it drawn by `rng`; the mount's rest
## either side goes back among `mounts` as two shorter ones.
static func _hang(id: StringName, text: String, mount: Dictionary, mounts: Array[Dictionary], look: Node3D, rng: RandomNumberGenerator, placed: Array[Dictionary]) -> void:
	var width := width_of(id, text)
	var room := float(mount["width"]) - width
	var shift := rng.randf_range(-room * 0.5, room * 0.5)
	var at: Vector2 = mount["at"]
	var inward: Vector2 = mount["inward"]
	var along := Vector2(inward.y, -inward.x)
	var middle := at + along * shift
	var node: Node3D
	if id == EYE:
		node = eye(float(mount["top"]))
	else:
		node = build(id, rng.randi_range(0, VARIANTS - 1), rng.randi(), text)
	node.position = Vector3(middle.x, 0.0, middle.y)
	node.rotation.y = atan2(inward.x, inward.y)
	look.add_child(node)
	placed.append({"id": id, "variant": int(node.get_meta(&"variant", 0)), "at": middle, "inward": inward, "sources": SOURCES.get(id, 0), "node": node, "text": text})
	_take(mounts, middle, inward, width)


## The wall `width` wide about `middle` taken out of every mount on its line (the
## mounts of one wall may overlap); what is left of them shorter than MIN_PIECE goes.
static func _take(mounts: Array[Dictionary], middle: Vector2, inward: Vector2, width: float) -> void:
	var along := Vector2(inward.y, -inward.x)
	for mount: Dictionary in mounts.duplicate():
		var other: Vector2 = mount["at"]
		if not (mount["inward"] as Vector2).is_equal_approx(inward) or absf((other - middle).dot(inward)) > 0.01:
			continue
		var centre := (other - middle).dot(along)
		var half := float(mount["width"]) * 0.5
		var low := centre - half
		var high := centre + half
		if high <= -width * 0.5 or low >= width * 0.5:
			continue
		mounts.erase(mount)
		for piece: Vector2 in [Vector2(low, -width * 0.5), Vector2(width * 0.5, high)]:
			if piece.y - piece.x >= MIN_PIECE:
				var rest := mount.duplicate()
				rest["at"] = middle + along * (piece.x + piece.y) * 0.5
				rest["width"] = piece.y - piece.x
				mounts.append(rest)


## The texts `id` may carry in the room, in an order drawn by `rng`; [""] for
## an assembly with none.
static func _texts_for(id: StringName, layout: RoomLayout, rng: RandomNumberGenerator) -> Array[String]:
	var texts: Array[String] = []
	if id == HOUSE_SIGN:
		for text: String in HOUSE_TEXTS.get(layout.id, [HOUSE_DEFAULT]):
			texts.append(text)
	elif id == UPRAVDOM_SIGN:
		texts.append_array(UPRAVDOM_TEXTS)
	else:
		return [""]
	_shuffle(texts, rng)
	return texts


## R-69: a mount taken where a cold north tube was - that tube comes down
## (layout.taken_tube, RoomLook takes it off), and no other tube yields in the room.
static func _yield_tube(layout: RoomLayout, mount: Dictionary, mounts: Array[Dictionary]) -> void:
	var tube := int(mount.get("yields", -1))
	if tube < 0:
		return
	if &"taken_tube" in layout:
		layout.set(&"taken_tube", tube)
	for other: Dictionary in mounts.duplicate():
		if int(other.get("yields", -1)) >= 0:
			mounts.erase(other)


## A hazard's assembly by each board and pipe on its wall (the stripes), each gas
## cylinder (its beacon on its top; the stripes when it stands at a wall); a
## beacon on a post at each hole's corner.
static func _hazards(layout: RoomLayout, look: Node3D, rng: RandomNumberGenerator, placed: Array[Dictionary]) -> void:
	for at: Vector2 in Array(layout.panels) + Array(layout.pipes):
		_put_hazard(look, at, layout.inward_normal(at), true, NeonLook.BEACON_HEIGHT, rng, placed)
	var half := layout.size * 0.5
	for at: Vector2 in layout.gas:
		var to_wall := minf(half.x - absf(at.x), half.y - absf(at.y))
		var inward := Vector2(0.0, 1.0)
		if half.x - absf(at.x) < half.y - absf(at.y):
			inward = Vector2(-signf(at.x), 0.0)
		elif at.y != 0.0:
			inward = Vector2(0.0, -signf(at.y))
		_put_hazard(look, at, inward, to_wall <= GAS_AT_WALL, NeonLook.GAS_BEACON_HEIGHT, rng, placed)
	for rect in layout.hatches:
		var post := NeonLook.beacon(NeonLook.POST_HEIGHT)
		post.name = "Beacon%d" % look.get_child_count()
		post.position = Vector3(rect.position.x, 0.0, rect.position.y)
		look.add_child(post)


static func _put_hazard(look: Node3D, at: Vector2, inward: Vector2, at_wall: bool, height: float, rng: RandomNumberGenerator, placed: Array[Dictionary]) -> void:
	var node := hazard(rng.randi_range(0, VARIANTS - 1), at_wall, height)
	node.position = Vector3(at.x, 0.0, at.y)
	if inward != Vector2.ZERO:
		node.rotation.y = atan2(inward.x, inward.y)
	look.add_child(node)
	placed.append({"id": HAZARD, "variant": int(node.get_meta(&"variant")), "at": at, "inward": inward, "sources": 0, "node": node, "text": ""})


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = items[i]
		items[i] = items[j]
		items[j] = keep


## A hazard's assembly by it: the stripes only when the hazard stands at a wall
## (§8д.10, R-67), else the beacon alone.
static func hazard(variant: int, at_wall: bool, height: float = NeonLook.BEACON_HEIGHT) -> Node3D:
	var kit := Node3D.new()
	kit.name = String(HAZARD)
	kit.set_meta(&"neon_id", HAZARD)
	kit.set_meta(&"variant", variant)
	kit.set_meta(&"sources", 0)
	kit.set_meta(&"stripes", at_wall)
	_hazard(kit, variant, at_wall, height)
	return kit


## The Housekeeper's eye in its box alone, a short amber light: in the vents one
## of their 2-3 sources (§8д.12).
static func eye(top: float) -> Node3D:
	var kit := Node3D.new()
	kit.name = String(EYE)
	kit.set_meta(&"neon_id", &"upravdom_eye")
	kit.set_meta(&"variant", 0)
	kit.set_meta(&"sources", 1)
	var height := minf(top - EYE_HEIGHT * 0.5 - 0.05, 1.7)
	_model(kit, "house_ai_terminal", EYE_HEIGHT, Vector3(0.0, height, 0.0), "Eye")
	kit.add_child(_light(NeonLook.AMBER, height))
	return kit


static func _upravdom(kit: Node3D, variant: int, seed: int) -> void:
	var side := 1.0 if variant == 0 else -1.0
	var monitor_at := Vector3(-0.55 * side, 1.95 if variant == 0 else 1.75, 0.0)
	var eye_at := Vector3(0.6 * side, 1.55 if variant == 0 else 2.15, 0.0)
	var glow := NeonGlow.new()
	glow.name = "Monitor"
	glow.seed = seed
	kit.add_child(glow)
	_model(glow, "wall_monitor", MONITOR_HEIGHT, monitor_at, "Body")
	var screen := _screen(seed, SCREEN_LINES, SCREEN_SIZE * MONITOR_HEIGHT, SCREEN_ROWS, SCREEN_FONT)
	screen.position = monitor_at + Vector3(0.0, SCREEN_RAISE * MONITOR_HEIGHT, MODEL_DEPTH * MONITOR_HEIGHT / MODEL_UNIT + 0.01)
	glow.add_child(screen)
	glow.picture = screen.get_meta(&"crt") as ShaderMaterial
	kit.add_child(screen.get_meta(&"viewport") as SubViewport)
	_model(kit, "house_ai_terminal", EYE_HEIGHT, eye_at, "Eye")
	# The bundle: from the monitor's foot down to the floor, and up to the strip.
	var foot := monitor_at + Vector3(0.0, -MONITOR_HEIGHT * 0.5, 0.06)
	kit.add_child(_cable_run("Cables", [foot, foot + Vector3(0.0, -0.4, 0.0), Vector3(foot.x + 0.15 * side, 0.05, 0.06)], 3, seed, false))
	kit.add_child(_cable_run("CablesUp", [eye_at + Vector3(0.0, EYE_HEIGHT * 0.5, 0.05), Vector3(eye_at.x, 2.75, 0.05)], 2, seed + 1, false))
	kit.add_child(_strip("Strip", Vector3(0.0, 2.8, 0.05), 2.2, NeonLook.AMBER))


static func _agit(kit: Node3D, variant: int, seed: int) -> void:
	var poster := NeonLook.poster(seed)
	_one_light(poster)
	kit.add_child(poster)
	# Its lamps over the poster (R-69: the north walls are narrow, 2.0 m at most).
	var lamp_y := NeonLook.POSTER_HEIGHT + NeonLook.POSTER_SIZE.y * 0.5 + 0.12
	var lamps: Array[float] = [-0.5, 0.5]
	if variant == 1:
		lamps = [-0.65, 0.65]
	for x in lamps:
		kit.add_child(_lamp("Lamp", Vector3(x, lamp_y, 0.0), NeonLook.COLD))
	var box_at := Vector3(0.88 if variant == 0 else -0.88, 0.85, 0.06)
	kit.add_child(_box("Box", box_at, Vector3(0.28, 0.36, 0.12), Color(0.18, 0.19, 0.21)))
	var from := Vector3(NeonLook.POSTER_SIZE.x * 0.5 * signf(box_at.x), NeonLook.POSTER_HEIGHT - 0.6, 0.04)
	kit.add_child(_cable_run("Cable", [from, Vector3(box_at.x, from.y, 0.04), box_at + Vector3(0.0, 0.18, 0.0)], 1, seed, false))


static func _sign(kit: Node3D, variant: int, seed: int, text: String, colour: Color) -> void:
	var sign := NeonLook.sign(text, seed, colour)
	_one_light(sign)
	kit.add_child(sign)
	var width: float = NeonLook.word_mesh(text)[1]
	var lines := text.count("\n") + 1
	var low := NeonLook.SIGN_HEIGHT - NeonLook.SIGN_LETTER * 0.5 - NeonLook.SIGN_LINE * (lines - 1) * 0.5
	var high := low + NeonLook.SIGN_LETTER + NeonLook.SIGN_LINE * (lines - 1)
	if variant == 0:
		# Two brackets over it, its wire up to the ceiling.
		for side: float in [-1.0, 1.0]:
			kit.add_child(_box("Bracket", Vector3(side * width * 0.4, high + 0.12, 0.08), Vector3(0.05, 0.05, 0.16), Color(0.2, 0.21, 0.23)))
		kit.add_child(_cable_run("Wire", [Vector3(width * 0.4, high + 0.12, 0.12), Vector3(width * 0.4, 2.95, 0.12)], 1, seed, false))
	else:
		# A dark backboard behind it, its wire down the wall to a box.
		kit.add_child(_box("Board", Vector3(0.0, (low + high) * 0.5, 0.015), Vector3(width + 0.4, high - low + 0.4, 0.03), Color(0.08, 0.08, 0.09)))
		var box_at := Vector3(-(width * 0.5 + 0.35), 1.1, 0.06)
		kit.add_child(_box("Box", box_at, Vector3(0.24, 0.3, 0.1), Color(0.18, 0.19, 0.21)))
		kit.add_child(_cable_run("Wire", [Vector3(-width * 0.5, (low + high) * 0.5, 0.05), Vector3(box_at.x, (low + high) * 0.5, 0.05), box_at + Vector3(0.0, 0.15, 0.0)], 1, seed, false))


## The notice screen (the room kit wall_notice's look, a frame and its amber
## screen of the Housekeeper's notices), a lamp over it or on an arm.
static func _notice(kit: Node3D, variant: int) -> void:
	var glow := NeonGlow.new()
	glow.name = "Notice"
	glow.seed = 11 + variant
	kit.add_child(glow)
	glow.add_child(_box("Frame", Vector3(0.0, NOTICE_HEIGHT, 0.03), Vector3(NOTICE_SIZE.x + 0.1, NOTICE_SIZE.y + 0.1, 0.06), Color(0.12, 0.12, 0.13)))
	var screen := _screen(glow.seed, NOTICE_LINES, NOTICE_SIZE, NOTICE_ROWS, NOTICE_FONT)
	screen.position = Vector3(0.0, NOTICE_HEIGHT, 0.065)
	glow.add_child(screen)
	glow.picture = screen.get_meta(&"crt") as ShaderMaterial
	kit.add_child(screen.get_meta(&"viewport") as SubViewport)
	if variant == 0:
		kit.add_child(_lamp("Lamp", Vector3(0.0, 2.3, 0.0), NeonLook.AMBER))
	else:
		kit.add_child(_box("Arm", Vector3(0.7, 2.3, 0.25), Vector3(0.04, 0.04, 0.5), Color(0.2, 0.21, 0.23)))
		kit.add_child(_lamp("Lamp", Vector3(0.7, 2.25, 0.45), NeonLook.AMBER))
		kit.add_child(_cable_run("Wire", [Vector3(0.7, 2.3, 0.04), Vector3(0.7, 2.95, 0.04)], 1, 0, false))


static func _cables(kit: Node3D, variant: int, seed: int) -> void:
	var half := WIDTH[CABLES] * 0.5
	if variant == 0:
		kit.add_child(_cable_run("Bundle", [Vector3(-half, 2.75, 0.08), Vector3(half, 2.75, 0.08)], 4, seed, true))
		kit.add_child(_cable_run("Drop", [Vector3(half - 0.3, 2.75, 0.08), Vector3(half - 0.3, 0.05, 0.08)], 2, seed + 3, true))
	else:
		kit.add_child(_cable_run("Bundle", [Vector3(-half, 2.8, 0.08), Vector3(-0.2, 2.8, 0.08), Vector3(0.6, 1.3, 0.08), Vector3(half, 1.3, 0.08)], 5, seed, true))
		kit.add_child(_box("Junction", Vector3(0.6, 1.3, 0.1), Vector3(0.3, 0.3, 0.14), Color(0.17, 0.18, 0.2)))


static func _hazard(kit: Node3D, variant: int, at_wall: bool, height: float) -> void:
	var beacon := NeonLook.beacon(height)
	beacon.position.x = 0.0 if variant == 0 else 0.35
	kit.add_child(beacon)
	if not at_wall:
		return
	if _stripes == null:
		_stripes = Shader.new()
		_stripes.code = STRIPES_CODE
	var material := ShaderMaterial.new()
	material.shader = _stripes
	var quad := QuadMesh.new()
	quad.size = STRIPE_SIZE
	quad.material = material
	var panel := MeshInstance3D.new()
	panel.name = "Stripes"
	panel.mesh = quad
	panel.position = Vector3(0.0 if variant == 0 else -0.25, 1.35, 0.012)
	if variant == 1:
		panel.rotation.z = PI
	kit.add_child(panel)


static func _vent(kit: Node3D, variant: int, seed: int) -> void:
	var half := WIDTH[VENT] * 0.5
	# Under the cut of a duct's mass (vent/mass_height 1.2 m, f155560).
	var heights: Array[float] = [0.9]
	if variant == 1:
		heights = [0.6, 0.95]
	for i in heights.size():
		kit.add_child(_strip("Strip%d" % i, Vector3(0.0, heights[i], 0.03), WIDTH[VENT] - 0.2, NeonLook.AMBER))
	var sensor := NeonGlow.new()
	sensor.name = "Sensor"
	sensor.blink = true
	sensor.seed = seed
	var lamp := NeonLook._glow_material(NeonLook.AMBER * 3.0, null)
	lamp.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	lamp.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.08, 0.05)
	box.material = lamp
	var led := MeshInstance3D.new()
	led.mesh = box
	led.position = Vector3(half - 0.25 if variant == 0 else 0.0, 1.05 if variant == 0 else 0.78, 0.04)
	sensor.add_child(led)
	sensor.lamp = lamp
	kit.add_child(sensor)


## The wall monitor's screen: running lines of SCREEN_LINES in one-colour amber
## on black, written in a viewport, shown through CRT_CODE (scan lines, a flicker,
## violet when NeonGlow bursts). Its viewport rides as meta "viewport", its
## material as "crt".
static func _screen(seed: int, pool: Array[String], size: Vector2, rows: int, font: int) -> MeshInstance3D:
	var viewport := SubViewport.new()
	viewport.name = "ScreenText"
	viewport.size = SCREEN_PIXELS
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = Vector2(SCREEN_PIXELS)
	viewport.add_child(back)
	var lines := RunningLines.new()
	lines.name = "Lines"
	lines.seed = seed
	lines.pool = pool
	lines.rows = rows
	lines.font = font
	lines.size = Vector2(SCREEN_PIXELS)
	viewport.add_child(lines)
	if _crt == null:
		_crt = Shader.new()
		_crt.code = CRT_CODE
	var material := ShaderMaterial.new()
	material.shader = _crt
	material.set_shader_parameter(&"screen", viewport.get_texture())
	material.set_shader_parameter(&"tint", NeonLook.AMBER)
	material.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	material.set_shader_parameter(&"seed", float(seed % 89))
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	screen.mesh = quad
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.set_meta(&"viewport", viewport)
	screen.set_meta(&"crt", material)
	return screen


## The assembly's own light (KitLight, to the floor too, §8д.13) is its one: the
## short wall light of NeonLook's sign or poster goes - the two washed a cold
## sign out white.
static func _one_light(glow: Node3D) -> void:
	var light := glow.get_node_or_null(^"WallLight")
	if light != null:
		glow.remove_child(light)
		light.free()


## A prop of the game's models put `height` high, its middle at `at`, its back on
## the wall; a grey box of that size while its model is missing.
static func _model(parent: Node3D, name: String, height: float, at: Vector3, node_name: String) -> Node3D:
	var scene := ObstacleLook.scene_of(name)
	var node: Node3D
	if scene != null:
		node = scene.instantiate() as Node3D
		node.scale = Vector3.ONE * (height / MODEL_UNIT)
		node.position = at + Vector3(0.0, 0.0, MODEL_DEPTH * 0.5 * height / MODEL_UNIT)
	else:
		node = _box(node_name, at + Vector3(0.0, 0.0, 0.1), Vector3(height * 0.6, height, 0.2), Color(0.2, 0.2, 0.22))
	node.name = node_name
	parent.add_child(node)
	return node


## Cables along `points` (on the wall), `count` of them side by side; `leds`:
## small amber lights on them every LED_STEP.
static func _cable_run(name: String, points: Array, count: int, seed: int, leds: bool) -> Node3D:
	var holder := Node3D.new()
	holder.name = name
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.06, 0.06, 0.07)
	rubber.roughness = 0.7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in count:
		var off := Vector3(0.0, 0.0, CABLE_RADIUS * 2.2 * k) + Vector3(CABLE_RADIUS * 1.5 * (k % 2), 0.0, 0.0)
		for i in points.size() - 1:
			_tube(tool, (points[i] as Vector3) + off, (points[i + 1] as Vector3) + off, CABLE_RADIUS)
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "Rubber"
	mesh.mesh = tool.commit()
	mesh.material_override = rubber
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mesh)
	if leds:
		# Amber, not blown white: under the environment's glow.
		var glow := NeonLook._glow_material(NeonLook.AMBER * 1.6, null)
		var box := BoxMesh.new()
		box.size = Vector3.ONE * LED_SIZE
		box.material = glow
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for i in points.size() - 1:
			var a: Vector3 = points[i]
			var b: Vector3 = points[i + 1]
			var steps := maxi(int(a.distance_to(b) / LED_STEP), 1)
			for s in steps:
				if rng.randf() < 0.25:
					continue
				var led := MeshInstance3D.new()
				led.name = "Led"
				led.mesh = box
				led.position = a.lerp(b, (s + 0.5) / steps) + Vector3(0.0, 0.0, CABLE_RADIUS * 2.5 * count)
				led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(led)
	return holder


## A tube from `a` to `b` of `radius`.
static func _tube(tool: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
	var along := b - a
	if along.length() < 0.001:
		return
	var way := along.normalized()
	var side := way.cross(Vector3.BACK)
	if side.length() < 0.01:
		side = way.cross(Vector3.UP)
	side = side.normalized()
	var up := way.cross(side).normalized()
	var sides := 6
	for k in sides:
		var t0 := TAU * k / sides
		var t1 := TAU * (k + 1) / sides
		var o0 := (side * cos(t0) + up * sin(t0)) * radius
		var o1 := (side * cos(t1) + up * sin(t1)) * radius
		tool.add_vertex(a + o0)
		tool.add_vertex(b + o0)
		tool.add_vertex(b + o1)
		tool.add_vertex(a + o0)
		tool.add_vertex(b + o1)
		tool.add_vertex(a + o1)


## A thin glowing strip along the wall, `length` long, its middle at `at`.
static func _strip(name: String, at: Vector3, length: float, colour: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3(length, 0.03, 0.03)
	box.material = NeonLook._glow_material(colour * 2.6, null)
	var strip := MeshInstance3D.new()
	strip.name = name
	strip.mesh = box
	strip.position = at
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return strip


## A small lamp on the wall: a dark cap and a glowing shade under it.
static func _lamp(name: String, at: Vector3, colour: Color) -> Node3D:
	var lamp := Node3D.new()
	lamp.name = name
	lamp.position = at
	lamp.add_child(_box("Cap", Vector3(0.0, 0.05, 0.1), Vector3(0.3, 0.06, 0.2), Color(0.16, 0.17, 0.19)))
	var shade := BoxMesh.new()
	shade.size = Vector3(0.24, 0.05, 0.16)
	shade.material = NeonLook._glow_material(colour * 2.4, null)
	var glow := MeshInstance3D.new()
	glow.name = "Shade"
	glow.mesh = shade
	glow.position = Vector3(0.0, 0.0, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(glow)
	return lamp


static func _box(name: String, at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.6
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.name = name
	mesh.mesh = box
	mesh.position = at
	return mesh


## The assembly's light on the wall and the floor before it (§8д.13): no shadow.
static func _light(colour: Color, height: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "KitLight"
	light.light_color = colour
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_REACH
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.light_specular = 0.1
	light.position = Vector3(0.0, height, LIGHT_OUT)
	return light


## The monitor's running lines: a column of SCREEN_LINES moving up a line every
## SCREEN_STEP_SEC, a new one at the foot (white ink: the screen's shader tints it).
class RunningLines extends Label:
	var seed: int = 0
	var pool: Array[String] = SCREEN_LINES
	var rows: int = SCREEN_ROWS
	var font: int = SCREEN_FONT
	var _rng := RandomNumberGenerator.new()
	var _left: float = 0.0
	var _shown: PackedStringArray = []

	func _ready() -> void:
		_rng.seed = seed
		add_theme_font_size_override(&"font_size", font)
		add_theme_color_override(&"font_color", Color.WHITE)
		vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		for i in rows:
			_shown.append(pool[_rng.randi_range(0, pool.size() - 1)])
		text = "\n".join(_shown)

	func _process(delta: float) -> void:
		_left -= delta
		if _left > 0.0:
			return
		_left = SCREEN_STEP_SEC
		_shown.remove_at(0)
		_shown.append(pool[_rng.randi_range(0, pool.size() - 1)])
		text = "\n".join(_shown)

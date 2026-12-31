## The places of the way up, bottom up, a row each: the basement, the tiers, the roof. A row is the whole of what
## tells one place from another in the show (docs/tasks/139_tower_between_tiers.md).
extends RefCounted

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACE := preload("res://story/tower/tower_place.gd")

## `lights`: [left, right (metres), low, high (shares of the picture's height), its second, how it comes on];
## the rest - the fields of tower_place.gd, `soft` in metres, `name_up` and `aim_up` in metres up where the
## storey's own (NAME_UP, AIM_UNDER) will not do.
const ROWS: Array[Dictionary] = [
	{"storey": &"b", "name_key": &"TIER_NAME_0", "keep": 0.55, "stairs": Vector2(-0.55, 0.72), "name_up": 0.3},
	{
		"storey": &"1", "name_key": &"TIER_NAME_1", "stairs": Vector2(0.72, 7.2), "aim": -2.0, "zoom": 36.0,
		"lamp": &"card_hover",
		"lights": [
			[-6.0, -1.6, 0.0, 0.49, 0.05, PLACE.BLINK], [8.7, 13.0, 0.0, 0.49, 0.22, PLACE.BLINK],
			[-1.6, 6.7, 0.49, 1.0, 0.12, PLACE.BLINK], [-6.0, -2.8, 0.49, 1.0, 0.0, PLACE.EVEN],
			[-1.6, 8.7, 0.0, 0.49, 0.3, PLACE.EVEN], [10.4, 13.8, 0.49, 1.0, 0.38, PLACE.BLINK],
			[-16.6, -14.1, 0.49, 1.0, 0.45, PLACE.BLINK], [-13.1, -9.8, 0.0, 0.49, 0.34, PLACE.BLINK],
			[13.8, 16.6, 0.49, 1.0, 0.18, PLACE.EVEN], [6.7, 10.4, 0.49, 1.0, 0.5, PLACE.EVEN],
			[-14.1, -9.8, 0.49, 1.0, 0.5, PLACE.EVEN], [13.0, 16.6, 0.0, 0.49, 0.5, PLACE.EVEN],
			[-16.6, -13.1, 0.0, 0.49, 0.5, PLACE.EVEN],
		],
	},
	{
		"storey": &"2", "name_key": &"TIER_NAME_2", "stairs": Vector2(7.2, 15.6), "aim": -3.2, "zoom": 42.0, "soft": 0.7,
		"lamp": &"menu_ok",
		"lights": [
			[-6.0, -1.5, 0.0, 1.0, 0.0, PLACE.STRIKE], [-1.5, 3.0, 0.0, 1.0, 0.14, PLACE.STRIKE],
			[3.0, 7.3, 0.0, 1.0, 0.28, PLACE.STRIKE], [7.3, 13.1, 0.0, 1.0, 0.42, PLACE.STRIKE],
			[-13.1, -9.8, 0.0, 1.0, 0.5, PLACE.STRIKE],
		],
	},
	{
		"storey": &"3", "name_key": &"TIER_NAME_3", "stairs": Vector2(15.6, 23.0), "aim": -3.2, "zoom": 46.0,
		"lamp": &"board_tick",
		"lights": [
			[-6.0, -3.075, 0.47, 1.0, 0.0, PLACE.STRIKE], [-3.075, -0.15, 0.47, 1.0, 0.06, PLACE.STRIKE],
			[-0.15, 2.775, 0.47, 1.0, 0.12, PLACE.STRIKE], [2.775, 5.7, 0.47, 1.0, 0.18, PLACE.STRIKE],
			[5.7, 8.625, 0.47, 1.0, 0.24, PLACE.STRIKE], [8.625, 11.55, 0.47, 1.0, 0.3, PLACE.STRIKE],
			[-6.0, 11.6, 0.0, 0.47, 0.42, PLACE.STRIKE], [-11.6, -9.8, 0.0, 1.0, 0.42, PLACE.STRIKE],
		],
	},
	{
		"storey": &"4", "name_key": &"TIER_NAME_4", "stairs": Vector2(23.0, 31.6), "aim": -3.2, "zoom": 46.0,
		"lamp": &"footlights_loop",
		"lights": [[-9.6, 9.6, 0.0, 1.0, 0.0, PLACE.SLOW]],
	},
	{
		"storey": &"top", "name_key": &"TIER_NAME_ROOF", "aim": -0.6, "aim_up": 41.2, "zoom": 27.0, "push": -0.05,
		"open_air": true, "lit": &"roof_on", "lamp": &"decoy_cast",
	},
]
## A place's name from outside, a share of its storey's height up.
const NAME_UP := 0.35
## The camera's middle under the middle of the storey, metres.
const AIM_UNDER := 0.6
const PUSH := 0.05


## Every place of `house`, bottom up.
static func of(house: HOUSE) -> Array[PLACE]:
	var out: Array[PLACE] = []
	for row in ROWS:
		out.append(_place(row, house, out.size()))
	return out


static func _place(row: Dictionary, house: HOUSE, index: int) -> PLACE:
	var place := PLACE.new()
	var id: StringName = row["storey"]
	var storey := house.storeys[id]
	place.index = index
	place.storey = storey
	place.name_key = row["name_key"]
	place.open_air = row.get("open_air", false)
	place.lit = row.get("lit", StringName("tier_%s_on" % id))
	if not place.open_air:
		place.dark = StringName("tier_%s_off" % id)
		place.windows = StringName("windows_%s" % id)
	place.lamp = row.get("lamp", &"")
	place.keep = row.get("keep", 0.0)
	place.stairs = row.get("stairs", Vector2.ZERO)
	place.name_up = row.get("name_up", lerpf(storey.floor_at, storey.ceiling, NAME_UP))
	place.aim.x = row.get("aim", 0.0)
	place.aim.y = row.get("aim_up", (storey.floor_at + storey.ceiling) * 0.5 - AIM_UNDER)
	place.zoom = row.get("zoom", 1.0)
	place.push = row.get("push", PUSH)
	var width := storey.half * 2.0
	var soft: float = row.get("soft", 0.0)
	place.soft = soft / width
	for piece: Array in row.get("lights", []):
		var numbers: Array[float] = []
		numbers.assign(piece.slice(0, 5))
		var light := PLACE.Light.new()
		light.part = Vector4(
			maxf(numbers[0] / width + 0.5 - place.soft, 0.0), 1.0 - numbers[3],
			minf(numbers[1] / width + 0.5 + place.soft, 1.0), 1.0 - numbers[2]
		)
		light.start = numbers[4]
		light.how = piece[5]
		place.lights.append(light)
	return place

## The assembled floors of the game, in the order they are played. Pure data:
## the maps are drawn by hand (symbols: LevelBuilder), every level is validated by
## tests (it builds without problems, every post can reach the start and the exits).
##
## The group of a place is listed in the reading order of its posts on the map:
## left to right, top row first. The carrier is the first one.
class_name LevelDb
extends RefCounted

const IDS: Array[StringName] = [&"floor_50"]

const RAIDER := &"raider"
const SHOOTER := &"shooter"
const HEAVY := &"heavy"
const MINIBOSS := &"miniboss"
const SNITCH := &"snitch"


## A fresh copy of level `id`, or null for an unknown id.
static func find(id: StringName) -> LevelDef:
	match id:
		&"floor_50":
			return _floor_50()
	push_error("unknown level `%s`" % id)
	return null


## Floor 50, "the residential section". Teaches, in this order: a swing loads a
## round (the watchman by the stairs), sleepers leave you alone (flat 5001 along
## the west corridor), blue is worth a detour (the carrier in 5002), a bullet is
## for those you cannot reach (the drying room), and you may leave with enemies
## alive (the lift hall). The lift is behind the wall of the stairs; the short way
## to it leads through the biggest group of the floor.
static func _floor_50() -> LevelDef:
	var level := LevelDef.new()
	level.id = &"floor_50"
	level.number = 50
	level.title = "Жилая секция"
	level.intro = "Этаж 50. Жильцам секции: на этаже посторонний."
	level.rows = PackedStringArray([
		"4...........#############5............",
		".e..e.....e.#############.............",
		".......e....#############....o......e.",
		"##++#####++##.###########...e....o....",
		"##......................+.............",
		"##......................+....o.e....e.",
		"#####..#.#######..##.####.............",
		"3...#..#########..#######.............",
		"..e.#...########++################++##",
		".e..+..###6.............##########..##",
		"....+..###.....e..e.....##########..##",
		"..e.#...##...o......o...##########..##",
		".e..#..###..............#########...##",
		"#####++###..e....e......##########..##",
		"2.......##...........e..##########..##",
		"..e.....++...o......o...##########...#",
		"........++..............##########..##",
		"........##..............##########..##",
		"........######++#################...##",
		"#####++###7.............##########..##",
		"1.......##...e......e...#####.####..##",
		"........#L..............+...........##",
		"........#L....o....o....+...........##",
		"...S....##......e.......#######.######",
		"........##...........e..##############",
		"........##..............##############",
	])
	level.place("1", "Лестничная клетка", RoomHall.STAIRS)
	level.place("2", "Вахта", RoomHall.ROOM, [RAIDER])
	level.place("3", "Кв. 5001", RoomHall.ROOM, [RAIDER, RAIDER, RAIDER, RAIDER])
	level.place("4", "Кв. 5002", RoomHall.ROOM, [RAIDER, RAIDER, RAIDER, RAIDER], true,
		"Семёнов, кв. 5002, грузчик. Привод не обслуживался 412 дней.")
	level.place("5", "Сушилка", RoomHall.HALL, [SHOOTER, RAIDER, RAIDER, SHOOTER])
	level.place("6", "Красный уголок", RoomHall.HALL, [SHOOTER, SHOOTER, RAIDER, RAIDER, RAIDER])
	level.place("7", "Лифтовый холл", RoomHall.LIFT, [RAIDER, RAIDER, RAIDER, RAIDER])
	return level

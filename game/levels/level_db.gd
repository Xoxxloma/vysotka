## The assembled floors of the game, in the order they are played. Pure data:
## the maps are drawn by hand (symbols: LevelBuilder), every level is validated by
## tests (it builds without problems, every post can reach the start and the exits).
##
## The group of a place is listed in the reading order of its posts on the map:
## left to right, top row first. `carrier` is the index of the carrier in the group.
class_name LevelDb
extends RefCounted

const IDS: Array[StringName] = [&"floor_50", &"floor_49", &"floor_48"]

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
		&"floor_49":
			return _floor_49()
		&"floor_48":
			return _floor_48()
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
	level.place("4", "Кв. 5002", RoomHall.ROOM, [RAIDER, RAIDER, RAIDER, RAIDER], 0,
		"Семёнов, кв. 5002, грузчик. Привод не обслуживался 412 дней.")
	level.place("5", "Сушилка", RoomHall.HALL, [SHOOTER, RAIDER, RAIDER, SHOOTER])
	level.place("6", "Красный уголок", RoomHall.HALL, [SHOOTER, SHOOTER, RAIDER, RAIDER, RAIDER])
	level.place("7", "Лифтовый холл", RoomHall.LIFT, [RAIDER, RAIDER, RAIDER, RAIDER])
	return level


## Floor 49, "the common block". A figure of eight around the common hall, which
## cannot be passed by. The snitch stands in that hall and runs down the straight
## east corridor to the loudspeaker in the kitchen: chase him, shoot him in the
## corridor, shoot the loudspeaker, or let him call and leave through the floor.
## Two carriers: a raider in the flat by the south corridor, and a shooter in the
## storage, behind the first heavy of the game (the other way in leads through
## the boiler room, where the weak slab lies in the middle of a group).
static func _floor_49() -> LevelDef:
	var level := LevelDef.new()
	level.id = &"floor_49"
	level.number = 49
	level.title = "Общий блок"
	level.intro = "Этаж 49. Дежурному по блоку: о постороннем сообщить по громкой связи."
	# No shooters among them: nobody to chase round the loops before the lift can leave.
	level.call_crew = [RAIDER, RAIDER, RAIDER, RAIDER]
	level.rows = PackedStringArray([
		"######################################LL######",
		"################################6.............",
		"##########################.#####....e....e....",
		"######################.........+..............",
		"######################.........+...o......o...",
		"######################..####.###......e.......",
		"######################..########............e.",
		"2....p....############++########..............",
		"........e.#######3...........#############++##",
		"..........###.###.....e......#############++##",
		".e.o..o...+.....+............#######5.p.......",
		".....e....+.....+...o....o...#######........e.",
		"...o..o...#######............+.....+......e...",
		"........e.#######..e......e..+.....+....oo....",
		"..........#######............##..###..........",
		"##++#############...o....o...#...###...e...o..",
		"##..#############.....e......##...##........e.",
		"##..#############.......e....##..###..........",
		"##...############............##..#######++####",
		"##..################++#########++#######++####",
		"#...#####4.........#..#7.........#8...........",
		"##..#####...e...e..#..#......e...#......e.....",
		"##++#####..........#..#..o.......#............",
		"1......##.e...e....#..#.e........#...oo....e..",
		".......##..........#..#....X..e..+..e.........",
		".......###++####++##..#..........+........o...",
		"...S...+..............#..e....o..#............",
		".......+..............#.....e....#...o........",
		".......#####.##.#######..........#..........e.",
		".......###########################............",
	])
	level.place("1", "Лестничная клетка", RoomHall.STAIRS)
	level.place("2", "Прачечная", RoomHall.HALL, [SHOOTER, RAIDER, RAIDER, RAIDER])
	level.place("3", "Общий холл", RoomHall.HALL, [SHOOTER, RAIDER, SNITCH, RAIDER, RAIDER])
	level.place("4", "Кв. 4901", RoomHall.ROOM, [RAIDER, RAIDER, RAIDER, RAIDER], 0,
		"Гулько, кв. 4901, сварщик. Гарантия на привод кончилась две пятилетки назад.")
	level.place("5", "Общая кухня", RoomHall.HALL, [SHOOTER, RAIDER, RAIDER, SHOOTER])
	level.place("6", "Лифтовый холл", RoomHall.LIFT, [RAIDER, RAIDER, RAIDER, SHOOTER])
	level.place("7", "Бойлерная", RoomHall.HALL, [RAIDER, RAIDER, SHOOTER, RAIDER, RAIDER])
	level.place("8", "Склад", RoomHall.HALL, [HEAVY, RAIDER, RAIDER, SHOOTER], 3,
		"Рахимова, кладовщица. Глазной модуль списан, но не сдан.")
	return level


## Floor 48, "the service floor", the finale. Three ways east from the start: the
## machine hall in the middle (a heavy in its mouth), the ventilation and the
## workshop to the north, the pump hall and the switch room to the south. A fall
## from floor 49 ends in the pump hall, which is awake. The snitch stands with
## the heavy carrier in the ventilation; his loudspeaker hangs in the freight
## hall, and a call that goes through brings the freight lift with the house
## manager in it. Otherwise the player calls it himself and picks his ground.
static func _floor_48() -> LevelDef:
	var level := LevelDef.new()
	level.id = &"floor_48"
	level.number = 48
	level.title = "Технический этаж"
	level.intro = "Этаж 48. Технический. Грузовой лифт занят управдомом."
	level.intro_hot = "Этаж 48. Потолок насосной пробит. Насосной: он у вас."
	level.lift_wait = 12.0
	level.lift_cargo = [MINIBOSS, RAIDER, RAIDER]
	# The call brings the manager and his two; two more come with them.
	level.call_crew = [RAIDER, RAIDER]
	# The manager was sized for nine implants; here the player has two to five.
	level.modifiers = [[&"boss/hp", Tuning.Op.SET, 60.0]]
	level.rows = PackedStringArray([
		"######3...........###########4.........###########",
		"######......e...e.###########..e....e..###########",
		"######.......o....#####.#####...o......###########",
		"###..+....o.......+.........+..........###########",
		"###..+........e...+.........+......o...###########",
		"###..#..e.........###..##.###....e...e.###########",
		"##...#............###..######..........###########",
		"###..################..##############++###########",
		"###...###############++##############++###LL######",
		"###..#########2...............######7.........p...",
		"###..#########..............e.######............e.",
		"###++#########.........e......######......e.......",
		"1.......######...o........o...######...o......o...",
		"........######.......o........######..............",
		"........##.###................######........e.....",
		"........+....+................+....+..e...........",
		"...S....+....+..e....e........+....+...o......o...",
		"........######................###.##..............",
		"........######........o.......######..............",
		"........######...o........o...######.....e........",
		"###++#########..........e.....######...o......o...",
		"###..#########................######...........e..",
		"###...########................######..............",
		"##...################++#############..............",
		"###..#5...........###..#################++########",
		"###..#......e...e.###..######6.........#..########",
		"###..+...o........###..###.##..e....e..#...#######",
		"###..+.....F......+.........+....oo....+..########",
		"######............+.........+..........+..########",
		"######..e.....o.e.######.####..........###########",
		"######......e.....###########..e.....e.###########",
		"######............###########..........###########",
	])
	level.place("1", "Пассажирский лифт", RoomHall.STAIRS)
	level.place("2", "Машинный зал", RoomHall.HALL, [SHOOTER, RAIDER, HEAVY, RAIDER, RAIDER])
	level.place("3", "Венткамера", RoomHall.HALL, [SNITCH, SHOOTER, HEAVY, SHOOTER], 2,
		"Дорохов, наладчик пресса. Силовой каркас числится за цехом номер три.")
	level.place("4", "Мастерская", RoomHall.ROOM, [RAIDER, SHOOTER, RAIDER, SHOOTER])
	level.place("5", "Насосная", RoomHall.HALL, [RAIDER, SHOOTER, RAIDER, RAIDER, RAIDER])
	level.place("6", "Щитовая", RoomHall.ROOM, [SHOOTER, SHOOTER, RAIDER, RAIDER], 3,
		"Лемешев, электрик. Обслуживал себя сам, допуска не имел.")
	level.place("7", "Грузовой холл", RoomHall.LIFT, [SHOOTER, RAIDER, RAIDER, HEAVY, RAIDER, SHOOTER])
	return level

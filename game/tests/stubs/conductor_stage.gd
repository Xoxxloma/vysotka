## The Conductor's stage for a test: a bare room of its size, the real hero, him on his podium and, asked for, the
## groups of his orchestra on their stands. His own fight may be put off (hold) and a link played by hand (play_link).
extends "res://tests/stubs/fight_room.gd"

const CONDUCTOR := preload("res://enemies/conductor.tscn")
const SECTION := preload("res://enemies/orchestra_section.tscn")
const LINKS := preload("res://enemies/conductor_links.gd")

var him: Conductor
var sections: Dictionary[StringName, OrchestraSection] = {}
## Attacks begun by the hand-played link: [the attack, its second in the link].
var begun: Array[Array] = []
## The tags of the blows the hero took, their seconds in the link beside.
var taken: Array[StringName] = []
var taken_at: Array[float] = []
var clock: float = 0.0


func _init(case: TestCase, hero_at: Vector3 = Vector3(0.0, 0.0, 3.0)) -> void:
	super(case, hero_at, PalaceRooms.BOSS_STAGE_SIZE)
	him = enemy(CONDUCTOR, Vector3(PalaceRooms.PODIUM.x, 0.0, PalaceRooms.PODIUM.y)) as Conductor
	him.take_stage(arena.layout.bounds(), him.global_position)
	hero.health.damaged.connect(func(hit: HitInfo) -> void:
		taken.append(hit.tag)
		taken_at.append(clock))


## The groups take their stands and are his.
func seat() -> void:
	for kind: StringName in PalaceRooms.ORCHESTRA:
		var section := SECTION.instantiate() as OrchestraSection
		section.seat(kind, PalaceRooms.ORCHESTRA[kind])
		section.setup(hero, arena.nav)
		arena.add_child(section)
		sections[kind] = section
		him.seat(section)


## His own fight stands still: the test plays its parts.
func hold() -> void:
	him.set_physics_process(false)
	him.score.begun.connect(func(attack: StringName) -> void: begun.append([attack, clock]))


## Link `id` played whole by hand with `groups`, the hero moved by `where` (func(second) -> Vector3; none - he stands),
## `gap` s between its steps (INF - the usual one); false when it never ends.
func play_link(id: StringName, groups: Array[StringName], where: Callable = Callable(), gap: float = INF, limit: float = 30.0) -> bool:
	begun.clear()
	taken.clear()
	taken_at.clear()
	clock = 0.0
	him.score.play(id, groups, him.tune(&"conductor/gap_sec") if gap == INF else gap)
	var delta := 1.0 / Engine.physics_ticks_per_second
	while not him.score.is_over():
		if clock > limit:
			return false
		if where.is_valid():
			hero.global_position = where.call(clock)
		await play(delta)
	return true


## One tick of his parts, his own fight held: his steps, his blows, his link.
func play(delta: float) -> void:
	him.move_velocity = Vector3.ZERO
	him.steps.tick(delta)
	him.blows.tick(delta)
	him.score.tick(delta)
	him.velocity = him.move_velocity
	him.move_and_slide()
	clock += delta
	await _case.physics_frames(1)


## The attacks begun, in their order.
func order() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in begun:
		out.append(row[0])
	return out

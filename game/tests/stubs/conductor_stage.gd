## The Conductor's stage for a test: a bare room of its size, the real hero, him on his podium and, asked for, the
## groups of his orchestra on their stands. His own fight may be put off (hold).
extends "res://tests/stubs/fight_room.gd"

const CONDUCTOR := preload("res://enemies/conductor.tscn")
const SECTION := preload("res://enemies/orchestra_section.tscn")

var him: Conductor
var sections: Dictionary[StringName, OrchestraSection] = {}
## The tags of the blows the hero took.
var taken: Array[StringName] = []


func _init(case: TestCase, hero_at: Vector3 = Vector3(0.0, 0.0, 3.0)) -> void:
	super(case, hero_at, PalaceRooms.BOSS_STAGE_SIZE)
	him = enemy(CONDUCTOR, Vector3(PalaceRooms.PODIUM.x, 0.0, PalaceRooms.PODIUM.y)) as Conductor
	him.take_stage(arena.layout.bounds(), him.global_position)
	hero.health.damaged.connect(func(hit: HitInfo) -> void: taken.append(hit.tag))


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

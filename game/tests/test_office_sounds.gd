## Tier 3's sounds (rules §13.8, docs/sound-bible.md §2): every clerk of the institution dies aloud, as itself; the
## typist's volley is paper, no rivets.
extends TestCase

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const TYPIST := preload("res://enemies/typist.tscn")
const TIER := 3

var _room: FIGHT


func cleanup() -> void:
	if _room != null:
		_room.close()
		_room = null
	super()


func test_every_role_of_the_institution_dies_aloud() -> bool:
	var files := (add_node(AudioDirector.new()) as AudioDirector).files
	await frames(1)
	var seen: Array[StringName] = []
	for role: StringName in Roles.of_tier(TIER):
		var death := Roles.of(role).death
		check(death != &"" and not files.streams_of(death).is_empty(), "%s: its death has a sound (%s)" % [role, death])
		check(not seen.has(death), "%s: its own (%s)" % [role, death])
		seen.append(death)
	check(not seen.is_empty(), "control: the tier has its roles")
	return true


func test_the_typist_s_volley_is_paper() -> bool:
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 6.0), Vector2(24.0, 24.0))
	_room.enemy(TYPIST, Vector3(0.0, 0.0, -1.0))
	var missing: Array[StringName] = await _room.missing_after([&"typist_burst"], 20.0)
	check(missing.is_empty(), "her volley heard")
	check(not _room.heard.has(&"shooter_burst"), "no rivets (%s)" % [_room.heard])
	return true

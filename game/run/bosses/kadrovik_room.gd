## Tier 3's boss's room (§8яэ.4): the Kadrovik alone at his desk in his hall, seeded by the run, reading the hero's
## file; his trophy before his desk's spot once he is gone (§8яф.22).
extends BossRoom

const KADR_LINES := preload("res://enemies/kadr_lines.gd")
const CARD_LEVELS := preload("res://run/card_levels.gd")
## §8яф.22: his trophy's case this far before his desk's spot (his body and the step to it: Kadrovik.desk_front).
const DESK_FRONT := 2.2


func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()


func on_begun(_took: bool) -> void:
	port.seed_bodies()
	for enemy: Node3D in port.waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Kadrovik:
			(enemy as Kadrovik).house = _house


## §8яэ.4: the hero's file as he reads it - the runs played, the house's window and this run so far (HouseMemory's
## count, §8ц).
func _house() -> KADR_LINES.House:
	var file := KADR_LINES.House.new()
	file.played = MetaStore.count(CARD_LEVELS.RUNS)
	file.runs = HouseMemory.runs()
	file.now = port.house.counting if port.house != null else {}
	file.path_min = roundi(HouseMemory.tuned(&"house/path_min"))
	return file


## His fall (kadr_fall.gd) takes everything of his with him: his trophy waits till he is gone (where the hero stood
## to strike him; on his desk's spot itself it would hide the door's «ДАЛЬШЕ»).
func trophy_waits_for() -> Node:
	return _falling()


func trophy_spot() -> Vector3:
	var falling := _falling()
	if falling != null:
		return falling.desk_front()
	return port.arena.to_global(Vector3(OfficeRooms.BOSS_DESK.x, 0.0, OfficeRooms.BOSS_DESK.y + DESK_FRONT))


## He still falling (shrinking away in his seat) in this room; null none.
func _falling() -> Kadrovik:
	if port.waves == null:
		return null
	for node: Node in port.waves.get_children():
		var kadrovik := node as Kadrovik
		if kadrovik != null and kadrovik.is_inside_tree() and not kadrovik.is_queued_for_deletion():
			return kadrovik
	return null

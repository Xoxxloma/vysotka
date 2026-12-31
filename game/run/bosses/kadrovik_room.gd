## Tier 3's boss's room (§8яэ.4): the Kadrovik alone at his desk in his hall, seeded by the run, reading the hero's
## file; his trophy before his desk (§8яф.22), his desks standing till the hero leaves the hall.
extends BossRoom

const KADR_LINES := preload("res://enemies/kadr_lines.gd")
const CARD_LEVELS := preload("res://run/card_levels.gd")
## The tags of his own attacks - a stamp's blow, a line, a ring, a sheet - his though he is gone (a stamp and its like
## carry themselves as the source, a sheet none).
const KADR_TAGS: Array[StringName] = [
	preload("res://enemies/kadr_stamp.gd").TAG, preload("res://enemies/kadr_resolution.gd").TAG,
	preload("res://enemies/kadr_circular.gd").TAG, preload("res://enemies/kadr_sheet.gd").SHEET_TAG,
]


## Him, once he is in.
var _him: Kadrovik


func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()


func on_begun(_took: bool) -> void:
	port.seed_bodies()
	for enemy: Node3D in port.waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Kadrovik:
			_him = enemy as Kadrovik
			_him.house = _house
			_him.greeting = port.greeting()
			_him.wave.remembered = remembered()
			_him.wave.recalled.connect(tell_experience)


func attack_of(hit: HitInfo) -> StringName:
	return Kadrovik.MOVES.attack_of(hit)


## §8яэ.4: the hero's file as he reads it - the runs played, the house's window and this run so far (HouseMemory's
## count, §8ц).
func _house() -> KADR_LINES.House:
	var file := KADR_LINES.House.new()
	file.played = MetaStore.count(CARD_LEVELS.RUNS)
	file.runs = HouseMemory.runs()
	file.now = port.house.counting if port.house != null else {}
	file.path_min = roundi(HouseMemory.tuned(&"house/path_min"))
	return file


func speak(text: String, seconds: float) -> Actor:
	if not is_instance_valid(_him) or _him.is_fallen():
		return null
	_him.say(text, seconds)
	return _him


## He killed the hero (§8як.1 "kadrovik", as the Brigade with its men): his own blow (his stamps, sheets, lines and
## rings carry him as their source), an attack of his kinds that outlived him (KADR_TAGS), or an enemy's blow in his
## hall (`here`): only he and the clerks of his «По вызову» fight there - theirs, or an archive file's whose thrower
## is gone.
func killer_kind(hit: HitInfo, _its_tier: bool, here: bool) -> String:
	var from := is_instance_valid(hit.source)
	if (from and hit.source is Kadrovik) or KADR_TAGS.has(hit.tag):
		return String(def.id)
	if here and ((from and hit.source is Enemy) or (not from and hit.tag == FallingChunk.TAG)):
		return String(def.id)
	return ""


## His body goes by itself (KadrFall), his desks with the room.
func fallen_body() -> Actor:
	return _him if is_instance_valid(_him) and _him.is_fallen() else null


func says_last_word() -> bool:
	return fallen_body() != null and _him.line_text() != ""

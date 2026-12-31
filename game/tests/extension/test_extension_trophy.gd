## Extension probe «a new trophy of a boss» (docs/engineering.md §14 П1, П4): a stand-in trophy goes into the drum's
## slot through the extension point alone and works in a fight. Green means, with no file of the game edited:
## 1. the trophy is one row (title, short, its boss, its card's words, its effect's script by path), given at run time
##    through the modules' registry's own entry (ModuleDb.give) and taken out after;
## 2. the choice after its boss holds it with the others of that boss, its slot is the boss's, its card has its line;
## 3. its effect is a script from TrophyEffect with its own knobs: it works while the slot holds it, stands still while
##    not, lets go of a room at its door and of a run at the next one's start, its blows are the record's by its tag;
## 4. what it counts towards going off its slot of the drum shows, by its own word (TrophyEffect.counted).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CARD_LINES := preload("res://drum/module_lines.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const TROPHY := &"probe_trophy"
const SHARE := &"trophy/probe/share"
const ROW := {
	"id": TROPHY, "boss": TierDef.TRIO,
	"effect": "res://tests/extension/probe_trophy_effect.gd",
}
const WORDS: Dictionary[StringName, String] = {
	&"MOD_PROBE_TROPHY_TITLE": "Пробный трофей", &"MOD_PROBE_TROPHY_SHORT": "Проба", &"MOD_PROBE_TROPHY_TEXT": "Удар кулаком бьёт ещё раз.",
}
const Words := preload("res://tests/stubs/words.gd")

var _words := Words.new()
var _player: Player
var _controller: DrumController
## Its blows landed: the amounts; the record's words of it.
var _landed: Array[float] = []
var _worked: int = 0


func cleanup() -> void:
	ModuleDb.take(TROPHY)
	_words.drop()
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
		Events.trophy_worked.disconnect(_on_worked)
	super()


func _on_enemy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	if Trophies.of_hit(hit) == TROPHY:
		_landed.append(hit.amount)


func _on_worked(id: StringName, _what: StringName, _count: float) -> void:
	if id == TROPHY:
		_worked += 1


func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	LoopDrum.start(_controller)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.trophy_worked.connect(_on_worked)


func _creep() -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3(0.0, 0.0, -2.0)
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


func _punch(enemy: Enemy) -> void:
	enemy.hurtbox.take_hit(PlayerDamage.hit(20.0, HitInfo.KIND_MELEE, _player, Vector3.FORWARD, 0.0))


func test_a_new_trophy_by_its_row() -> bool:
	_words.put(WORDS)
	check(ModuleDb.give(ROW), "the registry takes its row")
	# Its row: the boss's choice, his slot, its card.
	check(ModuleDb.is_trophy(TROPHY) and ModuleDb.trophies_of_tier(1).has(TROPHY), "in the choice after its boss")
	check(not ModuleDb.module_ids().has(TROPHY), "no module that fires")
	check_eq(ModuleDb.trophy_slot(TROPHY), ModuleDb.trophy_slot(Trophies.THERMO_LOOP), "its boss's slot")
	check_eq(CARD_LINES.augment_line(TROPHY), WORDS[&"MOD_PROBE_TROPHY_TEXT"], "its card's line by its id")
	_stage()
	var enemy := _creep()
	await physics_frames(2)
	# Its effect, in the slot and out of it.
	_punch(enemy)
	await physics_frames(3)
	check(_landed.is_empty(), "not taken: it does nothing")
	check(_controller.take_trophy(TROPHY) >= 0 and _controller.drum.trophy_slots().has(TROPHY), "taken into its slot")
	_punch(enemy)
	await physics_frames(3)
	check_eq(_landed.size(), 1, "taken: one blow more a punch, its own never more of them")
	if not _landed.is_empty():
		check_near(_landed[0], 20.0 * PlayerDamage.scale() * Tuning.f(SHARE, 0.0), "its knob's share, the hero's damage laid once", 0.01)
	check_eq(_worked, 1, "the record's word of it")
	var slot := _controller.trophy_slot(ModuleDb.trophy_slot(TROPHY))
	check_eq([slot["count"], slot["count_most"]], [1, 9], "its slot shows its count of its most")
	# A door, a new run: what it held for later is gone.
	_punch(enemy)
	Events.door_taken.emit(&"stairs")
	await physics_frames(3)
	check_eq(_landed.size(), 1, "a door: nothing of the last room struck on")
	LoopDrum.start(_controller)
	_punch(enemy)
	await physics_frames(3)
	check_eq(_landed.size(), 1, "a new run: its slot empty, it does nothing")
	return true

## Extension probe «a new drum module» (docs/tasks/112_target_plan.md §1.3; docs/engineering.md §14 П4, П5, П8, П9): a
## stand-in module goes into the drum through the extension point alone and its shot hits. Green means, with no file of
## the game edited:
## 1. the module is one ModuleDef row (category, style, its effect's script by path, its sound and its own cast,
##    directed or not, an augment or not, open from the start or not, its levels' knobs and level 3's stun, its card's
##    numbers), its words the strings table's rows by its id (MOD_<ID>_…), given at run time through the modules' registry's own entry (ModuleDb.give) and taken out after; its
##    effect a script from ModuleEffect under tests/extension/ with its own aim (aim_form()) and its own knobs (TUNING,
##    its reach a Knob.REACH);
## 2. installed in a chamber on the game's defaults, its shot builds the Shot port and calls its cast(): the enemy on its
##    line takes its blow, the one past its reach none; the shot is the drum's (Events.drum_fired names it); its aim's
##    mark after the shot is its shape;
## 3. the offer of augments may draw it, the start's choice holds it, the cards' styles, its card's line, the sounds
##    and level 3's stun read its row; «Дальнобой» lengthens its reach - no `match id`, no list of modules by a property, no
##    `has(&"<id>")` anywhere.
## Owner: step 2 (ModuleEffect and Shot, ModuleDef's fields in place of the lists; the bus's ShotResult,
## Events.drum_fired, read by its fields).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const MODULE_LEVELS := preload("res://drum/module_levels.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const MODULE := &"probe_module"
const ROW := {
	"id": MODULE, "category": ModuleDb.IMPACT, "strong": false, "handmade": false,
	"effect": "res://tests/extension/probe_module_effect.gd",
	"style": &"shooter", "sound": &"rail_shot", "cast_sound": &"ram_cast", "directed": true, "augment": 99, "starts_open": true,
	"level_stun": true,
	"levels": [&"probe_module/width"],
	"numbers": {"reach": [&"probe_module/reach", ModuleDef.DECIMAL], "damage": [&"probe_module/damage", ModuleDef.DAMAGE]},
}
## Its words, the strings table's rows by its id.
const WORDS: Dictionary[StringName, String] = {
	&"MOD_PROBE_MODULE_TITLE": "Проба", &"MOD_PROBE_MODULE_TEXT": "Линия по прицелу: первому на ней — удар.",
	&"MOD_PROBE_MODULE_LINE": "Линия по прицелу бьёт первого.", &"MOD_PROBE_MODULE_NUM": "Линия {reach} м, урон {damage}.",
	&"MOD_PROBE_MODULE_LETTERS": "ПРБ",
}
const Words := preload("res://tests/stubs/words.gd")
const SOURCE := &"test_extension_module"

var _words := Words.new()
var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
## The drum's shots told on the bus (Events.drum_fired).
var _fired: Array[ShotResult] = []


func cleanup() -> void:
	ModuleDb.take(MODULE)
	_words.drop()
	Tuning.remove_modifiers(SOURCE)
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	super()


func test_a_new_module_fires_by_its_row_and_its_effect() -> bool:
	check(ModuleDef.row_errors(ROW).is_empty(), "its row a ModuleDef's: %s" % [ModuleDef.row_errors(ROW)])
	check(not ModuleDb.has(MODULE), "control: no such module before")
	_words.put(WORDS)
	check(ModuleDb.give(ROW), "given by the modules' own entry")
	var def := ModuleDb.get_def(MODULE)
	check(def != null and def.title == "Проба" and not def.passive, "its ModuleDef from its row, its words by its id")
	check_eq(def.letters(), "ПРБ", "its dial's letters by its id")
	check(ModuleDb.module_ids().has(MODULE) and not ModuleDb.ids().has(MODULE), "it fires; not in the loot of the old drum")
	var effect := ModuleEffect.of(MODULE)
	check(effect != null and effect.id == MODULE, "its row's script makes its effect")
	await _stage()
	var near := _enemy(Vector3(0.0, 0.0, -4.0))
	var behind := _enemy(Vector3(0.2, 0.0, -7.0))
	var beyond := _enemy(Vector3(0.0, 0.0, -14.0))
	await physics_frames(2)
	_controller.install(1, MODULE)
	_controller.drum.hammer = 1
	_controller.draw = func(_drum: Drum, _rng: RandomNumberGenerator) -> int: return 1
	await physics_frames(2)
	_fired.clear()
	Events.drum_fired.connect(_on_fired)
	check(_controller.fire(), "the drum fires its chamber")
	await physics_frames(2)
	check(_fired.any(func(result: ShotResult) -> bool: return result.module == MODULE), "the shot is the drum's, its module named: %s" % [_fired])
	check_near(near.health.max_hp - near.health.hp, 17.0, "its effect's cast: the first on its line takes its blow")
	check_near(behind.health.max_hp - behind.health.hp, 0.0, "the one behind it on the line none")
	check_near(beyond.health.max_hp - beyond.health.hp, 0.0, "the one past its reach none")
	var marks := _marks_of(MODULE)
	check(not marks.is_empty(), "its aim's mark after the shot (its row directed)")
	if not marks.is_empty():
		var length: float = marks[0].get("length", 0.0)
		check_near(length, 9.0, "its shape its effect's aim_form: 9 m")
	_reads_its_row()
	_controller.drum.setup_chambers([] as Array[StringName])  # Its chamber given back before it goes.
	ModuleDb.take(MODULE)
	check(not ModuleDb.has(MODULE) and not ModuleDb.augment_actives().has(MODULE), "taken out: no such module again")
	return true


## Part 3: the systems that read a module's properties read its row.
func _reads_its_row() -> void:
	check(ModuleDb.augment_actives().has(MODULE), "an active augment by its row")
	check(MetaPerks.augment_pool().has(MODULE), "in the start's choice by its row")
	check_eq(ModuleDb.style_of(MODULE), &"shooter", "its style's mark its row's")
	check_eq(Styles.style_of(MODULE), &"shooter", "the cards' styles read it")
	check(ModuleDb.marked_ids().has(MODULE), "among the marked ones")
	check(ModuleDb.at_cursor(MODULE), "F fires it at the cursor (directed)")
	check_eq(ModuleDb.levels_of(MODULE), [&"probe_module/width"] as Array[StringName], "its levels' knobs its row's")
	var line := preload("res://drum/module_lines.gd").augment_line(MODULE, 1)
	check(line.begins_with("Линия по прицелу бьёт первого.") and line.contains("урон 17"), "its card's line and numbers: «%s»" % line)
	var drum := Drum.new()
	var drawn := false
	var rng := RandomNumberGenerator.new()
	for seed_value: int in 60:
		rng.seed = seed_value
		if AugmentDraw.offer(drum, rng, 3, &"", 1, 0.0, [] as Array[StringName], &"shooter").has(MODULE):
			drawn = true
			break
	check(not drawn, "§8яяг a choice of augments never brings a second chamber that fires")
	var audio := AudioDirector.new()
	add_node(audio)
	check_eq(audio.shot_sound(MODULE), &"ram_cast", "its shot's sound its row's: its own cast, its files there")
	check_eq(ModuleDb.get_def(MODULE).sound, &"rail_shot", "the shot's sound behind the cast its row's")
	_stuns_by_its_row()
	check(MODULE_LEVELS.sizes().metres.has(&"probe_module/reach"), "its reach in metres: a Knob.REACH")
	check(not MODULE_LEVELS.sizes().metres.has(&"probe_module/damage"), "its damage not")
	Tuning.add_modifier(SOURCE, &"module/reach_scale", Tuning.Op.SET, 1.5)
	var own := Tuning.f(&"probe_module/reach", 0.0)
	check_near(MODULE_LEVELS.sizes().tune(&"probe_module/reach", 0.0), own * 1.5, "«Дальнобой» lengthens it")
	Tuning.remove_modifiers(SOURCE)


## Level 3's stun by its row (`level_stun`): its drum hit stuns `module/probe_module/stun` seconds (ModuleLevels).
func _stuns_by_its_row() -> void:
	var levels: Node = MODULE_LEVELS.new()
	add_node(levels)
	var foe := _enemy(Vector3(3.0, 0.0, 3.0))
	Tuning.add_modifier(SOURCE, &"module/probe_module/stun", Tuning.Op.SET, 0.5)
	Events.enemy_hit.emit(foe, HitInfo.make(1.0, HitInfo.KIND_DRUM, _player, Vector3.ZERO, 0.0, MODULE))
	check(foe.is_stunned(), "its hit stuns at level 3 by its row")
	Tuning.remove_modifiers(SOURCE)


## The hero and his drum as the game rigs them (Stage.add_drum), charged, in a fight.
func _stage() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	await physics_frames(2)


func _enemy(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


## The marks after the shots of `id` now (the hero's effects' marks node).
func _marks_of(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var node := _effects.get_node_or_null(AIM_SHAPE.MARKS_NAME) as AIM_SHAPE
	if node == null:
		return out
	for mark: Dictionary in node.marks():
		if mark.get("module", &"") == id:
			out.append(mark)
	return out


func _on_fired(result: ShotResult) -> void:
	_fired.append(result)

## Extension probe «a chamber's own passive» (rules §8яяг; docs/ARCHITECTURE.md «Своя пассивная каморы»): a stand-in
## passive of «Импульс» works through the extension point alone. Green means, with no file of the game edited:
## 1. the passive is one ModuleDef row naming its chamber and its effect's script (from PassiveEffect), its words the
##    strings table's rows by its id, given at run time through the modules' registry's own entry;
## 2. the choices of a run with its chamber bring it, those of a run with another chamber never;
## 3. in the drum with its chamber it lives: listens, steps, turns the shot's shape, hears the shot start, strike and
##    end, a new room; its own blow lands with the shot's scale and is heard by no passive;
## 4. a level up it works by that level's number of its own file, and its card says the number by its row;
## 5. out of the drum it is stopped, its signals let go, and hears nothing more.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const Words := preload("res://tests/stubs/words.gd")
const PROBE := preload("res://tests/extension/probe_passive_effect.gd")
const LINES := preload("res://drum/module_lines.gd")
const PASSIVE := &"probe_passive"
const ROW := {
	"id": PASSIVE, "chamber": &"wave", "effect": "res://tests/extension/probe_passive_effect.gd",
	"numbers": {"blow": [&"probe_passive/blow", ModuleDef.WHOLE]},
}
const WORDS: Dictionary[StringName, String] = {
	&"MOD_PROBE_PASSIVE_TITLE": "Проба", &"MOD_PROBE_PASSIVE_TEXT": "Волна бьёт ещё раз.", &"MOD_PROBE_PASSIVE_LETTERS": "ПРБ",
	&"MOD_PROBE_PASSIVE_NUM": "Урон {blow}.",
}

var _words := Words.new()


func cleanup() -> void:
	ModuleDb.take(PASSIVE)
	_words.drop()
	super()


func test_an_own_passive_lives_with_its_chamber() -> bool:
	check(ModuleDef.row_errors(ROW, ModuleDef.PASSIVE).is_empty(), "its row a passive's: %s" % [ModuleDef.row_errors(ROW, ModuleDef.PASSIVE)])
	_words.put(WORDS)
	check(ModuleDb.give(ROW), "given by the modules' own entry")
	var def := ModuleDb.get_def(PASSIVE)
	check(def.passive and def.title == "Проба" and ModuleDb.is_passive(PASSIVE), "a passive by its row, its words by its id")
	check(ModuleDb.own_passives(&"wave").has(PASSIVE) and not ModuleDb.own_passives(&"rail").has(PASSIVE), "its chamber's own")
	check(_comes_to(&"wave") and not _comes_to(&"rail"), "in the choices of a run with its chamber alone")
	PROBE.heard.clear()
	PROBE.steps = 0
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3(0.0, 0.0, -2.0)
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	await physics_frames(3)
	rig.effects.cast(&"wave")
	var plain := enemy.health.max_hp - enemy.health.hp
	check(plain > 0.0 and PROBE.heard.is_empty(), "control: not in the drum - the shot as ever, nothing heard")
	rig.drum.install(1, PASSIVE)
	await physics_frames(3)
	check_eq(PROBE.heard, ["listen"] as Array[String], "in the drum: it listens, once")
	check(PROBE.steps > 0, "it is given its steps")
	enemy.health.reset()
	enemy.global_position = Vector3(0.0, 0.0, -2.0)
	enemy.clear_knockback()
	await physics_frames(1)
	PROBE.heard.clear()
	rig.effects.next_scale = 2.0
	rig.effects.cast(&"wave")
	check_eq(PROBE.heard, ["start 3", "hit", "end 1 true"] as Array[String], "the shot told in order, its own blow told to nobody")
	check_near(enemy.health.max_hp - enemy.health.hp, (plain + 7.0) * 2.0, "its blow with the shot's scale", 0.01)
	await _check_a_level_up(rig, enemy, plain)
	Events.tier_room_started.emit(RoomInfo.new())
	check_eq(PROBE.heard[-1], "room", "a new room told")
	PROBE.heard.clear()
	rig.drum.exchange(1, &"kinetic")
	check_eq(PROBE.heard, ["stop"] as Array[String], "out of the drum: stopped")
	var steps := PROBE.steps
	var hits := PROBE.hurt_hits
	rig.effects.cast(&"wave")
	await physics_frames(3)
	check_eq(PROBE.heard, ["stop"] as Array[String], "and hears nothing more")
	check(PROBE.steps == steps and PROBE.hurt_hits == hits, "no steps, its signals let go")
	return true


## At level 2 its own blow is `blow_l2`, on `enemy` that the wave alone takes `plain` from, and its card says so.
func _check_a_level_up(rig: Stage.DrumRig, enemy: Enemy, plain: float) -> void:
	check(rig.drum.drum.raise_level(PASSIVE, 2), "control: a level up")
	Events.drum_changed.emit()
	enemy.health.reset()
	enemy.global_position = Vector3(0.0, 0.0, -2.0)
	await physics_frames(1)
	rig.effects.cast(&"wave")
	check_near(enemy.health.max_hp - enemy.health.hp, plain + 11.0, "its blow by its level's number", 0.01)
	check(LINES.augment_line(PASSIVE, 1).contains("7") and LINES.augment_line(PASSIVE, 2).contains("11"), "its card says it")


## A choice of a run with `chamber` brings the probe in some of a hundred.
func _comes_to(chamber: StringName) -> bool:
	var drum := Drum.new()
	drum.setup_augments([chamber, Drum.EMPTY, Drum.EMPTY] as Array[StringName])
	for seed_value: int in 100:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		if AugmentDraw.offer(drum, rng).has(PASSIVE):
			return true
	return false

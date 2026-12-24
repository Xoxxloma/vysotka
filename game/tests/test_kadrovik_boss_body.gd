## The Kadrovik a boss whole, as the Trio and the Brigade: the world's slow in his
## room half its time (§64.8, 70.2), on him the psychosis ladder's «Злые» only (§8яу.42), a decoy never turns him,
## no core's draw nor harpoon's pull moves him (§8яб.2); his bar the HUD's big one, none over his head (§8яд).
extends TestCase

const SOURCE := &"test_kadrovik_boss_body"
const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LADDER := preload("res://drum/psychosis_ladder.gd")

var _arena: Arena
var _player: Player


func cleanup() -> void:
	WorldTime.end()
	KadrSeal.clear()
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin() -> Kadrovik:
	Tuning.add_modifier(SOURCE, &"kadr/intro_sec", Tuning.Op.SET, 0.1)
	var layout := RoomLayout.new()
	layout.id = &"kadr_boss_body"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 5.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 5.0)
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	_arena.add_child(kadr)
	return kadr


func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.position = at
	add_node(creep)
	return creep


## §64.8, 70.2: with him alive the whole slow is boss_share of its time - for a creep of the room too; he himself
## slowed only that share.
func test_the_world_s_slow_half_with_him() -> bool:
	var kadr := _begin()
	var creep := _creep(Vector3(5.0, 0.0, 0.0))
	var owner := Node.new()
	add_node(owner)
	await physics_frames(2)
	check(WorldTime.boss_in(tree), "§70.2 a live boss in the room: him")
	var sec := WorldTime.tuned(&"slowtime/sec")
	WorldTime.begin(owner)
	check_near(WorldTime.left(), sec * WorldTime.tuned(&"slowtime/boss_share"), "§70.2 the slow half its time with him", 0.0001)
	check(WorldTime.of(kadr) < 1.0 and WorldTime.of(creep) < 1.0, "control: both slowed at its start")
	WorldTime.tick(sec * WorldTime.tuned(&"slowtime/boss_share") + 0.01)
	check(not WorldTime.active(), "§64.8 the world's slow over with his share")
	check_near(WorldTime.of(kadr), 1.0, "§8яо.2 he as ever after his share")
	return true


## §8яу.42: a boss himself - the ladder's «Злые» only; «Резвые», «Без передышки» and «Ложь» pass him by.
func test_the_ladder_takes_him_as_a_boss() -> bool:
	var kadr := _begin()
	await physics_frames(2)
	check(LADDER.is_boss(kadr), "§8яу.42 the ladder knows him a boss")
	check(not LADDER.is_boss(_creep(Vector3(5.0, 0.0, 0.0))), "control: a creep no boss")
	return true


## «Манекен»'s decoy never turns him; the drum's pulls (a core's draw, the harpoon) never move him (§8яб.2).
func test_no_decoy_no_pull() -> bool:
	var kadr := _begin()
	var creep := _creep(Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	check(Decoy.ignores(kadr), "the decoy never turns him")
	check(not Decoy.ignores(creep), "control: a creep's turned")
	check(kadr.has_trait(Traits.NO_PULL), "§8яб.2 no pull moves him (the trait the core and the harpoon read)")
	check(not creep.has_trait(Traits.NO_PULL), "control: a creep pulled")
	return true


## §8яд: his bar is the HUD's big one - none over his head (never two at once).
func test_one_bar_the_hud_s() -> bool:
	var kadr := _begin()
	var creep := _creep(Vector3(5.0, 0.0, 0.0))
	await physics_frames(3)
	check(EnemyHealthBar.attach(kadr) == null and EnemyHealthBar.of(kadr) == null, "§8яд no bar over his head")
	check(EnemyHealthBar.attach(creep) != null, "control: a creep's bar over its head")
	return true

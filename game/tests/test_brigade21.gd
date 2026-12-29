## Rules §8у, §8у.13, §8у.14: the Brigade - five workers, one bar t2boss/hp for all, one hero's action takes from it once (the most it touched);
## the workers never down; the chain strikes only taut and moving, the dash goes through; the HUD's bar; tier 2's boss room.
extends TestCase

const SOURCE := &"test_brigade21"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const BOSS_BLOWS := preload("res://tests/stubs/boss_blows.gd")

var _director: RunDirector
var _arena: Arena
var _waves: WaveDirector
var _ended: Array[RunSummary] = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The Brigade out of its break (a break takes more) - gathering a line: a hit on it worth its own.
func _brigade() -> Brigade:
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.next_override = Brigade.Form.LINE
	add_node(brigade)
	brigade.begin_form(Brigade.Form.LINE)
	return brigade


static func _melee(amount: float, tag: StringName = &"") -> HitInfo:
	return HitInfo.make(amount, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, tag)


## A hurtbox of the hero's layer at `at` (its own Health of 100).
func _hero_box(at: Vector3) -> Hurtbox:
	var health := Health.new()
	health.max_hp = 100.0
	add_node(health)
	var box := Hurtbox.new()
	box.collision_layer = Layers.PLAYER_HURTBOX
	box.collision_mask = 0
	box.monitoring = false
	box.health = health
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.4
	shape.shape = sphere
	box.add_child(shape)
	box.position = at
	add_node(box)
	return box


func test_five_on_one_bar_the_foreman_in_the_middle() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	check_eq(brigade.workers.size(), 5, "§8у.1 five")
	check_eq(brigade.health.max_hp, 3600.0, "§8у.14 t2boss/hp 3600")
	check_eq(brigade.share(), 1.0, "the bar full")
	var foreman := brigade.foreman()
	check(foreman != null and foreman.foreman and brigade.workers.find(foreman) == Brigade.FOREMAN_AT, "§8у.1 the foreman the middle one of the chain")
	if foreman != null:
		var worker := brigade.workers[0]
		# The foreman bigger than a worker.
		check(foreman.body_radius > worker.body_radius, "the foreman bigger")
		check_near(worker.body_radius, BrigadeWorker.WORKER_BODY.y, "§3 the worker's radius 0.6")
		check_near(foreman.body_radius, BrigadeWorker.FOREMAN_BODY.y, "§3 the foreman's 0.75")
	check_eq(brigade.chains.size(), 4, "§8у.2 a chain between neighbours")
	for worker in brigade.workers:
		check(worker.is_in_group(Groups.ENEMIES), "an enemy for the fists and the drum")
		var look := worker.visual.get_node_or_null(^"Look") as CharacterVisual
		if look != null and look.has_model():
			check(worker.visor != null and (worker.visor.material_override as StandardMaterial3D).albedo_color == BrigadeWorker.VISOR_LIT, "§8у.1 (the author, 7 Dec: red) the red visor")
	return true


func test_one_action_takes_from_the_bar_once_its_most() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	var start := brigade.health.hp
	var w := brigade.workers
	# One swing over three of them in one physics frame: 30, 50, 40.
	w[0].health.apply_hit(_melee(30.0, &"swing"))
	w[1].health.apply_hit(_melee(50.0, &"swing"))
	w[2].health.apply_hit(_melee(40.0, &"swing"))
	check_near(start - brigade.health.hp, 50.0, "§8у.13 one swing: the most of those it touched, once")
	await physics_frames(1)
	w[0].health.apply_hit(_melee(30.0, &"swing"))
	check_near(start - brigade.health.hp, 80.0, "the next swing (another frame): its own")
	# A body twice in one frame (a burn's tick, another blow): a new action.
	var before := brigade.health.hp
	w[3].health.apply_hit(_melee(20.0, &"burn"))
	w[3].health.apply_hit(_melee(20.0, &"burn"))
	check_near(before - brigade.health.hp, 40.0, "a body twice: two actions")
	# A throw along the chain: two bodies 2 frames apart - one action.
	before = brigade.health.hp
	w[0].health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_THROW))
	await physics_frames(2)
	w[1].health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_THROW))
	check_near(before - brigade.health.hp, 25.0, "§8у.13 a throw over two of them: once")
	await seconds(0.4)
	w[2].health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_THROW))
	check_near(before - brigade.health.hp, 50.0, "a later throw: its own")
	for worker in w:
		check_eq(worker.health.hp, worker.health.max_hp, "a worker's own health a sink, topped up")
	return true


## §8у.13: «Молот»'s ring is of the same strong strike as its arc: one worker in the arc and one in the ring - the bar
## loses the strike once.
func test_the_strike_and_its_ring_take_from_the_bar_once() -> bool:
	_knob(&"crit/chance", 0.0)  # a crit is no rule here
	_knob(&"strike/hammer", 0.8)  # «Молот» held, the share of its level 3
	var brigade := _brigade()
	var hero := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	hero.position = Vector3(0.0, 0.0, 30.0)
	add_node(hero)
	hero.set_aim_override(Vector3.FORWARD)
	brigade.set_physics_process(false)
	for worker in brigade.workers:
		worker.set_physics_process(false)
	brigade.workers[0].global_position = hero.global_position + Vector3(0.0, 0.0, -1.5)
	brigade.workers[1].global_position = hero.global_position + Vector3(0.0, 0.0, 2.0)
	var amounts: Array[float] = []
	for worker in brigade.workers:
		worker.health.damaged.connect(func(hit: HitInfo) -> void: amounts.append(hit.amount))
	await physics_frames(3)
	var start := brigade.health.hp
	var strike := hero.weapon_mount.get_node(^"Strike") as Strike
	check(strike.try_strike(), "control: the strike")
	await seconds(strike.windup() + 0.1)
	check_eq(amounts.size(), 2, "control: one in the arc, one in the ring: %s" % [amounts])
	if amounts.size() == 2:
		check_near(amounts[1], amounts[0] * 0.8, "each worker's number is his own blow's")
		check_near(start - brigade.health.hp, amounts[0], "the bar: the strike's most, once", 0.01)
	return true


func test_the_workers_never_down_the_bar_is() -> bool:
	var brigade := _brigade()
	await physics_frames(2)
	BOSS_BLOWS.fell(brigade.workers[4].health)
	await physics_frames(2)
	check(brigade.health.is_dead() and not brigade.is_active(), "the bar out")
	for worker in brigade.workers:
		check(is_instance_valid(worker) and not worker.health.is_dead(), "§8у.8 a worker never down by a hit")
	return true


func test_the_chain_strikes_only_taut_and_moving_the_dash_goes_through() -> bool:
	var a := Node3D.new()
	var b := Node3D.new()
	add_node(a)
	add_node(b)
	a.position = Vector3(-1.5, 0.0, 0.0)
	b.position = Vector3(1.5, 0.0, 0.0)
	var chain := BrigadeChain.new()
	chain.a = a
	chain.b = b
	chain.length = 3.0
	chain.damage = 20.0
	add_node(chain)
	var box := _hero_box(Vector3(0.3, 1.0, 0.2))
	await physics_frames(3)
	check(chain.is_taut() and not chain.is_biting(), "control: taut, standing")
	check_eq(box.health.hp, 100.0, "§8у.2 a standing chain: no blow")
	check(chain.links.material_override != null and not (chain.links.material_override as StandardMaterial3D).emission_enabled, "dark grey")
	chain.moving = true
	await physics_frames(3)
	check_near(box.health.hp, 80.0, "§8у.2 taut and moving: t2boss/chain_damage 20")
	check((chain.links.material_override as StandardMaterial3D).emission_enabled and (chain.links.material_override as StandardMaterial3D).emission == Palette.DANGER, "§8у.13 its links red: danger")
	# The dash: the hero's i-frames - through, no blow.
	box.health.hp = 100.0
	box.health.invulnerable = true
	var dodged: Array[HitInfo] = []
	box.health.dodged.connect(func(hit: HitInfo) -> void: dodged.append(hit))
	await seconds(0.6)
	check_eq(box.health.hp, 100.0, "§8у.2 the dash goes through the chain")
	check(not dodged.is_empty(), "told as dodged («Встречный»)")
	box.health.invulnerable = false
	# Slack (the two nearer than 90 % of its length), moving: harmless.
	b.position = Vector3(0.8, 0.0, 0.0)
	await seconds(0.6)
	check(not chain.is_taut() and not chain.is_biting(), "control: slack")
	check_eq(box.health.hp, 100.0, "§8у.2 a slack chain: no blow")
	check(chain.links.multimesh.visible_instance_count >= 2, "its links laid")
	return true


## The Brigade's chain - two of its pieces on the hero at once - bites him once in t2boss/chain_rehit, then again.
func test_the_chain_bites_the_hero_once_in_0_8_s() -> bool:
	# Tuning registers a key at its first read (Tuning.f), and a chain reads this one only at a second bite of the
	# same Brigade: read it here, or default_of() is 0 unless an earlier test of the process bit twice (red by order).
	HeroBite.tuned(&"t2boss/chain_rehit")
	var brigade := Node.new()
	add_node(brigade)
	var ends: Array[Node3D] = []
	for x: float in [-1.5, 1.5, -1.5, 1.5]:
		var end := Node3D.new()
		add_node(end)
		end.position = Vector3(x, 0.0, 0.0 if ends.size() < 2 else 0.3)
		ends.append(end)
	var pieces: Array[BrigadeChain] = []
	for i in 2:
		var chain := BrigadeChain.new()
		chain.a = ends[i * 2]
		chain.b = ends[i * 2 + 1]
		chain.length = 3.0
		chain.damage = 20.0
		chain.source = brigade
		add_node(chain)
		pieces.append(chain)
	var box := _hero_box(Vector3(0.3, 1.0, 0.15))
	await physics_frames(3)
	check_eq(box.health.hp, 100.0, "control: standing, no bite")
	for chain in pieces:
		chain.moving = true
	await physics_frames(3)
	check_near(box.health.hp, 80.0, "64.13 two pieces on him: one bite")
	await seconds(0.6)
	check_near(box.health.hp, 80.0, "64.13 still one within 0.8 s")
	await seconds(0.35)
	check_near(box.health.hp, 60.0, "64.13 after 0.8 s it bites again")
	return true


func test_the_hud_s_bar_brigade() -> bool:
	var hud := GameHud.new()
	add_node(hud)
	var brigade := _brigade()
	await physics_frames(2)
	check(hud.is_boss_bar_shown(), "§8у.13 the bar «Бригада» in the HUD")
	check_near(hud.get_boss_bar().value, 100.0, "full")
	brigade.workers[0].health.apply_hit(_melee(brigade.health.max_hp * 0.25))
	check_near(hud.get_boss_bar().value, 75.0, "a quarter gone")
	BOSS_BLOWS.fell(brigade.workers[1].health)
	await physics_frames(1)
	check(not hud.is_boss_bar_shown(), "down: the bar gone")
	return true


## Waits till the waves hold `count` alive, `most` seconds at most.
func _until_alive(count: int, most: float) -> bool:
	var left := most
	while left > 0.0 and _waves.alive_count() < count:
		await physics_frames(1)
		left -= 1.0 / 60.0
	return _waves.alive_count() >= count


func test_a_chain_torn_past_1_25_bites_not_its_attack_in_the_log() -> bool:
	var a := Node3D.new()
	var b := Node3D.new()
	add_node(a)
	add_node(b)
	var chain := BrigadeChain.new()
	chain.a = a
	chain.b = b
	chain.length = 3.0
	chain.moving = true
	add_node(chain)
	b.global_position = Vector3(3.3, 0.0, 0.0)
	await physics_frames(1)
	check(chain.is_biting(), "control: at 1.1 of its length, moving - it bites")
	b.global_position = Vector3(3.9, 0.0, 0.0)
	await physics_frames(1)
	check(chain.is_torn() and not chain.is_biting(), "§8у.14 past 1.25 of its length: torn, no bite")
	check_eq((chain.links.material_override as StandardMaterial3D).albedo_color, BrigadeChain.SLACK_COLOR, "§8у.14 grey")
	var brigade := _brigade()
	await physics_frames(1)
	var hit := HitInfo.make(20.0, HitInfo.KIND_CONTACT, brigade, Vector3.BACK, 9.0, BrigadeChain.TAG)
	check_eq(RunLog.attack_of(hit), "brigade_chain", "§8у.14 its own attack in the run's record")
	check(RunLog.ATTACKS.has("brigade_chain"), "counted in every room")
	return true


## A director with stub enemies at tier 2's boss (run/tiers 2, tier 2 open) - the run's last (§8ф.1 no roof).
func _to_tier_two_boss() -> void:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	MetaPerks.open_tier(2)
	_arena = Arena.new()
	add_node(_arena)
	var player := HeroStub.new()
	add_node(player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE, RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, player, _waves, scenes)
	_ended = []
	_director.run_ended.connect(func(summary: RunSummary) -> void: _ended.append(summary))
	_director.begin(8181)
	await physics_frames(3)
	_director.services.rooms.enter_tier(2, true)
	await physics_frames(5)


func test_tier_two_s_boss_the_brigade_with_its_knob() -> bool:
	check_eq(RunDirector.TUNING[&"t2boss/brigade"], 1.0, "§8у whole: the Brigade by default")
	_knob(&"t2boss/brigade", 1.0)
	await _to_tier_two_boss()
	check_eq(_director.room_type(), Tiers.BOSS, "control: tier 2's boss room")
	var found: Brigade = null
	for enemy in _waves.get_enemies():
		if enemy is Brigade:
			found = enemy
	check(found != null, "§8у the Brigade there, one enemy of the wave")
	check_eq(_waves.get_enemies().size(), 1, "and nobody else")
	if found == null:
		return true
	check(found.call_in.is_valid(), "§8у.13 its breaks let in through the director")
	# §8у.13: a break of phase 2 lets in two (the role «shock»'s, the stubs' creep
	# here); §8у.14 by the hall's ways in, not nearer the hero than
	# wave/entry_min_distance.
	var before := _waves.alive_count()
	# Every t2boss/extras_every-th break lets in - each one here.
	Tuning.add_modifier(SOURCE, &"t2boss/extras_every", Tuning.Op.SET, 1.0)
	found.phase = 2
	found.begin_break(1.0)
	check(await _until_alive(before + Brigade.BREAK_EXTRAS, 6.0), "§8у.13 a break of phase 2: two let in (WaveDirector.send_in): %d" % _waves.alive_count())
	var ways := _arena.entry_points()
	check_eq(ways.size(), AssemblyHall.WAYS.size(), "§8у.14 the hall's ways in")
	var hero := _director.ctx.hero as Node3D
	for enemy in _waves.get_enemies():
		if enemy is Brigade:
			continue
		var nearest := INF
		for way in ways:
			var at: Vector3 = way["at"]
			nearest = minf(nearest, Vector2(at.x - enemy.global_position.x, at.z - enemy.global_position.z).length())
		check(nearest < 2.5, "§8у.14 come in by a way in (%.1f m from the nearest)" % nearest)
		check(Vector2(enemy.global_position.x - hero.global_position.x, enemy.global_position.z - hero.global_position.z).length() >= Tuning.f(&"wave/entry_min_distance", WaveDirector.TUNING_DEFAULTS[&"wave/entry_min_distance"]) - 0.5, "§8у.14 not next to the hero")
	# §8у.14: t2boss/extras_max - with two standing a break lets in one, with three none.
	found.begin_break(1.0)
	check(await _until_alive(before + 3, 6.0), "§8у.14 one more: three")
	found.begin_break(1.0)
	await seconds(4.0)
	check_eq(_waves.alive_count(), before + 3, "§8у.14 three standing: a break lets nobody in")
	check_eq(_director.services.bosses.extras(), 3, "the run's count of them")
	BOSS_BLOWS.fell(found.workers[0].health)
	await physics_frames(2)
	# The two let in at the break down too: the room cleared.
	for enemy in _waves.get_enemies():
		if enemy != found and enemy.get_node_or_null(^"Health") is Health:
			(enemy.get_node(^"Health") as Health).apply_hit(_melee(999.0, &"last"))
	await physics_frames(10)
	check(not found.is_active(), "control: its bar out")
	check(_director.state == RunDirector.State.VICTORY or not _ended.is_empty(), "§8у.10 its bar out: tier 2 won, the run's end")
	return true

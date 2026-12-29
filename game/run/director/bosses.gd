## The tiers' bosses and the roof: the boss's room (BossRoom, by the level's BossDef) made and its hooks called, the
## boss's scrap, the tier won, the trophy; the run's end held after the last boss's fall (§8х); the entrances called
## for on the stage (StageCue). A service of the run (docs/engineering.md §14 П1, П6): its state its own; it sees its
## port (BossesPort), names no director and no neighbour, and tells the run by its signals.
## No class_name: preload("res://run/director/bosses.gd").
extends Node

## The run's last boss down - the run won (the director ends it).
signal won
## The boss of `run`'s tier down, the roof's not (the tier's alarm counts it).
signal tier_won(run: RunState)
## «ЯРУС ПРОЙДЕН» stood its time, after the boss's last word: the next caption's turn. None at the run's last boss, nor
## when the hero has left the room by then.
signal tier_done_told
## An entrance called for (the director's stage_due): the stage takes it or it passes.
signal stage_due(cue: STAGE_CUE)
## Rules §8ф.4: the roof's core fell (the director's core_fell).
signal core_fell(passes: int, breakthroughs: int, light: Vector3, hatch: Vector3)
## Rules §8щ.1: the boss's trophy laid (the director's trophy_dropped).
signal trophy_dropped(pickup: AugmentPickup)

## Rules §8с.1: «ЯРУС ПРОЙДЕН» as the run goes on past a tier's boss.
const CAPTION_TIER_DONE := &"END_VICTORY"
const STAGE_CUE := preload("res://core/stage_cue.gd")
const BossesPort := preload("res://run/director/bosses_port.gd")
const LIVE := BossesPort.LIVE
const MEMORY := preload("res://run/bosses/boss_memory.gd")
const TUNING: Dictionary[StringName, float] = {
	## §8ц.9: the static over the dead hero waits this long for the boss's word.
	&"bosses/last_word_sec": 1.2,
}
## Its word stays on under the static, till the screen is dark.
const WORD_UNDER_STATIC := 1.5
## How often the tier's caption asks whether the boss's last word is over.
const WORD_CHECK_SEC := 0.05

var port: BossesPort
## Rules §8б.17: the boss's phase its scrap is paid up to.
var _paid_phase: int = 1
## Rules §8о.4, §8у.7, §8ф.5: the last entrance called for (its show the stage's).
var _entrance: STAGE_CUE
## §8х: the run's end held after the last boss's fall (the director's hold_roof) and how the roof ended (finish_roof).
var roof_held: bool = false
var _roof_end: StringName = &""
## The boss's room under way: the timer of an older fall finds a newer ticket and does nothing.
var _end_ticket: int = 0
## The boss's room in progress (its BossDef's rules); null outside a boss's room.
var _room: BossRoom
## The body the trophy waits for (BossRoom.trophy_waits_for): gone, the trophy lies.
var _trophy_after: Node
## §8ц.9: the static waits this long over the hero a boss has just spoken to; 0 no word.
var last_word_sec: float = 0.0


func _init(p_port: BossesPort) -> void:
	port = p_port
	name = "BossesPart"


## The boss's room of the level in progress begins (its BossDef's room script on a port to the run), or none for
## another room (`boss` false).
func open_room(boss: bool) -> BossRoom:
	_room = BossRoom.make(Tiers.def(port.live.run.level).boss, _port()) if boss else null
	last_word_sec = 0.0
	if _room != null:
		roof_held = false
		_roof_end = &""
		_end_ticket += 1
	if _room != null and not port.scene.waves().enemy_spawned.is_connected(_on_spawned):
		port.scene.waves().enemy_spawned.connect(_on_spawned)
	# §8ц.8: the run has reached this boss - the one the house answers next, when it has an answer about it.
	if _room != null and port.scene.house() != null and _room.def.house_line != &"":
		port.scene.house().reach(_room.def.id)
	if _room != null and not Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.connect(_on_player_hit)
	return _room


## A body of the room's waves has come in: the boss's room's word on it.
func _on_spawned(body: Node3D) -> void:
	if _room != null:
		_room.watch(body as Actor)
		_room.on_spawned(body as Actor)


## §8ц.1: a blow on the hero in the boss's fight, told to its room.
func _on_player_hit(hit: HitInfo) -> void:
	if _room != null and port.live.run != null and _fighting():
		_room.on_hero_hit(hit)


## The boss's room in progress; null outside one.
func room() -> BossRoom:
	return _room


## What the boss's room reaches of the run (BossRoom.port).
func _port() -> BossRoom.BossPort:
	var room_port := BossRoom.BossPort.new()
	room_port.run = port.live.run
	room_port.arena = port.scene.arena()
	room_port.waves = port.scene.waves()
	room_port.hero = port.scene.hero()
	room_port.house = port.scene.house()
	room_port.enemy_scenes = port.scene.enemy_scenes
	room_port.on_warm = port.scene.warm
	room_port.on_tuned = port.live.tuned
	room_port.on_entrance = _call_entrance
	room_port.on_seed_bodies = seed_bodies
	room_port.on_watch_scrap = _watch_scrap
	room_port.on_pay_scrap = _pay_scrap
	room_port.on_floor_spot = _floor_spot
	room_port.on_house_answer = house_answer
	room_port.on_greeting = _greeting
	room_port.on_extras = extras
	room_port.on_raise_floor = _raise_floor
	room_port.on_update_drum = port.update_drum
	room_port.on_fighting = _fighting
	room_port.on_clear = port.to_state.bind(LIVE.State.CLEARED)
	room_port.on_core_down = _core_down
	return room_port


## §8ц.2: the `key` of the run's answer of the house of `kind` (HouseMemory's kinds, a boss's id); "" none.
func house_answer(kind: StringName, key: String) -> String:
	if port.live.run == null:
		return ""
	for answer: Dictionary in port.live.run.house_answers:
		if answer["kind"] == kind:
			return str(answer.get(key, ""))
	return ""


## §8ц.1: the run ends in the boss's room - what its room keeps of the fight.
func on_run_closed() -> void:
	if _room != null:
		_room.on_run_closed()


## §8ц.9-10: the boss's line about its last fight with the hero, or about its note; &"" its usual greeting.
func _greeting() -> StringName:
	return MEMORY.greeting(port.live.run, _room.def).line


## The fight with the room's boss ended, by the hero's win (`by_hero`) or his death: the save keeps it, and what of it
## hurt him most (§8ц.1).
func _note_fight(by_hero: bool) -> void:
	if _room != null:
		_room.keep_worst()
		MEMORY.note(port.live.run, _room.def, by_hero, _room.mark())


## The hero died: in a boss's fight it is lost to the boss, who says its word over him - the one speaking (null none).
func hero_fell() -> Actor:
	if _room == null or not _fighting():
		return null
	_note_fight(false)
	var pause := maxf(Tuning.f(&"bosses/last_word_sec", TUNING[&"bosses/last_word_sec"]), 0.0)
	var key := MEMORY.line(_room.def, BossDef.KILL, _room.mark())
	var speaker := _room.speak(Strings.of(key), pause + WORD_UNDER_STATIC) if key != &"" else null
	if speaker != null:
		last_word_sec = pause
	return speaker


## §8у.14: the room's enemies besides its boss's body - alive (under their mark too) or still to come in (everyone
## of the waves but the boss itself).
func extras() -> int:
	var count := port.scene.waves().pending_count()
	for enemy in port.scene.waves().get_enemies():
		if is_instance_valid(enemy) and not (enemy is Actor and (enemy as Actor).has_trait(Traits.BOSS_BODY)):
			count += 1
	return count


## An entrance called for (§8о.4, §8у.7, §8ф.5): the hero its, up to the stage; nobody took it - it passed.
func _call_entrance(cue: STAGE_CUE) -> void:
	cue.hero = port.scene.hero()
	var greeting := MEMORY.greeting(port.live.run, cue.boss)
	cue.line = greeting.line
	cue.remembered = greeting.mark
	_entrance = cue
	stage_due.emit(cue)
	if not cue.taken():
		cue.pass_by()


## An entrance playing now (its call taken and still playing).
func entrance_running() -> bool:
	return _entrance != null and _entrance.is_running()


## The boss's body of the room in progress while it stands (the roof's core); null none.
func boss_body() -> Actor:
	return _room.boss_body() if _room != null else null


## §8яа.5: the psychosis floor raised for the boss's room (the roof's).
func _raise_floor(psychosis: float) -> void:
	if port.scene.drum() != null:
		port.scene.drum().raise_floor_to(psychosis)


## The run fights in a boss's room now.
func _fighting() -> bool:
	return port.live.state == LIVE.State.FIGHT and port.room_type() == Tiers.BOSS


## Rules §8ф.4 with §8х.10: the room's last boss down (the roof's core, its room cleared) - the pass counted, the tier
## noted won; core_fell (and Events.roof_core_fell) with the roof's two places; the run won roof/fall_sec later unless
## held (hold_roof).
func _core_down(light: Vector3, hatch: Vector3) -> void:
	var fall := RoofFall.new()
	fall.passes = MetaStore.add_pass()
	Upgrades.LEVELS.note_win(port.live.run.level, true)
	port.live.run.bosses_won += 1
	_note_fight(true)
	fall.breakthroughs = MetaStore.breakthroughs()
	fall.light = light
	fall.hatch = hatch
	roof_held = false
	_end_ticket += 1
	var ticket := _end_ticket
	core_fell.emit(fall.passes, fall.breakthroughs, fall.light, fall.hatch)
	Events.roof_core_fell.emit(fall)
	if roof_held:
		return
	get_tree().create_timer(maxf(port.live.tuned(&"roof/fall_sec"), 0.0), false).timeout.connect(func() -> void:
		if ticket == _end_ticket and not roof_held and port.live.state == LIVE.State.CLEARED and port.on_roof():
			win_tier())


## §8х: the roof's end - `end` (&"scene", &"wake", &"stay"); the run won now.
func finish_roof(end: StringName) -> void:
	if not port.on_roof() or port.live.state != LIVE.State.CLEARED:
		return
	_roof_end = end
	_end_ticket += 1
	win_tier()


## How the roof ended (finish_roof's; "" when the run was won by the time).
func roof_end() -> StringName:
	return _roof_end


## §8х.10: the roof's two places (RoofRoom.spots): {light, hatch}; {} off the roof.
func roof_spots() -> Dictionary:
	var arena := port.scene.arena()
	if arena == null or arena.layout == null or arena.layout.id != RoofRoom.ID:
		return {}
	return RoofRoom.spots(arena)


## The boss's room's bodies that take a seed (Boss.seed_with and the like) seeded by the run's stream of the
## bosses' choices: the same seed, the same fight.
func seed_bodies() -> void:
	for enemy in port.scene.waves().get_enemies():
		if is_instance_valid(enemy) and enemy.has_method(&"seed_with"):
			enemy.call(&"seed_with", port.live.run.rng(BossRoom.STREAM_BOSS).randi())


## Events.boss_fell: its room's word on the fall (BossRoom.after_fall); the tier won when its fight is on.
func on_boss_fell(boss: Actor) -> void:
	if _room != null:
		_room.felled(boss)
		_room.after_fall(boss)
	if port.live.run != null and port.scene.plan() != null and port.room_type() == Tiers.BOSS and port.live.state == LIVE.State.FIGHT:
		win_tier()


## The free floor nearest `at` the trophy may lie on (the world; upgrade_spot's): its case and its words off every
## door's painted sign as the camera shows them (§8щ.1, §8б.19).
func _floor_spot(at: Vector3) -> Vector3:
	var arena := port.scene.arena()
	var local := arena.to_local(at)
	var signs: Array[Rect2] = []
	for door in arena.get_doors():
		signs.append(door.sign_floor())
	var spot := port.upgrade_spot(Vector2(local.x, local.z), signs)
	return arena.to_global(Vector3(spot.x, 0.0, spot.y))


## Rules §8б.17: the Trio's or the Brigade's phases paid in scrap as
## they come - each one crossed from phase 1 (the Brigade may leap two at once).
func _watch_scrap(boss: Node) -> void:
	_paid_phase = 1
	var paid := Callable(self, &"_on_boss_phase")
	if not boss.is_connected(&"phase_changed", paid):
		boss.connect(&"phase_changed", paid)


func _on_boss_phase(phase: int) -> void:
	while _paid_phase < phase:
		_paid_phase += 1
		_pay_scrap(StringName("phase_%d" % _paid_phase))


## §8б.17: reward/scrap_boss_phase (tier 2 ×t2/scrap, half up) at once and kept if
## he dies: «Старьёвщик» on it (_add_scrap), no psychosis multiplier and so no
## «Навар»; «ЛОМ +N» as a room's scrap; Events.boss_scrap for the record.
func _pay_scrap(at: StringName) -> void:
	if port.live.run == null or port.scene.plan() == null or port.room_type() != Tiers.BOSS:
		return
	var scrap := roundi(port.tier_scrap(TierRewards.tuned(&"reward/scrap_boss_phase")))
	if scrap <= 0:
		return
	port.give_scrap(scrap)
	Events.boss_scrap.emit(at, scrap)


## Rules §8а.15: the boss is down the chute - «ЯРУС ПРОЙДЕН». Rules §8с.1: the
## run's last boss (is_last_boss) ends it; a boss before it opens its room's
## doors - up the stairs to the next tier (_on_door_entered).
func win_tier() -> void:
	var last := port.is_last_boss()
	var drum := port.scene.drum()
	var run := port.live.run
	# Rules §8в.12 (§8с.7: at the run's last boss only): the boss dead, the loop's
	# accumulated psychosis is 0 - when the run goes on, it goes on with it.
	# §8яа.5: with the floor, every boss down - psychosis to the floor.
	if drum != null and port.room_type() == Tiers.BOSS and (last or drum.floor_on()):
		drum.clear_psychosis()
	# Rules §8л.3: the first win over the boss of tier 1 opens «ярус 2»; §8ф.8: the
	# last tier's opens the roof (none past the roof).
	if port.room_type() == Tiers.BOSS and not port.on_roof():
		MetaPerks.open_tier(run.level + 1)
		# The win kept (the opening of the cards' levels), the run's bosses counted.
		Upgrades.LEVELS.note_win(run.level)
		_note_fight(true)
		run.bosses_won += 1
		tier_won.emit(run)
	var fallen := _room.fallen_body() if _room != null else null
	port.scene.waves().stop(fallen)
	_drop_strays(fallen)
	if not last and port.room_type() == Tiers.BOSS:
		port.to_state(LIVE.State.CLEARED)
		_tell_tier_done(_room)
		# Rules §8щ.1: the run goes on - the boss's trophy.
		_drop_trophy()
		port.open_doors()
		return
	won.emit()


## Rules §8с.1: «ЯРУС ПРОЙДЕН» in `room` once its boss's last word is over: the two never read as one line.
func _tell_tier_done(room_won: BossRoom) -> void:
	if room_won != _room:
		return
	if room_won != null and room_won.says_last_word():
		get_tree().create_timer(WORD_CHECK_SEC, false).timeout.connect(_tell_tier_done.bind(room_won))
		return
	Events.caption_requested.emit(Strings.of(CAPTION_TIER_DONE), Events.CAPTION_INFO)
	get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(func() -> void:
		if room_won == _room:
			tier_done_told.emit())


## The enemies of the room no wave brought (the Trio's own: her whistle's and
## her check's creeps, the phantoms with them - Boss._call_creeps): they go with
## the boss. The run goes on after her fall (§8с); left there, they would pin the
## hero by the door to the stairs. `fallen` falls by itself.
func _drop_strays(fallen: Actor) -> void:
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == fallen or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		node.queue_free()


## Rules §8щ.1: the boss down and the run going on - its trophy (AugmentPickup.trophy, cold white) where
## its room says (BossRoom.trophy_spot: where its boss fell); on a spot of free floor the camera sees, off the
## machines and the stands (upgrade_spot). E - one of
## its trophies (BossDef.trophies) into its boss's slot of the drum, no chamber chosen (§8яф.2).
func _drop_trophy() -> void:
	if port.live.tuned(&"trophy/drop") < 0.5 or not port.has_drum() or not port.rewards_on() or _room == null:
		return
	if _room.def.trophies.is_empty():
		return
	var waits := _room.trophy_waits_for()
	if waits != null:
		_trophy_after = waits
		waits.tree_exited.connect(_lay_trophy_after.bind(port.scene.arena(), _room.trophy_spot()), CONNECT_ONE_SHOT)
		return
	_lay_trophy(_room.trophy_spot())


## The body the trophy waited for gone: the trophy at `spot` - while the hero is still in the boss's room.
func _lay_trophy_after(arena: Node3D, spot: Vector3) -> void:
	if not is_instance_valid(arena) or arena != port.scene.arena() or port.room_type() != Tiers.BOSS or port.live.state != LIVE.State.CLEARED:
		return
	_lay_trophy(spot)


## The trophy's case on free floor by `fell`.
func _lay_trophy(fell: Vector3) -> void:
	var arena := port.scene.arena()
	var pickup := AugmentPickup.new()
	pickup.trophy = true
	pickup.name = "Trophy"
	pickup.position = arena.to_local(_floor_spot(fell))
	arena.add_child(pickup)
	pickup.taken.connect(port.on_pickup_taken)
	port.add_pickup(pickup)
	trophy_dropped.emit(pickup)


## The boss's trophy still on its way: the body it waits for is in the room.
func trophy_due() -> bool:
	return port.room_type() == Tiers.BOSS and is_instance_valid(_trophy_after) and _trophy_after.is_inside_tree()


## The boss's trophy lying in the room, not opened yet; null none.
func trophy_pickup() -> AugmentPickup:
	for pickup in port.augment_pickups():
		if pickup.trophy:
			return pickup
	return null

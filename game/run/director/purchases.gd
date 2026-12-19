## Modules and purchases: before the climb (§8а.14а), the lasting purchases (§8л), an elite's module and its install.
## RunDirector's part (task 32 T2): its state stays on the director till the next pass, hence `d.`.
extends Node

## Rules §8л: «Фора»'s draws, «Переброс»'s, «Перемена»'s (+ the room).
const STREAM_HEAD_START := 40
const STREAM_REROLL := 50
const STREAM_SWAP := 60
## The author's debug start (run/start_draws, run/start_augments): its cards', its modules'.
const STREAM_START_DRAWS := 7000
const STREAM_START_AUGMENTS := 7100
const CAPTION_HEAD_START := &"RUN_CAPTION_HEAD_START"
## The name of the module that went to scrap because the install of the level is spent.
const CAPTION_LIMIT := &"RUN_CAPTION_LIMIT"
const ACTION_INSTALL := &"install"
const ACTION_SCRAP := &"scrap"
const ACTION_LEAVE := &"leave"
const ACTION_LIMIT := &"limit"
## A module of an enemy that fell down the shaft lies this far in front of its edge.
const RIM_GAP := 0.9
## Rules §8яс.24 (task 63.2б): «средняя прокачка» of a run of one style; §8яс.24а (task
## 82) «15 забегов» of a general one (no class_name).
const META_PRESETS := preload("res://run/meta_presets.gd")
## Task 67.2: «Перемена» - a rest's action N times a run (its count, the level after).
const REST_SWAPS := preload("res://run/rest_swaps.gd")
const WHERE_REST := "rest"
const WHERE_MOONSHINER := "moonshiner"

var d: RunDirector
## The module's pickup, by path (RunDirector.PICKUP_PATH: a preload closed a load cycle).
var _pickup_scene: PackedScene = load(RunDirector.PICKUP_PATH) as PackedScene
## Task 67.2: the moonshiner's swap open in this room of this tier ("" none); the
## level the card a swap draws comes at (0: no swap's choice open) and its cards.
var _moonshine_room := ""
var _swap_level := 0
var _swap_offer: Array[StringName] = []
## The run's swaps in all, counted once a run (the notebook's file not read each frame
## the rest's hint asks): the run's instance id it is for.
var _swaps_run := 0
var _swaps_all := 0


func _init(director: RunDirector) -> void:
	d = director
	name = "PurchasesPart"
	d.upgrade_taken.connect(_on_upgrade_taken)


## The screen before the climb (again, after a purchase that left one, §8в.16в).
func _offer_climb() -> void:
	d._set_state(RunDirector.State.PREPARE)
	d.get_tree().paused = true
	d.before_climb_offered.emit(MetaStore.scrap(), d._price(&"meta/module_price"), d._price(&"meta/hp_price"))


## The shelter's door (§8л.1, 9): the purchases laid on the knobs, the run's
## pools fixed (the active augmentations, §8л.10; the teacher's perks of tasks
## done before, §8л.12), the tasks the run counts, the hero's health the new most
## in full, the record, and «Фора» drawn - once a run. A run without the shelter
## calls it before its first room.
func lay_meta() -> void:
	if d.run == null:
		return
	# Rules §8яс.17 (task 63.2): the run's one style, as chosen now («Стиль забега»).
	d.run.style_only = Styles.chosen()
	# §8яс.24 (63.2б): its purchases «средняя прокачка», the teacher's perks all open;
	# §8яс.24а (task 82): a general run with meta/start_preset 15 - «15 забегов».
	var preset := META_PRESETS.preset_for(d.run)
	MetaStore.lay_preset(d.run if not preset.is_empty() else null, preset)
	MetaPerks.apply()
	d._run_pool = MetaPerks.augment_pool()
	d._run_perks = TeacherTasks.perks_open() if not MetaStore.preset_on() else _all_perks()
	if d._teacher != null:
		d._teacher.begin_run()
	var health := d._player_health()
	if health != null and not health.is_dead():
		health.heal(health.max_hp)
	# Rules §8м.2: «Броня» full as he leaves the shelter.
	d._refill_armor()
	var first := not d._meta_laid
	d._meta_laid = true
	# Task 67: the run counted, its stage of the cards' levels fixed (CardLevels).
	if first:
		Upgrades.LEVELS.begin_run(d.run, META_PRESETS.stages_for(d.run))
		# Task 80: «Вторая попытка»'s extra lives for the run (player_revive.gd).
		if d._player is Player:
			(d._player as Player).revive.give(MetaPerks.lives())
	# Rules §8ы.5 (task 21): the run's mark - out of the shelter, a run on now.
	d._mark_run(d._rooms_before_tier)
	if first:
		_give_debug_start()
	if not MetaPerks.is_on():
		return
	d.meta_laid.emit({
		"steps": MetaPerks.bought_now() if MetaPerks.is_on() else {},
		"tasks_done": MetaStore.tasks_done() if MetaPerks.is_on() else ([] as Array[StringName]),
		"tasks_counted": d._teacher.counted() if d._teacher != null else ([] as Array[StringName]),
		"augment_pool": d._run_pool.duplicate(),
		"teacher_perks": d._run_perks.duplicate(),
		"acting": MetaPerks.acts(),
		"unlock_stage": Upgrades.LEVELS.stage(),
		"runs": MetaStore.count(Upgrades.LEVELS.RUNS),
	})
	if first:
		_give_head_start()


## §8яс.24: every perk of the teacher's (none with the purchases off).
func _all_perks() -> Array[StringName]:
	var out: Array[StringName] = []
	if MetaPerks.acts():
		for id: StringName in TeacherTasks.PERKS:
			out.append(id)
	return out


## Gives the run upgrade `id` with no choice («Фора»; the tests): on the knobs,
## the serum's heal as a choice gives it; «Перепрошивка» its overclock (§8яу.18).
## Task 67: a level up of a held one (new at 1), never past its cap.
func grant_upgrade(id: StringName) -> void:
	if d.run == null:
		return
	d.run.upgrades[id] = Upgrades.LEVELS.offer_level(id, int(d.run.upgrades.get(id, 0)))
	Upgrades.apply(d.run.upgrades)
	# §8яд (task 25): the serum is its +25 to player/max_hp alone (the hero heals by the gain).
	if is_instance_valid(d._drum):
		# «Перепрошивка»; §8яц.4 the first psych card with no source; task 62.3 its caption.
		d._rewards_part.caption_overclocked(Upgrades.PSYCH_CARDS.on_drum(d.run, id, d._drum.drum))
	if d._teacher != null:
		d._teacher.on_upgrade_taken(id)


## «Фора» (§8л): the run begins with one random upgrade of those a choice could
## give (two at the second step), each drawn after the one before is taken.
func _give_head_start() -> void:
	var count := MetaPerks.steps_acting(&"head_start")
	if count <= 0 or not d.rewards_on():
		return
	for index in count:
		var ids := Upgrades.draw(d.run.upgrades, d.run.rng(STREAM_HEAD_START + index), d._run_perks, Styles.held_back(d.run, true))
		if ids.is_empty():
			break
		grant_upgrade(ids[0])
		d._head_start.append(ids[0])
	if not d._head_start.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(d._head_start.map(func(id: StringName) -> String: return "«%s»" % Upgrades.title_of(id))), RunDirector.CAPTION_KIND)
		d.head_start_given.emit(d._head_start.duplicate())


## The author's debug start (F1, tuning.cfg; 0 none): a run on run/start_tier 3 as if
## tiers 1-2 were behind it - run/start_draws cards drawn as «Фора» draws them (their
## levels by the run's stage, CardLevels), run/start_augments augmentations of the
## run's pool as an elite's container draws them (no held one's level up), each into
## an empty chamber of the drum while there is one. A caption names what was given.
func _give_debug_start() -> void:
	if not d.rewards_on():
		return
	var given: Array[String] = []
	for index in maxi(roundi(Tiers.tuned(&"run/start_draws")), 0):
		var ids := Upgrades.draw(d.run.upgrades, d.run.rng(STREAM_START_DRAWS + index), d._run_perks, Styles.held_back(d.run, true))
		if ids.is_empty():
			break
		grant_upgrade(ids[0])
		given.append("«%s»" % Upgrades.title_of(ids[0]))
	if d.has_drum():
		for index in maxi(roundi(Tiers.tuned(&"run/start_augments")), 0):
			var id := _debug_augment(d.run.rng(STREAM_START_AUGMENTS + index))
			if id == ModuleDb.NONE:
				break
			var def := ModuleDb.get_def(id)
			given.append("«%s»" % (def.title if def != null else String(id)))
	if not given.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(given), RunDirector.CAPTION_KIND)


## One augmentation of the debug start into the first empty chamber that takes it
## (a card of a container's three, drawn as the elite's is); NONE when none is left.
func _debug_augment(rng: RandomNumberGenerator) -> StringName:
	var drum := d._drum.drum
	var ids := Augments.draw_offer(drum, rng, 3, d._run_pool, Styles.leading(d.run), 1, 0.0, [] as Array[StringName], Styles.modules_only(d.run), false)
	if ids.is_empty():
		return ModuleDb.NONE
	var id: StringName = ids[rng.randi_range(0, ids.size() - 1)]
	for chamber in drum.chamber_count():
		if drum.is_empty_chamber(chamber) and d._drum.can_install(chamber, id):
			d._drum.install(chamber, id)
			Styles.take(d.run, id)
			return id
	return ModuleDb.NONE


## «Перебросить» on the choice of an upgrade open now: three new cards, not
## those on it (fewer when fewer are left; false - nothing changes - without a
## reroll left, outside the choice or with nothing else to draw). The new cards
## come by upgrade_offered, as the first ones did.
func reroll_upgrades() -> bool:
	if d.state != RunDirector.State.CHOOSE or d._upgrade_offer.is_empty() or d.rerolls_left() <= 0:
		return false
	var before := d._upgrade_offer.duplicate()
	var ids := Styles.draw_upgrades(d.run, d.run.rng(STREAM_REROLL + d._rerolls_used), d._run_perks, before)
	if ids.is_empty():
		return false
	d._rerolls_used += 1
	d._upgrade_offer = ids
	d._rewards_part.roll_levels(ids)
	d.upgrades_rerolled.emit(before, ids.duplicate(), d.rerolls_left())
	d.upgrade_offered.emit(ids.duplicate())
	return true


## «Перемена» (§8л.13; task 67.2: no card - a rest's action): in a rest room, a swap
## of the run's left (swaps_left), or by the moonshiner his own once (open_moonshine_swap)
## - an upgrade the run has taken can be given up for a choice of three.
func swap_open() -> bool:
	if d.run == null or d.run.tier == null or d.state != RunDirector.State.CLEARED or swap_choices().is_empty():
		return false
	return _moonshine_open() or (d.is_rest_room() and swaps_left() > 0)


## Task 67.2: the rest's swaps the run has left (REST_SWAPS.per_run less those spent).
func swaps_left() -> int:
	if d.run == null:
		return 0
	if _swaps_run != d.run.get_instance_id():
		_swaps_run = d.run.get_instance_id()
		_swaps_all = REST_SWAPS.per_run(d.run.upgrades)
	return maxi(_swaps_all - d._swaps_used, 0)


## Task 67.2 (65.13): the moonshiner, the hero's health full, swaps one instead of his
## drink - open in this room till it is spent or left (swap_offered: its list).
func open_moonshine_swap() -> void:
	_moonshine_room = _room_mark()
	d.swap_offered.emit()


func _moonshine_open() -> bool:
	return _moonshine_room != "" and _moonshine_room == _room_mark()


func _room_mark() -> String:
	return "%d:%d" % [d.run.level, d.run.room] if d.run != null else ""


## What «Перемена» may give up: the upgrades taken (not the old perk itself).
func swap_choices() -> Array[StringName]:
	var out: Array[StringName] = []
	if d.run == null:
		return out
	for id: StringName in d.run.upgrades:
		if int(d.run.upgrades[id]) > 0 and id != REST_SWAPS.OLD_PERK:
			out.append(id)
	return out


## Gives up `id` whole (swap_open, swap_choices; task 67.2: all its level) and opens
## the choice of three in its place (upgrade_offered; take_upgrade answers it), the
## one given up not on it; the card taken comes a level under it (REST_SWAPS.level_after).
## The moonshiner's open - his spent, else one of the run's. False - nothing changes -
## when it cannot be done now.
func swap_upgrade(id: StringName) -> bool:
	if not swap_open() or not swap_choices().has(id):
		return false
	var given_level := int(d.run.upgrades.get(id, 0))
	d.run.upgrades.erase(id)
	Upgrades.apply(d.run.upgrades)
	var where := WHERE_MOONSHINER if _moonshine_open() else WHERE_REST
	if where == WHERE_MOONSHINER:
		_moonshine_room = ""
	else:
		d._swaps_used += 1
	var given: Array[StringName] = [id]
	var ids := Styles.draw_upgrades(d.run, d.run.rng(STREAM_SWAP + d.run.room), d._run_perks, given)
	d.upgrade_swapped.emit(id, {"where": where, "level": given_level, "left": swaps_left()})
	if ids.is_empty():
		return true
	_swap_level = REST_SWAPS.level_after(given_level)
	_swap_offer = ids.duplicate()
	d._choosing = null
	d._upgrade_offer = ids
	# Task 67: the swap's cards at the swap's level (no risk's step: a rest, the stairs, the moonshiner).
	var levels := {}
	for each in ids:
		var held := int(d.run.upgrades.get(each, 0))
		levels[each] = maxi(Upgrades.LEVELS.offer_level(each, held), mini(_swap_level, Upgrades.LEVELS.cap(each)))
	Upgrades.offer_levels(levels)
	d._set_state(RunDirector.State.CHOOSE)
	d.get_tree().paused = true
	d.upgrade_offered.emit(ids.duplicate())
	return true


## Task 67.2: the card a swap's choice gave - up to the swap's level (task 67.3а: its
## level, never past its cap, never under what it holds).
func _on_upgrade_taken(id: StringName, offered: Array[StringName]) -> void:
	if _swap_level <= 0 or offered != _swap_offer:
		_swap_level = 0
		return
	var want := mini(_swap_level, Upgrades.LEVELS.cap(id))
	_swap_level = 0
	_swap_offer.clear()
	if int(d.run.upgrades.get(id, 0)) < want:
		d.run.upgrades[id] = want
		Upgrades.apply(d.run.upgrades)


## «Перестановка» (§8м.3, game-developer2's): in a rest room (and the one before
## the boss), the room open, with the purchase acting - the drum's chambers may
## trade places, as many times as the player likes.
func reorder_open() -> bool:
	if d.run == null or d.run.tier == null or d.state != RunDirector.State.CLEARED or d._drum == null:
		return false
	# §8ш.3: the off-shift's, free in his room, the perk or not.
	if not d._reorder_free and (not d.is_rest_room() or MetaPerks.steps_acting(&"reorder") <= 0):
		return false
	if not d._drum.is_enabled():
		return false
	var movable := 0
	for chamber in d._drum.drum.chamber_count():
		if d._drum.drum.can_reorder(chamber):
			movable += 1
	return movable >= 2


## §8м.3: chambers `a` and `b` (0-based) trade what they hold; the record has it
## (chambers_reordered). False - nothing changes - when it cannot be done now.
func reorder_chambers(a: int, b: int) -> bool:
	if not reorder_open():
		return false
	var held_a := d._drum.drum.module_at(a)
	var held_b := d._drum.drum.module_at(b)
	if not d._drum.swap_chambers(a, b):
		return false
	d.chambers_reordered.emit(a, b, held_a, held_b)
	return true


## §8м.3: the reorder's screen shut - the hammer off an empty chamber onto the
## next loaded one, free (DrumController.settle_hammer). The chamber it left,
## -1 when it stayed.
func reorder_done() -> int:
	d._reorder_free = false
	if d._drum == null:
		return -1
	var left := d._drum.settle_hammer()
	if left >= 0:
		d.hammer_settled.emit(left, d._drum.drum.hammer)
	return left


## Buys the starting module (meta/module_price of the meta file's scrap): one of
## the pool of §8а.10, put in as in §8а.11 once the first room is there. False
## outside the screen and when the scrap is short.
func buy_module() -> bool:
	if not _can_buy(&"meta/module_price") or not d.has_drum():
		_denied(&"meta/module_price")
		return false
	var price := d._price(&"meta/module_price")
	var before := MetaStore.scrap()
	# Rules §8б.17: an active augmentation of the pool of §8б.8, but the wave (the
	# drum starts with it).
	var exclude: Array[StringName] = []
	if d.rewards_on():
		exclude.append(&"wave")
	var id := tier_module(d.run.rng(RunDirector.STREAM_TIER + 3), exclude)
	if id == ModuleDb.NONE:
		return false
	MetaStore.add_scrap(-price)
	d._climb_bought.append(RunDirector.CLIMB_MODULE)
	d.climb_bought.emit(RunDirector.CLIMB_MODULE, price, before)
	# Its install screen before the first room: once it is answered, the screen
	# again with a purchase left (§8в.16в), else the first room.
	d.run.carried = [id] as Array[StringName]
	_offer_install(RunDirector.State.BASEMENT if d.state == RunDirector.State.BASEMENT else RunDirector.State.PREPARE)
	return true


## Buys +meta/hp_bonus health for this run (meta/hp_price of the meta file's scrap).
func buy_hp() -> bool:
	if not _can_buy(&"meta/hp_price"):
		_denied(&"meta/hp_price")
		return false
	var price := d._price(&"meta/hp_price")
	var before := MetaStore.scrap()
	MetaStore.add_scrap(-price)
	d.run.max_hp += TierRewards.tuned(&"meta/hp_bonus")
	d._rewards_part._apply_reward_modifiers()
	d._climb_bought.append(RunDirector.CLIMB_HP)
	d.climb_bought.emit(RunDirector.CLIMB_HP, price, before)
	_after_purchase()
	return true


## «Начать»: the climb begins (with nothing bought, climb_bought(none)).
func skip_shop() -> bool:
	if d.state != RunDirector.State.PREPARE:
		return false
	if d._climb_bought.is_empty():
		d.climb_bought.emit(&"none", 0, MetaStore.scrap())
	_after_shop()
	return true


## True on the screen before the climb (or in the basement, §8з.3) with the scrap
## for the price of `key`, a purchase left and that thing not bought yet.
## Task 47.7b (No. 80): a purchase refused for the scrap short.
func _denied(key: StringName) -> void:
	if MetaStore.scrap() < d._price(key):
		Events.sfx.emit(&"shop_denied", Vector3.INF)


func _can_buy(key: StringName) -> bool:
	return (d.state == RunDirector.State.PREPARE or d.state == RunDirector.State.BASEMENT) and _buyable(key)


## A purchase left, the thing of `key` not bought yet, the scrap for it.
func _buyable(key: StringName) -> bool:
	return d.climb_purchases_left() > 0 and not d._climb_bought.has(RunDirector.CLIMB_THINGS[key]) and MetaStore.scrap() >= d._price(key)


## After a purchase: the screen again while another can be bought, else the
## climb; in the basement its places say what is left (§8з.3), the door is open.
func _after_purchase() -> void:
	if d.in_basement():
		d._talks_part._refresh_offers()
		return
	if _buyable(&"meta/module_price") and d.has_drum() or _buyable(&"meta/hp_price"):
		_offer_climb()
		return
	_after_shop()


func _after_shop() -> void:
	d.get_tree().paused = false
	d._start_room(true)


## Modules lying in the room, in the order they fell.
func get_pickups() -> Array[ModulePickup]:
	var out: Array[ModulePickup] = []
	for pickup in d._pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The module the install screen is about; empty outside State.INSTALL.
func offered_module() -> StringName:
	if d.state != RunDirector.State.INSTALL:
		return &""
	if d.run != null and d.run.tier != null and not d.run.carried.is_empty():
		# The tier's screen (§8а.11): a picked module, or the one bought before the climb.
		return d.run.carried[0]
	return d._offered.module_id if is_instance_valid(d._offered) else &""


## Puts the offered module into `chamber` (0..5). The module it pushes out is
## scrap. False (and nothing changes) outside State.INSTALL and for a chamber
## the drum does not take the module in.
func install(chamber: int) -> bool:
	if d.state != RunDirector.State.INSTALL or d._drum == null:
		return false
	if d.run.tier != null:
		# The tier's screen answered the old way (the gate's bot): the module on offer.
		return not d.run.carried.is_empty() and install_carried(d.run.carried[0], chamber)
	if not is_instance_valid(d._offered):
		# The choice before the boss (task 6) answered the old way: the first carried module.
		return not d.run.carried.is_empty() and install_carried(d.run.carried[0], chamber)
	var id := d._offered.module_id
	if not d._drum.can_install(chamber, id):
		return false
	# Set first: the drum announces its change inside install().
	d.run.install_used = true
	var replaced := d._drum.install(chamber, id)
	if replaced != ModuleDb.NONE:
		d.run.scrap += 1
	_resolve_offered(ACTION_INSTALL, chamber)
	return true


## Throws the offered module away: +1 scrap.
func scrap() -> bool:
	if d.state != RunDirector.State.INSTALL:
		return false
	if d.run.tier != null or not is_instance_valid(d._offered):
		# The tier's screen: the module on offer is scrap.
		return scrap_carried()
	d.run.scrap += 1
	_resolve_offered(ACTION_SCRAP, -1)
	return true


## Closes the install screen and leaves the module where it lies: it can be
## picked up again until the player leaves the room.
func leave() -> bool:
	if d.state != RunDirector.State.INSTALL:
		return false
	if d.run.tier != null or not is_instance_valid(d._offered):
		# A module of the tier is not carried (§8а.11): leaving it is its scrap.
		return scrap_carried()
	_end_install()
	return true


## The modules carried now (rules §8а.11), in the order they were picked up.
func carried_modules() -> Array[StringName]:
	var out: Array[StringName] = []
	if d.run != null:
		out.append_array(d.run.carried)
	return out


## The module of a dead elite of the tier: one of TIER_MODULES that neither the
## drum, nor the floor of this room, nor the hero's hands have, nor `exclude`;
## NONE when none is left.
func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	var taken: Array[StringName] = exclude.duplicate()
	if d._drum != null:
		taken.append_array(d._drum.drum.module_ids())
	for lying in get_pickups():
		taken.append(lying.module_id)
	taken.append_array(d.run.carried)
	var free: Array[StringName] = []
	for id in RunDirector.TIER_MODULES:
		if not taken.has(id):
			free.append(id)
	return free[rng.randi_range(0, free.size() - 1)] if not free.is_empty() else ModuleDb.NONE


## Puts the module on offer into `chamber` (rules §8а.11: any, in place of what
## is there; never overclocked, §8яу.5). False (nothing changes) outside the screen,
## for another module and a chamber the drum does not take it in.
func install_carried(module_id: StringName, chamber: int) -> bool:
	if d._start_pick_open:
		return d._talks_part._take_start_pick(module_id)
	if d.state != RunDirector.State.INSTALL or d._drum == null or not d.run.carried.has(module_id):
		return false
	if not d._drum.can_install(chamber, module_id):
		return false
	d._drum.install(chamber, module_id)
	# Out of the hands before anyone hears of it: the corner reads them on the event.
	d.run.carried.erase(module_id)
	Events.module_resolved.emit(module_id, ACTION_INSTALL, chamber)
	_scrap_carried_rest()
	return true


## Puts the module on offer in nowhere: scrap, +reward/module_scrap.
func scrap_carried() -> bool:
	if d._start_pick_open:
		return d._talks_part._take_start_pick(&"")
	if d.state != RunDirector.State.INSTALL or d.run.carried.is_empty():
		return false
	_scrap_carried_rest()
	return true


func _scrap_carried_rest() -> void:
	# Out of the hands first (QA: the corner kept them), then scrap, one by one.
	var rest := d.run.carried.duplicate()
	d.run.carried.clear()
	for id in rest:
		_add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
		Events.module_resolved.emit(id, ACTION_SCRAP, -1)
	Events.drum_changed.emit()
	# The module that lay on the floor is gone with the screen.
	if is_instance_valid(d._offered):
		_remove_pickup(d._offered)
	_end_install()


## The screen of §8а.11 for run.carried (one module): the game stands still.
## `back_to`: the state the room goes on in after it.
func _offer_install(back_to: RunDirector.State) -> void:
	if d.run.carried.is_empty() or not d.has_drum():
		d.run.carried.clear()
		if back_to == RunDirector.State.PREPARE or back_to == RunDirector.State.BASEMENT:
			_after_purchase()
		return
	d._state_before_install = back_to
	d._set_state(RunDirector.State.INSTALL)
	d.get_tree().paused = true
	if d.rewards_on():
		# §8б.17: as an augmentation, into a chamber pointed at on the circle.
		d.chamber_offered.emit(d.run.carried[0])
		return
	d.module_choice_offered.emit(d.run.carried.duplicate())


## Scrap for the run and between the launches of the game (rules §8а.14).
## §8яс.11 («Старьёвщик»; the lead: all the scrap of a room, the picked up too):
## `reward/scavenger` of it more, its fractions carried on to whole ones.
func _add_scrap(amount: int) -> void:
	if amount <= 0:
		return
	var more := float(amount) * maxf(TierRewards.tuned(&"reward/scavenger"), 0.0) + d.run.scavenger_carry
	var whole := floori(more + 0.000001)
	d.run.scavenger_carry = maxf(more - float(whole), 0.0)
	amount += whole
	d.run.scrap += amount
	MetaStore.add_scrap(amount)


## A dead elite drops a module with the chance `loot/module_chance`: one of its
## role's that neither the drum nor the floor of this room has.
func _roll_loot(enemy: Node3D, hit: HitInfo) -> void:
	if not d.has_drum() or not is_instance_valid(enemy):
		return
	var elite: Variant = enemy.get(&"is_elite")
	if elite is not bool or not elite:
		return
	var id := ModuleDb.NONE
	if d.run.tier != null:
		# Rules §8а.10: every elite of the tier drops a module.
		id = tier_module(d._loot_rng)
	else:
		if d._loot_rng.randf() >= d._tuned(&"loot/module_chance"):
			return
		var taken: Array[StringName] = []
		taken.append_array(d._drum.drum.module_ids())
		for lying in get_pickups():
			taken.append(lying.module_id)
		var role: Variant = enemy.get(&"role")
		id = ModuleDb.loot_for(role if role is StringName else RunDirector.CREEP, taken, d._loot_rng)
	if id == ModuleDb.NONE:
		return
	var pickup: ModulePickup = _pickup_scene.instantiate()
	pickup.module_id = id
	pickup.position = d._arena.to_local(_drop_point(enemy.global_position, hit))
	d._arena.add_child(pickup)
	pickup.picked.connect(d._on_picked)
	d._pickups.append(pickup)
	Events.module_dropped.emit(pickup)


## Where the module (§8а) or the augmentation's container (§8б.7) of an enemy
## that died at `at` lies: there; in front of the edge of the shaft when it went
## down the shaft; and (§8б.7, 7ea37d3) over a pit, the gallery's edge or a
## chute hatch, or anywhere no foot reaches, at the nearest walkable point by
## the rim - a reward over a hole could be taken by nobody.
func _drop_point(at: Vector3, hit: HitInfo) -> Vector3:
	var shaft := d._arena.get_shaft()
	var fell := hit != null and hit.tag == Enemy.SHAFT_TAG
	if shaft.has_area() and (fell or shaft.grow(0.3).has_point(Vector2(at.x, at.z))):
		var x := clampf(at.x, shaft.position.x + 0.5, shaft.end.x - 0.5)
		return Vector3(x, 0.0, shaft.end.y + RIM_GAP)
	var here := Vector3(at.x, 0.0, at.z)
	if d._arena.nav == null:
		return here
	var over_hole := d._arena.drop_at(here) or EnvTargets.hatch_at(d._arena, here)
	if over_hole or not d._arena.nav.is_walkable_line(here, here):
		var open := d._arena.nav.nearest_open(Vector2(at.x, at.z))
		return d._rooms_part.off_machines(Vector3(open.x, 0.0, open.y))
	# Rules §8с.12: an elite's container, a module, never on a belt or a press.
	return d._rooms_part.off_machines(here)


func _on_picked(pickup: ModulePickup) -> void:
	if d.state != RunDirector.State.FIGHT and d.state != RunDirector.State.CLEARED:
		return
	if not is_instance_valid(pickup) or not d._pickups.has(pickup):
		return
	if d.run.tier != null:
		# Rules §8а.11: put in at once, in a cleared room only (in a fight the
		# screen's pause would be a free breather); till then it lies and glows.
		if d.state != RunDirector.State.CLEARED:
			Events.caption_requested.emit(Strings.of(RunDirector.CAPTION_AFTER_FIGHT), RunDirector.CAPTION_KIND)
			return
		d._offered = pickup
		d.run.carried = [pickup.module_id] as Array[StringName]
		Events.module_picked.emit(pickup.module_id)
		_offer_install(RunDirector.State.CLEARED)
		return
	if d.run.install_used:
		# The install of this level is spent: the module is scrap at once.
		d.run.scrap += 1
		Events.caption_requested.emit(Strings.of(CAPTION_LIMIT) % pickup.title(), RunDirector.CAPTION_KIND)
		_remove_pickup(pickup)
		Events.module_resolved.emit(pickup.module_id, ACTION_LIMIT, -1)
		return
	d._offered = pickup
	d._state_before_install = d.state
	d._set_state(RunDirector.State.INSTALL)
	d.get_tree().paused = true
	d.install_offered.emit(pickup.module_id)


func _resolve_offered(action: StringName, chamber: int) -> void:
	var pickup := d._offered
	_remove_pickup(pickup)
	_end_install()
	Events.module_resolved.emit(pickup.module_id, action, chamber)


func _end_install() -> void:
	d._offered = null
	if d._state_before_install == RunDirector.State.BASEMENT:
		# The module bought in the basement is answered: back in it (§8з.3).
		d.get_tree().paused = false
		d._set_state(RunDirector.State.BASEMENT)
		d._talks_part._refresh_offers()
		return
	if d._state_before_install == RunDirector.State.PREPARE:
		# The module bought before the climb is answered: the screen again with a
		# purchase left (§8в.16в), else the climb begins.
		_after_purchase()
		return
	d.get_tree().paused = false
	d._set_state(d._state_before_install)


func _remove_pickup(pickup: ModulePickup) -> void:
	d._pickups.erase(pickup)
	if is_instance_valid(pickup):
		pickup.queue_free()


## The player leaves the room: what lies there is gone, and not as scrap. Task 51
## (rules §8ч.1; the soak's stop on the stairs): a note not picked up too - on the
## run's arena, taken away by nothing, it lay on in every room after its own (on
## the stairs within E's reach of their way up).
func _drop_pickups() -> void:
	for pickup in get_pickups():
		Events.module_resolved.emit(pickup.module_id, ACTION_LEAVE, -1)
		pickup.queue_free()
	d._pickups.clear()
	if d._arena != null and d.is_inside_tree():
		for note in d.get_tree().get_nodes_in_group(NotePickup.GROUP):
			if d._arena.is_ancestor_of(note):
				note.queue_free()

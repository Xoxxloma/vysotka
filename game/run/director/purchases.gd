## Modules and purchases: before the climb (§8а.14а), the lasting purchases (§8л), an elite's module and its install.
## A service of the run (docs/engineering.md §14 П1, П6): its state its own; it sees its port (PurchasesPort), names
## no director and no neighbour, tells by its own signals; the director reaches it by its inputs.
## No class_name: preload("res://run/director/purchases.gd").
extends Node

## The director's signals of the same names (it passes them on): what was bought before the climb (`bought`: the
## director's climb_bought), the purchases laid at the shelter's door (§8л.1, 9) and «Фора»'s upgrades, «Переброс»'s
## cards, «Перемена»'s swap (§8л.13), «Перестановка»'s chambers and the hammer after it (§8м.3); a choice offered (П11:
## the director's offer_due - the screen before the climb, a module's install, «Перемена»'s list, the rest's choice of
## two, «Перестановка»'s circle, the chamber of the module bought before the climb, §8б.17).
signal offer_due(offer: Offer)
signal bought(what: StringName, price: int, scrap_before: int)
signal meta_laid(laid: MetaExit)
signal head_start_given(ids: Array[StringName])
signal upgrades_rerolled(offered: Array[StringName], drawn: Array[StringName], left: int)
signal upgrade_offered(ids: Array[StringName])
signal upgrade_swapped(id: StringName, where: String, level: int, left: int)
signal chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName)
signal hammer_settled(left: int, now: int)
## A module's install offered (offer_due), for the record: the director's of the same name.
signal module_choice_offered(module_ids: Array[StringName])
## Rules §8ы.5: the run out of the shelter, a run on now (the director keeps its mark).
signal left_shelter

const PurchasesPort := preload("res://run/director/purchases_port.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const CLIMB_OFFER := preload("res://run/director/climb_offer.gd")
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")
## The two things before the climb (rules §8а.14а), by the knob of their price.
const CLIMB_MODULE := CLIMB_OFFER.MODULE
const CLIMB_HP := CLIMB_OFFER.HP
const CLIMB_THINGS: Dictionary[StringName, StringName] = {&"meta/module_price": CLIMB_MODULE, &"meta/hp_price": CLIMB_HP}
## Rules §8а.11: E on a module before the room is cleared.
const CAPTION_AFTER_FIGHT := &"RUN_CAPTION_AFTER_FIGHT"
## The pickup's scene by path, loaded at run time, as the roles' (Roles): they lead back here (creep.tscn ->
## enemy.gd -> strike.gd -> drum_controller.gd -> tier_plan.gd; module_pickup.gd -> module_db.gd -> styles.gd), and a
## preload on such a cycle is an empty scene if the enemy's loads first.
const PICKUP_PATH := "res://pickups/module_pickup.tscn"

## Rules §8л: «Фора»'s draws, «Переброс»'s, «Перемена»'s (+ the room).
const STREAM_HEAD_START := 40
const STREAM_REROLL := 50
const STREAM_SWAP := 60
## The debug start (run/start_draws, run/start_augments): its cards', its modules'.
const STREAM_START_DRAWS := 7000
const STREAM_START_AUGMENTS := 7100
const CAPTION_HEAD_START := &"RUN_CAPTION_HEAD_START"
const ACTION_INSTALL := &"install"
const ACTION_SCRAP := &"scrap"
const ACTION_LEAVE := &"leave"
## A module of an enemy that fell down the shaft lies this far in front of its edge.
const RIM_GAP := 0.9
## §8яс.24: «средняя прокачка» of a run of one style; §8яс.24а «15 забегов» of a
## general one (no class_name).
const META_PRESETS := preload("res://run/meta_presets.gd")
## «Перемена» - a rest's action N times a run (its count, the level after).
const REST_SWAPS := preload("res://run/rest_swaps.gd")
const WHERE_REST := "rest"
const WHERE_MOONSHINER := "moonshiner"

var port: PurchasesPort
## Modules lying in the room.
var pickups: Array[ModulePickup] = []
## The module the install screen is about; null outside State.INSTALL.
var _offered: ModulePickup
var state_before_install: PurchasesPort.LIVE.State = PurchasesPort.LIVE.State.FIGHT
## П11: the offer of the carried module's circle a screen shows now (§8б.17), null none.
var _chamber_offer: Offer
## What this run bought before the climb (rules §8в.16в: `meta/purchases` of the two).
var climb_bought: Array[StringName] = []
## §8л: the shelter's pools fixed at its door (§8л.10, 12), «Фора»'s upgrades, the rerolls and the
## swaps spent this run.
var run_pool: Array[StringName] = []
var run_perks: Array[StringName] = []
var _meta_laid: bool = false
var head_start: Array[StringName] = []
var rerolls_used: int = 0
var _swaps_used: int = 0
## The module's pickup, by path (PICKUP_PATH: a preload closed a load cycle).
var _pickup_scene: PackedScene = load(PICKUP_PATH) as PackedScene
## The moonshiner's swap open in this room of this tier ("" none); the
## level the card a swap draws comes at (0: no swap's choice open) and its cards.
var _moonshine_room := ""
var _swap_level := 0
var _swap_offer: Array[StringName] = []
## The run's swaps in all, counted once a run (the notebook's file not read each frame
## the rest's hint asks): the run's instance id it is for.
var _swaps_run := 0
var _swaps_all := 0
## Rules §8а.10: the draw of the modules elites drop, sown anew as each room starts (reseed_loot).
var _loot_rng: RandomNumberGenerator
## §8ш.3: the off-shift's reorder open in his room (free, till its screen shuts).
var _reorder_free: bool = false
## The screen before the climb's offer and a module's install offer while they are open (null none): the run closes
## them as their turn ends, whoever answered.
var _climb_offer: CLIMB_OFFER
var _install_offer: INSTALL_OFFER


func _init(p_port: PurchasesPort) -> void:
	port = p_port
	name = "PurchasesPart"


## A new run: nothing bought, no pool fixed, no «Фора», no reroll or swap spent (lay_meta lays them).
func new_run() -> void:
	_meta_laid = false
	run_pool.clear()
	run_perks.clear()
	head_start.clear()
	rerolls_used = 0
	_swaps_used = 0
	climb_bought.clear()


## A room starts: the modules elites drop drawn from the run's loot stream afresh.
func reseed_loot() -> void:
	_loot_rng = port.live.run.rng(RunState.STREAM_LOOT)


## §8ш.3: the off-shift's deal - the reorder open in his room, free, its circle offered at once (reorder_open,
## _offer_reorder; `on`); his room left - the free reorder gone with it (not `on`).
func set_free_reorder(on: bool) -> void:
	_reorder_free = on
	if on:
		_offer_reorder()


## The screen before the climb (again, after a purchase that left one, §8в.16в): its offer, the screen buys by it
## (_buy_climb). Taken by nobody it passes by and the run waits before the climb (skip_shop answers it).
func offer_climb() -> void:
	port.to_state(PurchasesPort.LIVE.State.PREPARE)
	get_tree().paused = true
	_close_climb()
	_climb_offer = CLIMB_OFFER.new(MetaStore.scrap(), port.price(&"meta/module_price"), port.price(&"meta/hp_price"),
		climb_bought.duplicate(), roundi(TierRewards.tuned(&"meta/hp_bonus")),
		maxi(roundi(TierRewards.tuned(&"meta/purchases")), 1), _buy_climb)
	_send(_climb_offer)


## The screen before the climb's purchase of `id` (CLIMB_OFFER: a thing, or the climb begun): true when done.
func _buy_climb(id: StringName) -> bool:
	match id:
		CLIMB_MODULE:
			return buy_module()
		CLIMB_HP:
			return buy_hp()
		CLIMB_OFFER.START:
			return skip_shop()
	return false


## The screen before the climb's turn over (a purchase answered, the climb begun): its offer closed.
func _close_climb() -> void:
	var offer := _climb_offer
	_climb_offer = null
	if offer != null:
		offer.close()


## `offer` sent up; taken by nobody, it passes by now.
func _send(offer: Offer) -> void:
	offer_due.emit(offer)
	offer.after_sent()


## The shelter's door (§8л.1, 9): the purchases laid on the knobs, the run's
## pools fixed (the active augmentations, §8л.10; the teacher's perks of tasks
## done before, §8л.12), the tasks the run counts, the hero's health the new most
## in full, the record, and «Фора» drawn - once a run. A run without the shelter
## calls it before its first room.
func lay_meta() -> void:
	if port.live.run == null:
		return
	# §8яс.17: the run's one style, as chosen now («Стиль забега»).
	port.live.run.style_only = Styles.chosen()
	# §8яс.24: its purchases «средняя прокачка», the teacher's perks all open;
	# §8яс.24а: a general run with meta/start_preset 15 - «15 забегов».
	var preset := META_PRESETS.preset_for(port.live.run)
	MetaStore.lay_preset(port.live.run if not preset.is_empty() else null, preset)
	MetaPerks.apply()
	run_pool = MetaPerks.augment_pool()
	run_perks = TeacherTasks.perks_open() if not MetaStore.preset_on() else _all_perks()
	if port.teacher() != null:
		port.teacher().begin_run()
	var health := port.player_health()
	if health != null and not health.is_dead():
		health.heal(health.max_hp)
	# Rules §8м.2: «Броня» full as he leaves the shelter.
	port.refill_armor()
	var first := not _meta_laid
	_meta_laid = true
	# The run counted, its stage of the cards' levels fixed (CardLevels).
	if first:
		Upgrades.LEVELS.begin_run(port.live.run, META_PRESETS.stages_for(port.live.run))
		# «Вторая попытка»'s extra lives for the run (player_revive.gd).
		if port.hero() is Player:
			(port.hero() as Player).revive.give(MetaPerks.lives(), MetaPerks.revive_share_now)
	# §8ы.5: the run's mark - out of the shelter, a run on now.
	left_shelter.emit()
	if first:
		_give_debug_start()
	if not MetaPerks.is_on():
		return
	var laid := MetaExit.new()
	laid.steps = MetaPerks.bought_now()
	laid.tasks_done = MetaStore.tasks_done()
	if port.teacher() != null:
		laid.tasks_counted = port.teacher().counted()
	laid.augment_pool = run_pool.duplicate()
	laid.teacher_perks = run_perks.duplicate()
	laid.acting = MetaPerks.acts()
	laid.unlock_stage = Upgrades.LEVELS.stage()
	laid.runs = MetaStore.count(Upgrades.LEVELS.RUNS)
	meta_laid.emit(laid)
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
## A level up of a held one (new at 1), never past its cap.
func grant_upgrade(id: StringName) -> void:
	if port.live.run == null:
		return
	port.live.run.upgrades[id] = Upgrades.LEVELS.offer_level(id, int(port.live.run.upgrades.get(id, 0)))
	Upgrades.apply(port.live.run.upgrades)
	# §8яд: the serum's gain is to player/max_hp alone (the hero heals by the gain).
	if is_instance_valid(port.drum()):
		# «Перепрошивка»; §8яц.4 the first psych card with no source; its caption.
		port.caption_overclocked(Upgrades.PSYCH_CARDS.on_drum(port.live.run, id, port.drum().drum))
	if port.teacher() != null:
		port.teacher().on_upgrade_taken(id)


## «Фора» (§8л): the run begins with one random upgrade of those a choice could
## give (two at the second step), each drawn after the one before is taken.
func _give_head_start() -> void:
	var count := MetaPerks.steps_acting(&"head_start")
	if count <= 0 or not port.rewards_on():
		return
	for index in count:
		var ids := Upgrades.draw(port.live.run.upgrades, port.live.run.rng(STREAM_HEAD_START + index), run_perks, Styles.held_back(port.live.run, true))
		if ids.is_empty():
			break
		grant_upgrade(ids[0])
		head_start.append(ids[0])
	if not head_start.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(head_start.map(func(id: StringName) -> String: return "«%s»" % Upgrades.title_of(id))), Events.CAPTION_INFO)
		head_start_given.emit(head_start.duplicate())


## The debug start (F1, tuning.cfg; 0 none): a run on run/start_tier 3 as if
## tiers 1-2 were behind it - run/start_draws cards drawn as «Фора» draws them (their
## levels by the run's stage, CardLevels), run/start_augments augmentations of the
## run's pool as an elite's container draws them (no held one's level up), each into
## an empty chamber of the drum while there is one. A caption names what was given.
func _give_debug_start() -> void:
	if not port.rewards_on():
		return
	var given: Array[String] = []
	for index in maxi(roundi(Tiers.tuned(&"run/start_draws")), 0):
		var ids := Upgrades.draw(port.live.run.upgrades, port.live.run.rng(STREAM_START_DRAWS + index), run_perks, Styles.held_back(port.live.run, true))
		if ids.is_empty():
			break
		grant_upgrade(ids[0])
		given.append("«%s»" % Upgrades.title_of(ids[0]))
	if port.has_drum():
		for index in maxi(roundi(Tiers.tuned(&"run/start_augments")), 0):
			var id := _debug_augment(port.live.run.rng(STREAM_START_AUGMENTS + index))
			if id == ModuleDb.NONE:
				break
			var def := ModuleDb.get_def(id)
			given.append("«%s»" % (def.title if def != null else String(id)))
	if not given.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(given), Events.CAPTION_INFO)


## One augmentation of the debug start into the first empty chamber that takes it
## (a card of a container's three, drawn as the elite's is); NONE when none is left.
func _debug_augment(rng: RandomNumberGenerator) -> StringName:
	var controller := port.drum()
	var drum := controller.drum
	var ids := Augments.draw_offer(drum, rng, 3, run_pool, Styles.leading(port.live.run), 1, 0.0, [] as Array[StringName], Styles.modules_only(port.live.run), false)
	if ids.is_empty():
		return ModuleDb.NONE
	var id: StringName = ids[rng.randi_range(0, ids.size() - 1)]
	for chamber in drum.chamber_count():
		if drum.is_empty_chamber(chamber) and controller.can_install(chamber, id):
			controller.install(chamber, id)
			Styles.take(port.live.run, id)
			return id
	return ModuleDb.NONE


## «Перебросить» on the choice of an upgrade open now: three new cards, not
## those on it (fewer when fewer are left; false - nothing changes - without a
## reroll left, outside the choice or with nothing else to draw). The new cards
## come by upgrade_offered, as the first ones did.
func reroll_upgrades() -> bool:
	var before := port.offered_upgrades()
	if port.live.state != PurchasesPort.LIVE.State.CHOOSE or before.is_empty() or port.rerolls_left() <= 0:
		return false
	var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(STREAM_REROLL + rerolls_used), run_perks, before)
	if ids.is_empty():
		return false
	rerolls_used += 1
	port.offer_upgrades(ids)
	port.roll_levels(ids)
	upgrades_rerolled.emit(before, ids.duplicate(), port.rerolls_left())
	upgrade_offered.emit(ids.duplicate())
	return true


## «Перемена» (§8л.13; no card - a rest's action): in a rest room, a swap
## of the run's left (swaps_left), or by the moonshiner his own once (open_moonshine_swap)
## - an upgrade the run has taken can be given up for a choice of three.
func swap_open() -> bool:
	if port.live.run == null or port.plan() == null or port.live.state != PurchasesPort.LIVE.State.CLEARED or swap_choices().is_empty():
		return false
	return _moonshine_open() or (port.is_rest_room() and swaps_left() > 0)


## The rest's swaps the run has left (REST_SWAPS.per_run less those spent).
func swaps_left() -> int:
	if port.live.run == null:
		return 0
	if _swaps_run != port.live.run.get_instance_id():
		_swaps_run = port.live.run.get_instance_id()
		_swaps_all = REST_SWAPS.per_run(port.live.run.upgrades)
	return maxi(_swaps_all - _swaps_used, 0)


## The moonshiner, the hero's health full, swaps one instead of his
## drink - open in this room till it is spent or left; its list offered after the deal's frame (deferred: the deal's
## screen shuts first).
func open_moonshine_swap() -> void:
	_moonshine_room = _room_mark()
	_offer_swap.call_deferred()


## «Перемена»'s list offered while swap_open(): the upgrades taken, a card each; the one chosen is given up
## (swap_upgrade). Taken by nobody it passes by, nothing given up. True - a screen took it.
func _offer_swap() -> bool:
	if not swap_open():
		return false
	var cards: Array[Dictionary] = []
	for id in swap_choices():
		var card := Upgrades.card(port.live.run, id).duplicate()
		var count: int = port.live.run.upgrades.get(id, 1)
		card["count"] = count
		cards.append(card)
	if cards.is_empty():
		return false
	var offer := SWAP_OFFER.new(cards)
	offer_due.emit(offer)
	if not offer.taken():
		offer.after_sent()
		return false
	offer.chosen.connect(swap_upgrade)
	return true


## What a rest room has open now (§8л.13, §8м.3): REST_OFFER.SWAP («Перемена»), REST_OFFER.REORDER («Перестановка»),
## both, or none.
func rest_open() -> Array[StringName]:
	var out: Array[StringName] = []
	if swap_open():
		out.append(REST_OFFER.SWAP)
	if reorder_open():
		out.append(REST_OFFER.REORDER)
	return out


## E in a rest room (§8л.13, §8м.3): «Перемена»'s list, the drum's circle, or with both the choice of the two. True -
## a screen took it; false - none open, or taken by nobody.
func ask_rest() -> bool:
	var open := rest_open()
	if open.size() > 1:
		var offer := REST_OFFER.new()
		offer_due.emit(offer)
		if not offer.taken():
			offer.after_sent()
			return false
		offer.chosen.connect(_on_rest_chosen)
		return true
	if open.has(REST_OFFER.SWAP):
		return _offer_swap()
	if open.has(REST_OFFER.REORDER):
		return _offer_reorder()
	return false


## The rest's choice of two answered: the one chosen offered at once.
func _on_rest_chosen(id: StringName) -> void:
	if id == REST_OFFER.SWAP:
		_offer_swap()
	elif id == REST_OFFER.REORDER:
		_offer_reorder()


func _moonshine_open() -> bool:
	return _moonshine_room != "" and _moonshine_room == _room_mark()


func _room_mark() -> String:
	return "%d:%d" % [port.live.run.level, port.live.run.room] if port.live.run != null else ""


## What «Перемена» may give up: the upgrades taken (not the old perk itself).
func swap_choices() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.live.run == null:
		return out
	for id: StringName in port.live.run.upgrades:
		if int(port.live.run.upgrades[id]) > 0 and id != REST_SWAPS.OLD_PERK:
			out.append(id)
	return out


## Gives up `id` whole (swap_open, swap_choices; all its level) and opens
## the choice of three in its place (upgrade_offered; take_upgrade answers it), the
## one given up not on it; the card taken comes a level under it (REST_SWAPS.level_after).
## The moonshiner's open - his spent, else one of the run's. False - nothing changes -
## when it cannot be done now.
func swap_upgrade(id: StringName) -> bool:
	if not swap_open() or not swap_choices().has(id):
		return false
	var given_level := int(port.live.run.upgrades.get(id, 0))
	port.live.run.upgrades.erase(id)
	Upgrades.apply(port.live.run.upgrades)
	var where := WHERE_MOONSHINER if _moonshine_open() else WHERE_REST
	if where == WHERE_MOONSHINER:
		_moonshine_room = ""
	else:
		_swaps_used += 1
	var given: Array[StringName] = [id]
	var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(STREAM_SWAP + port.live.run.room), run_perks, given)
	upgrade_swapped.emit(id, where, given_level, swaps_left())
	if ids.is_empty():
		return true
	_swap_level = REST_SWAPS.level_after(given_level)
	_swap_offer = ids.duplicate()
	# The swap's cards at the swap's level (no risk's step: a rest, the stairs, the moonshiner).
	var levels := {}
	for each in ids:
		var held := int(port.live.run.upgrades.get(each, 0))
		levels[each] = maxi(Upgrades.LEVELS.offer_level(each, held), mini(_swap_level, Upgrades.LEVELS.cap(each)))
	Upgrades.offer_levels(port.live.run, levels)
	port.open_upgrade_choice(ids)
	return true


## The card a swap's choice gave (the director's upgrade_taken) - up to the swap's level (its level, never past
## its cap, never under what it holds).
func on_upgrade_taken(id: StringName, offered: Array[StringName]) -> void:
	if _swap_level <= 0 or offered != _swap_offer:
		_swap_level = 0
		return
	var want := mini(_swap_level, Upgrades.LEVELS.cap(id))
	_swap_level = 0
	_swap_offer.clear()
	if int(port.live.run.upgrades.get(id, 0)) < want:
		port.live.run.upgrades[id] = want
		Upgrades.apply(port.live.run.upgrades)


## «Перестановка» (§8м.3): in a rest room (and the one before
## the boss), the room open, with the purchase acting - the drum's chambers may
## trade places, as many times as the player likes.
func reorder_open() -> bool:
	if port.live.run == null or port.plan() == null or port.live.state != PurchasesPort.LIVE.State.CLEARED or port.drum() == null:
		return false
	# §8ш.3: the off-shift's, free in his room, the perk or not.
	if not _reorder_free and (not port.is_rest_room() or MetaPerks.steps_acting(&"reorder") <= 0):
		return false
	if not port.drum().is_enabled():
		return false
	var movable := 0
	for chamber in port.drum().drum.chamber_count():
		if port.drum().drum.can_reorder(chamber):
			movable += 1
	return movable >= 2


## «Перестановка»'s circle offered (§8м.3: the rest's E; §8ш.3: the off-shift's deal) while reorder_open(): its screen
## trades the chambers by it (_trade_chambers) and its shutting settles the hammer (_settle_hammer). Taken by nobody
## (no interface) it passes by and nothing settles: the reorder stays open in the room as it was. True - a screen
## took it.
func _offer_reorder() -> bool:
	if not reorder_open():
		return false
	var offer := REORDER_OFFER.new(port.drum().drum, _trade_chambers)
	offer_due.emit(offer)
	if not offer.taken():
		offer.after_sent()
		return false
	offer.closed.connect(_settle_hammer)
	return true


## §8м.3: chambers `a` and `b` (0-based) trade what they hold; the record has it
## (chambers_reordered). False - nothing changes - when it cannot be done now.
func _trade_chambers(a: int, b: int) -> bool:
	if not reorder_open():
		return false
	var held_a := port.drum().drum.module_at(a)
	var held_b := port.drum().drum.module_at(b)
	if not port.drum().swap_chambers(a, b):
		return false
	chambers_reordered.emit(a, b, held_a, held_b)
	return true


## §8м.3: the reorder's screen shut - the free reorder spent, the hammer off an empty chamber onto the next loaded
## one, free (DrumController.settle_hammer; hammer_settled).
func _settle_hammer() -> void:
	_reorder_free = false
	if port.drum() == null:
		return
	var left := port.drum().settle_hammer()
	if left >= 0:
		hammer_settled.emit(left, port.drum().drum.hammer)


## Buys the starting module (meta/module_price of the meta file's scrap): one of
## the pool of §8а.10, put in as in §8а.11 once the first room is there. False
## outside the screen and when the scrap is short.
func buy_module() -> bool:
	if not can_buy(&"meta/module_price") or not port.has_drum():
		_denied(&"meta/module_price")
		return false
	var price := port.price(&"meta/module_price")
	var before := MetaStore.scrap()
	# Rules §8б.17: an active augmentation of the pool of §8б.8, but the wave (the
	# drum starts with it).
	var exclude: Array[StringName] = []
	if port.rewards_on():
		exclude.append(&"wave")
	var id := tier_module(port.live.run.rng(RunState.STREAM_TIER + 3), exclude)
	if id == ModuleDb.NONE:
		return false
	_close_climb()
	MetaStore.add_scrap(-price)
	climb_bought.append(CLIMB_MODULE)
	bought.emit(CLIMB_MODULE, price, before)
	# Its install screen before the first room: once it is answered, the screen
	# again with a purchase left (§8в.16в), else the first room.
	port.live.run.carried = [id] as Array[StringName]
	offer_install(PurchasesPort.LIVE.State.BASEMENT if port.live.state == PurchasesPort.LIVE.State.BASEMENT else PurchasesPort.LIVE.State.PREPARE)
	return true


## Buys +meta/hp_bonus health for this run (meta/hp_price of the meta file's scrap).
func buy_hp() -> bool:
	if not can_buy(&"meta/hp_price"):
		_denied(&"meta/hp_price")
		return false
	var price := port.price(&"meta/hp_price")
	var before := MetaStore.scrap()
	MetaStore.add_scrap(-price)
	port.live.run.max_hp += TierRewards.tuned(&"meta/hp_bonus")
	port.apply_reward_modifiers()
	climb_bought.append(CLIMB_HP)
	bought.emit(CLIMB_HP, price, before)
	_after_purchase()
	return true


## «Начать»: the climb begins (with nothing bought, climb_bought(none)).
func skip_shop() -> bool:
	if port.live.state != PurchasesPort.LIVE.State.PREPARE:
		return false
	if climb_bought.is_empty():
		bought.emit(&"none", 0, MetaStore.scrap())
	_after_shop()
	return true


## The «denied» sound of a purchase refused for the scrap short.
func _denied(key: StringName) -> void:
	if MetaStore.scrap() < port.price(key):
		Events.sfx.emit(&"shop_denied", Vector3.INF)


## True on the screen before the climb (or in the basement, §8з.3) with the scrap
## for the price of `key`, a purchase left and that thing not bought yet.
func can_buy(key: StringName) -> bool:
	return (port.live.state == PurchasesPort.LIVE.State.PREPARE or port.live.state == PurchasesPort.LIVE.State.BASEMENT) and _buyable(key)


## A purchase left, the thing of `key` not bought yet, the scrap for it.
func _buyable(key: StringName) -> bool:
	return port.climb_purchases_left() > 0 and not climb_bought.has(CLIMB_THINGS[key]) and MetaStore.scrap() >= port.price(key)


## After a purchase: the screen again while another can be bought, else the
## climb; in the basement its places say what is left (§8з.3), the door is open.
func _after_purchase() -> void:
	if port.in_basement():
		port.refresh_offers()
		return
	if _buyable(&"meta/module_price") and port.has_drum() or _buyable(&"meta/hp_price"):
		offer_climb()
		return
	_after_shop()


func _after_shop() -> void:
	_close_climb()
	get_tree().paused = false
	port.enter_room(true)


## Modules lying in the room, in the order they fell.
func get_pickups() -> Array[ModulePickup]:
	var out: Array[ModulePickup] = []
	for pickup in pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The module the screen of §8а.11 is about (a picked module, or the one bought before the
## climb); empty outside State.INSTALL.
func offered_module() -> StringName:
	if port.live.state != PurchasesPort.LIVE.State.INSTALL or port.live.run == null or port.live.run.carried.is_empty():
		return &""
	return port.live.run.carried[0]


## Puts the module on offer into `chamber` (0..5): install_carried of the first carried one
## (the gate's bot answers so). False outside State.INSTALL.
func install(chamber: int) -> bool:
	if port.live.state != PurchasesPort.LIVE.State.INSTALL or port.drum() == null:
		return false
	return not port.live.run.carried.is_empty() and install_carried(port.live.run.carried[0], chamber)


## The module on offer is scrap (scrap_carried).
func scrap() -> bool:
	if port.live.state != PurchasesPort.LIVE.State.INSTALL:
		return false
	return scrap_carried()


## The modules carried now (rules §8а.11), in the order they were picked up.
func carried_modules() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.live.run != null:
		out.append_array(port.live.run.carried)
	return out


## The module of a dead elite of the tier (rules §8а.10, §8б.17: the active pool, ModuleDb.augment_actives; §8яо:
## «Манекен» too) - one that neither the drum, nor the floor of this room, nor the hero's hands have, nor `exclude`;
## NONE when none is left.
func tier_module(rng: RandomNumberGenerator, exclude: Array[StringName] = []) -> StringName:
	var taken: Array[StringName] = exclude.duplicate()
	if port.drum() != null:
		taken.append_array(port.drum().drum.module_ids())
	for lying in get_pickups():
		taken.append(lying.module_id)
	taken.append_array(port.live.run.carried)
	var free: Array[StringName] = []
	for id in ModuleDb.augment_actives():
		if not taken.has(id):
			free.append(id)
	return free[rng.randi_range(0, free.size() - 1)] if not free.is_empty() else ModuleDb.NONE


## Puts the module on offer into `chamber` (rules §8а.11: any, in place of what
## is there; never overclocked, §8яу.5). False (nothing changes) outside the screen,
## for another module and a chamber the drum does not take it in.
func install_carried(module_id: StringName, chamber: int) -> bool:
	if port.start_pick_open():
		return port.take_start_pick(module_id)
	if port.live.state != PurchasesPort.LIVE.State.INSTALL or port.drum() == null or not port.live.run.carried.has(module_id):
		return false
	if not port.drum().can_install(chamber, module_id):
		return false
	port.drum().install(chamber, module_id)
	# Out of the hands before anyone hears of it: the corner reads them on the event.
	port.live.run.carried.erase(module_id)
	Events.module_resolved.emit(module_id, ACTION_INSTALL, chamber)
	_scrap_carried_rest()
	return true


## Puts the module on offer in nowhere: scrap, +reward/module_scrap.
func scrap_carried() -> bool:
	if port.start_pick_open():
		return port.take_start_pick(&"")
	if port.live.state != PurchasesPort.LIVE.State.INSTALL or port.live.run.carried.is_empty():
		return false
	_scrap_carried_rest()
	return true


func _scrap_carried_rest() -> void:
	# Out of the hands first (else the corner keeps them), then scrap, one by one.
	var rest := port.live.run.carried.duplicate()
	port.live.run.carried.clear()
	for id in rest:
		add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
		Events.module_resolved.emit(id, ACTION_SCRAP, -1)
	Events.drum_changed.emit()
	# The module that lay on the floor is gone with the screen.
	if is_instance_valid(_offered):
		_remove_pickup(_offered)
	_end_install()


## The screen of §8а.11 for run.carried (one module): the game stands still; its offer, the screen answers by it
## (install_carried, scrap_carried). Taken by nobody it passes by and the run waits in INSTALL (install, scrap answer).
## `back_to`: the state the room goes on in after it.
func offer_install(back_to: PurchasesPort.LIVE.State) -> void:
	if port.live.run.carried.is_empty() or not port.has_drum():
		port.live.run.carried.clear()
		if back_to == PurchasesPort.LIVE.State.PREPARE or back_to == PurchasesPort.LIVE.State.BASEMENT:
			_after_purchase()
		return
	state_before_install = back_to
	port.to_state(PurchasesPort.LIVE.State.INSTALL)
	get_tree().paused = true
	if port.rewards_on():
		# §8б.17: as an augmentation, into a chamber pointed at on the circle.
		_offer_chamber(port.live.run.carried[0])
		return
	_install_offer = INSTALL_OFFER.new(port.live.run.carried.duplicate(), port.drum().drum, install_carried, scrap_carried)
	_install_offer.house_guard = port.house_guard()
	module_choice_offered.emit(_install_offer.modules.duplicate())
	_send(_install_offer)


## Rules §8б.17: the circle for the carried module `id` - the chambers the drum takes it into, no way back (П11). Its
## screen's chamber installs it (install_carried; turned down - the circle again); taken by nobody (no interface) it
## passes by and the install stays open, answered by the calls (install, scrap).
func _offer_chamber(id: StringName) -> void:
	var allowed: Array[int] = []
	for chamber in port.drum().drum.chamber_count():
		if port.drum().can_install(chamber, id):
			allowed.append(chamber)
	var offer := CHAMBER_OFFER.new(id, port.drum().drum, allowed, false, roundi(TierRewards.tuned(&"reward/module_scrap")))
	if not port.live.state_changed.is_connected(_on_state_changed):
		port.live.state_changed.connect(_on_state_changed)
	offer_due.emit(offer)
	if not offer.taken():
		offer.after_sent()
		return
	_chamber_offer = offer
	offer.put.connect(_on_chamber_put.bind(id))


## The circle's chamber (its offer answered now; withdrawn or another's - not heard).
func _on_chamber_put(chamber: int, id: StringName) -> void:
	if _chamber_offer == null or not _chamber_offer.answered():
		return
	_chamber_offer = null
	if not install_carried(id, chamber):
		_offer_chamber(id)


## The install over by a call or its state left (neither CHOOSE nor INSTALL): the circle's offer withdrawn - closed,
## its answer not heard.
func _on_state_changed(state: PurchasesPort.LIVE.State) -> void:
	if _chamber_offer != null and state != PurchasesPort.LIVE.State.CHOOSE and state != PurchasesPort.LIVE.State.INSTALL:
		var offer := _chamber_offer
		_chamber_offer = null
		offer.close()


## Scrap for the run and between the launches of the game (rules §8а.14).
## §8яс.11 («Старьёвщик»: all the scrap of a room, the picked up too):
## `reward/scavenger` of it more, its fractions carried on to whole ones.
func add_scrap(amount: int) -> void:
	if amount <= 0:
		return
	var more := float(amount) * maxf(TierRewards.tuned(&"reward/scavenger"), 0.0) + port.live.run.scavenger_carry
	var whole := floori(more + 0.000001)
	port.live.run.scavenger_carry = maxf(more - float(whole), 0.0)
	amount += whole
	port.live.run.scrap += amount
	MetaStore.add_scrap(amount)


## A dead elite drops a module with the chance `loot/module_chance`: one of its
## role's that neither the drum nor the floor of this room has.
func roll_loot(enemy: Node3D, hit: HitInfo) -> void:
	if not port.has_drum() or not is_instance_valid(enemy):
		return
	var elite: Variant = enemy.get(&"is_elite")
	if elite is not bool or not elite:
		return
	var id := ModuleDb.NONE
	if port.plan() != null:
		# Rules §8а.10: every elite of the tier drops a module.
		id = tier_module(_loot_rng)
	else:
		if _loot_rng.randf() >= port.tuned(&"loot/module_chance"):
			return
		var taken: Array[StringName] = []
		taken.append_array(port.drum().drum.module_ids())
		for lying in get_pickups():
			taken.append(lying.module_id)
		var role: Variant = enemy.get(&"role")
		id = ModuleDb.loot_for(role if role is StringName else Roles.CREEP, taken, _loot_rng)
	if id == ModuleDb.NONE:
		return
	var pickup: ModulePickup = _pickup_scene.instantiate()
	pickup.module_id = id
	pickup.position = port.arena().to_local(drop_point(enemy.global_position, hit))
	port.arena().add_child(pickup)
	pickup.picked.connect(on_picked)
	pickups.append(pickup)
	Events.module_dropped.emit(pickup.module_id)


## Where the module (§8а) or the augmentation's container (§8б.7) of an enemy
## that died at `at` lies: there; in front of the edge of the shaft when it went
## down the shaft; and (§8б.7) over a pit, the gallery's edge or a
## chute hatch, or anywhere no foot reaches, at the nearest walkable point by
## the rim - a reward over a hole could be taken by nobody.
func drop_point(at: Vector3, hit: HitInfo) -> Vector3:
	var arena := port.arena()
	var shaft := arena.get_shaft()
	var fell := hit != null and hit.tag == HitInfo.TAG_SHAFT
	if shaft.has_area() and (fell or shaft.grow(0.3).has_point(Vector2(at.x, at.z))):
		var x := clampf(at.x, shaft.position.x + 0.5, shaft.end.x - 0.5)
		return Vector3(x, 0.0, shaft.end.y + RIM_GAP)
	var here := Vector3(at.x, 0.0, at.z)
	if arena.nav == null:
		return here
	var over_hole := arena.drop_at(here) or EnvTargets.hatch_at(arena, here)
	if over_hole or not arena.nav.is_walkable_line(here, here):
		var open := arena.nav.nearest_open(Vector2(at.x, at.z))
		return port.off_machines(Vector3(open.x, 0.0, open.y))
	# Rules §8с.12: an elite's container, a module, never on a belt or a press.
	return port.off_machines(here)


func on_picked(pickup: ModulePickup) -> void:
	if port.live.state != PurchasesPort.LIVE.State.FIGHT and port.live.state != PurchasesPort.LIVE.State.CLEARED:
		return
	if not is_instance_valid(pickup) or not pickups.has(pickup):
		return
	# Rules §8а.11: put in at once, in a cleared room only (in a fight the
	# screen's pause would be a free breather); till then it lies and glows.
	if port.live.state != PurchasesPort.LIVE.State.CLEARED:
		Events.caption_requested.emit(Strings.of(CAPTION_AFTER_FIGHT), Events.CAPTION_INFO)
		return
	_offered = pickup
	port.live.run.carried = [pickup.module_id] as Array[StringName]
	Events.module_picked.emit(pickup.module_id)
	offer_install(PurchasesPort.LIVE.State.CLEARED)


func _end_install() -> void:
	var offer := _install_offer
	_install_offer = null
	if offer != null:
		offer.close()
	_offered = null
	if state_before_install == PurchasesPort.LIVE.State.BASEMENT:
		# The module bought in the basement is answered: back in it (§8з.3).
		get_tree().paused = false
		port.to_state(PurchasesPort.LIVE.State.BASEMENT)
		port.refresh_offers()
		return
	if state_before_install == PurchasesPort.LIVE.State.PREPARE:
		# The module bought before the climb is answered: the screen again with a
		# purchase left (§8в.16в), else the climb begins.
		_after_purchase()
		return
	get_tree().paused = false
	port.to_state(state_before_install)


func _remove_pickup(pickup: ModulePickup) -> void:
	pickups.erase(pickup)
	if is_instance_valid(pickup):
		pickup.queue_free()


## The player leaves the room: what lies there is gone, and not as scrap. A note not
## picked up too (§8ч.1): on the run's arena, taken away by nothing, it would lie on in
## every room after its own (on the stairs within E's reach of their way up).
func drop_pickups() -> void:
	for pickup in get_pickups():
		Events.module_resolved.emit(pickup.module_id, ACTION_LEAVE, -1)
		pickup.queue_free()
	pickups.clear()
	if port.arena() != null and is_inside_tree():
		for note in get_tree().get_nodes_in_group(Groups.NOTE_PICKUPS):
			if port.arena().is_ancestor_of(note):
				note.queue_free()

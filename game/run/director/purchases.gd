## The lasting purchases (§8л): laid at the shelter's door, «Фора», «Переброс», «Перемена», «Перестановка»; the run's
## scrap; the start's pick's answers past its screen (§8у.13).
## A service of the run (docs/engineering.md §14 П1, П6): its state its own; it sees its port (PurchasesPort), names
## no director and no neighbour, tells by its own signals; the director reaches it by its inputs.
## No class_name: preload("res://run/director/purchases.gd").
extends Node

## The director's signals of the same names (it passes them on): the purchases laid at the shelter's door (§8л.1, 9)
## and «Фора»'s upgrades, «Переброс»'s cards, «Перемена»'s swap (§8л.13), «Перестановка»'s chambers and the hammer
## after it (§8м.3); a choice offered (П11: the director's offer_due - «Перемена»'s list, the rest's choice of two,
## «Перестановка»'s circle).
signal offer_due(offer: Offer)
signal meta_laid(laid: MetaExit)
signal head_start_given(ids: Array[StringName])
signal upgrades_rerolled(offered: Array[StringName], drawn: Array[StringName], left: int)
signal upgrade_swapped(id: StringName, where: String, level: int, left: int)
signal chambers_reordered(a: int, b: int, held_a: StringName, held_b: StringName)
signal hammer_settled(left: int, now: int)
## Rules §8ы.5: the run out of the shelter, a run on now (the director keeps its mark).
signal left_shelter

const PurchasesPort := preload("res://run/director/purchases_port.gd")
const WHEEL := preload("res://drum/drum_wheel.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")

## Rules §8л: «Фора»'s draws, «Переброс»'s, «Перемена»'s (+ the room).
const STREAM_HEAD_START := 40
const SECOND_MODULE := &"second_module"
const STREAM_SECOND_MODULE := 45
const STREAM_REROLL := 50
const STREAM_SWAP := 60
## The debug start (run/start_draws, run/start_augments): its cards', its modules'.
const STREAM_START_DRAWS := 7000
const STREAM_START_AUGMENTS := 7100
const CAPTION_HEAD_START := &"RUN_CAPTION_HEAD_START"
## A container of an enemy that fell down the shaft lies this far in front of its edge.
const RIM_GAP := 0.9
## §8яс.24: «средняя прокачка» of a run of one style; §8яс.24а «15 забегов» of a
## general one (no class_name).
const META_PRESETS := preload("res://run/meta_presets.gd")
## The tiers' alarms, fixed at the door (§8яю.2).
## «Перемена» - a rest's action N times a run (its count, the level after).
const REST_SWAPS := preload("res://run/rest_swaps.gd")
const WHERE_REST := "rest"
const WHERE_MOONSHINER := "moonshiner"

var port: PurchasesPort
## §8л: the shelter's pools fixed at its door (§8л.10, 12), «Фора»'s upgrades, the rerolls and the
## swaps spent this run.
var run_pool: Array[StringName] = []
var run_perks: Array[StringName] = []
var _meta_laid: bool = false
var head_start: Array[StringName] = []
var rerolls_used: int = 0
## The free ones of the choice open now (§8яь.3), spent before the run's own; those spent this run.
var rerolls_free: int = 0
var _free_spent: int = 0
var _swaps_used: int = 0
## The moonshiner's swap open in this room of this tier ("" none); the
## level the card a swap draws comes at (0: no swap's choice open) and its cards.
var _moonshine_room := ""
var _swap_level := 0
var _swap_offer: Array[StringName] = []
## The run's swaps in all, counted once a run (the notebook's file not read each frame
## the rest's hint asks): the run's instance id it is for.
var _swaps_run := 0
var _swaps_all := 0
## §8ш.3: the off-shift's reorder open in his room (free, till its screen shuts).
var _reorder_free: bool = false


func _init(p_port: PurchasesPort) -> void:
	port = p_port
	name = "PurchasesPart"


## A new run: no pool fixed, no «Фора», no reroll or swap spent (lay_meta lays them).
func new_run() -> void:
	_meta_laid = false
	run_pool.clear()
	run_perks.clear()
	head_start.clear()
	rerolls_used = 0
	rerolls_free = 0
	_free_spent = 0
	_swaps_used = 0


## §8ш.3: the off-shift's deal - the reorder open in his room, free, its circle offered at once (reorder_open,
## _offer_reorder; `on`); his room left - the free reorder gone with it (not `on`).
func set_free_reorder(on: bool) -> void:
	_reorder_free = on
	if on:
		_offer_reorder()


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
	# The run counted, its stage of the cards' levels fixed (CardLevels), its tiers' alarms (§8яю.2).
	if first:
		Upgrades.LEVELS.begin_run(port.live.run, META_PRESETS.stage_for(port.live.run))
		META_PRESETS.fix_alarms(port.live.run)
		# «Вторая попытка»'s extra lives for the run (player_revive.gd).
		if port.hero() is Player:
			(port.hero() as Player).revive.give(MetaPerks.lives(), MetaPerks.revive_share_now)
	# §8ы.5: the run's mark - out of the shelter, a run on now.
	left_shelter.emit()
	if first:
		_give_debug_start()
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
		# §8яяг.16: one random passive, never a second chamber that fires.
		if MetaPerks.steps_acting(SECOND_MODULE) > 0 and port.has_drum():
			_give_augment(port.live.run.rng(STREAM_SECOND_MODULE))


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
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(head_start.map(func(id: StringName) -> String: return Strings.quoted(Upgrades.title_of(id)))), Events.CAPTION_INFO)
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
		given.append(Strings.quoted(Upgrades.title_of(ids[0])))
	if port.has_drum():
		for index in maxi(roundi(Tiers.tuned(&"run/start_augments")), 0):
			var id := _give_augment(port.live.run.rng(STREAM_START_AUGMENTS + index))
			if id == ModuleDb.NONE:
				break
			Styles.take(port.live.run, id)
			var def := ModuleDb.get_def(id)
			given.append(Strings.quoted(def.title if def != null else String(id)))
	if not given.is_empty():
		Events.caption_requested.emit(Strings.of(CAPTION_HEAD_START) % " · ".join(given), Events.CAPTION_INFO)


## One passive with no choice (the second module, the debug start) into the first empty chamber that takes it, a
## card of a container's three, drawn as the elite's is; NONE when none is left.
func _give_augment(rng: RandomNumberGenerator) -> StringName:
	var controller := port.drum()
	var drum := controller.drum
	var ids := AugmentDraw.offer(drum, rng, 3, Styles.leading(port.live.run), 1, 0.0, [] as Array[StringName], Styles.modules_only(port.live.run), false)
	if ids.is_empty():
		return ModuleDb.NONE
	var id: StringName = ids[rng.randi_range(0, ids.size() - 1)]
	for chamber in drum.chamber_count():
		if drum.is_empty_chamber(chamber) and controller.can_install(chamber, id):
			controller.install(chamber, id)
			return id
	return ModuleDb.NONE


## «Перебросить» on the choice of an upgrade open now: as many new cards, not
## those on it (fewer when fewer are left; false - nothing changes - without a
## reroll left, outside the choice or with nothing else to draw). The new cards
## are offered by the choice's service, as the first ones were.
func reroll_upgrades() -> bool:
	var before := port.offered_upgrades()
	if port.live.state != PurchasesPort.LIVE.State.CHOOSE or before.is_empty() or port.rerolls_left() <= 0:
		return false
	var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(STREAM_REROLL + rerolls_used + _free_spent), run_perks, before, maxi(before.size(), Upgrades.choice_size()))
	if ids.is_empty():
		return false
	if rerolls_free > 0:
		rerolls_free -= 1
		_free_spent += 1
	else:
		rerolls_used += 1
	port.offer_upgrades(ids)
	port.roll_levels(ids)
	upgrades_rerolled.emit(before, ids.duplicate(), port.rerolls_left())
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
## the choice of three in its place (open_upgrade_choice; take_upgrade answers it), the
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
## trade places, as many times as the player likes. Not while one chamber alone fires (§8яяг.13): its place is all one.
func reorder_open() -> bool:
	if port.live.run == null or port.plan() == null or port.live.state != PurchasesPort.LIVE.State.CLEARED or port.drum() == null:
		return false
	# §8ш.3: the off-shift's, free in his room, the perk or not.
	if not _reorder_free and (not port.is_rest_room() or MetaPerks.steps_acting(&"reorder") <= 0):
		return false
	return port.drum().is_enabled() and WHEEL.order_matters(port.drum().drum)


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


## The module screen's answers past it (the chaos, a test, the bot) while the start's pick is open (§8у.13): `module_id`
## chosen, &"" none (Esc, scrap: «Импульс Гарина» kept); its chamber the pick's own, `_chamber` not read. False with
## no pick open.
func install_carried(module_id: StringName, _chamber: int) -> bool:
	return port.start_pick_open() and port.take_start_pick(module_id)


## Scrap for the run and between the launches of the game (rules §8б.17).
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


## Where the augmentation's container (§8б.7) of an enemy that died at `at` lies: there; in front of the edge of the shaft when it went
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
	# Rules §8с.12: an elite's container never on a belt or a press.
	return port.off_machines(here)


## The player leaves the room: a note not picked up is gone (§8ч.1) - on the run's arena, taken away by nothing, it
## would lie on in every room after its own (on the stairs within E's reach of their way up).
func drop_pickups() -> void:
	if port.arena() != null and is_inside_tree():
		for note in get_tree().get_nodes_in_group(Groups.NOTE_PICKUPS):
			if port.arena().is_ancestor_of(note):
				note.queue_free()

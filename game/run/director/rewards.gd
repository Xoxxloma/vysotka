## A room's rewards (rules §8б): the scrap, the upgrades, the augmentations of an elite's container; the things laid
## on a room's floor by other parts (an easter's, RewardPickup) kept till the room is left.
## A service of the run (docs/engineering.md §14 П1, П6): its state its own; it sees its port (RewardsPort), names no
## director and no neighbour, tells by its own signals. The director lays pickups and opens choices of the others by
## its inputs (add_*, open_*_choice, next_*_draw). No class_name: preload("res://run/director/rewards.gd").
extends Node

## The director's signals of the same names (it passes them on): a style's rung come (§8яс.11), an upgrade taken
## (§8б.13), an augmentation's choice left (§8ш.3) and answered (§8б.9); a choice
## offered (П11: the director's offer_due - the cards of an upgrade's or an augmentation's choice, opened anew or shown
## again (Offer.opens), the circle of an augmentation's chamber).
signal offer_due(offer: Offer)
signal style_rung(style: StringName, rung: StringName)
signal upgrade_taken(id: StringName, offered: Array[StringName])
signal augments_left(offered: Array[StringName])
signal augment_taken(id: StringName, offered: Array[StringName], chamber: int, replaced: StringName)
## Rules §8б.13а: an upgrade or a container that lay in the room is answered - taken, scrapped or with nothing to give.
signal reward_answered

const RewardsPort := preload("res://run/director/rewards_port.gd")
## П11: the choices' offers - their cards (REWARD_CARDS) and an augmentation's chamber.
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")

const CAPTION_SCRAP := &"RUN_CAPTION_SCRAP"
## §8в.12: the scrap of a room cleared at psychosis 40+ / 70+ in
## the loop says its multiplier: «ЛОМ ×2: +20», «ЛОМ ×1,5: +8».
const CAPTION_SCRAP_SCALED := &"RUN_CAPTION_SCRAP_SCALED"
## Two upgrades of one room stand this far apart, m.
const UPGRADE_APART := 3.2
const UPGRADE_STEP := 0.5
## Where an upgrade is looked for (upgrade_spot): this far around the centre, on a grid of UPGRADE_STEP, with this
## much free floor south of it (the camera's side), m.
const UPGRADE_SEARCH := 8.0
const UPGRADE_SEEN := 2.5
const CAPTION_UPGRADE := &"RUN_CAPTION_UPGRADE"
## Rules §8б.7: E by a container while the room still fights.
const CAPTION_AUGMENT_AFTER_FIGHT := &"RUN_CAPTION_AUGMENT_AFTER_FIGHT"
## Free floor around the upgrade itself: an agent of the nav (RoomNav.agent_radius), m.
const UPGRADE_CLEAR := 0.45
const CAPTION_AUGMENT := &"RUN_CAPTION_AUGMENT"
const CAPTION_AUGMENT_SCRAP := &"RUN_CAPTION_AUGMENT_SCRAP"
## §8яс.11: a style's rung come by itself.
const CAPTION_RUNG := &"RUN_CAPTION_RUNG"
## Rules §8щ: a trophy put in; the door out with the trophy still lying (once).
const CAPTION_TROPHY := &"RUN_CAPTION_TROPHY"
## «АУГМЕНТАЦИЯ: «%s» — ур. %d» (a held one raised).
const CAPTION_AUGMENT_LEVEL := &"RUN_CAPTION_AUGMENT_LEVEL"
const LEVELS := preload("res://drum/module_levels.gd")
const CAPTION_OVERCLOCKED := &"RUN_CAPTION_OVERCLOCKED"
const CAPTION_FLASHED := &"RUN_CAPTION_FLASHED"

var port: RewardsPort
## The things laid on the room's floor by other parts (an easter's scrap and wish).
var _rewards: Array[RewardPickup] = []
## Rules §8б.13: the upgrades lying in the room, the card whose choice is open (null for a choice no card opened)
## and what it offers; the draws of upgrades in this room so far, the elites of the room past the augmentations of
## the tier (§8б.10), the prizes the deals owe (§8ш.9).
var _upgrade_pickups: Array[UpgradePickup] = []
var _choosing: UpgradePickup
var _upgrade_offer: Array[StringName] = []
var _upgrades_drawn: int = 0
var _bonus_upgrades: int = 0
var _owed_upgrades: int = 0
## Rules §8б.7: the containers of augmentations lying in the room, the one whose choice is open (null outside it);
## the offer, its cards that came flashed, the storekeeper's exchange (§8ш.3: into a chamber holding one);
## the draws of augmentations so far.
var _augment_pickups: Array[AugmentPickup] = []
var _augment_choosing: AugmentPickup
var _augment_offer: Array[StringName] = []
var _augment_flashed: Array[StringName] = []
var _augment_swap: bool = false
var _augments_drawn: int = 0
## П11: the offer of the choice a screen shows now (its cards or an augmentation's circle), null none.
var _offer: Offer


func _init(p_port: RewardsPort) -> void:
	port = p_port
	name = "RewardsPart"
	Events.tier_room_started.connect(_on_tier_room_started)
	Events.drum_changed.connect(_note_drum)


## The run told of its chamber and whether it is overclocked: the choices of cards ask the run, never the drum.
func _note_drum() -> void:
	if port.live.run != null and is_instance_valid(port.drum()):
		port.live.run.chamber = port.drum().drum.own_chamber()
		port.live.run.overclocked = port.drum().drum.has_overclocked()


## Rules §8яс.7: the cards taken by the first boss's room (Styles.summary).
func _on_tier_room_started(info: RoomInfo) -> void:
	Styles.at_boss_room(port.live.run, info)


## Design «Уровни карт»: on the stairs after the run's first boss the
## leading style's rung (Styles.rung_due) - in the run's upgrades (its knobs by
## Upgrades.apply: its table's), its words on the screen, director.style_rung.
func grant_stairs_rung() -> void:
	_grant_rung(Styles.rung_due(port.live.run))


func _grant_rung(rung: StringName) -> void:
	if rung == &"" or port.live.run == null:
		return
	port.live.run.upgrades[rung] = 1
	Upgrades.apply(port.live.run.upgrades)
	Events.caption_requested.emit(Strings.of(CAPTION_RUNG) % StyleCards.title(rung), Events.CAPTION_INFO)
	style_rung.emit(StyleCards.style_of(rung), rung)


## Card `id` overclocked or flashed the module of `chamber` as it was taken (-1 none) -
## «ПЕРЕПРОШИТ: «…»», «ПРОШИТ: «…»» in the static's kind, after the card's own caption (SHOW_SEC on).
func caption_drum(id: StringName, chamber: int) -> void:
	if chamber < 0 or not is_instance_valid(port.drum()):
		return
	var def := ModuleDb.get_def(port.drum().drum.module_at(chamber))
	var text := Strings.of(CAPTION_OVERCLOCKED if StyleCards.row(id).get("overclocks", false) else CAPTION_FLASHED) % (def.title if def != null else "")
	get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(func() -> void: Events.caption_requested.emit(text, Drum.OUT_GLITCH))


## The things laid on the room's floor lying there now.
func get_rewards() -> Array[RewardPickup]:
	var out: Array[RewardPickup] = []
	for pickup in _rewards:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The scrap `amount` on the hero and the run (rules §8б.17): «ЛОМ +N», Events.reward_taken.
func give_scrap(amount: int) -> void:
	port.add_scrap(amount)
	Events.caption_requested.emit(Strings.of(CAPTION_SCRAP) % amount, Events.CAPTION_INFO)
	Events.reward_taken.emit(TierRewards.SCRAP, float(amount))


## The lasting gains of the run's events on the knobs (§8ш.6): the tier's fists (fists/damage_scale), the health
## (player/max_hp), the armour (player/max_armor) and the run (player/speed), and the enemies' rush while the delivery
## lasts (enemy/rush_scale), as modifiers of TierRewards.SOURCE. As Upgrades.apply, Tuning's
## changes are held through the clear and the add: player/max_hp must not dip and come back, nor the armour be cut.
func apply_reward_modifiers() -> void:
	Tuning.hold_changes()
	clear_reward_modifiers()
	# §8ш.6: the off-shift's fists of this tier, within the cap of §8б.15.
	if port.live.run.punch_tier > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"fists/damage_scale", Tuning.Op.MUL, 1.0 + port.live.run.punch_tier)
	if not is_zero_approx(port.live.run.max_hp):
		Tuning.add_modifier(TierRewards.SOURCE, &"player/max_hp", Tuning.Op.ADD, port.live.run.max_hp)
	if port.live.run.armor > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"player/max_armor", Tuning.Op.ADD, port.live.run.armor)
	if port.live.run.run_speed > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"player/speed", Tuning.Op.MUL, 1.0 + port.live.run.run_speed)
	if port.live.run.rush_fights > 0:
		Tuning.add_modifier(TierRewards.SOURCE, &"enemy/rush_scale", Tuning.Op.MUL, 1.0 + port.live.run.enemy_rush)
	Tuning.release_changes()


func clear_reward_modifiers() -> void:
	Tuning.remove_modifiers(TierRewards.SOURCE)


## The player leaves the room: the things on its floor not taken are gone.
func drop_rewards() -> void:
	for pickup in get_rewards():
		pickup.queue_free()
	_rewards.clear()


## A fighting room of the tier is cleared (§8б.17): its scrap (reward/scrap_*),
## an upgrade after every second (§8б.13), one more for each elite of the room
## past the augmentations of the tier (§8б.10: two choices then).
func tier_room_rewards() -> void:
	var type := port.room_type()
	if not Tiers.FIGHTING.has(type):
		return
	port.live.run.fighting_cleared += 1
	var scrap := roundi(tier_scrap(TierRewards.scrap_for(type)))
	# Rules §8в.12: in the loop with §8б x1.5 / x2 by psychosis as the room is cleared.
	var scale := port.drum().scrap_scale() if port.drum() != null else 1.0
	if scrap > 0 and scale > 1.0 + 0.0001:
		_give_scaled_scrap(scrap, scale)
	elif scrap > 0:
		give_scrap(scrap)
	var every := maxi(roundi(Upgrades.tuned(&"reward/upgrade_every")), 1)
	lay_upgrades(1 if port.live.run.fighting_cleared % every == 0 else 0)
	if port.live.room_info().ordinal == 1:
		_lay_first_fight_pick()


## Rules §8яяг.4: after a tier's first fight one more container, beside the elites'.
func _lay_first_fight_pick() -> void:
	if not port.has_drum() or not port.drum().rewards():
		return
	var at := upgrade_spot(Vector2(-UPGRADE_APART, 0.0))
	_lay_augment("FirstFightPick", Vector3(at.x, 0.0, at.y), true)


## A container of augmentations at `at` of the room; `apart` - AugmentPickup's.
func _lay_augment(title: String, at: Vector3, apart: bool) -> void:
	var pickup := AugmentPickup.new()
	pickup.name = title
	pickup.chamber = port.drum().drum.own_chamber()
	pickup.apart = apart
	pickup.position = _in_his_way(at)
	port.arena().add_child(pickup)
	pickup.taken.connect(on_augment_pickup_taken)
	add_augment_pickup(pickup)


## Rules §8с.6: a room's scrap on tier 2 t2/scrap times (rounded half up), tier 3
## t3/scrap (§8яэ.1); as it is on tier 1 and outside the tiers.
func tier_scrap(value: float) -> float:
	if port.live.run == null or port.plan() == null or Tiers.def(port.live.run.level).base:
		return value
	return float(floori(value * Tiers.def(port.live.run.level).knob("scrap") + 0.5))


## §8в.12: `scrap` times `scale`, rounded half up, and its
## caption with the multiplier («ЛОМ ×2: +20»).
func _give_scaled_scrap(scrap: int, scale: float) -> void:
	var amount := floori(float(scrap) * scale + 0.5)
	port.add_scrap(amount)
	# §8яу.10: two decimal places for ×1,25 (×1,5 and ×2 read the same).
	Events.caption_requested.emit(Strings.fill(CAPTION_SCRAP_SCALED, {"scale": snappedf(scale, 0.01), "scrap": amount}), Events.CAPTION_INFO)
	Events.reward_taken.emit(TierRewards.SCRAP, float(amount))


## The upgrades lying in the room now.
func get_upgrade_pickups() -> Array[UpgradePickup]:
	var out: Array[UpgradePickup] = []
	for pickup in _upgrade_pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The choice open now (CHOOSE); empty outside it.
func offered_upgrades() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.live.state == RewardsPort.LIVE.State.CHOOSE:
		out.append_array(_upgrade_offer)
	return out


## The upgrades the run has taken: id -> level (a rung, a crossing, a perk 1).
func taken_upgrades() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if port.live.run != null:
		out.merge(port.live.run.upgrades)
	return out


## What the run has taken, for the pause menu (§8б.22): a line per kind, empty when nothing.
## The augmentations are the drum's chambers, the passive ones said so.
func taken_text() -> String:
	var lines := PackedStringArray()
	var upgrades := Upgrades.list_text(taken_upgrades())
	if not upgrades.is_empty():
		lines.append(tr(&"RUN_TAKEN_UPGRADES") % upgrades)
	var augments := _augments_text()
	if not augments.is_empty():
		lines.append(tr(&"RUN_TAKEN_AUGMENTS") % augments)
	return "\n".join(lines)


## The augmentations in the drum of the rewards (§8б.22), in chamber order:
## «Импульс Гарина» · «Кинетик» (пассивная); empty without the rewards' drum.
func _augments_text() -> String:
	if port.drum() == null or not port.drum().rewards():
		return ""
	var names := PackedStringArray()
	for id in port.drum().drum.module_ids():
		var def := ModuleDb.get_def(id)
		if def == null:
			continue
		names.append(def.listed())
	return " · ".join(names)


## Puts the choice open now to `id`: the upgrade on the knobs, the game goes on.
## False (nothing changes) outside the choice and for an upgrade not on offer.
func take_upgrade(id: StringName) -> bool:
	if port.live.state != RewardsPort.LIVE.State.CHOOSE or not _upgrade_offer.has(id):
		return false
	var offered := _upgrade_offer.duplicate()
	var fresh := not port.live.run.has_card(id)
	# The card at the level the choice brought it (new at 1, a held one up).
	port.live.run.upgrades[id] = maxi(int(port.live.run.upgrades.get(id, 0)), Upgrades.offered_level(port.live.run, id))
	Upgrades.offer_levels(port.live.run, {})
	Styles.take(port.live.run, id)
	# On player/max_hp: the hero follows it and heals by the gain (the serum's +25).
	Upgrades.apply(port.live.run.upgrades)
	# §8яд: the serum's gain is to player/max_hp alone.
	var changed := StyleCards.on_drum(id, port.drum().drum) if fresh and is_instance_valid(port.drum()) else -1
	if port.teacher() != null:
		port.teacher().on_upgrade_taken(id)
	_upgrade_offer.clear()
	if is_instance_valid(_choosing):
		_upgrade_pickups.erase(_choosing)
		_choosing.queue_free()
	_choosing = null
	Events.caption_requested.emit(Strings.of(CAPTION_UPGRADE) % Upgrades.title_of(id), Events.CAPTION_INFO)
	caption_drum(id, changed)
	upgrade_taken.emit(id, offered)
	get_tree().paused = false
	port.to_state(RewardsPort.LIVE.State.CLEARED)
	reward_answered.emit()
	return true


## Lays `count` upgrades, and the ones owed (add_bonus_upgrade), at the free point of the room nearest its centre
## (§8б.13): the centre may be a kitchen's island or a bearing cover; nearest `centre`
## where given. The room's own (not a deal's owed) have the cards more it pays (§8яь.3, _more_cards).
func lay_upgrades(count: int, centre: Vector2 = Vector2.ZERO) -> void:
	var own := count + _bonus_upgrades
	var all := own + _owed_upgrades
	_bonus_upgrades = 0
	_owed_upgrades = 0
	var more := _more_cards()
	for index in all:
		var aim := centre + Vector2((float(index) - float(all - 1) * 0.5) * UPGRADE_APART, 0.0)
		var at := upgrade_spot(aim)
		var pickup := make_upgrade_pickup()
		pickup.name = "Upgrade%d" % index
		pickup.more_cards = more if index < own else 0
		pickup.position = _in_his_way(Vector3(at.x, 0.0, at.y))
		port.arena().add_child(pickup)
		pickup.taken.connect(on_upgrade_pickup_taken)
		add_upgrade_pickup(pickup)


## An upgrade's ration (§8б.13), not in the tree yet: its hologram's posters those of the upgrades the run may still
## draw, the teacher's perks of its pool among them (Upgrades.candidates without Styles.held_back).
func make_upgrade_pickup() -> UpgradePickup:
	var taken: Dictionary = {}
	if port.live.run != null:
		taken = port.live.run.upgrades
	var pickup := UpgradePickup.new()
	var held := Styles.held_back(port.live.run)
	pickup.poster_ids = Upgrades.candidates(taken, port.run_perks().duplicate()).filter(func(id: StringName) -> bool: return not held.has(id))
	return pickup


## Where an upgrade aimed at `aim` (the room's centre) lies (§8б.13): the free
## point nearest it that the camera sees - no wall or cover in the way south of
## it, where the camera looks from (the centre of a kitchen is its partition: the
## point north of it was hidden behind it); without one, the free point of the nav
## nearest it. `signs`: the floor a case laid there must not hide (the doors' signs, §8б.19).
func upgrade_spot(aim: Vector2, signs: Array[Rect2] = []) -> Vector2:
	var layout := port.arena().layout
	if layout == null:
		return aim
	var best := Vector2.INF
	var steps := roundi(UPGRADE_SEARCH / UPGRADE_STEP)
	for row in range(-steps, steps + 1):
		for column in range(-steps, steps + 1):
			var point := aim + Vector2(column, row) * UPGRADE_STEP
			# §8с.12: no upgrade on a belt or a press's plate; none on a stand.
			if not layout.is_free(point, UPGRADE_CLEAR) or not seen(layout, point) or layout.on_machine(point, port.machine_clear) or layout.on_stand(point, UPGRADE_CLEAR):
				continue
			var hidden := Rect2(point + AugmentPickup.HIDES.position, AugmentPickup.HIDES.size)
			if signs.any(func(sign_floor: Rect2) -> bool: return hidden.intersects(sign_floor)):
				continue
			var nearer := point.distance_squared_to(aim) < best.distance_squared_to(aim) - 0.0001
			var as_near := absf(point.distance_squared_to(aim) - best.distance_squared_to(aim)) <= 0.0001 and point.y > best.y
			if best == Vector2.INF or nearer or as_near:
				best = point
	if best != Vector2.INF:
		return best
	return port.arena().nav.nearest_open(aim) if port.arena().nav != null else aim


## True when nothing stands between `point` and the camera: free floor every
## UPGRADE_STEP for UPGRADE_SEEN south of it (a wall's height hides about 2 m behind it).
static func seen(layout: RoomLayout, point: Vector2) -> bool:
	var steps := roundi(UPGRADE_SEEN / UPGRADE_STEP)
	for step in range(1, steps + 1):
		if not layout.is_free(point + Vector2(0.0, UPGRADE_STEP * step), 0.3):
			return false
	return true


## §8яь.3: the cards more the choices of the room in progress have - a risky one's, the stairs' after a boss.
func _more_cards() -> int:
	if not risky_room() and port.room_type() != Tiers.STAIRWAY:
		return 0
	return maxi(roundi(Upgrades.tuned(&"reward/more_cards")), 0)


## E by an upgrade in a cleared room: the choice of three and the cards more it was laid with, the game standing still.
func on_upgrade_pickup_taken(pickup: UpgradePickup) -> void:
	if port.live.state != RewardsPort.LIVE.State.CLEARED or not _upgrade_pickups.has(pickup):
		return
	var size := Upgrades.choice_size() + pickup.more_cards
	# Rules §8л.12: the teacher's perks of the run's pool join the draw.
	var ids := Styles.draw_upgrades(port.live.run, port.live.run.rng(RunState.STREAM_UPGRADE + next_upgrade_draw()), port.run_perks(), [], mini(size, Upgrades.CHOICE_MOST))
	if ids.is_empty():
		_upgrade_pickups.erase(pickup)
		pickup.queue_free()
		reward_answered.emit()
		return
	roll_levels(ids)
	open_upgrade_choice(ids, pickup, maxi(size - Upgrades.CHOICE_MOST, 0))


## The player leaves the room: the upgrades not taken are gone.
func drop_upgrades() -> void:
	for pickup in get_upgrade_pickups():
		pickup.queue_free()
	_upgrade_pickups.clear()
	_choosing = null
	_upgrade_offer.clear()


## An augmentation of an elite opened (taken or «В ЛОМ», §8б.7): the first
## aug/per_tier of the tier are augmentations, the elites after them upgrades.
func _count_augment_taken() -> void:
	if port.live.run != null:
		port.live.run.augments_taken += 1


## What an elite whose augmentation is due drops (§8б.7): the container of an
## augmentation where it died - in front of the shaft's edge when it went down
## (as a module, §8.9).
func elite_drop(enemy: Node3D, hit: HitInfo) -> void:
	if not is_instance_valid(enemy) or not port.has_drum():
		return
	_lay_augment("Augment%d" % _augment_pickups.size(), port.arena().to_local(port.drop_point(enemy.global_position, hit)), false)


## The containers of augmentations lying in the room now.
func get_augment_pickups() -> Array[AugmentPickup]:
	var out: Array[AugmentPickup] = []
	for pickup in _augment_pickups:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## The augmentations on offer now (CHOOSE); empty outside it.
func offered_augments() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.live.state == RewardsPort.LIVE.State.CHOOSE:
		out.append_array(_augment_offer)
	return out


## §8яу.5, 27: the room's a risk - the flats' extra elite (beyond two, §8б.10) or a
## decree's.
func risky_room() -> bool:
	var risky := port.live.decree_id() != &""
	if port.live.run != null and port.plan() != null and port.live.run.room >= 1 and port.live.run.room <= port.plan().rooms.size():
		var room: Dictionary = port.plan().rooms[port.live.run.room - 1]
		risky = risky or (room.get("type", &"") == Tiers.ELITE and String(room.get("by_path", "")) == String(Tiers.FLATS))
		risky = risky or StringName(room.get("decree", &"")) != &""
	return risky


## The open choice's levels, each card's (Upgrades.offer_levels) - a held one a level up,
## a new one at 1, wherever the choice is; «Допуск» a level higher by `level/blat_step` a step (its draw the run's);
## never past a card's cap nor the tier's (CardLevels.offer_level).
func roll_levels(ids: Array[StringName]) -> void:
	var levels := {}
	if port.live.run == null:
		return
	var rng := port.live.run.rng(RunState.STREAM_UPGRADE + 500 + _upgrades_drawn + port.rerolls_used() * 7)
	var most := Upgrades.LEVELS.tier_cap(port.live.run)
	var blat := MetaPerks.tuned(&"level/blat_step") * MetaPerks.steps_acting(&"blat")
	for id in ids:
		var more := 1 if blat > 0.0 and rng.randf() < blat else 0
		levels[id] = Upgrades.LEVELS.offer_level(id, int(port.live.run.upgrades.get(id, 0)), more, most)
	Upgrades.offer_levels(port.live.run, levels)


## The chambers `id` may go into now (§8б.9): an empty one while there is one,
## else any. The storekeeper's exchange (§8ш.3): only a
## chamber holding an augmentation, empty ones left or not (Drum.can_exchange).
## The circle's screen shows these (RunOverlay._open_chambers).
func augment_chambers(id: StringName) -> Array[int]:
	var out: Array[int] = []
	if port.drum() == null:
		return out
	if _augment_swap:
		for chamber in port.chambers_held():
			if port.drum().drum.can_exchange(chamber, id):
				out.append(chamber)
		return out
	for slot in port.drum().drum.slots():
		if port.drum().can_install(slot.place, id):
			out.append(slot.place)
	return out


## Puts the augmentation on offer `id` into `chamber` (§8б.9); what it replaces
## goes to scrap (+reward/module_scrap). False (nothing changes) outside the
## choice, for one not on offer and a chamber it may not go into. A boss's trophy
## (§8яф.2) goes into its slot whatever `chamber` says (_take_trophy).
func take_augment(id: StringName, chamber: int) -> bool:
	if port.live.state == RewardsPort.LIVE.State.CHOOSE and _augment_offer.has(id) and ModuleDb.is_trophy(id):
		return _take_trophy(id)
	if port.live.state == RewardsPort.LIVE.State.CHOOSE and _augment_offer.has(id) and is_raise(id):
		return _raise_augment(id)
	if port.live.state != RewardsPort.LIVE.State.CHOOSE or not _augment_offer.has(id) or not augment_chambers(id).has(chamber):
		return false
	var offered := _augment_offer.duplicate()
	var replaced := port.drum().exchange(chamber, id) if _augment_swap else port.drum().install(chamber, id)
	Styles.take(port.live.run, id)
	if _flash_taken(id):
		Events.drum_changed.emit()
	# §8ш.3: the storekeeper's exchange - the old one his, no scrap for it.
	if replaced != ModuleDb.NONE and not _augment_swap:
		port.add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT) % (def.title if def != null else String(id)), Events.CAPTION_INFO)
	_end_augment_choice()
	augment_taken.emit(id, offered, chamber, replaced)
	return true


## Augment `id` of the choice open now, in the drum already: its card was flashed - one flashed taking more of it
## (Drum.flash). True then; who calls tells the drum changed.
func _flash_taken(id: StringName) -> bool:
	return _augment_flashed.has(id) and port.drum().drum.flash(id)


## §8яф.2-5: the boss's trophy on offer `id` into its boss's slot of
## the drum (DrumController.take_trophy) - no chamber chosen, nothing replaced, no
## style's card (it counts to no style and brings no rung). augment_taken with no
## chamber (-1). False, nothing changed, when its slot may not take it.
func _take_trophy(id: StringName) -> bool:
	var offered := _augment_offer.duplicate()
	if port.drum() == null or port.drum().take_trophy(id) < 0:
		return false
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.of(CAPTION_TROPHY) % (def.title if def != null else String(id)), Events.CAPTION_INFO)
	_end_augment_choice()
	augment_taken.emit(id, offered, -1, ModuleDb.NONE)
	return true


## `id` of the choice open now is a held augment's next level («ур. N+1»).
func is_raise(id: StringName) -> bool:
	return port.drum() != null and LEVELS.is_raise(port.drum().drum, _augment_swap, id)


## A held augment one level up (Drum.raise_level, the tier's ceiling
## Drum.level_cap) - no chamber chosen, nothing replaced, no style's card (a level
## is no new card). augment_taken with no chamber (-1). False, nothing changed, when
## it may not go up.
func _raise_augment(id: StringName) -> bool:
	var offered := _augment_offer.duplicate()
	if not port.drum().drum.raise_level(id, port.drum().drum.level_cap):
		return false
	_flash_taken(id)
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.fill(CAPTION_AUGMENT_LEVEL, {"module": def.title if def != null else String(id), "level": port.drum().drum.level_of(id)}), Events.CAPTION_INFO)
	Events.drum_changed.emit()
	_end_augment_choice()
	augment_taken.emit(id, offered, -1, ModuleDb.NONE)
	return true


## «В ЛОМ» (§8б.9): none of the three, +reward/module_scrap. False outside the
## choice - and in the storekeeper's exchange (§8ш.3: a new one for the old, no free
## scrap): leave_augments() there.
func scrap_augments() -> bool:
	if port.live.state != RewardsPort.LIVE.State.CHOOSE or _augment_offer.is_empty() or _augment_swap:
		return false
	var offered := _augment_offer.duplicate()
	var scrap := roundi(TierRewards.tuned(&"reward/module_scrap"))
	port.add_scrap(scrap)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_SCRAP) % scrap, Events.CAPTION_INFO)
	_end_augment_choice()
	augment_taken.emit(&"", offered, -1, ModuleDb.NONE)
	return true


## The storekeeper's exchange declined (Esc on its cards, §8ш.3): none taken,
## the drum's as it was, no scrap; the room goes on. False outside the exchange.
func leave_augments() -> bool:
	if not _exchange_open():
		return false
	var offered := _augment_offer.duplicate()
	_end_augment_choice()
	augments_left.emit(offered)
	return true


## E by a container (§8б.7): in a fight it waits; in a cleared room it is
## opened - one of the tier's augmentations spent, whatever is chosen - and the
## choice of three stands the game still.
func on_augment_pickup_taken(pickup: AugmentPickup) -> void:
	if not _augment_pickups.has(pickup):
		return
	if port.live.state == RewardsPort.LIVE.State.FIGHT:
		Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_AFTER_FIGHT), Events.CAPTION_INFO)
		return
	if port.live.state != RewardsPort.LIVE.State.CLEARED or port.drum() == null:
		return
	var ids: Array[StringName] = []
	if pickup.trophy:
		# Rules §8щ.1: a boss's trophy - its three, no tier's augmentation spent;
		# §8яф.3: none while its boss's slot of the drum is taken (one trophy a boss).
		ids = ModuleDb.trophies_of_tier(port.live.run.level).filter(port.drum().drum.can_take_trophy)
	else:
		ids = AugmentDraw.offer(port.drum().drum, port.live.run.rng(RunState.STREAM_AUGMENT + next_augment_draw()))
		if not pickup.apart:
			_count_augment_taken()
	if ids.is_empty():
		_augment_pickups.erase(pickup)
		pickup.queue_free()
		reward_answered.emit()
		return
	open_augment_choice(ids, false, pickup)


func _end_augment_choice() -> void:
	_augment_offer.clear()
	_augment_flashed.clear()
	_augment_swap = false
	if is_instance_valid(_augment_choosing):
		_augment_pickups.erase(_augment_choosing)
		_augment_choosing.queue_free()
	_augment_choosing = null
	get_tree().paused = false
	port.to_state(RewardsPort.LIVE.State.CLEARED)
	reward_answered.emit()


## The player leaves the room: the containers not opened are gone (§8б.7; not
## spent - the next elite gives the augmentation).
func drop_augments() -> void:
	for pickup in get_augment_pickups():
		pickup.queue_free()
	_augment_pickups.clear()
	_augment_choosing = null
	_augment_offer.clear()
	_augment_flashed.clear()


## Rules §8б.13а: an upgrade, a container or a trophy lies where the hero can walk to it; `by_body` - his body gets
## there as well.
func waits_for_hero(by_body: bool = false) -> bool:
	return get_upgrade_pickups().any(func(pickup: UpgradePickup) -> bool: return _on_foot(pickup.position, UpgradePickup.REACH, by_body)) \
		or get_augment_pickups().any(func(pickup: AugmentPickup) -> bool: return _on_foot(pickup.position, AugmentPickup.REACH, by_body))


## `at` of the room, or by the hero when he cannot walk there: a reward past a wall or a hole is no reward.
func _in_his_way(at: Vector3) -> Vector3:
	if _on_foot(at, UpgradePickup.REACH):
		return at
	var by := port.arena().to_local(port.hero().global_position)
	var open := port.arena().nav.nearest_open(Vector2(by.x, by.z))
	return Vector3(open.x, 0.0, open.y)


## True when the hero's way over the room's floor (RoomNav) ends within `reach` of `at` of the room; `by_body` - and
## his body passes one, whatever stands there with no word of it in the layout.
func _on_foot(at: Vector3, reach: float, by_body: bool = false) -> bool:
	var arena := port.arena()
	var hero := port.hero()
	if arena.nav == null or hero == null:
		return true
	var here := arena.to_local(hero.global_position)
	var way := arena.nav.find_path(here, at)
	if way.is_empty() or Flat.distance(way[-1], at) > reach:
		return false
	return not by_body or arena.nav.is_passable(here, at, reach, _hero_passes)


## True when nothing stops the hero's body on the straight step between two points of the room.
func _hero_passes(from: Vector3, to: Vector3) -> bool:
	var arena := port.arena()
	var hero := port.hero()
	var start := arena.to_global(from)
	start.y = hero.global_position.y
	return not hero.test_move(Transform3D(hero.global_basis, start), arena.global_basis * (to - from))


# --- the inputs of the other parts (they lay pickups and open choices, rewards keeps the state) -----------------

## A thing of a choice lying in the room (§8а.9), its handler connected by who laid it.
func add_reward(pickup: RewardPickup) -> void:
	_rewards.append(pickup)


## An upgrade lying in the room (§8б.13), its handler connected by who laid it.
func add_upgrade_pickup(pickup: UpgradePickup) -> void:
	_upgrade_pickups.append(pickup)


## A container of augmentations lying in the room (§8б.7; a boss's trophy, §8щ.1), its handler connected by who laid it.
func add_augment_pickup(pickup: AugmentPickup) -> void:
	_augment_pickups.append(pickup)


## The number of the room's next draw of upgrades (each draw its own stream of the run), counted.
func next_upgrade_draw() -> int:
	_upgrades_drawn += 1
	return _upgrades_drawn - 1


## The number of the next draw of augmentations (each draw its own stream of the run), counted.
func next_augment_draw() -> int:
	_augments_drawn += 1
	return _augments_drawn - 1


## An elite of the room past the augmentations of the tier (§8б.10), a prize a deal owes (§8ш.9): one more upgrade with
## the next ones laid. `by_room`: the room's own, not a deal's.
func add_bonus_upgrade(by_room: bool = true) -> void:
	if by_room:
		_bonus_upgrades += 1
	else:
		_owed_upgrades += 1


## A new room: its draws of upgrades counted from 0, no elite's nor deal's upgrade owed.
func new_room() -> void:
	_upgrades_drawn = 0
	_bonus_upgrades = 0
	_owed_upgrades = 0


## Rules §8б.13: the choice of upgrades `ids` opened, the game standing still (CHOOSE); `pickup` the card that opened
## it (gone once one is taken), null for a deal's or a swap's. Its levels are set before (roll_levels, a swap's own).
## `free` rerolls are this choice's alone (§8яь.3: the cards the screen has no room for).
func open_upgrade_choice(ids: Array[StringName], pickup: UpgradePickup = null, free: int = 0) -> void:
	port.give_free_rerolls(free)
	_choosing = pickup
	_upgrade_offer = ids
	port.to_state(RewardsPort.LIVE.State.CHOOSE)
	get_tree().paused = true
	_offer_upgrades(true)


## The open choice's cards are `ids` now («Перебросить»); their levels are set apart (roll_levels).
func offer_upgrades(ids: Array[StringName]) -> void:
	_upgrade_offer = ids


## Rules §8б.7: the choice of augmentations `ids` opened, the game standing still (CHOOSE): `swap` the
## storekeeper's exchange (§8ш.3), `pickup` the container that opened it (gone once the choice ends), null for a deal's.
## Which of its cards are flashed is drawn here once: shown again (back from the circle), they are the same.
func open_augment_choice(ids: Array[StringName], swap: bool = false, pickup: AugmentPickup = null) -> void:
	_augment_choosing = pickup
	_augment_swap = swap
	_augment_offer = ids
	_augment_flashed = AugmentDraw.flashed(ids, port.live.run.rng(RunState.STREAM_FLASH + _augments_drawn))
	port.to_state(RewardsPort.LIVE.State.CHOOSE)
	get_tree().paused = true
	_offer_augments(true)


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func _exchange_open() -> bool:
	return port.live.state == RewardsPort.LIVE.State.CHOOSE and _augment_swap and not _augment_offer.is_empty()


# --- the choices' offers (П11): a screen takes them and answers by them; taken by nobody (no interface) each passes
# by and the choice stays open, answered by the calls (take_upgrade, take_augment, scrap_augments, leave_augments) ---

## `offer` sent up (offer_due): true - a screen took it (the choice's offer now, its answer connected by the caller);
## false - it passed by.
func _sent(offer: Offer) -> bool:
	if not port.live.state_changed.is_connected(_on_state_changed):
		port.live.state_changed.connect(_on_state_changed)
	offer_due.emit(offer)
	if not offer.taken():
		offer.after_sent()
		return false
	_offer = offer
	return true


## The choice gone by a call or with the room (CHOOSE left): its screen's offer withdrawn - closed, its answer not heard.
func _on_state_changed(state: RewardsPort.LIVE.State) -> void:
	if _offer != null and state != RewardsPort.LIVE.State.CHOOSE:
		var offer := _offer
		_offer = null
		offer.close()


## Its offer answered now (the answer's handler's turn): true once - the offer is no more the choice's; false for one
## withdrawn or another's (an offer holds no handler of its own: no cycle keeps it).
func _answered_now() -> bool:
	if _offer == null or not _offer.answered():
		return false
	_offer = null
	return true


## The drum the cards show a level or a psych card's mark on; null with none.
func _drum_model() -> Drum:
	return port.drum().drum if is_instance_valid(port.drum()) else null


## §8б.13: the upgrades on offer as cards; «Перебросить (N)» under them while the run has a reroll left (§8л). `opens`:
## they are a choice opened anew (its first cards, a reroll's), not the same shown again.
func _offer_upgrades(opens: bool) -> void:
	var offer := REWARD_CARDS.upgrades(port.live.run, _drum_model(), _upgrade_offer, port.rerolls_left())
	offer.opens = Offer.UPGRADE_CHOICE if opens else &""
	if _sent(offer):
		offer.chosen.connect(_on_upgrade_card)


## An upgrade's card taken; «Перебросить» - as many new cards (purchases' reroll), or the same again when there is no
## reroll after all: the choice is still to be made.
func _on_upgrade_card(id: StringName) -> void:
	if not _answered_now():
		return
	if id == CARD_OFFER.REROLL:
		_offer_upgrades(port.reroll_upgrades())
		return
	take_upgrade(id)


## Rules §8б.7-8: the augmentations on offer as cards («В ЛОМ» under them; the storekeeper's exchange: Esc declines).
## `opens`: the container just opened, not the same cards shown again.
func _offer_augments(opens: bool = false) -> void:
	var offer := REWARD_CARDS.augments(port.live.run, _drum_model(), _augment_offer, port.house_guard(), _exchange_open(), _augment_flashed)
	offer.opens = Offer.AUGMENT_CHOICE if opens else &""
	if _sent(offer):
		offer.chosen.connect(_on_augment_card)
		offer.closed.connect(_on_augments_left)


## An augmentation's card: «В ЛОМ»; a boss's trophy (§8яф.2) or a held one's next level into its place at once, no
## chamber to choose; another goes on to its chamber on the circle (§8б.21). Turned down - the same cards again.
func _on_augment_card(id: StringName) -> void:
	if not _answered_now():
		return
	if id == CARD_OFFER.SCRAP:
		scrap_augments()
	elif ModuleDb.is_trophy(id) or is_raise(id):
		if not take_augment(id, -1):
			_offer_augments()
	elif port.drum() != null:
		_offer_chamber(id)


## Esc on the storekeeper's cards (§8ш.3): the exchange declined.
func _on_augments_left() -> void:
	if not _answered_now():
		return
	leave_augments()


## §8б.9: the circle for augmentation `id` - the chambers it may go into (augment_chambers), Esc back to its cards.
func _offer_chamber(id: StringName) -> void:
	var offer := CHAMBER_OFFER.new(id, port.drum().drum, augment_chambers(id), true, roundi(TierRewards.tuned(&"reward/module_scrap")), _augment_swap)
	offer.module_flashed = _augment_flashed.has(id)
	if _sent(offer):
		offer.put.connect(_on_chamber_put.bind(id))
		offer.closed.connect(_on_chamber_back)


## The chamber chosen; turned down - the same cards again, never a paused room with no screen.
func _on_chamber_put(chamber: int, id: StringName) -> void:
	if not _answered_now():
		return
	if not take_augment(id, chamber):
		_offer_augments()


## Esc on the circle: back to the same cards.
func _on_chamber_back() -> void:
	if not _answered_now():
		return
	if not offered_augments().is_empty():
		_offer_augments()

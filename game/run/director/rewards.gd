## A room's rewards: the things of a choice (rules §8а.9), the upgrades (§8б), the augmentations of an elite's container.
## A part of RunDirector (RunContext.rewards). Its state is its own: other parts lay pickups and open choices
## by its inputs (add_*, open_*_choice, next_*_draw).
extends Node

## Rules §8а.9: a thing of a choice stands this far ahead of the hero, the
## things of one choice this far apart.
const REWARD_AHEAD := 2.2
const REWARD_APART := 2.8
const CAPTION_REWARD := &"RUN_CAPTION_REWARD"
const CAPTION_SCRAP := &"RUN_CAPTION_SCRAP"
## Rules §8в.12 (3ab9ddb): the scrap of a room cleared at psychosis 40+ / 70+ in
## the loop says its multiplier: «ЛОМ ×2: +20», «ЛОМ ×1,5: +8».
const CAPTION_SCRAP_SCALED := &"RUN_CAPTION_SCRAP_SCALED"
## Two upgrades of one room (R-42) stand this far apart, m.
const UPGRADE_APART := 3.2
const UPGRADE_STEP := 0.5
## Free floor around the upgrade itself: an agent of the nav (RoomNav.agent_radius), m.
const UPGRADE_CLEAR := 0.45
const CAPTION_AUGMENT := &"RUN_CAPTION_AUGMENT"
const CAPTION_AUGMENT_SCRAP := &"RUN_CAPTION_AUGMENT_SCRAP"
## Rules §8яс.11: a style's rung come by itself (step 2).
const CAPTION_RUNG := &"RUN_CAPTION_RUNG"
## Rules §8щ: a trophy put in; the door out with the trophy still lying (once).
const CAPTION_TROPHY := &"RUN_CAPTION_TROPHY"
## Task 67.3б: «АУГМЕНТАЦИЯ: «%s» — ур. %d» (a held one raised).
const CAPTION_AUGMENT_LEVEL := &"RUN_CAPTION_AUGMENT_LEVEL"
const LEVELS := preload("res://drum/module_levels.gd")
const CAPTION_OVERCLOCKED := &"RUN_CAPTION_OVERCLOCKED"
## Rules §8яу.2-5 (task 50): the overclock's chance of a card.
const OVERCLOCK := preload("res://drum/overclock.gd")

var d: RunDirector
var ctx: RunContext
## The things of the room's choice (rules §8а.9).
var _rewards: Array[RewardPickup] = []
## Rules §8б.13: the upgrades lying in the room, the card whose choice is open (null for a choice no card opened)
## and what it offers; the draws of upgrades in this room so far, the elites of the room past the augmentations of
## the tier (§8б.10).
var _upgrade_pickups: Array[UpgradePickup] = []
var _choosing: UpgradePickup
var _upgrade_offer: Array[StringName] = []
var _upgrades_drawn: int = 0
var _bonus_upgrades: int = 0
## Rules §8б.7: the containers of augmentations lying in the room, the one whose choice is open (null outside it);
## the offer, its cards drawn overclocked (§8яу.5), the storekeeper's exchange (§8ш.3: into a chamber holding one);
## the draws of augmentations so far.
var _augment_pickups: Array[AugmentPickup] = []
var _augment_choosing: AugmentPickup
var _augment_offer: Array[StringName] = []
var _augment_overclocked: Array[StringName] = []
var _augment_swap: bool = false
var _augments_drawn: int = 0


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	name = "RewardsPart"
	Events.tier_room_started.connect(_on_tier_room_started)


## Rules §8яс.7: the cards taken by the first boss's room (Styles.summary).
func _on_tier_room_started(info: Dictionary) -> void:
	Styles.at_boss_room(d.run, info)


## Task 67 (design «Уровни карт»): on the stairs after the run's first boss the
## leading style's rung (Styles.rung_due) - in the run's upgrades (its knobs by
## Upgrades.apply: its table's), its words on the screen, director.style_rung.
func grant_stairs_rung() -> void:
	_grant_rung(Styles.rung_due(d.run))


func _grant_rung(rung: StringName) -> void:
	if rung == &"" or d.run == null:
		return
	d.run.upgrades[rung] = 1
	Upgrades.apply(d.run.upgrades)
	Events.caption_requested.emit(Strings.of(CAPTION_RUNG) % StyleCards.title(rung), Events.CAPTION_INFO)
	d.style_rung.emit(StyleCards.style_of(rung), rung)


## Task 62.3: a card overclocked the module of `chamber` as it was taken (-1 none) -
## «ПЕРЕПРОШИТ: «…»» in the static's kind, after the card's own caption (SHOW_SEC on).
func caption_overclocked(chamber: int) -> void:
	if chamber < 0 or not is_instance_valid(ctx.drum):
		return
	var def := ModuleDb.get_def(ctx.drum.drum.module_at(chamber))
	var text := Strings.of(CAPTION_OVERCLOCKED) % (def.title if def != null else "")
	d.get_tree().create_timer(Events.CAPTION_SEC, false).timeout.connect(func() -> void: Events.caption_requested.emit(text, Drum.OUT_GLITCH))


## The things of the room's choice lying there now.
func get_rewards() -> Array[RewardPickup]:
	var out: Array[RewardPickup] = []
	for pickup in _rewards:
		if is_instance_valid(pickup):
			out.append(pickup)
	return out


## A room of the tier is cleared: a skirmish off the flats pays scrap or nothing,
## as often; a choice of two (three on the stairs) after a fight and the horde,
## of two after a skirmish on the flats; an elite room nothing but its module.
func offer_rewards() -> void:
	var type := d.room_type()
	# R-36: the rewards go by the path chosen, whatever pool the place came from.
	var path := d.run.path
	var rng := d.run.rng(RunDirector.STREAM_TIER + 2)
	var count := TierRewards.choice_size(type, path)
	if count == 0:
		if type == Tiers.SKIRMISH and TierRewards.skirmish_pays(rng):
			give(TierRewards.SCRAP, tier_scrap(TierRewards.amount(TierRewards.SCRAP, path)))
		return
	var psychosis := ctx.drum.psychosis_total() if ctx.drum != null else 0.0
	var kinds := TierRewards.draw(TierRewards.candidates(psychosis, d.run.punch, d.run.drum_cut, _drum_base_cooldown()), count, rng)
	var spots := _reward_spots(kinds.size())
	var amounts: Array[float] = []
	for index in kinds.size():
		var pickup := RewardPickup.new()
		pickup.name = "Reward%d" % index
		pickup.reward = kinds[index]
		pickup.amount = TierRewards.amount(kinds[index], path)
		if kinds[index] == TierRewards.SCRAP:
			pickup.amount = tier_scrap(pickup.amount)
		pickup.position = ctx.arena.to_local(spots[index])
		ctx.arena.add_child(pickup)
		pickup.taken.connect(on_reward_taken)
		add_reward(pickup)
		amounts.append(pickup.amount)
	if not kinds.is_empty():
		d.rewards_offered.emit(kinds, amounts)


## Where the things of a choice stand: in a row across, ahead of the hero
## towards the middle of the room, each on free floor (else where he stands).
func _reward_spots(count: int) -> Array[Vector3]:
	var here := Flat.of(ctx.hero.global_position)
	var ahead := -here
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.5 else Vector3.FORWARD
	var across := ahead.cross(Vector3.UP)
	var out: Array[Vector3] = []
	for index in count:
		var side := across * (float(index) - float(count - 1) * 0.5) * REWARD_APART
		var spot := here
		for reach: float in [REWARD_AHEAD, REWARD_AHEAD * 0.5, 0.0]:
			var tried := here + ahead * reach + side
			# §8с.12: no thing of a choice on a belt or a press's plate.
			if ctx.arena.layout == null or ctx.arena.layout.is_free(Vector2(tried.x, tried.z), 0.6) and not ctx.arena.layout.on_machine(Vector2(tried.x, tried.z), RunDirector.MACHINE_CLEAR):
				spot = tried
				break
		out.append(spot)
	return out


func on_reward_taken(pickup: RewardPickup) -> void:
	if d.state != RunDirector.State.CLEARED or not _rewards.has(pickup):
		return
	give(pickup.reward, pickup.amount)
	# Taken one, the others are gone (rules §8а.9).
	drop_rewards()


## The reward of `kind` worth `value` on the hero and the run.
func give(kind: StringName, value: float) -> void:
	var health := ctx.fight.player_health()
	var given := value
	match kind:
		TierRewards.HEAL:
			ctx.rooms.heal(value)
		TierRewards.SCRAP:
			given = float(roundi(value))
			d.add_scrap(roundi(value))
		TierRewards.MAX_HP:
			# On player/max_hp: the hero follows it and heals by the gain.
			d.run.max_hp += value
		TierRewards.PUNCH:
			var before := d.run.punch
			d.run.punch = TierRewards.punch_after(d.run.punch, value)
			given = d.run.punch - before
			# §8ш.6: the tier's fists give way: the cap is one for both.
			d.run.punch_tier = minf(d.run.punch_tier, maxf(TierRewards.punch_cap() - d.run.punch, 0.0))
		TierRewards.PSYCHOSIS:
			given = ctx.drum.relieve(value) if ctx.drum != null else 0.0
		TierRewards.DRUM:
			var before_cut := d.run.drum_cut
			d.run.drum_cut = TierRewards.drum_cut_after(d.run.drum_cut, value, _drum_base_cooldown())
			given = d.run.drum_cut - before_cut
	apply_reward_modifiers()
	var text := Strings.of(CAPTION_SCRAP) % roundi(given) if kind == TierRewards.SCRAP else Strings.of(CAPTION_REWARD) % TierRewards.title(kind, value)
	Events.caption_requested.emit(text, Events.CAPTION_INFO)
	Events.reward_taken.emit(kind, given)


## The lasting rewards of the run on the knobs: the fists (fists/damage_scale)
## and the drum's recharge (drum/cooldown), as modifiers of TierRewards.SOURCE.
## Task 79.1: the run's armour (player/max_armor) too. Task 79.8 (as Upgrades.apply,
## 9401bb8b): Tuning's changes held through the clear and the add - player/max_hp no
## longer dips and comes back (a heal of run.max_hp at every reward), the armour no cut.
func apply_reward_modifiers() -> void:
	Tuning.hold_changes()
	clear_reward_modifiers()
	# §8ш.6: the off-shift's fists of this tier on top, within the same cap.
	if d.run.punch + d.run.punch_tier > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"fists/damage_scale", Tuning.Op.MUL, 1.0 + d.run.punch + d.run.punch_tier)
	if d.run.drum_cut > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"drum/cooldown", Tuning.Op.MUL, 1.0 - d.run.drum_cut)
	if d.run.max_hp > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"player/max_hp", Tuning.Op.ADD, d.run.max_hp)
	if d.run.armor > 0.0:
		Tuning.add_modifier(TierRewards.SOURCE, &"player/max_armor", Tuning.Op.ADD, d.run.armor)
	Tuning.release_changes()


func clear_reward_modifiers() -> void:
	Tuning.remove_modifiers(TierRewards.SOURCE)


## The drum's recharge before the rewards, s.
func _drum_base_cooldown() -> float:
	return Tuning.base(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"])


## The player leaves the room: the things of a choice not taken are gone.
func drop_rewards() -> void:
	for pickup in get_rewards():
		pickup.queue_free()
	_rewards.clear()


## A fighting room of the tier is cleared (§8б.17): its scrap (reward/scrap_*),
## an upgrade after every second (§8б.13), one more for each elite of the room
## past the augmentations of the tier (§8б.10, R-42: two choices then).
func tier_room_rewards() -> void:
	var type := d.room_type()
	if not Tiers.FIGHTING.has(type):
		return
	d.run.fighting_cleared += 1
	var scrap := roundi(tier_scrap(TierRewards.scrap_for(type)))
	# Rules §8в.12: in the loop with §8б x1.5 / x2 by psychosis as the room is cleared.
	var scale := ctx.drum.scrap_scale() if ctx.drum != null else 1.0
	if scrap > 0 and scale > 1.0 + 0.0001:
		_give_scaled_scrap(scrap, scale)
	elif scrap > 0:
		give(TierRewards.SCRAP, scrap)
	var every := maxi(roundi(Upgrades.tuned(&"reward/upgrade_every")), 1)
	lay_upgrades((1 if d.run.fighting_cleared % every == 0 else 0) + _bonus_upgrades)
	_bonus_upgrades = 0


## Rules §8с.6: a room's scrap on tier 2 t2/scrap times (rounded half up), tier 3
## t3/scrap (§8яэ.1); as it is on tier 1 and outside the tiers.
func tier_scrap(value: float) -> float:
	if d.run == null or d.run.tier == null or Tiers.def(d.run.level).base:
		return value
	return float(floori(value * Tiers.def(d.run.level).knob("scrap") + 0.5))


## Rules §8в.12 (R-51): `scrap` times `scale`, rounded half up, and its
## caption with the multiplier («ЛОМ ×2: +20»).
func _give_scaled_scrap(scrap: int, scale: float) -> void:
	var amount := floori(float(scrap) * scale + 0.5)
	d.add_scrap(amount)
	# §8яу.10: two places for ×1,25 (1,5 and 2 as they were).
	Events.caption_requested.emit(Strings.of(CAPTION_SCRAP_SCALED) % [Strings.decimal(scale, 0.01), amount], Events.CAPTION_INFO)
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
	if d.state == RunDirector.State.CHOOSE:
		out.append_array(_upgrade_offer)
	return out


## The upgrades the run has taken: id -> level (task 67; a rung, a crossing, a perk 1).
func taken_upgrades() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if d.run != null:
		out.merge(d.run.upgrades)
	return out


## What the run has taken, for the pause menu (§8б.22): a line per kind, empty when nothing.
## The augmentations are the drum's chambers, the passive ones said so.
func taken_text() -> String:
	var lines := PackedStringArray()
	var upgrades := Upgrades.list_text(taken_upgrades())
	if not upgrades.is_empty():
		lines.append(tr(&"RUN_TAKEN_UPGRADES") % upgrades)
	var augments := augments_text()
	if not augments.is_empty():
		lines.append(tr(&"RUN_TAKEN_AUGMENTS") % augments)
	return "\n".join(lines)


## The augmentations in the drum of the rewards (§8б.22), in chamber order:
## «Импульс Гарина» · «Кинетик» (пассивная); empty without the rewards' drum.
func augments_text() -> String:
	if ctx.drum == null or not ctx.drum.rewards():
		return ""
	var names := PackedStringArray()
	for id in ctx.drum.drum.module_ids():
		var def := ModuleDb.get_def(id)
		if def == null:
			continue
		names.append("«%s»%s" % [def.title, tr(&"RUN_TAKEN_PASSIVE") if def.passive else ""])
	return " · ".join(names)


## Puts the choice open now to `id`: the upgrade on the knobs, the game goes on.
## False (nothing changes) outside the choice and for an upgrade not on offer.
func take_upgrade(id: StringName) -> bool:
	if d.state != RunDirector.State.CHOOSE or not _upgrade_offer.has(id):
		return false
	var offered := _upgrade_offer.duplicate()
	# Task 67: the card at the level the choice brought it (new at 1, a held one up).
	d.run.upgrades[id] = maxi(int(d.run.upgrades.get(id, 0)), Upgrades.offered_level(id))
	Upgrades.offer_levels({})
	Styles.take(d.run, id)
	# On player/max_hp: the hero follows it and heals by the gain (the serum's +25).
	Upgrades.apply(d.run.upgrades)
	# §8яд (task 25): the serum is its +25 to player/max_hp alone (the hero heals by the gain).
	# §8яу.18: «Перепрошивка» overclocks the module under the hammer as it is taken; §8яц.4 the first psych card with no source too.
	var overclocked := Upgrades.PSYCH_CARDS.on_drum(d.run, id, ctx.drum.drum) if is_instance_valid(ctx.drum) else -1
	if d.teacher() != null:
		d.teacher().on_upgrade_taken(id)
	_upgrade_offer.clear()
	if is_instance_valid(_choosing):
		_upgrade_pickups.erase(_choosing)
		_choosing.queue_free()
	_choosing = null
	Events.caption_requested.emit(Strings.of(RunDirector.CAPTION_UPGRADE) % Upgrades.title_of(id), Events.CAPTION_INFO)
	caption_overclocked(overclocked)
	d.upgrade_taken.emit(id, offered)
	d.get_tree().paused = false
	d.set_state(RunDirector.State.CLEARED)
	return true


## Lays `count` upgrades at the free point of the room nearest its centre
## (§8б.13): the centre may be a kitchen's island or a bearing cover; nearest `centre`
## where given.
func lay_upgrades(count: int, centre: Vector2 = Vector2.ZERO) -> void:
	for index in count:
		var aim := centre + Vector2((float(index) - float(count - 1) * 0.5) * UPGRADE_APART, 0.0)
		var at := upgrade_spot(aim)
		var pickup := make_upgrade_pickup()
		pickup.name = "Upgrade%d" % index
		pickup.position = Vector3(at.x, 0.0, at.y)
		ctx.arena.add_child(pickup)
		pickup.taken.connect(on_upgrade_pickup_taken)
		add_upgrade_pickup(pickup)


## An upgrade's ration (§8б.13), not in the tree yet: its hologram's posters those of the upgrades the run may still
## draw, the teacher's perks of its pool among them (Upgrades.candidates).
func make_upgrade_pickup() -> UpgradePickup:
	var taken: Dictionary = {}
	if d.run != null:
		taken = d.run.upgrades
	var pickup := UpgradePickup.new()
	pickup.poster_ids = Upgrades.candidates(taken, ctx.purchases.run_perks.duplicate())
	return pickup


## Where an upgrade aimed at `aim` (the room's centre) lies (§8б.13): the free
## point nearest it that the camera sees - no wall or cover in the way south of
## it, where the camera looks from (the centre of a kitchen is its partition: the
## point north of it was hidden behind it); without one, the free point of the nav
## nearest it.
func upgrade_spot(aim: Vector2) -> Vector2:
	var layout := ctx.arena.layout
	if layout == null:
		return aim
	var best := Vector2.INF
	var steps := roundi(RunDirector.UPGRADE_SEARCH / UPGRADE_STEP)
	for row in range(-steps, steps + 1):
		for column in range(-steps, steps + 1):
			var point := aim + Vector2(column, row) * UPGRADE_STEP
			# §8с.12: no upgrade on a belt or a press's plate.
			if not layout.is_free(point, UPGRADE_CLEAR) or not seen(layout, point) or layout.on_machine(point, RunDirector.MACHINE_CLEAR):
				continue
			var nearer := point.distance_squared_to(aim) < best.distance_squared_to(aim) - 0.0001
			var as_near := absf(point.distance_squared_to(aim) - best.distance_squared_to(aim)) <= 0.0001 and point.y > best.y
			if best == Vector2.INF or nearer or as_near:
				best = point
	if best != Vector2.INF:
		return best
	return ctx.arena.nav.nearest_open(aim) if ctx.arena.nav != null else aim


## True when nothing stands between `point` and the camera: free floor every
## UPGRADE_STEP for UPGRADE_SEEN south of it (a wall's height hides about 2 m behind it).
static func seen(layout: RoomLayout, point: Vector2) -> bool:
	var steps := roundi(RunDirector.UPGRADE_SEEN / UPGRADE_STEP)
	for step in range(1, steps + 1):
		if not layout.is_free(point + Vector2(0.0, UPGRADE_STEP * step), 0.3):
			return false
	return true


## E by an upgrade in a cleared room: the choice of three, the game standing still.
func on_upgrade_pickup_taken(pickup: UpgradePickup) -> void:
	if d.state != RunDirector.State.CLEARED or not _upgrade_pickups.has(pickup):
		return
	# Rules §8л.12: the teacher's perks of the run's pool join the draw.
	var ids := Styles.draw_upgrades(d.run, d.run.rng(RunDirector.STREAM_UPGRADE + next_upgrade_draw()), ctx.purchases.run_perks)
	if ids.is_empty():
		_upgrade_pickups.erase(pickup)
		pickup.queue_free()
		return
	roll_levels(ids)
	open_upgrade_choice(ids, pickup)


## The player leaves the room: the upgrades not taken are gone.
func drop_upgrades() -> void:
	for pickup in get_upgrade_pickups():
		pickup.queue_free()
	_upgrade_pickups.clear()
	_choosing = null
	_upgrade_offer.clear()


## An augmentation of an elite opened (taken or «В ЛОМ», §8б.7): the first
## aug/per_tier of the tier are augmentations, the elites after them upgrades.
func count_augment_taken() -> void:
	if d.run != null:
		d.run.augments_taken += 1


## What an elite whose augmentation is due drops (§8б.7): the container of an
## augmentation where it died - in front of the shaft's edge when it went down
## (as a module, §8.9).
func elite_drop(enemy: Node3D, hit: HitInfo) -> void:
	if not is_instance_valid(enemy) or not d.has_drum():
		return
	var pickup := AugmentPickup.new()
	pickup.name = "Augment%d" % _augment_pickups.size()
	pickup.position = ctx.arena.to_local(ctx.purchases.drop_point(enemy.global_position, hit))
	ctx.arena.add_child(pickup)
	pickup.taken.connect(on_augment_pickup_taken)
	add_augment_pickup(pickup)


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
	if d.state == RunDirector.State.CHOOSE:
		out.append_array(_augment_offer)
	return out


## Rules §8яу.5 (task 50): those of the offer drawn overclocked (CHOOSE); empty outside it.
func offered_overclocked() -> Array[StringName]:
	var out: Array[StringName] = []
	if d.state == RunDirector.State.CHOOSE:
		out.append_array(_augment_overclocked.filter(func(id: StringName) -> bool: return _augment_offer.has(id)))
	return out


## Rules §8яу.5: the chance a card of an augmentation's choice in the room now comes
## overclocked - by the tier, more in a risky room (Overclock.chance): the flats'
## extra elite (TierPlan's edit: an elite room by the flats' path) or a decree's room.
func overclock_chance() -> float:
	return OVERCLOCK.chance(d.run.level if d.run != null else 1, risky_room())


## §8яу.5, 27: the room's a risk - the flats' extra elite (beyond two, §8б.10) or a
## decree's (task 67: its choice a level higher, roll_levels).
func risky_room() -> bool:
	var risky := d.decree_id() != &""
	if d.run != null and d.run.tier != null and d.run.room >= 1 and d.run.room <= d.run.tier.rooms.size():
		var room: Dictionary = d.run.tier.rooms[d.run.room - 1]
		risky = risky or (room.get("type", &"") == Tiers.ELITE and String(room.get("by_path", "")) == String(Tiers.FLATS))
		risky = risky or StringName(room.get("decree", &"")) != &""
	return risky


## Task 67 (the rarity's guarantees become a level): the open choice's levels, each
## card's (Upgrades.offer_levels) - a held one a level up, a new one at 1; a choice in
## a risky room, on the stairs after a boss (§8с.14, task 51.7) and after
## an easter (§8яяа.2: «карта уровнем выше»)
## `level/risk_step` higher; «Допуск» a level higher by `level/blat_step` a step (its
## draw the run's); never past a card's cap (CardLevels.offer_level).
func roll_levels(ids: Array[StringName]) -> void:
	var levels := {}
	if d.run == null:
		Upgrades.offer_levels(levels)
		return
	var rng := d.run.rng(RunDirector.STREAM_UPGRADE + 500 + _upgrades_drawn + ctx.purchases.rerolls_used * 7)
	var risk := risky_room() or [Tiers.STAIRWAY, RunContext.DoorsPart.EasterPart.EXIT].has(d.room_type())
	var step := roundi(Upgrades.LEVELS.tuned(&"level/risk_step")) if risk else 0
	var blat := Upgrades.LEVELS.tuned(&"level/blat_step") * MetaPerks.steps_acting(&"blat")
	for id in ids:
		var more := 1 if blat > 0.0 and rng.randf() < blat else 0
		levels[id] = Upgrades.LEVELS.offer_level(id, int(d.run.upgrades.get(id, 0)), step + more)
	Upgrades.offer_levels(levels)


## The chambers `id` may go into now (§8б.9): an empty one while there is one,
## else any. The storekeeper's exchange (§8ш.3): only a
## chamber holding an augmentation, empty ones left or not (Drum.can_exchange).
## The circle's screen shows these (RunOverlay._open_chambers).
func augment_chambers(id: StringName) -> Array[int]:
	var out: Array[int] = []
	if ctx.drum == null:
		return out
	if _augment_swap:
		for chamber in ctx.events.augment_chambers_held():
			if ctx.drum.drum.can_exchange(chamber, id):
				out.append(chamber)
		return out
	for chamber in ctx.drum.drum.chamber_count():
		if ctx.drum.can_install(chamber, id):
			out.append(chamber)
	return out


## Puts the augmentation on offer `id` into `chamber` (§8б.9); what it replaces
## goes to scrap (+reward/module_scrap). False (nothing changes) outside the
## choice, for one not on offer and a chamber it may not go into. A boss's trophy
## (§8яф.2) goes into its slot whatever `chamber` says (_take_trophy).
func take_augment(id: StringName, chamber: int) -> bool:
	if d.state == RunDirector.State.CHOOSE and _augment_offer.has(id) and ModuleDb.is_trophy(id):
		return _take_trophy(id)
	if d.state == RunDirector.State.CHOOSE and _augment_offer.has(id) and is_raise(id):
		return _raise_augment(id)
	if d.state != RunDirector.State.CHOOSE or not _augment_offer.has(id) or not augment_chambers(id).has(chamber):
		return false
	var offered := _augment_offer.duplicate()
	# §8яу.2: an overclocked card goes into the chamber overclocked.
	var hot := _augment_overclocked.has(id)
	var replaced := ctx.drum.exchange(chamber, id, hot) if _augment_swap else ctx.drum.install(chamber, id, hot)
	Styles.take(d.run, id)
	# §8ш.3: the storekeeper's exchange - the old one his, no scrap for it.
	if replaced != ModuleDb.NONE and not _augment_swap:
		d.add_scrap(roundi(TierRewards.tuned(&"reward/module_scrap")))
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT) % (def.title if def != null else String(id)), Events.CAPTION_INFO)
	_end_augment_choice()
	d.augment_taken.emit(id, offered, chamber, replaced)
	return true


## Rules §8яф.2-5 (task 55): the boss's trophy on offer `id` into its boss's slot of
## the drum (DrumController.take_trophy) - no chamber chosen, nothing replaced, no
## style's card (it counts to no style and brings no rung). augment_taken with no
## chamber (-1). False, nothing changed, when its slot may not take it.
func _take_trophy(id: StringName) -> bool:
	var offered := _augment_offer.duplicate()
	if ctx.drum == null or ctx.drum.take_trophy(id) < 0:
		return false
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.of(CAPTION_TROPHY) % (def.title if def != null else String(id)), Events.CAPTION_INFO)
	_end_augment_choice()
	d.augment_taken.emit(id, offered, -1, ModuleDb.NONE)
	return true


## Task 67.3б: `id` of the choice open now is a held augment's next level («ур. N+1»).
func is_raise(id: StringName) -> bool:
	return ctx.drum != null and LEVELS.is_raise(ctx.drum.drum, _augment_swap, id)


## Task 67.3б: a held augment one level up (Drum.raise_level, its ceiling
## ModuleLevels.cap) - no chamber chosen, nothing replaced, no style's card (a level
## is no new card). augment_taken with no chamber (-1). False, nothing changed, when
## it may not go up.
func _raise_augment(id: StringName) -> bool:
	var offered := _augment_offer.duplicate()
	if not ctx.drum.drum.raise_level(id, LEVELS.cap(id)):
		return false
	var def := ModuleDb.get_def(id)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_LEVEL) % [def.title if def != null else String(id), ctx.drum.drum.level_of(id)], Events.CAPTION_INFO)
	Events.drum_changed.emit()
	_end_augment_choice()
	d.augment_taken.emit(id, offered, -1, ModuleDb.NONE)
	return true


## «В ЛОМ» (§8б.9): none of the three, +reward/module_scrap. False outside the
## choice - and in the storekeeper's exchange (§8ш.3: a new one for the old,
## nothing for it; the lead, task 30.1: no free scrap): leave_augments() there.
func scrap_augments() -> bool:
	if d.state != RunDirector.State.CHOOSE or _augment_offer.is_empty() or _augment_swap:
		return false
	var offered := _augment_offer.duplicate()
	var scrap := roundi(TierRewards.tuned(&"reward/module_scrap"))
	d.add_scrap(scrap)
	Events.caption_requested.emit(Strings.of(CAPTION_AUGMENT_SCRAP) % scrap, Events.CAPTION_INFO)
	_end_augment_choice()
	d.augment_taken.emit(&"", offered, -1, ModuleDb.NONE)
	return true


## The storekeeper's exchange declined (Esc on its cards, §8ш.3): none taken,
## the drum's as it was, no scrap; the room goes on. False outside the exchange.
func leave_augments() -> bool:
	if not is_augment_exchange():
		return false
	var offered := _augment_offer.duplicate()
	_end_augment_choice()
	d.augments_left.emit(offered)
	return true


## E by a container (§8б.7): in a fight it waits; in a cleared room it is
## opened - one of the tier's augmentations spent, whatever is chosen - and the
## choice of three stands the game still.
func on_augment_pickup_taken(pickup: AugmentPickup) -> void:
	if not _augment_pickups.has(pickup):
		return
	if d.state == RunDirector.State.FIGHT:
		Events.caption_requested.emit(Strings.of(RunDirector.CAPTION_AUGMENT_AFTER_FIGHT), Events.CAPTION_INFO)
		return
	if d.state != RunDirector.State.CLEARED or ctx.drum == null:
		return
	# Rules §8щ.1: a boss's trophy - its three, no tier's augmentation spent;
	# §8яф.3: none while its boss's slot of the drum is taken (one trophy a boss).
	if pickup.trophy:
		var trophies: Array[StringName] = []
		for id in ModuleDb.trophies_of_tier(d.run.level):
			if ctx.drum.drum.can_take_trophy(id):
				trophies.append(id)
		if trophies.is_empty():
			_augment_pickups.erase(pickup)
			pickup.queue_free()
			return
		# §8яу.5: a boss's trophies never overclocked.
		open_augment_choice(trophies, [] as Array[StringName], false, pickup)
		return
	# Rules §8л.10: the active ones of the run's pool (fixed at the shelter's door).
	var hot: Array[StringName] = []
	var ids := Augments.draw_offer(ctx.drum.drum, d.run.rng(RunDirector.STREAM_AUGMENT + next_augment_draw()), 3,
		ctx.purchases.run_pool, Styles.leading(d.run), 1, overclock_chance(), hot, Styles.modules_only(d.run))
	count_augment_taken()
	if ids.is_empty():
		_augment_pickups.erase(pickup)
		pickup.queue_free()
		return
	open_augment_choice(ids, hot, false, pickup)


func _end_augment_choice() -> void:
	_augment_offer.clear()
	_augment_overclocked.clear()
	_augment_swap = false
	if is_instance_valid(_augment_choosing):
		_augment_pickups.erase(_augment_choosing)
		_augment_choosing.queue_free()
	_augment_choosing = null
	d.get_tree().paused = false
	d.set_state(RunDirector.State.CLEARED)


## The player leaves the room: the containers not opened are gone (§8б.7; not
## spent - the next elite gives the augmentation).
func drop_augments() -> void:
	for pickup in get_augment_pickups():
		pickup.queue_free()
	_augment_pickups.clear()
	_augment_choosing = null
	_augment_offer.clear()
	_augment_overclocked.clear()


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


## An elite of the room past the augmentations of the tier (§8б.10): one more upgrade when the room is cleared.
func add_bonus_upgrade() -> void:
	_bonus_upgrades += 1


## A new room: its draws of upgrades counted from 0, no elite's upgrade owed.
func new_room() -> void:
	_upgrades_drawn = 0
	_bonus_upgrades = 0


## Rules §8б.13: the choice of upgrades `ids` opened, the game standing still (CHOOSE); `pickup` the card that opened
## it (gone once one is taken), null for a deal's or a swap's. Its levels are set before (roll_levels, a swap's own).
func open_upgrade_choice(ids: Array[StringName], pickup: UpgradePickup = null) -> void:
	_choosing = pickup
	_upgrade_offer = ids
	d.set_state(RunDirector.State.CHOOSE)
	d.get_tree().paused = true
	d.upgrade_offered.emit(ids.duplicate())


## The open choice's cards are `ids` now («Перебросить»); their levels are set apart (roll_levels).
func offer_upgrades(ids: Array[StringName]) -> void:
	_upgrade_offer = ids


## Rules §8б.7: the choice of augmentations `ids` opened, the game standing still (CHOOSE): `hot` those drawn
## overclocked (§8яу.5), `swap` the storekeeper's exchange (§8ш.3), `pickup` the container that opened it (gone once
## the choice ends), null for a deal's.
func open_augment_choice(ids: Array[StringName], hot: Array[StringName], swap: bool = false, pickup: AugmentPickup = null) -> void:
	_augment_choosing = pickup
	_augment_swap = swap
	_augment_offer = ids
	_augment_overclocked = hot
	d.set_state(RunDirector.State.CHOOSE)
	d.get_tree().paused = true
	d.augment_offered.emit(ids.duplicate())


## True while the augmentations on offer are the storekeeper's exchange (§8ш.3).
func is_augment_exchange() -> bool:
	return d.state == RunDirector.State.CHOOSE and _augment_swap and not _augment_offer.is_empty()

## Task 83 (rules §8яяа): the easter rooms in a run - the director's part. The rules of
## when and where are EasterRooms' (run/easter/easter_rooms.gd), the Zone's own the
## field's (run/easter/zone_field.gd).
##   The door: a room whose one way on leads to a plain fight (EasterRooms.fits) opens
##     its second door place too - KIND_DOOR, «Проход запрещён», the nut's stencil - in
##     the tier its easter was drawn for (`easter/chance`, `easter/force`), from the
##     drawn room on; at most one a run (RunState.easter keeps it). Through it the easter
##     takes that fight's place: the run's room counts on past it.
##   The easter (the Zone): no enemy, no music; its way out (KIND_OUT) leads to the
##     exit room with the rewards. Another easter's room is its own script's (EasterRooms
##     ROOMS "room": a Node, begin(part) builds its room by build_room() and ends it by
##     finish(won); stop(); caught(hit) - true when a death in it is its own business);
##     none - a stub: straight to the exit room, no reward. With `easter/force` 1 a tier
##     each shows its own (EasterRooms.may_show).
##   The death in it is none of the run's: Health.before_death is the part's there - the
##     hero stands up in the exit room with the health he came in with; no life of
##     «Вторая попытка» spent, no revive scene. Won or not, the hero comes to the exit room
##     with his health of the way in (the author, 20.12: a bonus room). The exit room: as a rest with no heal and
##     no psychosis taken (the author: «комната типа отдыха (без восстановления хп)»);
##     its door on to the tier's next room, as ever. Won: the same room, the rewards -
##     one of three: a card a level higher (UpgradePickup, `level/risk_step` as the stairs'),
##     big scrap (`zone/scrap`), «настоящее желание» - hidden till taken: one more life.
##   The run's log: Events.easter_logged - the door shown, the way in, the end (its
##     outcome, its seconds), the reward.
## DoorsPart's hooks call open_door() and on_door(); RunDirector.room_type() asks room_type().
## No class_name: RunDirector.EasterPart.
extends RefCounted

const RULES := preload("res://run/easter/easter_rooms.gd")
const ROOM := preload("res://rooms/zone_room.gd")
const FIELD := preload("res://run/easter/zone_field.gd")
## The doors: into an easter, the Zone's way out to the rewards.
const KIND_DOOR := &"easter"
const KIND_OUT := &"easter_out"
## RunDirector.room_type() in the Zone and in the exit room.
const ZONE := &"easter_zone"
const EXIT := &"easter_room"
## The room type of an easter: "easter_" and its id (type_of(); the Zone's ZONE).
const TYPE_PREFIX := "easter_"
## The nut's stencil before the easter's door (art/ui/door_stencils/nut.png).
const SIGN := &"nut"
const DOOR_KEY := &"EASTER_DOOR"
const OUT_KEY := &"ZONE_EXIT"
const ZONE_NAME := &"ZONE_NAME"
const ROOM_NAME := &"ZONE_ROOM_NAME"
const HINT_KEY := &"ZONE_HINT"
const BACK_KEY := &"ZONE_CAPTION_BACK"
const WON_KEY := &"ZONE_CAPTION_WON"
const SCRAP_KEY := &"ZONE_SCRAP"
const WISH_KEY := &"ZONE_WISH"
const WISH_OPEN_KEY := &"ZONE_WISH_OPEN"
## The reward kinds of the room (the log's): the card, the scrap, the wish.
const CARD := &"card"
const WISH := &"wish"
## The room line's place key in the room's info (RunOverlay).
const PLACE := "place"
## The room's info false: no «волна N/M» in the room line though a wave runs (the
## Corridor's one endless wave is its music's, RunOverlay).
const WAVE_LINE := "wave_line"
const TUNING: Dictionary[StringName, float] = {
	## The big scrap of the room after the Zone (before tier 2's t2/scrap).
	&"zone/scrap": 60.0,
}

var d: RunDirector
var ctx: RunContext
## &"" outside; ZONE in the easter; EXIT in the exit room.
var active: StringName = &""
## The easter under way (EasterRooms' id).
var id: StringName = &""
var field: Node3D
var _entry_hp: float = 0.0
var _entered_ms: int = 0
var _death_before: Callable = Callable()
var _leaving: bool = false
## The run the easter under way is of (a new run leaves it behind: reset()).
var _run: RunState


func _init(director: RunDirector) -> void:
	d = director
	ctx = d.ctx
	RULES.register()
	FIELD.register()
	for key: StringName in TUNING:
		tuned(key)
	d.room_started.connect(_on_room_started)
	d.state_changed.connect(_drop_stale.unbind(1))


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The room type of the easter's rooms (type_of(), EXIT); &"" outside them.
func room_type() -> StringName:
	_drop_stale()
	return active


## The room type of easter `easter` (ZONE for the Zone).
static func type_of(easter: StringName) -> StringName:
	return StringName(TYPE_PREFIX + String(easter))


## True in an easter itself (not in its exit room, not outside).
func in_easter() -> bool:
	_drop_stale()
	return active != &"" and active != EXIT


## Nothing of an easter kept: its room's script stopped and gone, the hero's say at
## death his own, the part outside. For a new run begun inside one (the director's
## state changed under another run; _drop_stale) and a room of the director's built
## over it (_on_room_started).
func reset() -> void:
	if is_instance_valid(field):
		if field.has_method(&"stop"):
			field.call(&"stop")
		field.queue_free()
	field = null
	var health := ctx.fight.player_health() if is_instance_valid(d) else null
	if health != null and health.before_death == Callable(self, &"_caught"):
		health.before_death = _death_before
	_death_before = Callable()
	active = &""
	id = &""
	_leaving = false
	_run = null


func _drop_stale() -> void:
	if active != &"" and (d.run == null or d.run != _run):
		reset()


## A room built not by this part while in an easter (a new run's, F1's): out of it.
func _on_room_started(info: Dictionary) -> void:
	if active != &"" and not info.has("easter"):
		reset()


## True when the doors `doors` of the room under way show the easter's door now.
func door_due(doors: Array[Door]) -> bool:
	_drop_stale()
	if active != &"" or d.run == null or d.run.tier == null or not RULES.may_show(d.run.easter, d.run.level) or doors.size() < 2:
		return false
	if doors[1].is_open() or doors[1].is_locked():
		return false
	if RULES.of_tier(d.run.level) == &"" or not RULES.drawn(d.run.run_seed, d.run.level):
		return false
	if d.run.room < RULES.from_room(d.run.run_seed, d.run.level, d.run.tier.size()):
		return false
	return RULES.fits(d.run.tier, d.run.room)


## DoorsPart.open_doors: the easter's door in the second place when due.
func open_door(doors: Array[Door]) -> void:
	if not door_due(doors):
		return
	var easter := RULES.of_tier(d.run.level)
	d.run.easter = {"id": easter, "tier": d.run.level, "room": d.run.room}
	var door := doors[1]
	if not door.entered.is_connected(ctx.doors.on_door_entered):
		door.entered.connect(ctx.doors.on_door_entered)
	door.open(KIND_DOOR, Strings.of(DOOR_KEY), SIGN)
	_log({"step": "door", "easter": String(easter)})


## DoorsPart.on_door_entered: true when the door was the easter's (handled here).
func on_door(kind: StringName) -> bool:
	_drop_stale()
	if kind == KIND_DOOR and active == &"":
		enter(StringName(d.run.easter.get("id", RULES.of_tier(d.run.level))))
		return true
	if kind == KIND_OUT and in_easter():
		if not _leaving:
			Events.door_taken.emit(kind)
		finish(true)
		return true
	if active == EXIT:
		active = &""
	return false


## Into easter `easter` (its door; a test's): the fight it replaces counted past, the
## hero's health and his say at death kept for the way out.
func enter(easter: StringName) -> void:
	if d.run == null or d.run.tier == null:
		return
	id = easter
	_run = d.run
	if d.run.easter.is_empty() or int(d.run.easter.get("tier", 0)) != d.run.level:
		d.run.easter = {"id": easter, "tier": d.run.level, "room": d.run.room}
	d.run.easter["entered"] = true
	Events.door_taken.emit(KIND_DOOR)
	ctx.purchases.drop_pickups()
	ctx.rewards.drop_rewards()
	ctx.rewards.drop_upgrades()
	ctx.rewards.drop_augments()
	ctx.decrees.end_decree()
	d.run.room += 1
	var health := ctx.fight.player_health()
	_entry_hp = health.hp if health != null else 0.0
	if health != null:
		_death_before = health.before_death
		health.before_death = _caught
	_entered_ms = Time.get_ticks_msec()
	_leaving = false
	active = type_of(easter)
	_log({"step": "enter", "easter": String(easter), "hp": RunLog._round(_entry_hp)})
	ctx.doors.through_dark(_start_room)


## The easter's room: the Zone the part's own; another its script's (begin(part)); a
## stub's none - the exit room at once, no reward.
func _start_room() -> void:
	if id == RULES.ZONE:
		_start_zone()
		return
	var path := RULES.room_of(id)
	if path == "" or not ResourceLoader.exists(path):
		_leaving = true
		_start_exit(false)
		return
	field = (load(path) as GDScript).new()
	ctx.arena.add_child(field)
	field.call(&"begin", self)
	ctx.fight.update_drum()


## An easter's room built by its script: `layout`, its place's name key `place`;
## `info` more of the room's info (WAVE_LINE).
func build_room(layout: RoomLayout, place: StringName, info: Dictionary = {}) -> void:
	_build(layout, active, place, info)


## The easter over: won - the exit room with the rewards; else the exit room bare (the
## health of the way in is the death's, _caught). Once.
func finish(won: bool) -> void:
	if _leaving or not in_easter():
		return
	_leaving = true
	if is_instance_valid(field):
		field.call(&"stop")
	ctx.doors.through_dark(_start_exit.bind(won))


func _start_zone() -> void:
	var seed := hash([d.run.run_seed, d.run.level, &"zone"])
	var layout := ROOM.make_zone(seed)
	_build(layout, ZONE, ZONE_NAME)
	field = FIELD.new()
	ctx.arena.add_child(field)
	field.call(&"setup", layout, seed, ctx.hero)
	for door in ctx.arena.get_doors():
		if not door.entered.is_connected(ctx.doors.on_door_entered):
			door.entered.connect(ctx.doors.on_door_entered)
		door.open(KIND_OUT, Strings.of(OUT_KEY), Door.KIND_NEXT)
	Events.caption_requested.emit(Strings.of(HINT_KEY), Events.CAPTION_INFO)
	ctx.fight.update_drum()


## Health.before_death in the easter: no death - the hero up with his health of the way
## in, into the exit room (no reward).
func _caught(hit: HitInfo) -> bool:
	if not in_easter():
		return false
	# An easter's own say first (the Night shift's tries).
	if is_instance_valid(field) and field.has_method(&"caught") and bool(field.call(&"caught", hit)):
		return true
	var health := ctx.fight.player_health()
	if health != null:
		health.hp = maxf(_entry_hp, Health.NON_LETHAL_FLOOR)
		health.changed.emit(health.hp, health.max_hp)
	finish(false)
	return true


## The exit room: the hero's say at death his own again, his health of the way in back
## whatever the end (the author: «в случае победы выходить с тем же хп с которым и
## зашел»); won - the rewards.
func _start_exit(won: bool) -> void:
	var health := ctx.fight.player_health()
	if health != null:
		health.before_death = _death_before
		_restore_entry_hp(health)
	_death_before = Callable()
	var back: Variant = field.get(&"back_key") if is_instance_valid(field) else null
	if is_instance_valid(field):
		field.queue_free()
	field = null
	ctx.rewards.drop_rewards()
	ctx.rewards.drop_upgrades()
	_build(ROOM.make_room(), EXIT, ROOM_NAME)
	if won:
		_lay_rewards()
	for door in ctx.arena.get_doors():
		if not door.entered.is_connected(ctx.doors.on_door_entered):
			door.entered.connect(ctx.doors.on_door_entered)
		door.open(Door.KIND_NEXT, Strings.of(RunDirector.LABEL_NEXT), ctx.doors.sign_of(Door.KIND_NEXT))
	d.doors_opened.emit([Door.KIND_NEXT] as Array[StringName])
	var seconds := float(Time.get_ticks_msec() - _entered_ms) / 1000.0
	_log({"step": "end", "easter": String(id), "outcome": "win" if won else "death", "sec": RunLog._round(seconds), "hp": RunLog._round(health.hp if health != null else 0.0)})
	Events.caption_requested.emit(Strings.of(WON_KEY if won else (StringName(back) if back is StringName else BACK_KEY)), Events.CAPTION_INFO)
	ctx.fight.update_drum()


## The hero's health as he came in: never over his most (it may have dropped since),
## never under the floor of a caught death.
func _restore_entry_hp(health: Health) -> void:
	if health.is_dead():
		return
	health.hp = clampf(_entry_hp, minf(Health.NON_LETHAL_FLOOR, health.max_hp), health.max_hp)
	health.changed.emit(health.hp, health.max_hp)


## A room of the easter built, the hero in it, its info told; no fight, no heal.
func _build(layout: RoomLayout, type: StringName, place: StringName, more: Dictionary = {}) -> void:
	active = type
	ctx.talks.drop_allies()
	ctx.purchases.drop_pickups()
	ctx.arena.build(layout)
	ctx.doors.announce_intruder()
	if ctx.hero.has_method(&"teleport"):
		ctx.hero.call(&"teleport", ctx.arena.get_player_spawn())
	else:
		ctx.hero.global_position = ctx.arena.get_player_spawn()
	d._room_waves = []
	d._room_info = {
		"level": d.run.level, "room": d.run.room, "rooms": d.run.tier.size(), "levels": maxi(d.run.level, d.last_tier()),
		"fight": false, "kind": type, "choice": false, "layout": layout.id, "waves": 0,
		"type": type, "path": d.run.path, "place_path": d.run.path, "template": layout.id, "mirrored": false,
		"tier_room": d.run.room, "tier_rooms": d.run.tier.size(), "second_half": false,
		"next_type": d.run.tier.type_of(d.run.room + 1), PLACE: place, "easter": id,
	}
	d._room_info.merge(more, true)
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	Events.tier_room_started.emit(d._room_info.duplicate())
	d.set_state(RunDirector.State.CLEARED)
	d.room_started.emit(d._room_info.duplicate())


## The three rewards in a row: the card, the big scrap, the hidden wish.
func _lay_rewards() -> void:
	var card := ctx.rewards.make_upgrade_pickup()
	card.name = "EasterCard"
	card.position = Vector3(ROOM.REWARDS[0].x, 0.0, ROOM.REWARDS[0].y)
	ctx.arena.add_child(card)
	card.taken.connect(_on_card)
	d._upgrade_pickups.append(card)
	var scrap := RewardPickup.new()
	scrap.name = "EasterScrap"
	scrap.reward = TierRewards.SCRAP
	scrap.amount = d.tier_scrap(tuned(&"zone/scrap"))
	scrap.title_key = SCRAP_KEY
	scrap.parcel = true
	scrap.position = Vector3(ROOM.REWARDS[1].x, 0.0, ROOM.REWARDS[1].y)
	var wish := RewardPickup.new()
	wish.name = "EasterWish"
	wish.reward = WISH
	wish.amount = 1.0
	wish.title_key = WISH_KEY
	wish.position = Vector3(ROOM.REWARDS[2].x, 0.0, ROOM.REWARDS[2].y)
	for pickup: RewardPickup in [scrap, wish]:
		ctx.arena.add_child(pickup)
		pickup.taken.connect(_on_reward)
		d._rewards.append(pickup)


## The card: the others gone, its choice of three (a level higher: rewards.gd roll_levels).
func _on_card(pickup: UpgradePickup) -> void:
	if d.state != RunDirector.State.CLEARED or not d._upgrade_pickups.has(pickup):
		return
	ctx.rewards.drop_rewards()
	_log({"step": "reward", "easter": String(id), "reward": String(CARD)})
	ctx.rewards.on_upgrade_pickup_taken(pickup)


## The scrap or the wish: the others gone, it given.
func _on_reward(pickup: RewardPickup) -> void:
	if d.state != RunDirector.State.CLEARED or not d._rewards.has(pickup):
		return
	var kind := pickup.reward
	var amount := pickup.amount
	ctx.rewards.drop_upgrades()
	ctx.rewards.drop_rewards()
	if kind == WISH:
		_grant_wish()
	else:
		ctx.rewards.give(kind, amount)
	_log({"step": "reward", "easter": String(id), "reward": String(kind), "amount": RunLog._round(amount)})


## «Настоящее желание» opened: one more life this run («Вторая попытка»'s, player_revive.gd).
func _grant_wish() -> void:
	var revive: Variant = ctx.hero.get(&"revive")
	if revive is Object and (revive as Object).has_method(&"give"):
		(revive as Object).call(&"give", int((revive as Object).get(&"lives")) + 1)
	Events.caption_requested.emit(Strings.of(WISH_OPEN_KEY), Events.CAPTION_INFO)
	Events.reward_taken.emit(WISH, 1.0)


func _log(fields: Dictionary) -> void:
	fields["level"] = d.run.level if d.run != null else 0
	Events.easter_logged.emit(fields)

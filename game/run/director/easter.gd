## The easter rooms of a run (rules §8яяа), the director's part: the easter's door, its room (the Zone or its own
## script's), the exit room with the rewards. When and where are EasterRooms', the Zone's field zone_field.gd's.
## A death inside is none of the run's: the hero comes to the exit room with the health he came in with. A service of
## the run (docs/engineering.md §14 П1, П6): it sees its port (EasterPort) - its rooms' scripts see it too -, names no
## director and no neighbour; the rooms it starts it tells by its signals.
extends RefCounted

## An easter's room begins (the director's room_started).
signal room_started(info: RoomInfo)
## Its exit room's way on is open (the director's doors_opened).
signal doors_opened(kinds: Array[StringName])

const RULES := preload("res://run/easter/easter_rooms.gd")
const ROOM := preload("res://rooms/zone_room.gd")
const FIELD := preload("res://run/easter/zone_field.gd")
const HUNDREDTHS := preload("res://core/hundredths.gd")
## The doors: into an easter, the Zone's way out to the rewards.
const KIND_DOOR := &"easter"
const KIND_OUT := &"easter_out"
## The director's room_type() in the Zone and in the exit room.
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
## The room's info false (RoomInfo.wave_line): no «волна N/M» in the room line though a wave runs (the
## Corridor's one endless wave is its music's, RunOverlay); a key of build_room's `info`.
const WAVE_LINE := "wave_line"
const TUNING: Dictionary[StringName, float] = {
	## The big scrap of the room after the Zone (before tier 2's t2/scrap).
	&"zone/scrap": 60.0,
}

const EasterPort := preload("res://run/director/easter_port.gd")
const State := EasterPort.LIVE.State

var port: EasterPort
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


func _init(p_port: EasterPort) -> void:
	port = p_port
	RULES.register()
	FIELD.register()
	for key: StringName in TUNING:
		tuned(key)
	port.live.room_started.connect(_on_room_started)
	port.live.state_changed.connect(_drop_stale.unbind(1))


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
	var health := port.player_health() if is_instance_valid(port.live) else null
	if health != null and health.before_death == Callable(self, &"_caught"):
		health.before_death = _death_before
	_death_before = Callable()
	active = &""
	id = &""
	_leaving = false
	_run = null


func _drop_stale() -> void:
	var run := port.live.run
	if active != &"" and (run == null or run != _run):
		reset()


## A room built not by this part while in an easter (a new run's, F1's): out of it.
func _on_room_started(info: RoomInfo) -> void:
	if active != &"" and info.easter == &"":
		reset()


## True when the doors `doors` of the room under way show the easter's door now.
func door_due(doors: Array[Door]) -> bool:
	var run := port.live.run
	var plan := port.scene.plan()
	_drop_stale()
	if active != &"" or run == null or plan == null or not RULES.may_show(run.easter, run.level) or doors.size() < 2:
		return false
	if doors[1].is_open() or doors[1].is_locked():
		return false
	if RULES.of_tier(run.level) == &"" or not RULES.drawn(run.run_seed, run.level):
		return false
	if run.room < RULES.from_room(run.run_seed, run.level, plan.size()):
		return false
	return RULES.fits(plan, run.room)


## DoorsPart.open_doors: the easter's door in the second place when due.
func open_door(doors: Array[Door]) -> void:
	var run := port.live.run
	if not door_due(doors):
		return
	var easter := RULES.of_tier(run.level)
	run.easter = {"id": easter, "tier": run.level, "room": run.room}
	var door := doors[1]
	if not door.entered.is_connected(port.on_door_entered):
		door.entered.connect(port.on_door_entered)
	door.open(KIND_DOOR, Strings.of(DOOR_KEY), SIGN)
	_log({"step": "door", "easter": String(easter)})


## DoorsPart.on_door_entered: true when the door was the easter's (handled here).
func on_door(kind: StringName) -> bool:
	var run := port.live.run
	_drop_stale()
	if kind == KIND_DOOR and active == &"":
		enter(StringName(run.easter.get("id", RULES.of_tier(run.level))))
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
	var run := port.live.run
	if run == null or port.scene.plan() == null:
		return
	id = easter
	_run = run
	if run.easter.is_empty() or int(run.easter.get("tier", 0)) != run.level:
		run.easter = {"id": easter, "tier": run.level, "room": run.room}
	run.easter["entered"] = true
	Events.door_taken.emit(KIND_DOOR)
	port.drop_pickups()
	port.drop_rewards()
	port.drop_upgrades()
	port.drop_augments()
	port.end_decree()
	run.room += 1
	var health := port.player_health()
	_entry_hp = health.hp if health != null else 0.0
	if health != null:
		_death_before = health.before_death
		health.before_death = _caught
	_entered_ms = Time.get_ticks_msec()
	_leaving = false
	active = type_of(easter)
	_log({"step": "enter", "easter": String(easter), "hp": HUNDREDTHS.of(_entry_hp)})
	port.through_dark(_start_room)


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
	port.scene.arena().add_child(field)
	field.call(&"begin", self)
	port.update_drum()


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
	port.through_dark(_start_exit.bind(won))


func _start_zone() -> void:
	var run := port.live.run
	var arena := port.scene.arena()
	var seed := hash([run.run_seed, run.level, &"zone"])
	var layout := ROOM.make_zone(seed)
	_build(layout, ZONE, ZONE_NAME)
	field = FIELD.new()
	arena.add_child(field)
	field.call(&"setup", layout, seed, port.scene.hero())
	for door in arena.get_doors():
		if not door.entered.is_connected(port.on_door_entered):
			door.entered.connect(port.on_door_entered)
		door.open(KIND_OUT, Strings.of(OUT_KEY), Door.KIND_NEXT)
	Events.caption_requested.emit(Strings.of(HINT_KEY), Events.CAPTION_INFO)
	port.update_drum()


## Health.before_death in the easter: no death - the hero up with his health of the way
## in, into the exit room (no reward).
func _caught(hit: HitInfo) -> bool:
	if not in_easter():
		return false
	# An easter's own say first (the Night shift's tries).
	if is_instance_valid(field) and field.has_method(&"caught") and bool(field.call(&"caught", hit)):
		return true
	var health := port.player_health()
	if health != null:
		bring_to(health, maxf(_entry_hp, Health.NON_LETHAL_FLOOR))
	finish(false)
	return true


## The exit room: the hero's say at death his own again, his health of the way in back whatever the end
## (§8яяа: a bonus room); won - the rewards.
func _start_exit(won: bool) -> void:
	var health := port.player_health()
	if health != null:
		health.before_death = _death_before
		_restore_entry_hp(health)
	_death_before = Callable()
	var back: Variant = field.get(&"back_key") if is_instance_valid(field) else null
	if is_instance_valid(field):
		field.queue_free()
	field = null
	port.drop_rewards()
	port.drop_upgrades()
	_build(ROOM.make_room(), EXIT, ROOM_NAME)
	if won:
		_lay_rewards()
	for door in port.scene.arena().get_doors():
		port.open_next(door)
	doors_opened.emit([Door.KIND_NEXT] as Array[StringName])
	var seconds := float(Time.get_ticks_msec() - _entered_ms) / 1000.0
	_log({"step": "end", "easter": String(id), "outcome": "win" if won else "death", "sec": HUNDREDTHS.of(seconds), "hp": HUNDREDTHS.of(health.hp if health != null else 0.0)})
	Events.caption_requested.emit(Strings.of(WON_KEY if won else (StringName(back) if back is StringName else BACK_KEY)), Events.CAPTION_INFO)
	port.update_drum()


## The hero's health as he came in: never over his most (it may have dropped since),
## never under the floor of a caught death.
func _restore_entry_hp(health: Health) -> void:
	if health.is_dead():
		return
	bring_to(health, clampf(_entry_hp, minf(Health.NON_LETHAL_FLOOR, health.max_hp), health.max_hp))


## The hero's health set to `value` by Health's own ways: healed up to it or drained
## down to it (`changed` told by Health). An easter's field too (the Night shift's tries).
static func bring_to(health: Health, value: float) -> void:
	if value > health.hp:
		health.heal(value - health.hp)
	elif value < health.hp:
		health.drain(health.hp - value)


## A room of the easter built, the hero in it, its info told; no fight, no heal.
func _build(layout: RoomLayout, type: StringName, place: StringName, more: Dictionary = {}) -> void:
	var run := port.live.run
	var plan := port.scene.plan()
	var arena := port.scene.arena()
	var hero := port.scene.hero()
	active = type
	port.drop_allies()
	port.drop_pickups()
	arena.build(layout)
	port.announce_intruder()
	if hero.has_method(&"teleport"):
		hero.call(&"teleport", arena.get_player_spawn())
	else:
		hero.global_position = arena.get_player_spawn()
	port.drop_waves()
	var info := RoomInfo.new()
	info.level = run.level
	info.room = run.room
	info.rooms = plan.size()
	info.levels = maxi(run.level, port.last_tier())
	info.kind = type
	info.layout = layout.id
	info.type = type
	info.path = run.path
	info.place_path = run.path
	info.template = layout.id
	info.tier_room = run.room
	info.tier_rooms = plan.size()
	info.next_type = plan.type_of(run.room + 1)
	info.place = place
	info.easter = id
	# The easter's own marks (its script's build_room): a crowded room, the camera straight down, no wave line.
	info.crowd = more.get("crowd", false)
	info.camera_top = more.get("camera_top", false)
	info.wave_line = more.get(WAVE_LINE, true)
	port.set_info(info)
	port.reseed_loot()
	Events.tier_room_started.emit(port.room_info())
	port.to_state(State.CLEARED)
	room_started.emit(port.room_info())


## The three rewards in a row: the card, the big scrap, the hidden wish.
func _lay_rewards() -> void:
	var arena := port.scene.arena()
	var card := port.make_upgrade_pickup()
	card.name = "EasterCard"
	card.position = Vector3(ROOM.REWARDS[0].x, 0.0, ROOM.REWARDS[0].y)
	arena.add_child(card)
	card.taken.connect(_on_card)
	port.add_upgrade_pickup(card)
	var scrap := RewardPickup.new()
	scrap.name = "EasterScrap"
	scrap.reward = TierRewards.SCRAP
	scrap.amount = port.tier_scrap(tuned(&"zone/scrap"))
	scrap.caption = _caption(SCRAP_KEY, scrap.amount)
	scrap.parcel = true
	scrap.position = Vector3(ROOM.REWARDS[1].x, 0.0, ROOM.REWARDS[1].y)
	var wish := RewardPickup.new()
	wish.name = "EasterWish"
	wish.reward = WISH
	wish.amount = 1.0
	wish.caption = _caption(WISH_KEY, wish.amount)
	wish.position = Vector3(ROOM.REWARDS[2].x, 0.0, ROOM.REWARDS[2].y)
	for pickup: RewardPickup in [scrap, wish]:
		arena.add_child(pickup)
		pickup.taken.connect(_on_reward)
		port.add_reward(pickup)


## A reward's caption: the words of `key`, `%d` its `amount`; one with no number («Настоящее желание») as it is.
static func _caption(key: StringName, amount: float) -> String:
	var text := Strings.of(key)
	return text % roundi(amount) if text.contains("%") else text


## The card: the others gone, its choice of three (a level higher: rewards.gd roll_levels).
func _on_card(pickup: UpgradePickup) -> void:
	if port.live.state != State.CLEARED or not port.upgrade_pickups().has(pickup):
		return
	port.drop_rewards()
	_log({"step": "reward", "easter": String(id), "reward": String(CARD)})
	port.upgrade_pickup_taken(pickup)


## The scrap or the wish: the others gone, it given.
func _on_reward(pickup: RewardPickup) -> void:
	if port.live.state != State.CLEARED or not port.rewards().has(pickup):
		return
	var kind := pickup.reward
	var amount := pickup.amount
	port.drop_upgrades()
	port.drop_rewards()
	if kind == WISH:
		_grant_wish()
	else:
		port.give(kind, amount)
	_log({"step": "reward", "easter": String(id), "reward": String(kind), "amount": HUNDREDTHS.of(amount)})


## «Настоящее желание» opened: one more life this run («Вторая попытка»'s, player_revive.gd).
func _grant_wish() -> void:
	var hero := port.scene.hero()
	if hero is Player:
		var revive := (hero as Player).revive
		revive.give(revive.lives + 1, MetaPerks.revive_share_now)
	Events.caption_requested.emit(Strings.of(WISH_OPEN_KEY), Events.CAPTION_INFO)
	Events.reward_taken.emit(WISH, 1.0)


func _log(fields: Dictionary) -> void:
	var run := port.live.run
	fields["level"] = run.level if run != null else 0
	Events.easter_logged.emit(fields)

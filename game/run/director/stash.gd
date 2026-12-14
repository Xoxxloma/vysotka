## Task 49.P3 (the author: «между ярусами предлагаю добавить комнату, назвать «Схрон» —
## там аптечка на 50 хп + лишняя карта улучшений»): the stash between the tiers. E at
## the stairs' way up leads into it (DoorsPart._on_door_entered), its door north on to
## the tier's room 1: room 0 still, its own type (Tiers.STASH), no fight and no rest -
## no enemy, no heal of its own. Its medkit: a reward of TierRewards.HEAL of
## `stash/heal` (50, up to the maximum, as every heal), titled «Аптечка +50», one;
## its card: one upgrade (UpgradePickup - the choice of three as after a room's
## reward). Both left behind are gone with the room. `stash/on` 0: none (TestCase's,
## the old tests' way up as before). In it RunDirector.room_type() is Tiers.STASH.
## DoorsPart's (its `stash`), the director's state on `d.`.
## Task 51.7 (the author on build task-50, told the stairs' +50 and the stash's +50
## both come after a boss: «тогда схрон как бы и не нужен, я думал что там сразу
## новый уровень»): `stash/on` 0 by default - one room between the tiers, the
## stairs; no medkit; the card (the choice of three, at least «отлаженная») lies on
## the stairs (RoomsPart._start_stairs). 1 brings the stash back, its card in it
## and none on the stairs.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {&"stash/on": 0.0, &"stash/heal": 50.0}

var d: RunDirector


func _init(director: RunDirector) -> void:
	d = director
	# Its knobs known from the run's first frame (F1: stash/on 1 before the stairs).
	for key: StringName in TUNING:
		tuned(key)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True with the stash between the tiers (`stash/on`).
static func on() -> bool:
	return tuned(&"stash/on") >= 0.5


## True when the way up out of the stairs leads into the stash first.
func due() -> bool:
	return on() and d.on_stairs()


## Into the stash (in the door's dark): its room, the medkit and the card, its door on.
func start() -> void:
	d._talks_part._drop_allies()
	d._drop_rewards()
	d._rewards_part._drop_upgrades()
	d._rewards_part._drop_augments()
	d._drop_pickups()
	var layout := RoomTemplates.make(StashRoom.ID)
	layout.path = d.run.path
	layout.dress_seed = hash([d.run.run_seed, d.run.level, &"stash"])
	d._arena.build(layout)
	d._announce_intruder()
	if d._player.has_method(&"teleport"):
		d._player.call(&"teleport", d._arena.get_player_spawn())
	else:
		d._player.global_position = d._arena.get_player_spawn()
	d._room_waves = []
	d._room_info = {
		"level": d.run.level, "room": 0, "rooms": d.run.tier.size(), "levels": maxi(d.run.level, d.last_tier()),
		"fight": false, "kind": Tiers.STASH, "choice": false, "layout": layout.id, "waves": 0,
		"type": Tiers.STASH, "path": d.run.path, "place_path": d.run.path,
		"template": layout.id, "mirrored": false,
		"tier_room": 0, "tier_rooms": d.run.tier.size(), "second_half": false,
		"next_type": d.run.tier.type_of(1),
	}
	d._loot_rng = d.run.rng(RunDirector.STREAM_LOOT)
	Events.tier_room_started.emit(d._room_info.duplicate())
	d._set_state(RunDirector.State.CLEARED)
	d.room_started.emit(d._room_info.duplicate())
	_lay_medkit()
	d._rewards_part._lay_upgrades(1, StashRoom.CARD)
	_open_way_on()
	d._update_drum()


## The medkit: a heal reward of `stash/heal`, «Аптечка +50», where the room says.
func _lay_medkit() -> void:
	var pickup := RewardPickup.new()
	pickup.name = "Medkit"
	pickup.reward = TierRewards.HEAL
	pickup.amount = tuned(&"stash/heal")
	pickup.title_key = StashRoom.MEDKIT_KEY
	# The author: «сделай такую же модель, как у карты» - the card's parcel.
	pickup.parcel = true
	pickup.position = Vector3(StashRoom.MEDKIT.x, 0.0, StashRoom.MEDKIT.y)
	d._arena.add_child(pickup)
	pickup.taken.connect(d._on_reward_taken)
	d._rewards.append(pickup)


## Its one door open on to the tier's room 1 (KIND_NEXT, «ДАЛЬШЕ»).
func _open_way_on() -> void:
	for door in d._arena.get_doors():
		if not door.entered.is_connected(d._on_door_entered):
			door.entered.connect(d._on_door_entered)
		door.open(Door.KIND_NEXT, Strings.of(RunDirector.LABEL_NEXT), d._doors_part.sign_of(Door.KIND_NEXT))
	d.doors_opened.emit([Door.KIND_NEXT] as Array[StringName])

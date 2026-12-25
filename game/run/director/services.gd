## The run's services made and put together - the root of their assembly (docs/engineering.md §14 П1, П6): the room's
## course (the rooms, the doors with the easter rooms, the decrees, the fight), what the run gives and sells (the
## rewards, the purchases, the residents' events), the shelter's talks, F1's starts, the bosses and the roof, the run's
## endings. Each is made on its port with the live run (its state, RunState and the answers RunLive declares) and the
## run's scene (ScenePort, read off RunContext as it is when asked: setup() and bind_drum() fill it later); here the
## ports get the answers the services give one another, and one service's word starts the next step of another. The
## director makes it as it is made and keeps it (its services: services.rooms, ...); it gives the ports its own answers
## past RunLive's, passes the services' word on as its signals and orders what follows a fight and a run's end. The
## services that are nodes stand under the live run (internal children: freed with it). It names no director.
## No class_name: preload("res://run/director/services.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const ScenePort := preload("res://run/director/scene_port.gd")
const RoomsPart := preload("res://run/director/rooms.gd")
const DoorsPart := preload("res://run/director/doors.gd")
const DecreesPart := preload("res://run/director/decrees.gd")
const FightPart := preload("res://run/director/fight.gd")
const RewardsPart := preload("res://run/director/rewards.gd")
const PurchasesPart := preload("res://run/director/purchases.gd")
const EventsPart := preload("res://run/director/events.gd")
const TalksPart := preload("res://run/director/talks.gd")
const F1Part := preload("res://run/director/f1.gd")
const BossesPart := preload("res://run/director/bosses.gd")
const EndingsPart := preload("res://run/director/endings.gd")
const Alarm := preload("res://run/alarm.gd")
const LessonsPart := preload("res://run/director/lessons.gd")

## The run's scene as the services see it.
var scene: ScenePort
var rooms: RoomsPart
var doors: DoorsPart
var decrees: DecreesPart
var fight: FightPart
var rewards: RewardsPart
var purchases: PurchasesPart
var events: EventsPart
var talks: TalksPart
var f1: F1Part
var bosses: BossesPart
var endings: EndingsPart
## The tiers' alarms (§8яю.2): a tier's boss down reaches it from the bosses, a death from the director.
var alarm: Alarm = Alarm.new()
var lessons: LessonsPart


## `boss_role`: the tier boss's role among the run's enemies' scenes (her room's build, never warmed with the rest).
func _init(live: LIVE, ctx: RunContext, boss_role: StringName) -> void:
	scene = _scene_of(ctx, boss_role)
	_make(live)
	_link_course()
	_link_giving()
	_link_shelter()
	_link_lessons()
	_link_bosses()
	for part: Node in [rooms, bosses, f1, doors, rewards, purchases, decrees, talks, events, fight, lessons]:
		live.add_child(part, false, Node.INTERNAL_MODE_BACK)


## The run's scene: each answer reads RunContext as it is when asked; a node gone answers null.
static func _scene_of(ctx: RunContext, boss_role: StringName) -> ScenePort:
	var out := ScenePort.new()
	out.on_arena = func() -> Arena: return ctx.arena if is_instance_valid(ctx.arena) else null
	out.on_hero = func() -> Hero: return ctx.hero if is_instance_valid(ctx.hero) else null
	out.on_waves = func() -> WaveDirector: return ctx.waves if is_instance_valid(ctx.waves) else null
	out.on_drum = func() -> DrumController: return ctx.drum if is_instance_valid(ctx.drum) else null
	out.on_plan = func() -> TierPlan: return ctx.plan
	out.on_set_plan = func(plan_now: TierPlan) -> void: ctx.plan = plan_now
	out.on_house = func() -> HouseMemory: return ctx.house if is_instance_valid(ctx.house) else null
	out.on_enemy_scenes = func() -> Dictionary[StringName, PackedScene]: return ctx.enemy_scenes
	out.on_warm = ctx.warm_scene
	out.boss_role = boss_role
	return out


## The services in their order (their constructors hear the live run in it), each on its port with the live run and
## the scene.
func _make(live: LIVE) -> void:
	var rooms_port := RoomsPart.RoomsPort.new()
	rooms_port.live = live
	rooms_port.scene = scene
	rooms = RoomsPart.new(rooms_port)
	var doors_port := DoorsPart.DoorsPort.new()
	doors_port.live = live
	doors_port.scene = scene
	doors = DoorsPart.new(doors_port)
	var easter_port := DoorsPart.EasterPart.EasterPort.new()
	easter_port.live = live
	easter_port.scene = scene
	doors.easter = DoorsPart.EasterPart.new(easter_port)
	var decrees_port := DecreesPart.DecreesPort.new()
	decrees_port.live = live
	decrees_port.scene = scene
	decrees = DecreesPart.new(decrees_port)
	var fight_port := FightPart.FightPort.new()
	fight_port.live = live
	fight_port.scene = scene
	fight = FightPart.new(fight_port)
	var rewards_port := RewardsPart.RewardsPort.new()
	rewards_port.live = live
	rewards_port.scene = scene
	rewards = RewardsPart.new(rewards_port)
	var purchases_port := PurchasesPart.PurchasesPort.new()
	purchases_port.live = live
	purchases_port.scene = scene
	purchases = PurchasesPart.new(purchases_port)
	var events_port := EventsPart.EventsPort.new()
	events_port.live = live
	events_port.scene = scene
	events = EventsPart.new(events_port)
	var talks_port := TalksPart.TalksPort.new()
	talks_port.live = live
	talks_port.scene = scene
	talks = TalksPart.new(talks_port)
	var f1_port := F1Part.F1Port.new()
	f1_port.live = live
	f1_port.scene = scene
	f1 = F1Part.new(f1_port)
	var bosses_port := BossesPart.BossesPort.new()
	bosses_port.live = live
	bosses = BossesPart.new(bosses_port)
	var endings_port := EndingsPart.EndingsPort.new()
	endings_port.live = live
	endings_port.scene = scene
	endings = EndingsPart.new(endings_port)
	var lessons_port := LessonsPart.PORT.new()
	lessons_port.live = live
	lessons_port.scene = scene
	lessons = LessonsPart.new(lessons_port)


# --- the ports' answers the services give one another (the lambdas keep the services, never this) ---------------

## The room's course: the rooms, the doors with the easter rooms, the decrees, the fight - one another's and the
## giving services' and the shelter's answers; what the course's word starts in them.
func _link_course() -> void:
	var rooms_part := rooms
	var doors_part := doors
	var decrees_part := decrees
	var events_part := events
	var talks_part := talks
	var rooms_port := rooms.port
	rooms_port.on_decree = func() -> Decree: return decrees_part.decree if is_instance_valid(decrees_part.decree) else null
	rooms_port.on_end_decree = decrees.end_decree
	rooms_port.on_decree_for = _decree_for
	rooms_port.on_make_decree = decrees.make_decree
	rooms_port.on_begin_decree = decrees.begin_decree
	rooms_port.on_announce_intruder = doors.announce_intruder
	rooms_port.on_draw_tier_paths = doors.draw_tier_paths
	rooms_port.on_clear_forks = func() -> void: doors_part.fork_edits = {}
	rooms_port.on_player_health = fight.player_health
	rooms_port.on_refill_armor = fight.refill_armor
	rooms_port.on_update_drum = fight.update_drum
	rooms_port.on_house_guard = talks.house_guard
	rooms_port.on_open_doors = doors.open_doors
	rooms_port.on_drop_rewards = rewards.drop_rewards
	rooms_port.on_drop_upgrades = rewards.drop_upgrades
	rooms_port.on_drop_augments = rewards.drop_augments
	rooms_port.on_new_room = rewards.new_room
	rooms_port.on_apply_reward_modifiers = rewards.apply_reward_modifiers
	rooms_port.on_drop_resident = events.drop_resident
	rooms_port.on_event_room = events.event_room
	rooms_port.on_event_id = func() -> StringName: return events_part.event_id
	rooms_port.on_drop_pickups = purchases.drop_pickups
	rooms_port.on_open_boss_room = bosses.open_room
	rooms_port.on_in_the_dark = func() -> bool: return doors_part.fade != null and doors_part.fade.is_dark()
	var doors_port := doors.port
	doors_port.on_enter_tier = rooms.enter_tier
	doors_port.on_enter_room = rooms.enter_room
	doors_port.on_trophy_pickup = bosses.trophy_pickup
	doors_port.on_lay_meta = purchases.lay_meta
	doors_port.on_house_path_due = talks.house_path_due
	doors_port.on_close_favourite = talks.close_favourite
	doors_port.on_drop_allies = talks.drop_allies
	doors_port.on_cover_waits_warm = func() -> bool: return talks_part.cover_waits_warm or rooms_part.warming
	doors_port.on_drop_pickups = purchases.drop_pickups
	doors_port.on_drop_rewards = rewards.drop_rewards
	doors_port.on_drop_upgrades = rewards.drop_upgrades
	_link_easter()
	var decrees_port := decrees.port
	decrees_port.on_info = rooms.info
	decrees_port.on_room_waves = func() -> Array: return rooms_part.room_waves
	decrees_port.on_restart_waves = rooms.restart_waves
	var fight_port := fight.port
	fight_port.on_heal = rooms.heal
	fight_port.on_add_scrap = purchases.add_scrap
	fight_port.on_deal_fight = func() -> bool: return events_part.deal_fight
	fight_port.on_host = f1.stage_host
	rooms.event_room_reached.connect(events.start_event)
	doors.start_pick_asked.connect(talks.offer_start_pick)
	doors.tour_reached.connect(f1.start_tour)


## The class between the shelter and the hall (rules §8яяв): the rooms' info, the doors' dark, the fight's drum.
func _link_lessons() -> void:
	lessons.port.next_label = DoorsPart.LABEL_NEXT
	lessons.port.on_set_info = rooms.set_info
	lessons.port.on_through_dark = doors.through_dark
	lessons.port.on_update_drum = fight.update_drum
	doors.hall_reached.connect(lessons.start)
	lessons.finished.connect(talks.start_hall)


## The easter rooms (the doors' own part): the rooms', the doors', the fight's and the decrees' steps, what a room left
## takes with it, the exit room's rewards.
func _link_easter() -> void:
	var port := doors.easter.port
	port.on_set_info = rooms.set_info
	port.on_drop_waves = rooms.drop_waves
	port.on_player_health = fight.player_health
	port.on_update_drum = fight.update_drum
	port.on_through_dark = doors.through_dark
	port.on_announce_intruder = doors.announce_intruder
	port.on_open_next = doors.open_next
	port.on_door_entered = doors.on_door_entered
	port.on_end_decree = decrees.end_decree
	port.on_drop_allies = talks.drop_allies
	port.on_drop_pickups = purchases.drop_pickups
	port.on_tier_scrap = rewards.tier_scrap
	port.on_drop_rewards = rewards.drop_rewards
	port.on_drop_upgrades = rewards.drop_upgrades
	port.on_drop_augments = rewards.drop_augments
	port.on_make_upgrade_pickup = rewards.make_upgrade_pickup
	port.on_add_upgrade_pickup = rewards.add_upgrade_pickup
	port.on_upgrade_pickups = rewards.get_upgrade_pickups
	port.on_upgrade_pickup_taken = rewards.on_upgrade_pickup_taken
	port.on_add_reward = rewards.add_reward
	port.on_rewards = rewards.get_rewards
	port.on_give_scrap = rewards.give_scrap


## What the run gives and sells: the rewards, the purchases, the residents' events - one another's answers, the
## course's and the shelter's.
func _link_giving() -> void:
	var purchases_part := purchases
	var talks_part := talks
	var rewards_port := rewards.port
	rewards_port.machine_clear = RoomsPart.MACHINE_CLEAR
	rewards_port.easter_exit = DoorsPart.EasterPart.EXIT
	rewards_port.on_add_scrap = purchases.add_scrap
	rewards_port.on_heal = rooms.heal
	rewards_port.on_player_health = fight.player_health
	rewards_port.on_run_perks = func() -> Array[StringName]: return purchases_part.run_perks
	rewards_port.on_run_pool = func() -> Array[StringName]: return purchases_part.run_pool
	rewards_port.on_rerolls_used = func() -> int: return purchases_part.rerolls_used
	rewards_port.on_give_free_rerolls = func(count: int) -> void: purchases_part.rerolls_free = count
	rewards_port.on_drop_point = purchases.drop_point
	rewards_port.on_chambers_held = _chambers_held
	rewards_port.on_reroll_upgrades = purchases.reroll_upgrades
	rewards_port.on_house_guard = talks.house_guard
	var purchases_port := purchases.port
	purchases_port.on_is_rest_room = doors.is_rest_room
	purchases_port.on_player_health = fight.player_health
	purchases_port.on_refill_armor = fight.refill_armor
	purchases_port.on_off_machines = rooms.off_machines
	purchases_port.on_start_pick_open = func() -> bool: return talks_part.start_pick_open
	purchases_port.on_take_start_pick = talks.take_start_pick
	purchases_port.on_offered_upgrades = rewards.offered_upgrades
	purchases_port.on_offer_upgrades = rewards.offer_upgrades
	purchases_port.on_roll_levels = rewards.roll_levels
	purchases_port.on_open_upgrade_choice = rewards.open_upgrade_choice
	purchases_port.on_caption_overclocked = rewards.caption_overclocked
	var events_port := events.port
	events_port.on_open_doors = doors.open_doors
	events_port.on_told_room = rooms.info
	events_port.on_player_health = fight.player_health
	events_port.on_update_drum = fight.update_drum
	events_port.on_run_perks = func() -> Array[StringName]: return purchases_part.run_perks
	events_port.on_run_pool = func() -> Array[StringName]: return purchases_part.run_pool
	_link_deals()


## The decree of the tier's room `slot` of `type`: the plan's (or F1's), else one a resident's deal lays (§8ш.9); never
## on the chief's.
func _decree_for(slot: Dictionary, type: StringName) -> StringName:
	var planned := decrees.decree_for(slot, type)
	if planned != &"" or not Tiers.FIGHTING.has(type) or ChiefRoom.is_chief(slot):
		return planned
	return events.lay_decree(type)


## The drum's chambers the storekeeper takes an augmentation from (Augments.chambers_held).
func _chambers_held() -> Array[int]:
	var drum := scene.drum()
	return Augments.chambers_held(drum.drum) if drum != null else ([] as Array[int])


## What the residents' deals give, take and sell (ResidentPort).
func _link_deals() -> void:
	var deals := events.port.deals
	deals.on_add_scrap = purchases.add_scrap
	deals.on_heal = rooms.heal_told
	deals.on_refill_armor = fight.refill_armor
	deals.on_add_psychosis = fight.add_psychosis_flat
	deals.on_drop_reality_note = talks.drop_reality_note
	deals.on_grant_upgrade = purchases.grant_upgrade
	deals.on_swap_choices = purchases.swap_choices
	deals.on_open_swap = purchases.open_moonshine_swap
	deals.on_set_free_reorder = purchases.set_free_reorder
	deals.on_next_upgrade_draw = rewards.next_upgrade_draw
	deals.on_next_augment_draw = rewards.next_augment_draw
	deals.on_roll_levels = rewards.roll_levels
	deals.on_open_upgrade_choice = rewards.open_upgrade_choice
	deals.on_open_augment_choice = rewards.open_augment_choice
	deals.on_overclock_chance = rewards.overclock_chance
	deals.on_apply_rewards = rewards.apply_reward_modifiers
	deals.on_lay_upgrade = rewards.add_bonus_upgrade


## The shelter's talks and F1's starts: the resident, the room's info, the doors' way out; a start's steps.
func _link_shelter() -> void:
	var doors_part := doors
	var events_part := events
	var talks_port := talks.port
	talks_port.next_label = DoorsPart.LABEL_NEXT
	talks_port.machine_clear = RoomsPart.MACHINE_CLEAR
	talks_port.on_resident = func() -> Resident: return events_part.resident if is_instance_valid(events_part.resident) else null
	talks_port.on_covering = func() -> bool: return doors_part.fade != null and doors_part.fade.is_covering()
	talks_port.on_set_info = rooms.set_info
	talks_port.on_warm_scenes = rooms.warm_scenes
	talks_port.on_update_drum = fight.update_drum
	talks_port.on_exit_doors = doors.exit_doors
	talks_port.on_door_entered = doors.on_door_entered
	var f1_port := f1.port
	f1_port.on_lay_meta = purchases.lay_meta
	f1_port.on_enter_room = rooms.enter_room
	f1_port.on_refill_armor = fight.refill_armor
	f1_port.on_player_health = fight.player_health
	f1_port.on_update_drum = fight.update_drum
	f1_port.on_set_info = rooms.set_info
	f1_port.on_enter_tier = rooms.enter_tier
	f1_port.on_boss_room = rooms.boss_room
	f1_port.on_apply_reward_modifiers = rewards.apply_reward_modifiers
	f1_port.on_end_terms = events.end_terms
	f1_port.on_draw_tier_paths = doors.draw_tier_paths


## The bosses and the roof: the run's scene, the rewards' scrap, cases and trophy, the doors told of it, the drum's
## state.
func _link_bosses() -> void:
	var port := bosses.port
	port.scene = scene
	port.on_open_doors = doors.open_doors
	port.on_upgrade_spot = rewards.upgrade_spot
	port.on_augment_pickups = rewards.get_augment_pickups
	port.on_tier_scrap = rewards.tier_scrap
	port.on_give_scrap = rewards.give_scrap
	port.on_pickup_taken = rewards.on_augment_pickup_taken
	port.on_add_pickup = rewards.add_augment_pickup
	port.on_trophy_dropped = doors.trophy_dropped
	bosses.tier_won.connect(alarm.win)
	bosses.tier_won.connect(events.boss_beaten.unbind(1))
	bosses.tier_done_told.connect(talks.tell_alarm)
	bosses.tier_done_told.connect(events.say_word)
	port.on_update_drum = fight.update_drum

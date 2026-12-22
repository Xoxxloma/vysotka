## Rules §8с (task 21, idea 3, D-060): a run through the tiers. The tier of
## task 6 (TierPlan) is tier 1; after the Trio's fall - when the
## run goes on (RunDirector.is_last_boss) - the stairs (room 0 of tier 2, a rest)
## and tier 2 «Цеха», its boss's stand-in the last room. Its knobs, its names,
## its numbers (t2/*: Tuning modifiers while a room of tier 2 goes on).
class_name Tiers
extends RefCounted

## The type of the stairs between the tiers (room 0 of tier 2; RunDirector.room_type).
const STAIRWAY := &"stairway"
## The room types of a tier's plan (rules §8а.2: the type is the fight, not the place; TierPlan
## builds the plan of them) and of the run's rooms outside it.
const SKIRMISH := &"skirmish"
const FIGHT := &"fight"
const HORDE := &"horde"
const ELITE := &"elite"
const REST := &"rest"
const REST_BOSS := &"rest_boss"
const BOSS := &"boss"
## Rules §8ш.1: a resident's event room - no fight.
const EVENT := &"event"
const FIGHTING: Array[StringName] = [SKIRMISH, FIGHT, HORDE, ELITE]
## Rules §8з: the basement's room_info type; §8н.7: the hall's.
const BASEMENT := &"basement"
const HALL := &"hall_intro"
## Rules §8а.5: a tier's three paths.
const STAIRS := &"stairs"
const VENT := &"vent"
const FLATS := &"flats"
const PATHS: Array[StringName] = [STAIRS, VENT, FLATS]
## The types as the room line names them (rules §8а.16; §8н.13: keys of the strings table, title_of() the words).
const TITLES: Dictionary[StringName, StringName] = {
	SKIRMISH: &"ROOM_SKIRMISH", FIGHT: &"ROOM_FIGHT", HORDE: &"ROOM_HORDE", ELITE: &"ROOM_ELITE",
	REST: &"ROOM_REST", REST_BOSS: &"ROOM_REST_BOSS", BOSS: &"ROOM_BOSS",
	EVENT: &"ROOM_EVENT",
}
## The source of the modifiers of tier 2's numbers (Tuning.add_modifier).
const SOURCE := &"tier:2"
## Rules §8яэ.1 (task 71): tier 3's, its t3/* (apply_numbers(3)).
const SOURCE_T3 := &"tier:3"
## Task 105.4 (the critic's plan .logs/critic/t105/plan.md §2.1): tier 4's, its t4/*.
const SOURCE_T4 := &"tier:4"
## The most tiers a run goes through (run/tiers; task 105: tier 4 «Дворец» after the Kadrovik).
const MOST := 4
## The roles a series of fists kills on every tier (§8с.12, §8ях.2, §8ях.9 the
## author's «падает с одной серии»): the creep and the courier - their health
## ×<tier>/creep_hp; the other roles' ×<tier>/enemy_hp. Not «Отдел» since task 94
## (a single a quarter stronger than tier 2's shock-worker: ×t3/enemy_hp as he is).
const ONE_SERIES_HP: Array[StringName] = [&"creep/hp", &"courier/hp"]
## The keys a tier scales (§8с.6, §8ях.2): the health and the blows of the roles a tier's force gives out
## (Roles; not a room's boss: the chief's numbers his own), named one by one (docs/engineering.md §5.5). Not
## scaled: the brute's leap (brute/leap_damage lives in its helper's table, no role's own).
const SCALED_HP: Array[StringName] = [
	&"creep/hp", &"brute/hp", &"support/hp", &"shooter/hp", &"jumper/hp", &"kamikaze/hp", &"fixer/hp",
	&"fused/hp", &"shock/hp", &"loader/hp", &"welder/hp", &"inspector/hp", &"dept/hp", &"nomen/hp",
	&"typist/hp", &"copier/hp", &"courier/hp", &"shredder/hp", &"corps/hp", &"ballerina/hp", &"bell/hp",
	&"violin/hp", &"trumpet/hp", &"piano/hp",
]
const SCALED_DAMAGE: Array[StringName] = [
	&"creep/damage", &"brute/charge_damage", &"brute/damage", &"brute/grab_damage_frac", &"brute/piston_damage",
	&"shooter/bottle_damage", &"shooter/puddle_damage", &"shooter/rivet_damage", &"jumper/damage",
	&"kamikaze/blast_damage", &"fused/damage", &"shock/damage", &"loader/damage", &"loader/lift_damage",
	&"loader/thrust_damage", &"welder/damage", &"inspector/blow_damage", &"dept/damage", &"nomen/damage",
	&"nomen/spin_damage", &"typist/letter_damage", &"courier/damage", &"shredder/chew_damage", &"corps/damage",
	&"ballerina/damage", &"bell/forte_damage", &"bell/piano_damage", &"violin/arc_damage", &"trumpet/damage",
	&"piano/bite_damage",
]
## §8с.8: the tiers' names (keys of the strings table); tier 1 has none yet.
const NAMES: Dictionary[int, StringName] = {2: &"TIER_NAME_2", 3: &"TIER_NAME_3", 4: &"TIER_NAME_4"}
## Rules §8ф (task 21, idea 6): the roof's name, the level after the last tier.
const ROOF_NAME := &"TIER_NAME_ROOF"
## §8с.3, §8с.9: the paths of tier 2 are the tier's three by their rules (the
## stairs, the vents, the flats), named as the record writes them.
const RECORD_PATHS: Dictionary[StringName, String] = {
	&"stairs": "workshop", &"vent": "cable", &"flats": "store",
}
## Rules §8с.3: the keys of a tier's paths in place of tier 1's (TierPlan.route_key):
## tier 2's the workshop, the cable tunnel, the store; §8яэ.1 tier 3's «Отдел»,
## «Пневмопочта», «Архив»; task 105.4 (tier4.md §1.0) tier 4's «Театр», «Изнанка», «Парадные».
## §13.11: the tier whose fight tracks a tier plays (MusicVariants.of_tier) - tier 4 tier 3's till its own music;
## a level past the tiers (the roof's stairs) MUSIC_PAST, tier 2's.
const MUSIC: Dictionary[int, int] = {1: 1, 2: 2, 3: 3, 4: 3}
const MUSIC_PAST := 2
## §13.11: a tier's boss room's own track (MusicDirector.TRIO, KADROVIK); the others the tier's first track.
const BOSS_TRACKS: Dictionary[int, StringName] = {1: &"trio_boss", 3: &"kadrovik_boss"}
const ROUTES: Dictionary[int, Dictionary] = {
	2: {"ROUTE_STAIRS": "ROUTE_T2_WORKSHOP", "ROUTE_VENT": "ROUTE_T2_CABLE", "ROUTE_FLATS": "ROUTE_T2_STORE"},
	3: {"ROUTE_STAIRS": "ROUTE_T3_DEPT", "ROUTE_VENT": "ROUTE_T3_TUBE", "ROUTE_FLATS": "ROUTE_T3_ARCHIVE"},
	4: {"ROUTE_STAIRS": "ROUTE_T4_THEATRE", "ROUTE_VENT": "ROUTE_T4_BACKSTAGE", "ROUTE_FLATS": "ROUTE_T4_PARADE"},
}
const TUNING: Dictionary[StringName, float] = {
	## §8с.1: the tiers a run goes through (1: as before §8с, the Trio ends it);
	## §8яэ.1 (task 71): 3, tier 3 «Учреждение» after the Brigade, then the roof;
	## task 105.4 (the author: «собирай лвл 4»): 4, tier 4 «Дворец» after the Kadrovik.
	&"run/tiers": 4.0,
	## 2: a run begins on the stairs before tier 2's room 1 (the author's, the tests');
	## 3 on tier 3's stairs, 4 on tier 4's; 5 (§8ф, run/roof 1, run/tiers 4): on the roof's
	## stairs (4 with run/tiers 3).
	&"run/start_tier": 1.0,
	## The author's debug start (task 72б; 0 none): N random cards (as «Фора» draws them)
	## and M augmentations into empty chambers as the run enters its first tier.
	&"run/start_draws": 0.0,
	&"run/start_augments": 0.0,
	## Rules §8ф.1 (task 21, idea 6): 1, after the last tier's boss the stairs to
	## the roof and the roof (the Housekeeper's core) - once the player has opened
	## it (§8ф.8: as tier 2, the first win over the Brigade opens it and ends that
	## run); 0, the run ends with the last tier's boss (§8у.10). TestCase 0.
	&"run/roof": 1.0,
	## §8с.6 with §8с.12 (the critic): tier 2's numbers - the creep's health its
	## own (a series of fists, 35, still kills it), the other roles' t2/enemy_hp.
	&"t2/enemy_hp": 1.3,
	&"t2/creep_hp": 1.15,
	&"t2/enemy_dmg": 1.2,
	&"t2/scrap": 1.5,
	&"t2/density": 1.0,
	## §8ял.6 (the author after task 30: «врагов бы ещё чуть больше в конце»): the
	## fighting rooms of tier 2 after the tier's first rest (the middle one, not
	## the stairs) - each wave this many times larger, the more in creeps' places
	## (tier 2's workers by its mix); t2/red_max as it was.
	&"t2/late_density": 1.2,
	## §8с.12: tier 2 is 8-9 rooms with 1 fork (the counts of its fighting rooms;
	## a rest in the middle, one before the boss, the boss), ≤ 12 minutes.
	&"t2/skirmishes": 1.0,
	&"t2/fights": 2.0,
	&"t2/hordes": 1.0,
	&"t2/elites": 2.0,
	&"t2/forks": 1.0,
	## §8с.12: the stairs heal this on top of tier/rest_heal. Task 79.8 (the author:
	## «50 между уровнями тоже нет там те же цифры 10/20/30»): 0 (was 50) - the
	## doctor's «Отдых» on tier/rest_heal alone.
	&"t2/stair_heal": 0.0,
	## Task 30.5 (the author: «очень долгая анимация смерти у крипов на втором
	## уровне»): tier 2's enemies' deaths, from the fall to lying, in this many
	## seconds (the tier 1 creep's 1.05; death_knee was 4.4 s, the corpse gone
	## after 5.8); 0, each clip whole at its own speed as before (CharacterVisual.fit_death).
	&"t2/death_sec": 1.05,
	## Rules §8т.4 (task 21, idea 4) with §8яв.2-2в (task 24): tier 2's waves -
	## tier 1's tables with its roles swapped (Workforce), a creep's slot this
	## many shock-workers (8 -> 6); at most `t2/red_max` red sources on
	## the floor of a room (§8т.7: the fused, the presses, the fixers - never
	## cutting a role the guarantee assigned). The fixers and the fused by
	## t2/fixers_met and t2/fused_late (§8як.17; task 32, T3: the unread
	## t2/fixers_from, t2/fixers_max, t2/fused_max of §8яв.2б removed).
	&"t2/shock_per_slot": 0.75,
	&"t2/red_max": 3.0,
	## The shock-workers at most this share of a room's enemies (all its waves,
	## an elite by its role, the fused counted); the rest the met specials'
	## (Workforce.FILLERS in turn), the room's count as it was.
	&"t2/shock_share": 0.5,
	## ... from this fighting room on (before it the table's shock-workers). The
	## lead (1c06cac): rooms 1-2 are the introduction - from 1 room 1 was half
	## welders (the only role met there), 6-12 of ~19.
	&"t2/shock_share_from": 3.0,
	## The inspector in every fighting room from this one on, one in each wave
	## (so 2 different specials from room 2, 3 from room 3 with its fixer).
	&"t2/inspector_from": 2.0,
	## A met fixer: this many a room, within t2/red_max (after the fused).
	&"t2/fixers_met": 1.0,
	## A met fused: one in every fighting room with a spot by its machines
	## (Workshops.fused_spots); in the second half one a rail, up to this many.
	&"t2/fused_late": 2.0,
	## Rules §8яв.2г (the author: «вентиляцию предлагать реже», «понизь до 25 %»):
	## the vents at the door of tier 2's fork with this chance - drawn as the
	## tier begins (with R-57's places); tier 2's first stretch never the vents.
	&"t2/vent_offer": 0.25,
	## §8с.5 with §8с.12: the belt and the press.
	&"t2/belt_speed": 4.0,
	&"t2/press_period": 4.0,
	&"t2/press_damage": 40.0,
	&"t2/press_warn": 0.8,
	## Rules §8яэ.1 (task 71; §8ях.2): tier 3's numbers - read where tier 2's are
	## (knob()) on tier 3; the multipliers on every role a force gives out (Roles), tier 3's
	## six too (the critic, 17.12): the ladder 1 -> 1.3/1.2 -> 1.55/1.35, a step of
	## +0.25 health and +0.15 damage a tier.
	&"t3/enemy_hp": 1.55,
	&"t3/creep_hp": 1.15,
	&"t3/enemy_dmg": 1.35,
	&"t3/scrap": 2.0,
	## Task 94 (the author: «тройку разобьем на одиночек»; the critic's B1,
	## .logs/critic/t94/report_b.md): tier 3's waves 0.9 times (task 92's 1.25 was
	## for the weak clerks of the threes; 0.85 and 0.9 make the same rooms). Its
	## late_density is not read while the ramp (tier/ramp_*) is on - tier_wave.gd.
	&"t3/density": 0.9,
	&"t3/late_density": 1.2,
	## Task 78.8 (the critic's 78: the event room takes one of tier 3's seven fighting
	## rooms; the length by the fight): one skirmish more (was 1).
	&"t3/skirmishes": 2.0,
	## Task 75.1 (the author: «кажется короче предыдущего уровня за счет ультра
	## бесполезного мини-босса»): one fight more than tier 2 - the chief's room
	## takes one of tier 3's fighting rooms (ChiefRoom.mark), the ordinary ones as many as tier 2's.
	&"t3/fights": 3.0,
	&"t3/hordes": 1.0,
	&"t3/elites": 2.0,
	&"t3/forks": 1.0,
	&"t3/stair_heal": 0.0,  # Task 79.8 (was 50).
	&"t3/vent_offer": 0.25,
	## Task 75.1: the shredders and the Nomenklatura men of a room together (OfficeForce; was 3).
	&"t3/red_max": 6.0,
	## §8яэ.3 (the lead, 17.12): decrees on any path through tier 3 - its own
	## only (Decree.TIER3), any ordinary fighting room (Decree.apart).
	&"t3/decrees": 4.0,
	## Task 105.4 (the author: «уровень 4 должен быть сильнее уровня 3 … цифры подбирай
	## пока плюс минус»; the critic's plan §1, §2.1): tier 4 «Дворец» - the ladder's next
	## step (+0.25 health, +0.15 damage); its rooms ~1.27 times tier 3's by the critic's
	## index at t4/density 0.9 (0.8 -> 1.11, 1.0 -> 1.44). knob() reads t4/, then t3/,
	## then t2/: a number tier 4 has none of is tier 3's.
	&"t4/enemy_hp": 1.8,
	&"t4/creep_hp": 1.15,
	&"t4/enemy_dmg": 1.5,
	&"t4/scrap": 2.5,
	&"t4/density": 0.9,
	&"t4/late_density": 1.2,
	## One fight more than tier 3's ordinary ones (no chief's room: «ультра бесполезный»;
	## its elites the paths' own): 8 fighting rooms and the event, 10-12 minutes with the boss.
	&"t4/skirmishes": 2.0,
	&"t4/fights": 4.0,
	&"t4/hordes": 1.0,
	&"t4/elites": 2.0,
	&"t4/forks": 1.0,
	&"t4/stair_heal": 0.0,
	&"t4/vent_offer": 0.25,
	## Two of the old six on any path (Decree.TIER4; the palace has none of its own yet).
	&"t4/decrees": 2.0,
}

static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


## How many tiers a run may go through (run/tiers: 1 to MOST).
static func count() -> int:
	return clampi(roundi(tuned(&"run/tiers")), 1, MOST)


## Rules §8яэ.1 (task 71): tier `tier`'s number `name` - t3/<name> on tier 3
## (when it has its own), else tier 2's t2/<name> (the roof's too: its balance
## is the one it had after tier 2). Task 105.4: on tier 4 t4/<name>, then t3/<name>
## (the critic: a number it has none of is not tier 2's), then t2/<name>.
static func knob(name: String, tier: int) -> float:
	if not is_roof(tier):
		for at in range(mini(tier, MOST), 2, -1):
			var key := StringName("t%d/%s" % [at, name])
			if TUNING.has(key):
				return tuned(key)
	return tuned(StringName("t2/" + name))


## The table of `tier`'s paths' keys (ROUTES; the roof's tier 2's); {} on tier 1.
static func routes(tier: int) -> Dictionary:
	if tier < 2:
		return {}
	return ROUTES[2] if is_roof(tier) or not ROUTES.has(tier) else ROUTES[tier]


## Rules §8ф.1: the roof is on (run/roof).
static func roof_on() -> bool:
	return tuned(&"run/roof") >= 0.5


## Rules §8ф.8: the roof's level - the one after the last tier (count() + 1; the
## tiers 3-5 to come stand before it); 0 with the roof off.
static func roof_level() -> int:
	return count() + 1 if roof_on() else 0


## Rules §8ф.8: the levels a run may go through - the tiers and the roof.
static func levels() -> int:
	return count() + (1 if roof_on() else 0)


## True for the roof's level `level`.
static func is_roof(level: int) -> bool:
	return level > 0 and level == roof_level()


## The tier a run begins on (run/start_tier, no higher than levels(): with the
## roof on, levels() begins on the roof's stairs - 5 with run/tiers 4).
static func start_tier() -> int:
	return clampi(roundi(tuned(&"run/start_tier")), 1, levels())


## The words of a room type (TITLES) on the room's line and a door; "" for none.
static func title_of(type: StringName) -> String:
	return Strings.of(TITLES[type]) if TITLES.has(type) else ""


## The name of `tier` («Цеха»); "" for one with none (or whose name the strings
## table has not got yet - tier 4's till the scriptwriter's 105.16).
static func name_of(tier: int) -> String:
	if is_roof(tier):
		return Strings.of(ROOF_NAME)
	if not NAMES.has(tier):
		return ""
	var text := Strings.of(NAMES[tier])
	return "" if text == String(NAMES[tier]) else text


## The path `path` as the record writes it on `tier` (§8с.9).
static func record_path(path: StringName, tier: int) -> String:
	if tier >= 2 and RECORD_PATHS.has(path):
		return RECORD_PATHS[path]
	return String(path)


## §8с.6 with §8с.12: tier `tier`'s numbers on the enemies - on tier 2 the
## creep's health t2/creep_hp, the other roles' t2/enemy_hp, every damage of
## theirs t2/enemy_dmg times; §8яэ.1 on tier 3 its t3/* (source SOURCE_T3), task 105.4
## on tier 4 its t4/* (SOURCE_T4); the roof tier 2's; off on tier 1.
static func apply_numbers(tier: int) -> void:
	clear_numbers()
	if tier < 2:
		return
	var source := def(tier).source
	for key: StringName in enemy_keys():
		Tuning.add_modifier(source, key, Tuning.Op.MUL, scale_of(key, tier))


## What tier `tier` (2 to 4) multiplies enemy key `key` (one of enemy_keys()) by.
static func scale_of(key: StringName, tier: int = 2) -> float:
	if ONE_SERIES_HP.has(key):
		return knob("creep_hp", tier)
	if SCALED_HP.has(key):
		return knob("enemy_hp", tier)
	return knob("enemy_dmg", tier)


static func clear_numbers() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(SOURCE_T3)
	Tuning.remove_modifiers(SOURCE_T4)


## The keys a tier scales (SCALED_HP, SCALED_DAMAGE).
static func enemy_keys() -> Array[StringName]:
	var out: Array[StringName] = SCALED_HP.duplicate()
	out.append_array(SCALED_DAMAGE)
	return out


## Level `level` as data (TierDef): a view of this file's tables and the roles of Roles.
static func def(level: int) -> TierDef:
	var out := TierDef.new()
	out.level = level
	out.roof = is_roof(level)
	out.name_key = ROOF_NAME if out.roof else (NAMES[level] if NAMES.has(level) else &"")
	out.routes = routes(level)
	if level >= 2:
		out.source = SOURCE if out.roof else SOURCE_T4 if level >= 4 else SOURCE_T3 if level == 3 else SOURCE
	if not out.roof:
		out.roles = Roles.of_tier(level)
	var tier := maxi(level, 1)
	if tier <= count():
		out.music = MUSIC[tier]
		out.boss_track = BOSS_TRACKS.get(tier, &"")
	else:
		out.music = MUSIC_PAST
	out.workshop_rooms = level >= 2
	out.overclock_chance = &"aug/overclock_t1" if level <= 1 else &"aug/overclock_t2"
	_force_of(out)
	return out


## The force of level `out` (TierDef.force, heavy, mass): tier 3 the institution's but on the vents, tier 4 the
## palace's and on the vents the institution's residents; tiers 1-2 and the roof their rows as made.
static func _force_of(out: TierDef) -> void:
	var level := out.level
	var palace := level >= 4 and not out.roof
	if not out.roof and level >= 3:
		out.force = 4 if palace else 3
		out.vent_force = 3 if palace else 0
	out.heavy = Roles.NOMENKLATURA if palace else Roles.LOADER if level >= 2 else Roles.BRUTE
	out.heavy_cramped = Roles.DEPARTMENT if palace else out.heavy
	out.mass = Roles.CORPS if palace else Roles.SHOCK if level >= 2 else Roles.CREEP
	out.boss_stage = STAIRS if level >= 4 else &""

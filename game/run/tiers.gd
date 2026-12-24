## A run through the tiers (rules §8с): the room types and paths, the tiers' knobs and names, and their numbers
## on the enemies (t2/*, t3/*, t4/*: Tuning modifiers while a room of that tier goes on). Each tier after a boss
## begins with its stairs (room 0, a rest); the roof comes after the last tier (§8ф).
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
## The most tiers a run goes through (run/tiers; tier 4 «Дворец» after the Kadrovik).
const MOST := 4
## Places added to a level's pools at run time (add_place: a test's own room), level -> ids; taken out by remove_place.
static var _places_registered: Dictionary[int, Array] = {}
## The traits by which a tier scales an enemy's knob (§8с.6, §8с.12, §8ях.2): the health (Knob.TIER_HP, ×<tier>/enemy_hp;
## Knob.TIER_SERIES_HP, ×<tier>/creep_hp - a role a series of fists kills on every tier) and the blows
## (Knob.TIER_DAMAGE, ×<tier>/enemy_dmg). The keys are the roles' (Roles: each row's script's trait tables; not a
## room's boss: the chief's numbers his own) and a given owner's (Knob.give).
const HP_TRAITS: Array[StringName] = [Knob.TIER_HP, Knob.TIER_SERIES_HP]
const DAMAGE_TRAITS: Array[StringName] = [Knob.TIER_DAMAGE]
const TRAITS: Array[StringName] = [Knob.TIER_HP, Knob.TIER_SERIES_HP, Knob.TIER_DAMAGE]
## §8с.3, §8с.9: the paths of tier 2 are the tier's three by their rules (the
## stairs, the vents, the flats), named as the record writes them.
const RECORD_PATHS: Dictionary[StringName, String] = {
	&"stairs": "workshop", &"vent": "cable", &"flats": "store",
}
const TUNING: Dictionary[StringName, float] = {
	## §8с.1: the tiers a run goes through (1: the Trio ends it); §8яэ.1: 3, tier 3
	## «Учреждение» after the Brigade, then the roof; 4: tier 4 «Дворец» after the Kadrovik.
	&"run/tiers": 4.0,
	## 2: a run begins on the stairs before tier 2's room 1 (debug, the tests);
	## 3 on tier 3's stairs, 4 on tier 4's; 5 (§8ф, run/roof 1, run/tiers 4): on the roof's
	## stairs (4 with run/tiers 3).
	&"run/start_tier": 1.0,
	## The debug start (0 none): N random cards (as «Фора» draws them)
	## and M augmentations into empty chambers as the run enters its first tier.
	&"run/start_draws": 0.0,
	&"run/start_augments": 0.0,
	## Rules §8ф.1: 1, after the last tier's boss the stairs to
	## the roof and the roof (the Housekeeper's core) - once the player has opened
	## it (§8ф.8: as tier 2, the first win over the Brigade opens it and ends that
	## run); 0, the run ends with the last tier's boss (§8у.10). TestCase 0.
	&"run/roof": 1.0,
	## §8с.6 with §8с.12: tier 2's numbers - the creep's health its
	## own (a series of fists, 35, still kills it), the other roles' t2/enemy_hp.
	&"t2/enemy_hp": 1.3,
	&"t2/creep_hp": 1.15,
	&"t2/enemy_dmg": 1.2,
	&"t2/scrap": 1.5,
	&"t2/density": 1.0,
	## §8ял.6: the fighting rooms of tier 2 after the tier's first rest (the middle
	## one, not the stairs) - each wave this many times larger, the more in creeps'
	## places (tier 2's workers by its mix); t2/red_max untouched.
	&"t2/late_density": 1.2,
	## §8с.12: tier 2 is 8-9 rooms with 1 fork (the counts of its fighting rooms;
	## a rest in the middle, one before the boss, the boss), ≤ 12 minutes.
	&"t2/skirmishes": 1.0,
	&"t2/fights": 2.0,
	&"t2/hordes": 1.0,
	&"t2/elites": 2.0,
	&"t2/forks": 1.0,
	## §8с.12: the stairs heal this on top of tier/rest_heal; 0 - the doctor's «Отдых»
	## on tier/rest_heal alone.
	&"t2/stair_heal": 0.0,
	## Tier 2's enemies' deaths, from the fall to lying, in this many seconds (as the
	## tier 1 creep's; their own clips are too long); 0, each clip whole at its own
	## speed (CharacterVisual.fit_death).
	&"t2/death_sec": 1.05,
	## Rules §8т.4 with §8яв.2-2в: tier 2's waves -
	## tier 1's tables with its roles swapped (Workforce), a creep's slot this
	## many shock-workers (8 -> 6); at most `t2/red_max` red sources on
	## the floor of a room (§8т.7: the fused, the presses, the fixers - never
	## cutting a role the guarantee assigned). The fixers and the fused by
	## t2/fixers_met and t2/fused_late (§8як.17).
	&"t2/shock_per_slot": 0.75,
	&"t2/red_max": 3.0,
	## The shock-workers at most this share of a room's enemies (all its waves,
	## an elite by its role, the fused counted); the rest the met specials'
	## (Workforce.FILLERS in turn), the room's count unchanged.
	&"t2/shock_share": 0.5,
	## ... from this fighting room on (before it the table's shock-workers): rooms
	## 1-2 are the introduction - else room 1 would be half welders, the only role met there.
	&"t2/shock_share_from": 3.0,
	## The inspector in every fighting room from this one on, one in each wave
	## (so 2 different specials from room 2, 3 from room 3 with its fixer).
	&"t2/inspector_from": 2.0,
	## A met fixer: this many a room, within t2/red_max (after the fused).
	&"t2/fixers_met": 1.0,
	## A met fused: one in every fighting room with a spot by its machines
	## (Workshops.fused_spots); in the second half one a rail, up to this many.
	&"t2/fused_late": 2.0,
	## Rules §8яв.2г: the vents at the door of tier 2's fork with this chance - drawn
	## as the tier begins (with §8г.20's places); tier 2's first stretch never the vents.
	&"t2/vent_offer": 0.25,
	## §8с.5 with §8с.12: the belt and the press.
	&"t2/belt_speed": 4.0,
	&"t2/press_period": 4.0,
	&"t2/press_damage": 40.0,
	&"t2/press_warn": 0.8,
	## Rules §8яэ.1 (§8ях.2): tier 3's numbers - read where tier 2's are (knob()) on
	## tier 3; the multipliers on every role a force gives out (Roles), tier 3's six too:
	## a ladder, a step of +0.25 health and +0.15 damage a tier.
	&"t3/enemy_hp": 1.55,
	&"t3/creep_hp": 1.15,
	&"t3/enemy_dmg": 1.35,
	&"t3/scrap": 2.0,
	## Tier 3's waves this many times. Its late_density is not read while the ramp
	## (tier/ramp_*) is on - tier_wave.gd.
	&"t3/density": 0.9,
	&"t3/late_density": 1.2,
	## One skirmish more than tier 2: the event room takes one of tier 3's fighting rooms.
	&"t3/skirmishes": 2.0,
	## One fight more than tier 2 - the chief's room takes one of tier 3's fighting
	## rooms (ChiefRoom.mark), the ordinary ones as many as tier 2's.
	&"t3/fights": 3.0,
	&"t3/hordes": 1.0,
	&"t3/elites": 2.0,
	&"t3/forks": 1.0,
	&"t3/stair_heal": 0.0,
	&"t3/vent_offer": 0.25,
	## The shredders and the Nomenklatura men of a room together (OfficeForce).
	&"t3/red_max": 6.0,
	## §8яэ.3: decrees on any path through tier 3 - its own
	## only (TierDef.decrees), any ordinary fighting room (TierDef.decrees_apart).
	&"t3/decrees": 4.0,
	## Tier 4 «Дворец» - the ladder's next step (+0.25 health, +0.15 damage). knob()
	## reads t4/, then t3/, then t2/: a number tier 4 has none of is tier 3's.
	&"t4/enemy_hp": 1.8,
	&"t4/creep_hp": 1.15,
	&"t4/enemy_dmg": 1.5,
	&"t4/scrap": 2.5,
	&"t4/density": 0.9,
	&"t4/late_density": 1.2,
	## One fight more than tier 3's ordinary ones (no chief's room; its elites the
	## paths' own): 8 fighting rooms and the event, 10-12 minutes with the boss.
	&"t4/skirmishes": 2.0,
	&"t4/fights": 4.0,
	&"t4/hordes": 1.0,
	&"t4/elites": 2.0,
	&"t4/forks": 1.0,
	&"t4/stair_heal": 0.0,
	&"t4/vent_offer": 0.25,
	## Two of the old six on any path (TierDef.decrees; the palace has none of its own yet).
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


## Rules §8яэ.1: tier `tier`'s number `name` - t3/<name> on tier 3 (when it has
## its own), else tier 2's t2/<name> (the roof's too: its balance is the one after
## tier 2); on tier 4 t4/<name>, then t3/<name>, then t2/<name>.
static func knob(name: String, tier: int) -> float:
	if not is_roof(tier):
		for at in range(mini(tier, MOST), 2, -1):
			var key := StringName("t%d/%s" % [at, name])
			if TUNING.has(key):
				return tuned(key)
	return tuned(StringName("t2/" + name))


## Rules §8ф.1: the roof is on (run/roof).
static func roof_on() -> bool:
	return tuned(&"run/roof") >= 0.5


## Rules §8ф.8: the roof's level - the one after the last tier (count() + 1);
## 0 with the roof off.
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
## table has not got yet).
static func name_of(tier: int) -> String:
	var key := def(tier).name_key
	if key == &"":
		return ""
	var text := Strings.of(key)
	return text if is_roof(tier) or text != String(key) else ""


## The path `path` as the record writes it on `tier` (§8с.9).
static func record_path(path: StringName, tier: int) -> String:
	if tier >= 2 and RECORD_PATHS.has(path):
		return RECORD_PATHS[path]
	return String(path)


## §8с.6 with §8с.12: tier `tier`'s numbers on the enemies - on tier 2 the
## creep's health t2/creep_hp, the other roles' t2/enemy_hp, every damage of
## theirs t2/enemy_dmg times; §8яэ.1 on tier 3 its t3/*, on tier 4 its t4/* (each under
## its TierDef.source); the roof tier 2's; off on tier 1 (no source).
static func apply_numbers(tier: int) -> void:
	clear_numbers()
	var source := def(tier).source
	if source == &"":
		return
	for key: StringName in enemy_keys():
		Tuning.add_modifier(source, key, Tuning.Op.MUL, scale_of(key, tier))


## What tier `tier` (2 to 4) multiplies enemy key `key` (one of enemy_keys()) by, by its trait.
static func scale_of(key: StringName, tier: int = 2) -> float:
	return _scale_by(trait_of(key), tier)


static func _scale_by(knob_trait: StringName, tier: int) -> float:
	if knob_trait == Knob.TIER_SERIES_HP:
		return knob("creep_hp", tier)
	if knob_trait == Knob.TIER_HP:
		return knob("enemy_hp", tier)
	return knob("enemy_dmg", tier)


static func clear_numbers() -> void:
	for row: Dictionary in TierDef.TABLE.values():
		var source: StringName = row["source"]
		if source != &"":
			Tuning.remove_modifiers(source)


## The keys a tier scales: the health ones (HP_TRAITS), then the blows (DAMAGE_TRAITS), each in the roles' order.
static func enemy_keys() -> Array[StringName]:
	var owners := _owners()
	var out := _keys_by(owners, HP_TRAITS)
	out.append_array(_keys_by(owners, DAMAGE_TRAITS))
	return out


## The enemies' health keys a tier scales (HP_TRAITS; the house's stage grows them too).
static func hp_keys() -> Array[StringName]:
	return _keys_by(_owners(), HP_TRAITS)


## The health keys of the bosses inside the tiers' rooms (Knob.BOSS_HP: the chief); a level's own - BossDef.hp_key.
static func boss_hp_keys() -> Array[StringName]:
	return _keys_by(_owners(), [Knob.BOSS_HP])


## How a tier scales key `key`: its trait (TRAITS); Knob.NONE for a key no tier scales.
static func trait_of(key: StringName) -> StringName:
	for owner: Script in _owners():
		var knob_trait := Knob.trait_in(owner, key)
		if TRAITS.has(knob_trait):
			return knob_trait
	return Knob.NONE


## The owners of the keys a tier scales: every role's script (Roles, in its order), then every given owner
## (Knob.given()).
static func _owners() -> Array[Script]:
	var out: Array[Script] = []
	for role: RoleDef in Roles.all():
		var script := load(role.script_path) as Script
		if script != null:
			out.append(script)
	out.append_array(Knob.given())
	return out


## The keys of `owners` whose trait is one of `wanted`, owner by owner, each once.
static func _keys_by(owners: Array[Script], wanted: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for owner: Script in owners:
		for key: StringName in Knob.keys_with(owner, wanted):
			if not out.has(key):
				out.append(key)
	return out


## Level `level` as data (TierDef): the roof's row on the roof, else its tier's (TierDef.TABLE; below tier 1
## tier 1's, past the top one the top one's), with the roles of Roles. §13.11: a level past the run's tiers
## (the roof's stairs) plays the roof's music.
static func def(level: int) -> TierDef:
	var roof := is_roof(level)
	var out := TierDef.from_row(level, roof, TierDef.ROOF if roof else TierDef.TABLE[clampi(level, 1, MOST)])
	if not roof:
		out.roles = Roles.of_tier(level)
	if maxi(level, 1) > count():
		out.music = TierDef.ROOF["music"]
		out.boss = out.boss.with_track(TierDef.boss_def(TierDef.ROOF["boss"]).track)
	for id: StringName in _places_registered.get(level, []):
		for path: StringName in out.pools:
			out.pools[path] = (out.pools[path] as Array) + [id]
	return out


## The id of the run's first tier's boss (§8ц.8: the house's last boss with no run kept).
static func first_boss() -> StringName:
	return TierDef.boss_id_at(1)


## Adds the place `id` to every path's pool of level `level` for this run of the game (after the row's own: the
## draw over them unchanged); remove_place() takes it out.
static func add_place(level: int, id: StringName) -> void:
	if not _places_registered.has(level):
		_places_registered[level] = []
	_places_registered[level].append(id)


static func remove_place(level: int, id: StringName) -> void:
	if _places_registered.has(level):
		(_places_registered[level] as Array).erase(id)
		if (_places_registered[level] as Array).is_empty():
			_places_registered.erase(level)

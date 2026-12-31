## The run's endings (docs/engineering.md §14 П1, П6): the mark of a run under way and its recovery after a crash
## (§8ы.5), the run's end noted in the meta (§8н.8-9, §8о.2) and who killed the hero. A service of the run: it sees
## its port (EndingsPort), names no director and no neighbour; the director ends the run and orders the steps.
## No class_name: preload("res://run/director/endings.gd").
extends RefCounted

const DEEDS := preload("res://run/deeds.gd")
const EndingsPort := preload("res://run/director/endings_port.gd")

var port: EndingsPort
## The run's end for its summary and the three's lines (ShelterTalks): who killed the hero - his name
## and his kind; the rooms done and the psychosis as it ended (§8н.8); its highest (0..100) and its
## highest over the floor of the moment.
var killer: String = ""
var killer_kind: String = ""
var rooms_done: int = 0
var psychosis_at_end: float = 0.0
var psychosis_peak: float = 0.0
var psychosis_over_peak: float = 0.0


func _init(p_port: EndingsPort) -> void:
	port = p_port


## A new run: nothing of the last one's end.
func new_run() -> void:
	killer = ""
	killer_kind = ""
	rooms_done = 0
	psychosis_at_end = 0.0
	psychosis_peak = 0.0
	psychosis_over_peak = 0.0


## The run's psychosis now (`total`, `over` its floor), the highest of both kept.
func track_psychosis(total: float, over: float) -> void:
	psychosis_peak = maxf(psychosis_peak, total)
	psychosis_over_peak = maxf(psychosis_over_peak, over)


## Rules §8н.3: the run left for the menu - nobody killed the hero.
func blame_nobody() -> void:
	killer = ""


## Rules §8ы.5: the run's mark kept - `rooms` cleared, its scrap, the house's count.
func mark_run(rooms: int) -> void:
	if port.live.run == null:
		return
	MetaStore.set_run_in_progress({
		"rooms": rooms,
		"scrap": port.live.run.scrap,
		"house": port.house().counting.duplicate(true) if port.house() != null else {},
	})


## Rules §8ы.5: the run ends - its mark gone.
func unmark() -> void:
	MetaStore.clear_run_in_progress()


## Rules §8ы.5: the game started with a run's mark (it crashed or was shut mid-
## run) - the run counted as left for the menu (§8н.3): its scrap stays (banked
## as it came), no summary, story/returns +1, the last run's note, the house's
## window its count. The mark goes first (a crash in here never counts it twice).
## True when there was one.
static func recover_crashed_run() -> bool:
	var info := MetaStore.run_in_progress()
	if info.is_empty():
		return false
	MetaStore.clear_run_in_progress()
	MetaStore.add_story_return()
	MetaStore.note_run_end("death", int(info.get("rooms", 0)), int(info.get("scrap", 0)))
	var house: Variant = info.get("house", {})
	if HouseMemory.enabled() and house is Dictionary and not (house as Dictionary).is_empty():
		HouseMemory.keep_run(house as Dictionary)
	push_warning("RunDirector: the last run was cut short (run/in_progress) - counted as left for the menu")
	return true


## The run's end noted (a death, a victory, the menu; the director closes the rest first): the rooms done - the
## tiers' before this one and this tier's, the room of a death in a fight not counted (`fighting`); the psychosis
## as it ended (`psychosis_now`) and its highest; a return to the shelter counted (§8н.9).
func close_run(victory: bool, fighting: bool, rooms_before: int, psychosis_now: float) -> void:
	var run := port.live.run
	rooms_done = rooms_before + maxi(run.room - (0 if victory or not fighting else 1), 0)
	psychosis_at_end = psychosis_now
	psychosis_peak = maxf(psychosis_peak, psychosis_at_end)
	MetaStore.add_story_return()
	# §8л.3: what the run reached opens its rows of the shelter's shop.
	DEEDS.reach(run, DEEDS.PSYCHOSIS_OVER, psychosis_over_peak)
	# Rules §8о.2: what the run was, for the lines that must be true, and how it ended, for the three's lines
	# (ShelterTalks).
	MetaStore.note_run_end("victory" if victory else "death", rooms_done, run.scrap, {
		"killer": "" if victory else killer_kind, "reach": _reach(), "psy": Psychosis.peak_word(psychosis_peak),
		"place": "%d:%d" % [port.tier(), run.room],
	})


## How far the run went (TierDef.reach) - tier 2 "t2" (§8яэ.1: tier 3 "t3", tier 4 and on "t4"), the Trio's
## room "trio", the rest of tier 1 "t1"; "" outside the tiers.
func _reach() -> String:
	if port.tier() == 0:
		return ""
	var def := Tiers.def(port.tier())
	return "trio" if def.base and port.room_type() == Tiers.BOSS else def.reach


## The hero killed by `hit`: who did it, for the summary and the three's lines.
func blame(hit: HitInfo) -> void:
	killer = _killer_name(hit)
	killer_kind = kind_of_killer(hit)


## What killed the hero (ShelterTalks) - "fall" (a pit), "breakdown" (the drum's glitch), a boss's id when its
## room says the blow is its boss's (BossRoom.killer_kind, asked of every level's boss: the Brigade's chain or men
## anywhere, the Kadrovik's own attacks anywhere and every enemy's in his hall, the Trio's blow), "works" (any other
## enemy of tier 2 only: «цеха» are its), else the enemy's role on tier 1 (creep, brute, shooter...); "" with nobody
## to blame, and for another enemy of tier 3 and on (no set: the entry goes on down the order).
func kind_of_killer(hit: HitInfo) -> String:
	if hit.tag == Player.FALL_TAG:
		return "fall"
	var boss := _boss_of(hit)
	if boss != "":
		return boss
	if not is_instance_valid(hit.source) or hit.source is not Enemy:
		return ""
	var def := Tiers.def(port.tier())
	if not def.base:
		return def.killer
	return String((hit.source as Enemy).role)


## The boss whose blow `hit` is, by its room: each level's boss in turn, tier 1's first, told whether the run is on
## its tier and in its room. "" none.
func _boss_of(hit: HitInfo) -> String:
	var tier_boss := Tiers.def(port.tier()).boss.id if port.tier() != 0 else &""
	var in_boss_room := port.room_type() == Tiers.BOSS
	for boss: BossDef in TierDef.bosses():
		var its_tier := boss.id == tier_boss
		var kind := BossRoom.make(boss, null).killer_kind(hit, its_tier, its_tier and in_boss_room)
		if kind != "":
			return kind
	return ""


## The name of whoever landed the hit; the kind of the hit when nobody is to blame.
func _killer_name(hit: HitInfo) -> String:
	if is_instance_valid(hit.source):
		var shown: Variant = hit.source.get(&"display_name")
		if shown is String and not (shown as String).is_empty():
			return shown
	return String(hit.kind)

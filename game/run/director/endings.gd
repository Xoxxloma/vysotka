## The run director's endings (task 46 T4 - out of run_director.gd): a run left mid-way
## for the menu (§8н.3), the mark of a run under way and its recovery after a crash
## (the save), the run closed - its summary, the meta's numbers, the end state - and
## the hero's death with who killed him. RunDirector holds it (RunContext.endings); the end's numbers
## are its own. No class_name: preload("res://run/director/endings.gd").
extends Node

## Task 100: the tags of the Kadrovik's own attacks - a stamp's blow and its «ОТКАЗАНО», a line, a
## ring; one that outlived him carries itself as its source (kadr_stamp.gd and the rest).
const KADR_TAGS: Array[StringName] = [
	preload("res://enemies/kadr_stamp.gd").TAG, preload("res://enemies/kadr_stamp.gd").REFUSAL_TAG,
	preload("res://enemies/kadr_resolution.gd").TAG, preload("res://enemies/kadr_circular.gd").TAG,
]

var d: RunDirector
var ctx: RunContext
## The run's end for its summary and the three's lines (ShelterTalks): who killed the hero - his name
## and his kind; the rooms done and the psychosis as it ended (§8н.8, R-85); its highest (0..100).
var killer: String = ""
var killer_kind: String = ""
var rooms_done: int = 0
var psychosis_at_end: float = 0.0
var psychosis_peak: float = 0.0


func _init(host: RunDirector) -> void:
	d = host
	ctx = d.ctx
	name = "EndingsPart"


## A new run: nothing of the last one's end.
func new_run() -> void:
	killer = ""
	killer_kind = ""
	rooms_done = 0
	psychosis_at_end = 0.0
	psychosis_peak = 0.0


## The run's psychosis now (`total`), its highest kept.
func track_psychosis(total: float) -> void:
	psychosis_peak = maxf(psychosis_peak, total)


## Rules §8н.3: a run goes on - out of the shelter, not ended (a death, a
## victory, quit_run()). The pause asks before leaving it for the menu; from the
## shelter it leaves at once.
func is_mid_run() -> bool:
	if d.run == null or d.in_basement():
		return false
	return not [RunDirector.State.IDLE, RunDirector.State.DEAD, RunDirector.State.VICTORY, RunDirector.State.BASEMENT].has(d.state)


## Rules §8н.3: the pause's «Выйти в меню» mid-run - the run counts as a death:
## its modules, upgrades and psychosis go with it (the lasting rewards and the
## purchases' knobs off now; the next run begins clean), its scrap stays (banked
## as it came, MetaStore); no noise of death, no summary, no end screen; the
## playtest record's outcome "quit". The caller changes the scene right after.
## False when no run goes on (is_mid_run()).
func quit_run() -> bool:
	if not is_mid_run():
		return false
	killer = ""
	if ctx.waves != null:
		ctx.waves.stop()
	close_run(false)
	d.set_state(RunDirector.State.DEAD)
	d.run_quit.emit(d.summary())
	ctx.rewards.clear_reward_modifiers()
	Upgrades.clear()
	MetaPerks.clear()
	return true


## The run ends (a death, a victory, the menu): the rooms done (R-85: a death in
## room 3 - 2), the psychosis now, and a return to the shelter counted (§8н.9).
## Rules §8ы.5: the run's mark kept - `rooms` cleared, its scrap, the house's count.
func mark_run(rooms: int) -> void:
	if d.run == null:
		return
	MetaStore.set_run_in_progress({
		"rooms": rooms,
		"scrap": d.run.scrap,
		"house": ctx.house.counting.duplicate(true) if ctx.house != null else {},
	})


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


func close_run(victory: bool) -> void:
	# Rules §8ям: the room's decree ends with the run.
	ctx.decrees.end_decree()
	# Rules §8ы.5: the run ends - its mark gone.
	MetaStore.clear_run_in_progress()
	# Rules §8ц.1: the run's counters kept in the house's window; the Brigade's
	# formation if the run ends in its fight.
	if ctx.house != null:
		ctx.house.end_run()
	for brigade in d.get_tree().get_nodes_in_group(Brigade.GROUP):
		if is_instance_valid(brigade) and (brigade as Brigade).is_active():
			ctx.bosses.keep_brigade(brigade)
	rooms_done = ctx.doors.rooms_before_tier + maxi(d.run.room - (0 if victory or d.state != RunDirector.State.FIGHT else 1), 0)
	psychosis_at_end = ctx.drum.psychosis_total() if ctx.drum != null else 0.0
	psychosis_peak = maxf(psychosis_peak, psychosis_at_end)
	MetaStore.add_story_return()
	# Rules §8о.2 (the critic's review): what the run was, for the lines that must
	# be true; task 27 §3: how it ended, for the three's lines (ShelterTalks).
	MetaStore.note_run_end("victory" if victory else "death", rooms_done, d.run.scrap, {
		"killer": "" if victory else killer_kind, "reach": _reach(), "psy": ShelterTalks.psy_of(psychosis_peak),
		"place": "%d:%d" % [d.tier_number(), d.run.room],
	})


## Task 27 §3: how far the run went (TierDef.reach) - tier 2 "t2" (§8яэ.1: tier 3 "t3"; 105.4: tier 4
## and on "t4"), the Trio's room "trio", the rest of tier 1 "t1"; "" outside the tiers.
func _reach() -> String:
	if d.tier_number() == 0:
		return ""
	var def := Tiers.def(d.tier_number())
	return "trio" if def.base and d.room_type() == Tiers.BOSS else def.reach


func on_player_died(hit: HitInfo) -> void:
	if d.state == RunDirector.State.DEAD or d.state == RunDirector.State.VICTORY or d.run == null:
		return
	killer = _killer_name(hit)
	killer_kind = _kind_of_killer(hit)
	ctx.waves.stop()
	close_run(false)
	d.set_state(RunDirector.State.DEAD)
	d.run_ended.emit(d.summary())


## Task 27 §3 (ShelterTalks): what killed the hero - "fall" (a pit), "breakdown"
## (the drum's glitch), "brigade" (tier 2's boss: its chain or one of its men;
## the author through the lead), "kadrovik" (tier 3's boss, task 100: _by_kadrovik),
## "works" (any other enemy of tier 2 - task 100, the lead: of tier 2 only, «цеха»
## are its; one condition till the author asks for each), "trio" (the boss of tier
## 1), else the enemy's role (creep, brute, shooter...); "" with nobody to blame,
## and for an enemy of tier 3 and on that is not the Kadrovik's (no set: the entry
## goes on down the order).
func _kind_of_killer(hit: HitInfo) -> String:
	if hit.tag == Player.FALL_TAG:
		return "fall"
	if is_instance_valid(hit.source) and (hit.source is Brigade or hit.source is BrigadeWorker or hit.source is BrigadeChain):
		return "brigade"
	if _by_kadrovik(hit):
		return "kadrovik"
	if not is_instance_valid(hit.source) or hit.source is not Enemy:
		return ""
	var def := Tiers.def(d.tier_number())
	if not def.base:
		return def.killer
	if hit.source is Boss:
		return "trio"
	return String((hit.source as Enemy).role)


## Task 100 (the lead: as the Brigade with its men): the Kadrovik killed him - his own blow (his
## stamps, sheets, lines and rings carry him as their source), an attack of his kinds that outlived
## him (KADR_TAGS), or an enemy's blow in his hall: only he and the clerks of his «По вызову» fight
## there - theirs, or a sheet's, a clerk's shot's or an archive file's whose thrower is gone.
func _by_kadrovik(hit: HitInfo) -> bool:
	var from := is_instance_valid(hit.source)
	if (from and hit.source is Kadrovik) or KADR_TAGS.has(hit.tag):
		return true
	if not _in_kadrovik_hall():
		return false
	return (from and hit.source is Enemy) or (not from and [Rivet.TAG, BossChunk.TAG].has(hit.tag))


## His hall: tier 3's boss room (the Kadrovik its boss; never the roof).
func _in_kadrovik_hall() -> bool:
	return d.tier_number() != 0 and Tiers.def(d.tier_number()).boss == TierDef.KADROVIK and d.room_type() == Tiers.BOSS


## The name of whoever landed the hit; the kind of the hit when nobody is to blame.
func _killer_name(hit: HitInfo) -> String:
	if is_instance_valid(hit.source):
		var shown: Variant = hit.source.get(&"display_name")
		if shown is String and not (shown as String).is_empty():
			return shown
	return String(hit.kind)

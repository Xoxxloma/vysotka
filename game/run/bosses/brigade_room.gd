## Tier 2's boss's room (§8у): the Brigade (t2boss/brigade) alone at its assembly hall's spawn point - its breaks
## letting in its Stakhanovites, its draws the run's, the formation the house remembers, its card, its phases and fall
## paid in scrap, its entrance as it comes in; its trophy by its foreman (§8щ.1). With the knob off the hall's
## stand-in (§8с.1): tier 2's horde with the brigadier.
extends BossRoom

const BRIGADE_SOUNDS := preload("res://enemies/brigade_sounds.gd")
## §8у: the Brigade once it is in; null before it and with the stand-in.
var _brigade: Brigade
## §8с.1: the stand-in's wave the brigadier leads.
const BRIGADIER_WAVE := 2


## §8ц.1: the formation that hurt the hero most in its fight, the house's flag (as it falls, or as the run ends in
## its fight).
static func keep(brigade: Brigade) -> void:
	if not HouseMemory.enabled() or not is_instance_valid(brigade):
		return
	var worst := brigade.worst_form()
	if worst != "":
		HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, worst)


## §8у (§8яэ.2): the Brigade fights with t2boss/brigade on; its stand-in else.
func _brigade_on() -> bool:
	return port.tuned(&"t2boss/brigade") >= 0.5


## §8у.9 its assembly hall; §8с.1 the stand-in's pillar hall.
func arena() -> StringName:
	return def.arena if _brigade_on() else RoomTemplates.TIER2_BOSS


## §13.11: its hall plays its own track; the stand-in's the tier's.
func track() -> StringName:
	return def.track if _brigade_on() else &""


## §8ц.8: the run reached the Brigade's hall - the boss the house will answer next.
func on_entered() -> void:
	if port.house != null:
		port.house.reach(def.id)


## §8у: one wave of one, at the hall's spawn point, timed (§8в.15); the stand-in's horde with the brigadier else.
func waves(rng: RandomNumberGenerator) -> Array:
	if not _brigade_on():
		return _stand_in(rng)
	timed = true
	return boss_waves()


func on_spawned(boss: Actor) -> void:
	var brigade := boss as Brigade
	if brigade == null:
		return
	_brigade = brigade
	# §8у.13: its breaks in phases 2-3 let in its Stakhanovites.
	brigade.call_in = _call_in
	# Its draws the run's: the same seed, the same fight.
	brigade.seed_rng(hash([port.run.run_seed, Brigade.ROLE]))
	# §8ц.2: the house remembers the formation that hurt most; §8ц.1 the one that hurts most this time kept as it falls.
	brigade.remembered = Brigade.form_of(port.house_answer(def.id, "form"))
	brigade.fell.connect(_keep.bind(brigade))
	# §8ч.2: its card at its fall.
	brigade.fell.connect(func() -> void: Archive.open_card(Brigade.ROLE))
	# §8б.17: its phases and its fall paid in scrap.
	port.watch_scrap(brigade)
	brigade.fell.connect(port.pay_scrap.bind(&"fall"))
	BRIGADE_SOUNDS.listen(brigade)  # Its sounds by its signals.
	# §8у.7: its entrance as it comes in.
	if port.tuned(&"boss2/intro") >= 0.5:
		var cue := STAGE_CUE.entrance(def)
		cue.actor = brigade
		port.entrance(cue)


## §8с.1: the hall's stand-in - tier 2's horde, the brigadier (an elite brute, a loader among the workers) at the
## front of its third wave.
func _stand_in(rng: RandomNumberGenerator) -> Array:
	var rows := stand_in_rows(rng)
	if rows.size() > BRIGADIER_WAVE:
		(rows[BRIGADIER_WAVE] as Array).push_front({"role": Roles.BRUTE, "elite": true})
	return stand_in_roles(rows)


func _keep(brigade: Brigade) -> void:
	keep(brigade)


func speak(text: String, seconds: float) -> Actor:
	if not is_instance_valid(_brigade) or _brigade.is_falling():
		return null
	_brigade.say(text, seconds)
	return _brigade


## §8у.8: its men lie till its fall is played through.
func fallen_body() -> Actor:
	return _brigade if is_instance_valid(_brigade) and _brigade.health.is_dead() else null


func says_last_word() -> bool:
	return is_instance_valid(_brigade) and _brigade.is_falling() and _brigade.line_text() != ""


## §8у.13: its Stakhanovites (the role «shock»; creeps while there is none) let in by the ways in - §8у.14 no more
## than t2boss/extras_max of them alive or on their way in.
func _call_in(count: int) -> void:
	var scene: PackedScene = port.enemy_scenes.get(Roles.SHOCK, port.enemy_scenes.get(Roles.CREEP))
	if scene == null:
		return
	var room := roundi(Brigade.tuned(&"t2boss/extras_max")) - port.extras()
	var scenes: Array[PackedScene] = []
	for _i: int in mini(count, maxi(room, 0)):
		scenes.append(scene)
	port.waves.send_in(scenes)


## §8щ.1: where the Brigade fell - its foreman (the room's middle without it).
func trophy_spot() -> Vector3:
	for node: Node in port.arena.get_tree().get_nodes_in_group(Brigade.GROUP):
		var brigade := node as Brigade
		if brigade == null or not port.arena.is_ancestor_of(brigade):
			continue
		for worker: BrigadeWorker in brigade.workers:
			if is_instance_valid(worker) and worker.foreman:
				return worker.global_position
		return brigade.global_position
	return super()


## Its blow wherever it lands (§8як.1 "brigade"): its chain or one of its men.
func killer_kind(hit: HitInfo, _its_tier: bool, _here: bool) -> String:
	var source := hit.source
	if is_instance_valid(source) and (source is Brigade or source is BrigadeWorker or source is BrigadeChain):
		return String(def.id)
	return ""


## §8ц.1: the run ends in its fight - the formation that hurt most kept.
func on_run_closed() -> void:
	for node: Node in port.arena.get_tree().get_nodes_in_group(Brigade.GROUP):
		var brigade := node as Brigade
		if brigade != null and is_instance_valid(brigade) and brigade.is_active():
			keep(brigade)

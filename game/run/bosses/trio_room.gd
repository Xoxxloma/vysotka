## Tier 1's boss's room (§7а, §8о.4): the Trio alone at her lobby's spawn point, seeded by the run; her entrance
## over the fight just begun; her fall paid in scrap, her trophy by her body (§8щ.1), her card; the head in front marks
## her fight for its next (§8ц.9).
extends BossRoom

## §8о.4: whether she was met before this room (the first meeting reads her whole round of heads).
var _met_before: bool = true
## Her body: the lone one of its wave, kept past her fall.
var _her: Boss
## §8щ.1: where her trophy lies, set as she falls; INF none yet.
var _fell_at: Vector3 = Vector3.INF


## §8о.4: met once, her lines stand on the install screen from then on (§8а.12); §7а.11: the fights with her counted
## (the record: the attempt she fell on).
func on_entered() -> void:
	_met_before = MetaStore.boss_met()
	MetaStore.set_boss_met()
	MetaStore.add_boss_attempt()


## Her alone, her scene the run's (RunDirector.setup's role, else hers).
func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()


## She chooses her heads by the run's seed; her phases paid in scrap (§8б.17); §8о.4 her entrance - the full one at
## the first meeting (or with boss/intro_full), one head's line after.
func on_begun(_took: bool) -> void:
	port.seed_bodies()
	for enemy: Node3D in port.waves.get_enemies():
		if is_instance_valid(enemy) and enemy is Boss:
			_her = enemy as Boss
			port.watch_scrap(_her)
	if port.tuned(&"boss/intro") < 0.5:
		return
	var cue := STAGE_CUE.entrance(def)
	cue.waves = port.waves
	cue.full = not _met_before or port.tuned(&"boss/intro_full") >= 0.5
	port.entrance(cue)


func after_fall(boss: Actor) -> void:
	var her := boss as Boss
	# §8б.17: her fall paid in scrap, as she sinks.
	if her != null:
		port.pay_scrap(&"fall")
	# §8щ.1: her trophy where she fell - by her body, not in it.
	_fell_at = boss.global_position if is_instance_valid(boss) else Vector3.INF
	if her != null and port.arena != null:
		_fell_at = her.trophy_spot(port.floor_spot)
	# §8ч.2: her card.
	Archive.open_card(def.role)


## The head in front (Boss.intro_head's names: cook, cleaner, warden).
func mark() -> StringName:
	return Boss.intro_head(_her.persona) if is_instance_valid(_her) else &""


func speak(text: String, seconds: float) -> Actor:
	if not is_instance_valid(_her) or _her.is_falling():
		return null
	_her.figure.say(text, seconds)
	return _her


## Told down as she lies, she leaves her figure for her body herself (Boss._die).
func fallen_body() -> Actor:
	return _her if is_instance_valid(_her) and _her.is_falling() else null


## Her blow on her tier (§8як.1 "trio").
func killer_kind(hit: HitInfo, its_tier: bool, _here: bool) -> String:
	return String(def.id) if its_tier and is_instance_valid(hit.source) and hit.source is Boss else ""


func trophy_spot() -> Vector3:
	return _fell_at if _fell_at != Vector3.INF else super()

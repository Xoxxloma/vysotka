## The soak bot of a run's chamber (rules §8яяг): it goes with the chamber it is given, a build put on at the
## start or taken on the way - of a choice one of the chamber's own passives at random, with none of any card - and
## stops past the tier it is told. Started by tools/soak_chambers.gd; it names nothing of §8яяг's own: an older tree
## plays with it too.
extends "res://tests/soak/soak_bot.gd"

## The passive that lets F fly him back, and when after the shot the bot asks for it, s.
const WAY_BACK := &"lunge_ticket"
const BACK_FROM := 0.35
const BACK_TILL := 0.75
## Nearer than this the cursor says no direction, m.
const CURSOR_MIN := 0.3

## The chamber the run is played with; &"" - what the drum starts with.
var chamber: StringName = &""
## The chamber's level from the start (1-3), the passives put on from the start.
var chamber_level: int = 1
var build: Array[StringName] = []
## Every choice of an augmentation is left lying: the run stays with `build`.
var hold: bool = false
## The run ends as this tier is behind; 0 - at the run's own end.
var last_tier: int = 0

var _picks := RandomNumberGenerator.new()


func _run_laid(director: RunDirector, drum: DrumController) -> void:
	_picks.seed = hash([director.run.run_seed, &"soak_picks"])
	if director.in_basement():
		return
	# A run that begins on a tier or at its boss has no shelter to choose at.
	if chamber != &"" and not drum.drum.module_ids().has(chamber):
		drum.drum.replace_start(maxi(drum.drum.shot_chamber(), 0), chamber)
	_put_on(drum)


func _ended_early(director: RunDirector) -> String:
	return "passed tier %d" % last_tier if last_tier > 0 and director.run.level > last_tier else ""


func _answer_install(director: RunDirector, drum: DrumController) -> void:
	if not director.services.talks.start_pick_open:
		super(director, drum)
		return
	director.install_carried(chamber, 0)
	_put_on(drum)


## A way back open after a flight («Туда и обратно»): F again, which the drum's readiness does not say.
func _fight(frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena, drum: DrumController) -> void:
	super(frame, step, player, waves, arena, drum)
	if not drum.drum.module_ids().has(WAY_BACK) or drum.is_ready():
		return
	var since := drum.cooldown_total() - drum.cooldown_left()
	if since > BACK_FROM and since < BACK_TILL and _nearest_enemy(player, waves) != null:
		_set_action(&"drum_fire", frame % 2 == 0)


## The Conductor behind his orchestra takes a quarter of a blow: the nearest group that still plays before him, by its
## hurtbox - it stands where the hero is along the stand.
func _nearest_enemy(player: Node3D, waves: WaveDirector) -> Node3D:
	var target := super(player, waves)
	if not (target is Conductor or target is OrchestraSection):
		return target
	var best := INF
	for enemy in _tree.get_nodes_in_group(Groups.ENEMIES):
		var section := enemy as OrchestraSection
		if section == null or not section.is_active():
			continue
		var distance := section.hurtbox.global_position.distance_squared_to(player.global_position)
		if distance < best:
			best = distance
			target = section.hurtbox
	return target


## By the cursor put on his target, as a player does: by the direction alone (soak_bot_walk.gd) a throw falls PlayerAim's
## five metres ahead, over the head of one who stands close.
func _aim(player: Node3D, direction: Vector3) -> void:
	var hero := player as Player
	var camera := player.get_viewport().get_camera_3d()
	if hero == null or camera == null or _flat(direction).length() < CURSOR_MIN:
		super(player, direction)
		return
	var at := _flat(player.global_position + direction)
	at.y = Tuning.f(&"player/aim_plane_height", 0.0)
	hero.clear_aim_override()
	var motion := InputEventMouseMotion.new()
	motion.position = player.get_viewport().get_screen_transform() * camera.unproject_position(at)
	motion.global_position = motion.position
	Input.parse_input_event(motion)


func _put_on(drum: DrumController) -> void:
	for id in build:
		for place in drum.drum.chamber_count():
			if drum.can_install(place, id) and drum.drum.is_empty_chamber(place):
				drum.install(place, id)
				break
	for step in chamber_level - 1:
		drum.drum.raise_level(chamber, chamber_level)
	Events.drum_changed.emit()


func _take_cards(director: RunDirector) -> void:
	var rewards := director.services.rewards
	var offered := rewards.offered_upgrades()
	if not offered.is_empty():
		rewards.take_upgrade(offered[0])
		_upgrades_taken += 1
	var augments := rewards.offered_augments()
	if augments.is_empty():
		return
	_augments_taken += 1
	var own := augments.filter(func(id: StringName) -> bool: return chamber != &"" and String(id).begins_with(String(chamber) + "_"))
	var from: Array = augments if own.is_empty() else own
	var pick: StringName = from[_picks.randi_range(0, from.size() - 1)]
	var places := rewards.augment_chambers(pick)
	if not hold and rewards.take_augment(pick, places[0] if not places.is_empty() else -1):
		return
	if not rewards.scrap_augments():
		rewards.leave_augments()

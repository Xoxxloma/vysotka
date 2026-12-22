## What every playable scene shares: lighting, the drum and the rule for where
## the camera may travel. Used by main.gd (the run) and playground.gd (the grey
## test room).
class_name Stage
extends RefCounted

## Metres of floor the default lens shows around the focus (pitch 55, distance 24, fov 38).
const CAMERA_MARGIN_X := 9.0
const CAMERA_MARGIN_NORTH := 6.5
const CAMERA_MARGIN_SOUTH := 7.0

const COLOR_BACKGROUND := Color(0.02, 0.02, 0.04)
const COLOR_AMBIENT := Color(0.42, 0.46, 0.54)
## Task 34 (rules §8яо.4-5): the run's dash upgrades.
const DASH_UPGRADES := preload("res://run/dash_upgrades.gd")
const STYLE_EFFECTS := preload("res://run/style_effects.gd")
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")
## §8яд: «СОРВАН» beside the hero as his strong strike is broken off (the scriptwriter's).
const STRIKE_BROKEN_TEXT := &"STRIKE_BROKEN"


## The drum of a scene: the controller and the two nodes that perform what it fires.
class DrumRig:
	extends RefCounted
	var drum: DrumController
	var effects: ModuleEffects
	var augments: Augments
	var trophies: Trophies
	var loop: DrumLoop
	var psychosis: PsychosisLoop
	## Rules §8яо.4-5 (task 34): the run's dash upgrades (dash_upgrades.gd).
	var dash_ups: DASH_UPGRADES
	var shooter: ShooterEffects


## Where the camera focus may travel so the view never shows the void outside the
## room: the room shrunk by what the lens already sees around the focus. A room
## smaller than the view pins the camera to one point.
static func camera_bounds(room: Rect2) -> Rect2:
	var left := room.position.x + CAMERA_MARGIN_X
	var right := room.end.x - CAMERA_MARGIN_X
	var top := room.position.y + CAMERA_MARGIN_NORTH
	var bottom := room.end.y - CAMERA_MARGIN_SOUTH
	if left > right:
		left = (left + right) * 0.5
		right = left
	if top > bottom:
		top = (top + bottom) * 0.5
		bottom = top
	return Rect2(left, top, right - left, bottom - top)


## Adds the drum to `parent`, after its other children: the DrumController, then
## ModuleEffects, bound to it and to `player` (§8яу.1: no Glitches). Nothing is started:
## whoever owns the run gives the controller its generator (DrumController.setup)
## and says when there is a fight (`combat_active`, `input_enabled`). The widget
## and the psychosis scale are the interface's: RunOverlay.bind_drum(). The hero's
## strong strike reads the drum's psychosis through the Callable given here, and its
## break is said beside him from here (the strike names neither the drum nor the interface).
static func add_drum(parent: Node, player: Hero) -> DrumRig:
	var rig := DrumRig.new()
	rig.drum = DrumController.new()
	rig.drum.name = "DrumController"
	parent.add_child(rig.drum)
	# §8яу.20 («Инерция»): psychosis from the drum; §8яд: «СОРВАН» beside him as it is broken off.
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike if player != null else null
	if strike != null:
		strike.setup(rig.drum.psychosis_total)
		strike.broken.connect(func(_reason: StringName) -> void: HeroCaption.say(player, Strings.of(STRIKE_BROKEN_TEXT)))
	rig.effects = ModuleEffects.new()
	rig.effects.name = "ModuleEffects"
	parent.add_child(rig.effects)
	rig.effects.setup(rig.drum, player)
	# Task 8 (rules §8б.11): the passive augments of the rewards' drum.
	rig.augments = Augments.new()
	rig.augments.name = "Augments"
	parent.add_child(rig.augments)
	rig.augments.setup(rig.drum, rig.effects, player)
	# Rules §8щ (task 21, idea 11): the bosses' trophies of the rewards' drum.
	rig.trophies = Trophies.new()
	rig.trophies.name = "Trophies"
	parent.add_child(rig.trophies)
	rig.trophies.setup(rig.drum, rig.effects, player)
	# Task 10 (rules §8в.5, §8в.10): the fists charge the loop's drum and glow.
	rig.loop = DrumLoop.new()
	rig.loop.setup(rig.drum, player)
	parent.add_child(rig.loop)
	# Rules §8в.12: the loop's psychosis - phantoms, the screen's glitches, the breakdown.
	rig.psychosis = PsychosisLoop.new()
	rig.psychosis.setup(rig.drum)
	parent.add_child(rig.psychosis)
	# Rules §8яо.4-5 (task 34): «Хронослед» and «Жёсткая посадка» strike by the drum's effects.
	var dash_ups := DASH_UPGRADES.new()
	dash_ups.setup(player, rig.effects)
	rig.dash_ups = dash_ups
	parent.add_child(dash_ups)
	# Rules §8яс.11 (task 44.5): the agile's and the crossings' effects (style_effects.gd).
	var style := STYLE_EFFECTS.new()
	style.setup(player, rig.effects, rig.drum)
	parent.add_child(style)
	# Rules §8яу.17-21 (task 50): the fourth style's (psych_effects.gd).
	var psych := PSYCH_EFFECTS.new()
	psych.name = "PsychEffects"
	psych.setup(player, rig.effects, rig.drum)
	parent.add_child(psych)
	# Rules §8яс.11-12 (task 44.5, step 2): the shooter's cards and chambers in the fight.
	rig.shooter = ShooterEffects.new()
	rig.shooter.name = "ShooterEffects"
	parent.add_child(rig.shooter)
	rig.shooter.setup(rig.drum, rig.effects, player)
	# Rules §3а: the drum on the hero's forearm turns with every shot.
	if player != null:
		DrumArm.attach(player, rig.drum)
	return rig


## Adds the environment and the key light as children of `parent`: the light of
## the gutted flat when the art of the rooms is there (RoomLook, D-037), the grey
## room's otherwise.
static func add_lighting(parent: Node) -> void:
	if RoomLook.add_lighting(parent):
		return
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = COLOR_BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = COLOR_AMBIENT
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.1, 0.12, 0.2)
	environment.fog_density = 0.008

	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	parent.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "KeyLight"
	sun.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	sun.light_energy = 0.9
	sun.light_color = Color(0.85, 0.9, 1.0)
	sun.shadow_enabled = true
	parent.add_child(sun)

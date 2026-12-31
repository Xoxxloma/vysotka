## What every playable scene shares: lighting and the drum (where the camera may travel: core/camera_view.gd).
## Used by main.gd (the run) and playground.gd (the grey test room).
class_name Stage
extends RefCounted

const COLOR_BACKGROUND := Color(0.02, 0.02, 0.04)
const COLOR_AMBIENT := Color(0.42, 0.46, 0.54)
## Rules §8яо.4-5: the run's dash upgrades.
const DASH_UPGRADES := preload("res://run/dash_upgrades.gd")
const STYLE_EFFECTS := preload("res://run/style_effects.gd")
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")
const ZEROING := preload("res://run/zeroing.gd")
const SHOVE_CARDS := preload("res://run/shove_cards.gd")


## The drum of a scene: the controller and the two nodes that perform what it fires.
class DrumRig:
	extends RefCounted
	var drum: DrumController
	var effects: ModuleEffects
	var augments: Augments
	var passives: Passives
	var trophies: Trophies
	var loop: DrumLoop
	var psychosis: PsychosisLoop
	## Rules §8яо.4-5: the run's dash upgrades (dash_upgrades.gd).
	var dash_ups: DASH_UPGRADES
	var shooter: ShooterEffects


## Adds the drum to `parent`, after its other children: the DrumController, then
## ModuleEffects, bound to it and to `player` (§8яу.1: no Glitches). Nothing is started:
## whoever owns the run gives the controller its generator (DrumController.setup)
## and says when there is a fight (`combat_active`, `input_enabled`). The widget
## and the psychosis scale are the interface's: RunOverlay.bind_drum(). The hero's
## strong strike reads the drum's psychosis through the Callable given here; its break and
## the drum's next shot are said over him by his mark (ChamberMark), wired here (the strike
## and the loop name neither the drum's view nor the interface). `run_of` () -> RunState: the run whose cards act
## here (its holder's; none - a scene with no run).
static func add_drum(parent: Node, player: Hero, run_of: Callable = Callable()) -> DrumRig:
	var rig := DrumRig.new()
	rig.drum = DrumController.new()
	rig.drum.name = "DrumController"
	parent.add_child(rig.drum)
	# §8яу.20 («Инерция»): psychosis from the drum; §8яд: «СОРВАН» beside him as it is broken off.
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike if player != null else null
	if strike != null:
		strike.setup(rig.drum.psychosis_total)
		strike.broken.connect(ChamberMark.say_broken.bind(player).unbind(1))
	rig.effects = ModuleEffects.new()
	rig.effects.name = "ModuleEffects"
	parent.add_child(rig.effects)
	rig.effects.setup(rig.drum, player, run_of)
	# Rules §8яъ: a shot that would go nowhere is asked of its effect.
	var effects := rig.effects
	rig.drum.blocked = func(id: StringName) -> bool:
		var effect := effects.effect_of(id) if is_instance_valid(effects) else null
		return effect != null and effect.is_blocked()
	# Rules §8яяг: a press of F that goes on with its last shot.
	rig.drum.again = func(id: StringName) -> bool:
		var effect := effects.effect_of(id) if is_instance_valid(effects) else null
		return effect != null and effect.again()
	# Rules §8б.11: the passive augments of the rewards' drum.
	rig.augments = Augments.new()
	rig.augments.name = "Augments"
	parent.add_child(rig.augments)
	rig.augments.setup(rig.drum, rig.effects, player)
	# Rules §8яяг: the chambers' own passives.
	rig.passives = Passives.new()
	rig.passives.name = "Passives"
	parent.add_child(rig.passives)
	rig.passives.setup(rig.drum, rig.effects, player)
	# Rules §8щ: the bosses' trophies of the rewards' drum.
	rig.trophies = Trophies.new()
	rig.trophies.name = "Trophies"
	parent.add_child(rig.trophies)
	rig.trophies.setup(rig.drum, rig.effects, player)
	# Rules §8в.5, §8в.10: the fists charge the loop's drum and glow.
	rig.loop = DrumLoop.new()
	rig.loop.setup(rig.drum, player)
	rig.loop.mark_due.connect(ChamberMark.attach)
	parent.add_child(rig.loop)
	# Rules §8в.12: the loop's psychosis - phantoms, the screen's glitches, the breakdown.
	rig.psychosis = PsychosisLoop.new()
	rig.psychosis.setup(rig.drum)
	parent.add_child(rig.psychosis)
	_add_cards(rig, parent, player, run_of)
	# Rules §3а: the drum on the hero's forearm turns with every shot.
	if player != null:
		DrumArm.attach(player, rig.drum)
	return rig


## The nodes the run's cards act through, each asks `run_of` which it holds or reads the knobs they lay.
static func _add_cards(rig: DrumRig, parent: Node, player: Hero, run_of: Callable) -> void:
	# Rules §8яо.4-5, §8б.11: «Хронослед», «Жёсткая посадка», «Кинетик» strike by the drum's effects.
	var dash_ups := DASH_UPGRADES.new()
	dash_ups.setup(player, rig.effects, run_of)
	rig.dash_ups = dash_ups
	parent.add_child(dash_ups)
	# Rules §8б.11: the cards about what he sends flying.
	var shove_cards := SHOVE_CARDS.new()
	shove_cards.name = "ShoveCards"
	shove_cards.setup(player, rig.drum, run_of)
	parent.add_child(shove_cards)
	# Rules §8яс.11: the agile's and the crossings' effects (style_effects.gd).
	var style := STYLE_EFFECTS.new()
	style.setup(player, rig.effects, rig.drum)
	parent.add_child(style)
	# Rules §8яу.17-21: the fourth style's (psych_effects.gd).
	var psych := PSYCH_EFFECTS.new()
	psych.name = "PsychEffects"
	psych.setup(player, rig.effects, rig.drum)
	parent.add_child(psych)
	# Rules §8яс.11-12: the shooter's cards and chambers in the fight.
	rig.shooter = ShooterEffects.new()
	rig.shooter.name = "ShooterEffects"
	parent.add_child(rig.shooter)
	rig.shooter.setup(rig.drum, rig.effects, player, run_of, rig.effects.chamber_blow)
	# Rules §8яф.23: «Пристрелка» - the crit of a shot that grows.
	var zeroing := ZEROING.new()
	zeroing.name = "Zeroing"
	zeroing.setup(rig.effects, run_of)
	parent.add_child(zeroing)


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

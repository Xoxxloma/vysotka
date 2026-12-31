## The state of one run: its seed, where the player is and the counters the end
## screen shows. Deterministic: every random stream of the run comes from rng().
class_name RunState
extends RefCounted

## Streams of rng(): spawn points are drawn per room, the drum has one generator for the whole run.
const STREAM_SPAWNS := 2
const STREAM_TIER := 4
const STREAM_DRUM := 10
## The choices of the upgrades of a room, one stream each (the first at this, the second at this + 1...).
const STREAM_UPGRADE := 20
## Rules §8б.8: the draws of the augmentations' choices.
const STREAM_AUGMENT := 30
## Which cards of those choices come flashed (AugmentDraw.flashed), one stream each: the cards are the same with it and without.
const STREAM_FLASH := 9000

var run_seed: int = 0
## Both count from 1.
var level: int = 1
var room: int = 1
## Counters for the end screen.
var kills: int = 0
var scrap: int = 0
## Rest rooms the player chose.
var rests_taken: int = 0
## Rules §8а: the path the player is on, the places used (TierPlan.room_key -> true: none repeats in a run); the
## tier's plan is the director's.
var path: StringName = &""
var tier_used: Dictionary = {}
## Rules §13.11: the ordinary fight track picked on each tier come to (its set's
## number, MusicSet, -> its id; MusicVariants.enter).
var music: Dictionary[int, StringName] = {}
## Rules §8ж.5-6: the health «Нанорем» gave back this run.
var nanorem_healed: float = 0.0
## §8ян.7: what it gave back in the room it gives in now (its level, its
## room: Upgrades.nanorem_heal - upgrade/nanorem_room_cap at most).
var nanorem_room: float = 0.0
var nanorem_room_at: Vector2i = Vector2i(-1, -1)
## Rules §8яс: the cards taken, in order (Styles.take: upgrades, the
## teacher's perks, augmentations, trophies), and how many of them by the first
## boss's room (-1 before it).
var cards_taken: Array[StringName] = []
var cards_at_boss: int = -1
## Step 2 (§8яс.11): the crossings given their place in a choice once.
var crossings_shown: Array[StringName] = []
## Rules §8яс.17: a run of one style - its code (Styles.HEAVY...), fixed
## at the shelter's door (Styles.chosen(), Settings); &"" any.
var style_only: StringName = &""
## «Старьёвщик» (§8яс.11): the share of a scrap's bonus not yet a whole one, carried on.
var scavenger_carry: float = 0.0
## «Пристрелка» (§8яф.23): the shots since the last one that was a crit - its chance grows by them, over the rooms.
var shots_uncrit: int = 0
## Rules §8ят.6: the health he entered tier 1's fourth fighting room with (-1: not reached).
var hp_fight4: float = -1.0
## Rules §8м.5: the health «Подпитка» gave back this run.
var feed_healed: float = 0.0
## §8д.4: the assemblies the run's rooms were set with so far.
var assembly_picks: AssemblyPicks = AssemblyPicks.new()
## The hero's health the run's events added (§8ш).
var max_hp: float = 0.0
## The hero's armour the run added (the notebook's gift, rules §8м.2's bar).
var armor: float = 0.0
## Rules §8б: the upgrades taken (id -> its level, 1-3; a rung, a crossing, a teacher's
## perk 1), the fighting rooms of the tier cleared (an upgrade after every second), the
## augmentations of the elites taken (their containers opened, «В ЛОМ» too: §8б.7).
var upgrades: Dictionary[StringName, int] = {}
## Its chamber is overclocked (the director's, by the drum as it is): a card that overclocks it gives nothing.
var overclocked: bool = false
## The chamber the run is played with (ModuleDb id; the director's, by the drum as it is), &"" none: some
## cards do not go with some (StyleCards.held_back).
var chamber: StringName = &""
## The open choice's cards and the level each brings (id -> level; Upgrades.offer_levels); {} none open.
var offered: Dictionary[StringName, int] = {}
## The stage of the cards' levels opened for this run (run/card_levels.gd),
## fixed at the shelter's door (-1 not yet: the save's); the bosses won in it (the
## rung comes on the stairs after the first).
var unlock_stage: int = -1
## §8яю.2: the tiers' alarms of this run, by tier - the save's as it begins, fixed at the same door.
var alarms: Dictionary[int, TierAlarm] = {}
## This run's wins and deaths count between the runs - fixed at the same door (none counts before it); false on a
## preset's purchases, with the alarm forced, in the Host's arena.
var writes_progress: bool = false
var bosses_won: int = 0
var fighting_cleared: int = 0
var augments_taken: int = 0
## Rules §8т.4: the workshops' roles the run has met (Roles.of_tier(2):
## a room meets one new at most).
var met_roles: Dictionary[StringName, bool] = {}
## Rules §8яв.2г: the vents will be at the door of this tier's fork
## (t2/vent_offer, drawn as tier 2 begins).
var vent_offer: bool = false
## Rules §8ш: the residents' events met this run (id -> its
## choice) - each once a run.
var events_met: Dictionary = {}
## §8ш.3: the snitch's deals - the elites still to come with no shield, the
## waves more in the next fighting rooms; the off-shift's fists of this tier
## (a share, within TierRewards.punch_cap(); gone with the tier).
var bare_elites: int = 0
var extra_waves: int = 0
var punch_tier: float = 0.0
## §8ш.10: the delivery - the fights still to come whose enemies run faster, by what share (`enemy_rush`); the hero's
## run the events added (a share, till the run ends).
var rush_fights: int = 0
var enemy_rush: float = 0.0
var run_speed: float = 0.0
## §8ш.9: the rungs a resident's deal moved this tier's alarm by, till the tier's end (Alarm.rungs).
var alarm_shift: int = 0
## Rules §8ц: the house's answers to this run (HouseMemory.answers)
## and the tiers whose path it has closed already (once a tier).
var house_answers: Array[Dictionary] = []
var house_closed: Dictionary = {}
## Rules §8с.13: tier 2's sure pair of a belt and a press laid.
var pair_laid: bool = false
## Rules §8ям.1: the decrees whose rooms the run has been in, each once: the plan of a tier draws none of them again
## while its set has others (TierPlan.lay_decrees).
var decrees_had: Array[StringName] = []
## Rules §8н.11: the things of the real world its rooms took: a kit -> the tier it stood on (each once a run).
var reality: Dictionary[StringName, int] = {}
## Rules §8яяа.1: the run's easter - {id, tier, room} once its door showed
## (at most one a run), "entered" once the hero went in; empty none yet.
var easter: Dictionary = {}


static func start(p_seed: int) -> RunState:
	var run := RunState.new()
	run.run_seed = p_seed
	return run


## A seed for "new run" that is different every time the game is played.
static func random_seed() -> int:
	var generator := RandomNumberGenerator.new()
	generator.randomize()
	# Six digits: short enough to read off the end screen and type back in.
	return generator.randi_range(100000, 999999)


## True when the run holds card `id` (an upgrade, a rung, a crossing, a teacher's perk): its behaviour asks
## this, no knob (engineering §14 П2).
func has_card(id: StringName) -> bool:
	return upgrades.get(id, 0) > 0


## The level the run holds of card `id`, 0 none.
func card_level(id: StringName) -> int:
	return upgrades.get(id, 0)


## A generator of its own for one purpose in the current room: the same seed,
## level, room and `stream` always give the same numbers, and two streams never
## share theirs.
func rng(stream: int) -> RandomNumberGenerator:
	var generator := RandomNumberGenerator.new()
	generator.seed = hash([run_seed, level, room, stream])
	return generator

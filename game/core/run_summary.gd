## How a run ended, for the end screens (docs/engineering.md §14 П3): what RunDirector.run_ended and run_quit carry
## and RunLive.summary() answers - the outcome, where it ended, the run's numbers and what it took. Made by the run as
## it ends; the end screens, the shelter and the meta read it. Not the run's file (run/run_summary.gd writes that).
class_name RunSummary
extends RefCounted

# --- how it ended ---
## A victory; §8яг a victory on the roof - a pass of the whole game; §8яе.0 the Host's arena (F1: no shelter after).
var victory: bool = false
var passed: bool = false
var host: bool = false
## Who killed the hero (Endings: the killer's name as the death screen says it), "" none.
var killer: String = ""
## §8ц.9: the boss says its word over the hero - the static waits this long, s; 0 nobody speaks.
var last_word_sec: float = 0.0

# --- where (rules §8с.8) ---
## The run's level and room as it ended, the rooms of that level's plan.
var level: int = 0
var room: int = 0
var rooms: int = 0
## The tier it ended on (0 outside a tier) and its name («Цеха»; "" none).
var tier: int = 0
var tier_name: String = ""

# --- the run's numbers ---
var run_seed: int = 0
## Its time, s.
var time_sec: float = 0.0
var kills: int = 0
var scrap: int = 0
## The rests it took.
var rest_taken: int = 0
## Rules §8ят.6: the health entering tier 1's fourth fighting room; -1 not reached.
var hp_fight4: float = -1.0
## Rules §8н.8: the rooms done (§8с.8: of every tier of the run) and the psychosis as it ended.
var rooms_done: int = 0
var psychosis: float = 0.0

# --- what it took and opened ---
## The cards it took (id -> times), for the end's plate and screen.
var cards: Dictionary[StringName, int] = {}
## §8щ: the boss trophies' slots of the drum as it ended (DrumController.trophy_slots); [] no drum.
var trophies: Array[StringName] = []
## The stages of the cards (CardStage) the run began at and the next run begins at: what it opened between them.
var unlock_from: int = 0
var unlock_to: int = 0
## Rules §8яж: the run's results out of its log (RunLog.end_stats); {} with no log.
var stats: Dictionary = {}

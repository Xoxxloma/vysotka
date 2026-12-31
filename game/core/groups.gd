## The names of the node groups a lower layer looks for (docs/engineering.md §1.1): the name lives here,
## in the core, so a room or a pickup can find the enemies, the HUD or the director without naming their
## classes. One constant a group; its owner joins it with add_to_group(Groups.X).
class_name Groups
extends RefCounted

## The hero (player.tscn).
const PLAYER := &"player"
## Every enemy (Enemy._ready).
const ENEMIES := &"enemies"
## The room (Arena): enemies and the hero ask it where the shaft is.
const ARENA := &"arena"
## The drum's controller: Strike finds it there («Инерция» asks its psychosis).
const DRUM_CONTROLLER := &"drum_controller"
## The things on the floor the player takes with `interact`.
const AUGMENT_PICKUPS := &"augment_pickups"
const NOTE_PICKUPS := &"note_pickups"
const REWARD_PICKUPS := &"reward_pickups"
const UPGRADE_PICKUPS := &"upgrade_pickups"
## The lights over the finds to take (pickups/find_beam_look.gd): of those by one edge of the screen the nearest shines.
const FIND_BEAMS := &"find_beams"
## The run's director: the pause menu asks it what the run has taken (§8б.22).
const RUN_DIRECTOR := &"run_director"
## The story's director in the scene (§8яд.7: FightCursor finds it here).
const STORY_DIRECTOR := &"story_director"
## The films played by another than the story's director (the house between the tiers): in it while they are on.
const FILMS := &"films"
## The bodies drawn once under the floor before their first fight (EnemyWarmup): with one in, the room must be drawn.
const WARMED_BODIES := &"warmed_bodies"
## The HUD a boss tells its bar (§8у.13).
const GAME_HUD := &"game_hud"
## The HUD's panels a mark by the screen's edge keeps off (art/edge_pointer.gd).
const KEEP_CLEAR := &"keep_clear"
## The run's overlay: the debug HUD calls start_new_run() through it.
const RUN_OVERLAY := &"run_overlay"
## The room's waves (§8яу.40: the ladder finds them by it, spawn_at).
const WAVE_DIRECTORS := &"wave_directors"
## The psychosis ladder (§8яу): its looks over the room and the HUD's bar find it here.
const PSYCHOSIS_LADDER := &"psychosis_ladder"
## The ladder's false zones (§8яу.40, LieZone, any FalseZone): LieLook draws their contour, the ladder counts them.
const LIE_ZONES := &"lie_zones"
## The room's things broken by blows (KitItem; Breakables reads their break_class).
const BREAKABLE := &"breakable"
## The hall's goal boards (HallBoard): the Brigade's wall board is never one of them.
const HALL_BOARDS := &"hall_boards"

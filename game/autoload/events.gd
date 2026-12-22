## Global signal bus (autoload `Events`). Owned by the architect: ask before adding signals.
## Emitters own the meaning; listeners must not assume an order between listeners.
extends Node

## A player attack damaged an enemy. `enemy` is the actor root node.
signal enemy_hit(enemy: Node3D, hit: HitInfo)
## Rules §8яс.11: a crit of the hero's fists landed on `enemy` (Crit; «Искра» hears it).
signal player_crit(enemy: Node3D, hit: HitInfo)
signal enemy_died(enemy: Node3D, hit: HitInfo)
signal player_hit(hit: HitInfo)
signal player_died(hit: HitInfo)
## The player threw a punch (hit or miss).
signal player_swung
signal player_dashed
## The dash ran its length and the hero appears where it took him (rules
## §8г.14: the click of his appearance).
signal player_dash_ended
## The strike out of a dash landed (D-038): how many enemies it damaged. The
## run log counts these apart from the punches.
signal player_dash_struck(hits: int)
## An enemy knocked into a wall or an obstacle fast enough took its damage and
## stun (rules, section 2.15, D-038): once per knockback. Emitted by the enemy.
signal wall_slammed(enemy: Node3D, hit: HitInfo)
## A brute crouched for its charge across the room (D-040): its piston hisses.
signal brute_charge_windup(brute: Node3D)
## Task 25, section 8: a brute's piston winds up (its hiss).
signal brute_piston_windup(brute: Node3D)
## `index` starts at 0.
signal wave_started(index: int, total: int)
## Last wave is dead and the clear beat has passed.
signal room_cleared
## Short gameplay freeze and camera shake requests.
signal hit_stop_requested(duration_sec: float)
signal camera_shake_requested(trauma: float)

# --- The drum-and-brawl prototype (docs/features/drum-brawl/design.md) -------------
## `enemy` went down the lift shaft at `at`.
signal enemy_fell(enemy: Node3D, at: Vector3)
## Plan 26, A3: `enemy` found in a wall and put back (Enemy._out_of_walls):
## `info` who, from, to, why, depth and what came before (the run's log).
signal enemy_unstuck(enemy: Node3D, info: Dictionary)
## The surroundings took `enemy` out (task 2, A2.2): `what` is &"panel", &"pipe"
## or &"hatch" (EnvTarget.KIND_*). Emitted before its death.
signal env_took(enemy: Node3D, what: StringName)
## Task 5 §3: obstacle `index` of the room broke (Arena.break_obstacle): it no
## longer blocks a way or a shot until the room ends. `break_class` is &"small"
## or &"cover".
signal obstacle_broken(index: int, break_class: StringName)
## Task 5 §3: a thing broke - an obstacle, a small thing of a set, or a hazard
## (an EnvTarget broken by blows: it went off). `break_class`: &"small", &"cover"
## or &"hazard"; `cause`: &"hit", &"throw", &"dash" (the hero's) or &"charge"
## (the brute's).
signal thing_broken(thing: Node3D, break_class: StringName, cause: StringName)
## Task 6 (rules §8а): a room of the tier begins; `info` is RunDirector.room_info()
## (type, path, template, mirrored, tier_room, tier_rooms and the rest).
signal tier_room_started(info: Dictionary)
## The player went out by a way of the building at a fork: &"stairs", &"vent" or &"flats".
signal path_chosen(path: StringName)
## A reward of the tier was taken (rules §8а.9): its id and how much it gave.
signal reward_taken(reward: StringName, amount: float)
## A module was picked up and carried (rules §8а.11).
signal module_picked(module_id: StringName)
## The boss fell down the chute (rules §7а.5, game-developer2): the tier is won.
signal boss_fell(boss: Node3D)
## Rules §8б.17 (task 44.4): a boss's phase crossed or its fall paid in scrap - `at`
## &"phase_2", &"phase_3" or &"fall", `scrap` the payout (tier 2's t2/scrap in it).
signal boss_scrap(at: StringName, scrap: int)
## Rules §8ф.4 (task 21, idea 6): the Housekeeper's core fell on the roof - as
## RunDirector.core_fell: {passes, breakthroughs, light, hatch}.
signal roof_core_fell(info: Dictionary)
## An enemy is about to come in by the way in at `at` (rules §8): `kind` is
## &"door", &"vent", &"chute" or &"front" (EntryPoint.KIND_*).
signal entry_announced(at: Vector3, kind: StringName)
signal elite_spawned(enemy: Node3D)
## Task 11 (rules §13.8, the lead's yes): an enemy's mark of coming on the floor
## or its way in lights up - it is active in `seconds` (Enemy.spawn_in,
## enter_from). The sound of the mark.
signal enemy_spawning(enemy: Node3D, seconds: float)
## Task 11 (rules §13.8): a shooter begins its burst of rivets - once a burst.
signal shooter_burst(shooter: Node3D)
## Rules §8ял.2 (task 31.1): a welder's beam burns the hero at `at` - his
## sizzle (at most every Welder.SIZZLE_EVERY s while it holds him).
signal welder_burned(at: Vector3)
## Task 33.12a (rules §8ян.11): a kamikaze blew at `at` - its own blast's sound.
signal kamikaze_blasted(at: Vector3)
## Task 35.6 (rules §8яп.5): a shooter's fire bottle broke at `at` - its glass, its fire's whoosh.
signal bottle_broke(at: Vector3)
## Task 10 (rules §8в.13-14, the drum's loop): a guard of `enemy` broke, never to
## come back. `guard`: &"armor" (the brute's) or &"shield" (an elite's); `cause`:
## &"shot" (a shot of the drum), &"as_shot" (a blow of the fists that breaks it as a
## shot - the strong strike, task 65), &"hazard" (knocked into one by the hero),
## &"behind" (a blow from outside the shield's arc) or &"knocked" (an enemy
## knocked into the shield). Guards.ARMOR, Guards.CAUSE_* and the rest.
signal guard_broken(enemy: Node3D, guard: StringName, cause: StringName)
## A drum action resolved. Keys: outcome (&"module", &"misfire", &"glitch", &"skip"),
## module (id or &""), chamber (0..6), tier (glitch only: 0, 1, 2).
signal drum_fired(result: Dictionary)
## The drum was spun (nagan mode).
signal drum_spun
## The cooldown ran out.
signal drum_ready
## A drum key was pressed while the drum could not act.
signal drum_denied
## Chambers, the glitch, the hammer, the install mark or the active state changed: redraw.
signal drum_changed
## Rules §8яф (task 55): the trophies' slots changed - a trophy went into its
## boss's slot, or a new run emptied the four (DrumController.trophy_slots).
signal trophy_slots_changed
## Rules §8яф.11 (task 55, the record) with §8яф.17 (task 56): trophy `id` worked -
## `what` &"proc" (it went off: a puddle, a sweep, a call, an enemy coupled, a plan's
## shot, a hit «Перекур» gave back), &"healed" (`amount` of health; «Перекур») or
## &"lost" (a hit «Перекур» owed for ran out). Its damage is told by its hits.
signal trophy_worked(id: StringName, what: StringName, amount: float)
signal psychosis_changed(total: float, base: float, accumulated: float)
## A glitch darkens the screen for `seconds`.
signal blind_requested(seconds: float)
signal player_stunned(seconds: float)
## The player fell over an edge at `at` (rules §2.13) and is back on safe ground.
signal player_fell(at: Vector3)
## Task 80 (§8л, «Возрождение»): the hero stood up at 0 health - `hit` the blow, `hp`
## his health after, `lives` the extra lives left (player_revive.gd).
signal player_revived(hit: HitInfo, hp: float, lives: int)
## The hero's extra lives left this run (the HUD's mark by the health).
signal lives_changed(lives: int)
## Rules §8яяа.1 (task 83): an easter room's step for the run's log - `fields` its
## "step" (door, enter, end, reward), "easter", and the step's own (outcome, sec, reward).
signal easter_logged(fields: Dictionary)
## A brute caught the player (task 4): `by` lifts him and throws him down.
signal player_seized(by: Node3D)
## Charges of the casing module left on the player.
signal casing_changed(charges: int)
## «Заслон» (task 8, rules §8б.11) armed on the player, or spent.
signal screen_changed(ready: bool)
## A module lies on the floor.
signal module_dropped(pickup: Node3D)
## The player dealt with a module: `action` is &"install", &"scrap", &"leave" or &"limit";
## `chamber` is 0..5 for an install, otherwise -1.
signal module_resolved(module_id: StringName, action: StringName, chamber: int)
## Big text in the middle of the screen for a second: `kind` is &"module", &"misfire",
## &"glitch", &"skip" or &"info".
signal caption_requested(text: String, kind: StringName)
## How long such a line stays unless told (section 10.5): ShotCaption shows it so long, the run waits it out.
const CAPTION_SEC := 1.0
## The kind of the run's plain lines (a reward's, a room's, the house's hints): white (ShotCaption).
const CAPTION_INFO := &"info"
## The key of a basement ally's line of its purchase on its panel, «<key> — купить <what>» (§8в.16в).
const OFFER_BUY := &"RUN_OFFER_BUY"
## The same for `seconds` (rules §8б.3: «КАМОРА ВСКРЫТА» for 1.5 s).
signal caption_requested_for(text: String, kind: StringName, seconds: float)
## Rules §8ш.3 (task 47.2): a card given with no choice, shown till the player
## closes it - `title` whose (the queue's), `card` as a choice has it (Upgrades.card).
signal card_shown(title: String, card: Dictionary)
## The player walked through a door: `kind` is &"next", &"fight" or &"rest".
signal door_taken(kind: StringName)
## The player was healed by the run (room cleared, new level), not by a module.
signal player_healed(amount: float)
## Rules §8л (task 17): the lasting purchases changed - a step bought, the reset,
## an action of F1 (the screens of the three read MetaPerks.rows again).
signal meta_changed
## A step of `id` bought in the shelter (§8л.9: what, the step, the price, the scrap before).
signal meta_bought(id: StringName, step: int, price: int, scrap_before: int)
## The engineer's reset (§8л.6): the scrap given back, the scrap before.
signal meta_reset(returned: int, scrap_before: int)
## A task of the teacher done in a run (§8л.12): kept in the meta file at once;
## `text` its words («Пробей броню громилы выстрелом барабана»).
signal teacher_task_done(id: StringName, text: String)
## Rules §8м.2 (task 18): the hero's armour («Броня») and its full size - as he
## leaves the shelter, as a room starts, at every hit into it, when its maximum
## changes; `max_armor` 0: no bar (game-developer2's GameHud).
signal armor_changed(armor: float, max_armor: float)

## Rules §8яд (task 25, section 1): the strong strike's windup broken off by
## `reason` (Strike.BREAK_*), a press of it refused (Strike.REFUSE_PAUSE).
signal strike_broken(reason: StringName)
signal strike_refused(reason: StringName)
## Task 63.3 (the run log's profile): a blow on the hero taken whole before his health -
## `by` &"screen" («Заслон») or &"casing" («Панцирь»); `hit.amount` before any cut.
signal hit_blocked(hit: HitInfo, by: StringName)

## Rules §8яд (task 25, section 6): a rest took psychosis down to the floor,
## `from` -> `to` (the bar drains it in 1 s, a sigh, «Отдых: психоз до дна»).
signal psychosis_drained(from: float, to: float)
## Task 29 (FreightLift): a freight lift's warning began - `at` the shaft's
## middle on the room's floor, the cabin coming `up` or down (the motor's hum).
signal lift_warned(at: Vector3, up: bool)
## Its pass began (the cage's clang).
signal lift_passed(at: Vector3, up: bool)
## Its cabin's floor went by the room's floor (the joint's thud).
signal lift_clanged(at: Vector3)
## §8яд.4 (task 25): the strong strike's blow came out (`charged`: the drum fired with it).
signal strike_struck(charged: bool)
## Task 47.7 (QA's list docs/tasks/47_sounds.md): an enemy's (or its thing's) sound
## `id` (SfxPlayer, EnemySfx) heard at `at`; silent while its file is not there.
signal sfx(id: StringName, at: Vector3)
## Task 47.7: a looped sound `id` on `owner` (it follows it, ends with it) - `on`
## starts it, false stops it; the owner's death stops all of its own too.
signal sfx_loop(id: StringName, owner: Node3D, on: bool)
## Task 47.7b (No. 41): «Дублёр» or «Рикошет» repeated module `module` at half strength.
signal module_echoed(module: StringName)
## Engineering §1.3: a boss's health bar for the HUD - its name, the share left,
## its shield, the shares its phases' marks stand at. An empty `title` hides it.
signal boss_bar_changed(title: String, share: float, shield: bool, marks: PackedFloat32Array)
## Engineering §1.3: the inspector's mark (§8яв.3а) on the hero came or went.
signal inspector_mark_changed(marked: bool)
## Engineering §1.3: the Brigade's plan under its bar (§8у.13), 0..100; below 0 hides it.
signal boss_plan_changed(percent: float)
## Engineering §1.3: the Brigade's count to its overheat under the HUD's plan (§8яц.1) - `of` marks, `lit` of
## them white; hidden unless `shown`. The HUD draws it.
signal overheat_marks_requested(of: int, lit: int, shown: bool)
## Engineering §1.3: a heal in the fight shown over the hero (a green «+N»). The HUD puts it there.
signal heal_sign_requested(hero: Node3D, amount: float)

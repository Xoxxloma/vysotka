## Extension probe «a new boss» (docs/tasks/112_target_plan.md §1.2; docs/engineering.md §14 П4, П8, П11): a stand-in
## boss takes a tier's boss room through the extension point alone and is fought to its fall. Green means, with no file
## of the game edited:
## 1. its description is a BossDef (from_row: its body's scene, its room's rules, its arena, no entrance, no track of
##    its own, its board and sign, one trophy), its body an Actor with Traits.BOSS_BODY, its room's rules a script from
##    BossRoom (waves(), on_spawned(), trophy_spot(), after_fall()) - all under tests/extension/;
## 2. a tier's row is given that BossDef at run time through the tiers' own entry and taken back after;
## 3. the run goes into that tier's boss room on the game's defaults: the director builds the arena and the waves from
##    the BossRoom's hooks, the boss stands, the hero beats it down, its trophy lies at trophy_spot(), the run goes on
##    past the fall - the director, the endings, the log, the music and the show name no boss (no enum Hall, no `boss
##    ==`, no `is` class check of it).
## Owner: step 3 (BossDef in TierDef, BossRoom, the director's halls out; the bus and the traits come with step 1, the
## entrance by BossDef.intro with step 5 - this boss has none).
extends TestCase

const BOSS := &"probe_boss"


func test_a_new_boss_takes_its_room_by_its_def_and_falls() -> bool:
	pending("task 112 step 3: TierDef holds a BossDef; the director runs %s's room by BossRoom hooks" % BOSS)
	return true

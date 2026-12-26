## The enemies' sounds by id (§13.4, §13.8), each positional (§13.7): an id with no file is silent, no ERROR;
## game/audio/sfx/enemies/<id>_01.wav (_02...) makes it sound with no code change.
## id -> [variants, bus, level (`sfx/<id>`'s default), voice group (SfxPlayer.GROUPS), the files' id ("" its own)].
extends RefCounted

## The sounds' levels and the list of the warnings (tools/audio/levels.py).
const LEVEL_TABLE := preload("res://audio/sfx_levels.gd")

const MARKS := &"marks"
const BLOWS := &"blows"
const DEATHS := &"deaths"
const BOSSES := &"bosses"
const LOOPS := &"loops"
const E := AudioBuses.ENEMIES
const W := AudioBuses.WORLD

const SOUNDS: Dictionary[StringName, Array] = {
	# All enemies.
	&"enemy_rise": [3, E, 0.6, MARKS, ""],
	&"metal_knock": [3, E, 0.6, BLOWS, ""],
	&"enemy_stun": [2, E, 0.7, BLOWS, ""],
	&"wall_slam": [3, E, 0.8, BLOWS, ""],
	&"enemy_fall": [2, W, 0.8, DEATHS, ""],
	&"bodies_collide": [3, E, 0.8, BLOWS, ""],
	&"entry_knock": [2, W, 0.7, MARKS, ""],
	# The creep and the shock worker (its windup and lunge the creep's).
	&"creep_windup": [3, E, 0.6, BLOWS, ""],
	&"creep_lunge": [3, E, 0.6, BLOWS, ""],
	&"creep_hit": [4, E, 0.8, BLOWS, ""],
	&"creep_feint": [2, E, 0.5, BLOWS, ""],
	&"creep_broken": [3, E, 0.6, BLOWS, ""],
	&"shock_hit": [3, E, 0.8, BLOWS, ""],
	&"shock_plan": [1, E, 0.5, BLOWS, ""],
	# The brute.
	&"brute_slam_windup": [2, E, 0.8, BLOWS, ""],
	&"brute_slam": [3, E, 0.9, BLOWS, ""],
	&"brute_piston_windup": [2, E, 0.8, BLOWS, ""],
	&"brute_piston_hit": [3, E, 0.9, BLOWS, ""],
	&"brute_jammed": [1, E, 0.7, BLOWS, ""],
	&"brute_charge_windup": [2, E, 0.8, BLOWS, ""],
	&"brute_charge_run": [2, E, 0.8, BLOWS, ""],
	&"brute_charge_hit": [2, E, 0.9, BLOWS, ""],
	&"brute_wall_crash": [2, E, 0.9, BLOWS, ""],
	&"brute_grab": [2, E, 0.8, BLOWS, ""],
	&"brute_throw_down": [2, E, 0.9, BLOWS, ""],
	&"brute_step": [4, E, 0.5, BLOWS, ""],
	&"brute_death": [3, E, 0.9, DEATHS, ""],
	# The loader.
	&"loader_aim": [2, E, 0.7, BLOWS, ""],
	&"loader_ram": [2, E, 0.8, BLOWS, ""],
	&"loader_hit": [2, E, 0.9, BLOWS, ""],
	&"loader_crash": [2, E, 0.9, BLOWS, ""],
	&"loader_skid": [1, E, 0.7, BLOWS, ""],
	&"loader_lift": [2, E, 0.7, BLOWS, ""],
	&"loader_drop": [2, E, 0.9, BLOWS, ""],
	&"loader_death": [1, E, 0.9, DEATHS, ""],
	# The jumper.
	&"jumper_leap": [2, E, 0.7, BLOWS, ""],
	&"jumper_fall": [1, E, 0.7, BLOWS, ""],
	&"jumper_land": [3, E, 0.9, BLOWS, ""],
	&"jumper_death": [2, E, 0.8, DEATHS, ""],
	# The kamikaze.
	&"kamikaze_fuse": [1, E, 0.8, BLOWS, ""],
	# The shooter.
	&"shooter_aim": [2, E, 0.6, BLOWS, ""],
	&"rivet_hit": [3, E, 0.6, BLOWS, ""],
	&"shooter_reload": [1, E, 0.5, BLOWS, ""],
	&"bottle_wick": [1, E, 0.6, BLOWS, ""],
	&"bottle_throw": [2, E, 0.6, BLOWS, ""],
	&"fire_loop": [1, W, 0.5, LOOPS, ""],
	&"shooter_death": [2, E, 0.8, DEATHS, ""],
	# The welder.
	&"welder_ignite": [1, E, 0.7, BLOWS, ""],
	&"welder_beam_loop": [1, E, 0.5, LOOPS, ""],
	&"welder_cutout": [1, E, 0.6, BLOWS, ""],
	&"welder_death": [1, E, 0.8, DEATHS, ""],
	# The healer.
	&"support_aura_loop": [1, E, 0.35, LOOPS, ""],
	&"support_death": [2, E, 0.8, DEATHS, ""],
	# The inspector.
	&"inspector_raise": [1, E, 0.7, BLOWS, ""],
	&"inspector_seal_fly": [1, E, 0.6, BLOWS, ""],
	&"inspector_seal": [1, E, 0.9, BLOWS, ""],
	&"inspector_blow": [2, E, 0.8, BLOWS, ""],
	&"inspector_death": [1, E, 0.8, DEATHS, ""],
	# The fixer.
	&"fixer_tune": [1, E, 0.6, BLOWS, ""],
	&"fixer_zone_loop": [1, W, 0.4, LOOPS, ""],
	&"fixer_cut": [1, E, 0.6, BLOWS, ""],
	&"fixer_death": [1, E, 0.8, DEATHS, ""],
	# The fused.
	&"fused_aura_loop": [1, E, 0.35, LOOPS, ""],
	&"fused_windup": [1, E, 0.7, BLOWS, ""],
	&"fused_strike": [2, E, 0.9, BLOWS, ""],
	&"fused_regroup": [1, E, 0.7, BLOWS, ""],
	&"fused_death": [1, E, 0.9, DEATHS, ""],
	# Elites.
	&"elite_spawn": [1, E, 0.8, MARKS, ""],
	&"shield_block": [2, E, 0.7, BLOWS, ""],
	&"elite_shield_break": [1, E, 0.9, DEATHS, ""],
	# The phantom.
	&"phantom_appear": [2, E, 0.6, MARKS, ""],
	&"phantom_death": [2, E, 0.8, DEATHS, ""],
	# The Three-faced.
	&"boss_windup": [2, E, 0.8, BOSSES, ""],
	&"boss_voice_cook": [3, E, 0.9, BOSSES, ""],
	&"boss_voice_cleaner": [3, E, 0.9, BOSSES, ""],
	&"boss_voice_concierge": [3, E, 0.9, BOSSES, ""],
	&"trio_persona_change": [2, E, 1.0, BOSSES, ""],
	&"cook_ladle": [3, E, 0.9, BOSSES, ""],
	&"cook_ladle_slam": [2, E, 0.9, BOSSES, ""],
	# Borrowed files: the lunge - a body's whoosh (the creep's lunge) in flight and a ram (the brute's charge) on
	# a hit; the ladle torn out of the floor - concrete breaking (the chunk's landing).
	&"cook_lunge": [4, E, 0.9, BLOWS, "creep_lunge"],
	&"cook_lunge_hit": [3, E, 0.9, BOSSES, "brute_charge_hit"],
	&"cook_yank": [3, E, 0.9, BOSSES, "chunk_land"],
	&"cook_boil_throw": [2, E, 0.8, BOSSES, ""],
	&"boil_splash": [3, W, 0.8, BOSSES, ""],
	&"boil_puddle_loop": [1, W, 0.4, LOOPS, ""],
	&"cook_knives_throw": [2, E, 0.8, BOSSES, ""],
	&"knife_hit": [3, E, 0.7, BOSSES, ""],
	&"cleaner_mop_swing": [3, E, 0.9, BOSSES, ""],
	&"wet_spots_slap": [2, W, 0.7, BOSSES, ""],
	&"wet_steps": [3, W, 0.5, BOSSES, ""],
	&"ceiling_crack": [1, W, 0.9, BOSSES, ""],
	&"chunk_land": [3, W, 0.9, BOSSES, ""],
	&"chunk_crumble": [1, W, 0.6, BOSSES, ""],
	&"cleaner_charge_windup": [1, E, 0.9, BOSSES, ""],
	&"cleaner_charge_run_loop": [1, E, 0.7, LOOPS, ""],
	&"cleaner_charge_hit": [2, E, 0.9, BOSSES, ""],
	&"cleaner_wall_crash": [2, E, 0.9, BOSSES, ""],
	&"cleaner_slip": [1, E, 0.8, BOSSES, ""],
	&"keys_flight": [2, E, 0.8, BOSSES, ""],
	&"keys_hit": [2, E, 0.8, BOSSES, ""],
	&"whistle": [2, E, 0.9, BOSSES, ""],
	&"docs_check": [1, E, 0.8, BOSSES, ""],
	&"shield_break": [1, E, 0.9, BOSSES, ""],
	&"trash_chute_fall": [1, E, 1.0, BOSSES, ""],
	# Her body on the floor - a body slammed into concrete (wall_slam's files) at a boss's level; its own file
	# once made: the last column "".
	&"trio_body_fall": [3, E, 1.0, BOSSES, "wall_slam"],
	# The Brigade.
	&"brigade_regroup": [2, E, 0.8, BOSSES, ""],
	&"chain_taut": [2, E, 0.8, BOSSES, ""],
	&"brigade_march_loop": [1, E, 0.5, LOOPS, ""],
	&"chain_lash": [3, E, 0.9, BOSSES, ""],
	&"bar_toss": [2, E, 0.8, BOSSES, ""],
	&"hot_bar_land": [3, E, 0.9, BOSSES, ""],
	&"billet_cool": [1, W, 0.4, BOSSES, ""],
	&"robot_power_down": [2, E, 0.8, BOSSES, ""],
	&"shift_bell": [1, W, 0.9, BOSSES, ""],
	&"brigade_klaxon": [1, W, 0.9, BOSSES, ""],
	&"brigade_break": [1, E, 0.7, BOSSES, ""],
	&"brigade_collapse": [1, E, 1.0, BOSSES, ""],
	# The house's core on the roof.
	&"core_beam_charge": [1, E, 0.9, BOSSES, ""],
	&"core_beam_loop": [1, E, 0.6, LOOPS, ""],
	&"beam_hit": [2, E, 0.8, BOSSES, ""],
	&"core_no_damage": [2, E, 0.7, BOSSES, ""],
	&"antenna_fall": [2, E, 0.9, BOSSES, ""],
	&"antenna_rise": [1, E, 0.8, BOSSES, ""],
	&"core_fall": [1, W, 1.0, BOSSES, ""],
	# The Host's copy on tier 3: the hero's own files, where it stands.
	&"copy_swing": [3, E, 0.5, BOSSES, "fist_swing"],
	&"copy_hit": [4, E, 0.9, BOSSES, "fist_hit"],
	&"copy_shot": [2, E, 0.9, BOSSES, "shot_wave"],
	&"copy_ram": [1, E, 0.9, BOSSES, "ram_shot"],
	&"host_applause": [2, W, 0.8, BOSSES, ""],
	&"host_silence": [1, W, 0.6, BOSSES, ""],
	# Tier 3, the institution: its clerks' deaths, the paper flung in volleys (the typist, the Chief, the Kadrovik).
	&"department_death": [3, E, 0.8, DEATHS, ""],
	&"typist_death": [2, E, 0.8, DEATHS, ""],
	&"courier_death": [2, E, 0.8, DEATHS, ""],
	&"copier_death": [2, E, 0.8, DEATHS, ""],
	&"shredder_death": [2, E, 0.8, DEATHS, ""],
	&"nomenklatura_death": [2, E, 0.9, DEATHS, ""],
	&"typist_burst": [3, E, 0.8, BLOWS, ""],
	# Each of them an office thing: a stapler, small wheels and a case, blades, a heavy chair, a typewriter, a copier.
	&"clerk_windup": [2, E, 0.8, BLOWS, ""],
	&"clerk_lunge": [3, E, 0.8, BLOWS, ""],
	&"clerk_feint": [2, E, 0.8, BLOWS, ""],
	&"clerk_hit": [4, E, 0.8, BLOWS, ""],
	&"courier_windup": [3, E, 0.8, BLOWS, ""],
	&"courier_run": [3, E, 0.8, BLOWS, ""],
	&"courier_hit": [4, E, 0.8, BLOWS, ""],
	&"courier_wall": [2, E, 0.8, BLOWS, ""],
	&"shredder_pull_windup": [3, E, 0.8, BLOWS, ""],
	&"shredder_pull_loop": [1, E, 0.5, LOOPS, ""],
	&"shredder_chew_windup": [3, E, 0.8, BLOWS, ""],
	&"shredder_chew": [4, E, 0.9, BLOWS, ""],
	&"nomen_spin_windup": [2, E, 0.8, BLOWS, ""],
	&"nomen_roll_loop": [1, E, 0.5, LOOPS, ""],
	&"nomen_bounce": [4, E, 0.9, BLOWS, ""],
	&"nomen_crash": [3, E, 0.9, BLOWS, ""],
	&"nomen_hit": [3, E, 0.9, BLOWS, ""],
	&"nomen_slam_windup": [2, E, 0.9, BLOWS, ""],
	&"nomen_slam": [3, E, 0.9, BLOWS, ""],
	&"nomen_skid": [2, E, 0.9, BLOWS, ""],
	&"typist_aim": [2, E, 0.8, BLOWS, ""],
	&"typist_key": [4, E, 0.8, BLOWS, ""],
	&"letter_hit": [4, E, 0.8, BLOWS, ""],
	&"typist_ribbon": [2, E, 0.8, BLOWS, ""],
	&"copier_scan_loop": [1, E, 0.5, LOOPS, ""],
	&"copier_copy": [3, E, 0.8, BLOWS, ""],
	&"copier_cut": [2, E, 0.8, BLOWS, ""],
	# The head of the department: his desk, his folders, his hands; his chair's roll, bounce and crash the Nomenklatura's.
	&"chief_spin_windup": [2, E, 0.9, BOSSES, ""],
	&"chief_slam_windup": [2, E, 0.9, BOSSES, ""],
	&"chief_slam": [3, E, 0.9, BOSSES, ""],
	&"chief_folders_windup": [2, E, 0.9, BOSSES, ""],
	&"chief_folders": [3, E, 0.9, BOSSES, ""],
	&"folder_hit": [3, E, 0.9, BOSSES, ""],
	&"chief_reprimand_windup": [2, E, 0.9, BOSSES, ""],
	&"chief_reprimand": [2, E, 0.9, BOSSES, ""],
	&"chief_seize": [2, E, 0.9, BOSSES, ""],
	&"chief_throw": [3, E, 0.9, BOSSES, ""],
	&"files_fall": [4, E, 0.9, BOSSES, ""],
	&"office_call": [2, E, 0.9, BOSSES, ""],
	# The Kadrovik: his stamp, his sheets, his glass. His hall is wide and he sits by its far wall, so his warnings are
	# in no WINDUP_OF: it would cut them past audio/far_m.
	&"kadr_stamp_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_stamp": [4, E, 0.9, BOSSES, ""],
	&"kadr_sheets_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_sheets": [3, E, 0.9, BOSSES, ""],
	&"kadr_sheet_hit": [4, E, 0.9, BOSSES, ""],
	&"kadr_ring_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_ring": [3, E, 0.9, BOSSES, ""],
	&"kadr_resolution_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_resolution_loop": [1, E, 0.5, LOOPS, ""],
	&"kadr_resolution_hit": [3, E, 0.9, BOSSES, ""],
	&"kadr_sign_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_sign_loop": [1, E, 0.5, LOOPS, ""],
	&"kadr_seal_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_seal": [3, E, 0.9, BOSSES, ""],
	&"kadr_archive_windup": [2, E, 0.9, BOSSES, ""],
	&"kadr_glass_hit": [4, E, 0.9, BOSSES, ""],
	&"kadr_glass_down": [2, E, 0.9, BOSSES, ""],
	&"kadr_glass_up": [2, E, 0.9, BOSSES, ""],
	&"kadr_page": [3, E, 0.9, BOSSES, ""],
	&"kadr_fall": [2, E, 0.9, BOSSES, ""],
	# The bosses' fourth trophies on borrowed files, the world's bus: the hot shop's billet - the Brigade's toss
	# (its landing hot_bar_land); desync putting an enemy out of sync - the stunned worker's stutter.
	&"hot_shop_throw": [3, W, 0.8, BLOWS, "bar_toss"],
	&"desync_hit": [2, W, 0.8, BLOWS, "robot_power_down"],
	# The Kadrovik's trophies: the flourish's blow back, the personal file's sheets thrown.
	&"trophy_sign": [1, W, 0.8, BLOWS, ""],
	&"trophy_case": [1, W, 0.8, BLOWS, ""],
	&"trophy_stamp": [4, W, 0.8, BLOWS, "kadr_stamp"],
	# §8яф.24: the Conductor's trophies, on his own files; the arms their own.
	&"trophy_arm": [3, W, 0.8, BLOWS, ""],
	&"trophy_timpani": [2, W, 0.8, BLOWS, "conductor_timpani_in"],
	&"trophy_mark": [2, W, 0.4, MARKS, "conductor_tap"],
	&"trophy_batons_out": [3, W, 0.8, BLOWS, "conductor_baton_out"],
	# Tier 4, the palace: each a broken instrument (docs/sound-bible.md).
	&"corps_windup": [1, E, 0.8, BLOWS, ""],
	&"corps_lunge": [1, E, 0.8, BLOWS, ""],
	&"corps_feint": [2, E, 0.5, BLOWS, ""],
	&"corps_hit": [2, E, 0.8, BLOWS, ""],
	&"corps_death": [2, E, 0.8, DEATHS, ""],
	&"ballerina_aim": [1, E, 0.8, BLOWS, ""],
	&"ballerina_run_loop": [1, E, 0.5, LOOPS, ""],
	&"ballerina_cut": [1, E, 0.8, BLOWS, ""],
	&"ballerina_crash": [1, E, 0.8, BLOWS, ""],
	&"ballerina_death": [1, E, 0.8, DEATHS, ""],
	&"violin_aim": [1, E, 0.8, BLOWS, ""],
	&"violin_stroke": [4, E, 0.8, BLOWS, ""],
	&"violin_hit": [2, E, 0.8, BLOWS, ""],
	&"violin_break": [1, E, 0.8, BLOWS, ""],
	&"violin_death": [1, E, 0.8, DEATHS, ""],
	&"piano_windup": [1, E, 0.8, BLOWS, ""],
	&"piano_bite": [1, E, 0.8, BLOWS, ""],
	&"piano_step": [3, E, 0.8, BLOWS, ""],
	&"piano_death": [1, E, 0.8, DEATHS, ""],
	&"trumpet_windup": [1, E, 0.8, BLOWS, ""],
	&"trumpet_blast": [3, E, 0.8, BLOWS, ""],
	&"trumpet_death": [1, E, 0.8, DEATHS, ""],
	&"bell_dome_loop": [1, E, 0.5, LOOPS, ""],
	&"bell_forte_windup": [1, E, 0.8, BLOWS, ""],
	&"bell_forte": [1, E, 0.8, BLOWS, ""],
	&"bell_piano_windup": [1, E, 0.8, BLOWS, ""],
	&"bell_piano": [1, E, 0.8, BLOWS, ""],
	&"bell_death": [1, E, 0.8, DEATHS, ""],
	# Tier 4's boss, the Conductor: his baton, his orchestra, its hologram failing.
	&"conductor_tap": [2, E, 0.9, BOSSES, ""],
	&"conductor_step": [3, E, 0.9, BOSSES, ""],
	&"conductor_lunge_windup": [2, E, 0.9, BOSSES, ""],
	&"conductor_lunge": [3, E, 0.9, BOSSES, ""],
	&"conductor_hop": [2, E, 0.9, BOSSES, ""],
	&"conductor_cadence_windup": [2, E, 0.9, BOSSES, ""],
	&"conductor_cadence": [3, E, 0.9, BOSSES, ""],
	&"conductor_baton_lit": [2, E, 0.9, BOSSES, ""],
	&"conductor_forte_hit": [2, E, 0.9, BOSSES, ""],
	&"conductor_wave_windup": [2, E, 0.9, BOSSES, ""],
	&"conductor_wave": [2, E, 0.9, BOSSES, ""],
	&"conductor_brass_windup": [2, E, 0.9, BOSSES, ""],
	&"conductor_brass": [2, E, 0.9, BOSSES, ""],
	&"conductor_timpani_roll": [2, E, 0.9, BOSSES, ""],
	&"conductor_timpani_in": [2, E, 0.9, BOSSES, ""],
	&"conductor_timpani_out": [2, E, 0.9, BOSSES, ""],
	&"conductor_baton_out": [3, E, 1.0, BOSSES, ""],
	&"conductor_break": [2, E, 0.9, BOSSES, ""],
	&"conductor_fall": [2, E, 0.9, BOSSES, ""],
	&"conductor_rise": [2, E, 0.9, BOSSES, ""],
	&"conductor_bow": [1, E, 0.9, BOSSES, ""],
	&"conductor_applause": [2, W, 0.9, BOSSES, ""],
	&"conductor_crash": [2, W, 0.9, BOSSES, ""],
	&"conductor_last_baton": [1, E, 0.9, BOSSES, ""],
	&"conductor_false_note": [2, E, 0.9, BOSSES, ""],
}
## §13.4: a windup or a step sounds under its blow by its class's level (SfxLevels), so no dip of its own
## (WINDUP_DB 0); farther than `audio/far_m` from the hero it is not played at all.
const WINDUP_DB := 0.0
const WINDUP_OF: Dictionary[StringName, StringName] = {
	&"creep_windup": &"creep_hit", &"brute_slam_windup": &"brute_slam", &"brute_piston_windup": &"brute_piston_hit",
	&"brute_charge_windup": &"brute_charge_hit", &"brute_step": &"brute_slam", &"loader_aim": &"loader_ram",
	&"jumper_leap": &"jumper_land", &"kamikaze_fuse": &"kamikaze_blast", &"shooter_aim": &"shooter_burst",
	&"bottle_wick": &"bottle_throw", &"welder_ignite": &"welder_sizzle", &"inspector_raise": &"inspector_seal",
	&"fused_windup": &"fused_strike", &"boss_windup": &"cook_ladle", &"cleaner_charge_windup": &"cleaner_charge_hit",
	&"core_beam_charge": &"beam_hit",
	&"corps_windup": &"corps_hit", &"ballerina_aim": &"ballerina_cut", &"violin_aim": &"violin_stroke",
	&"piano_windup": &"piano_bite", &"piano_step": &"piano_bite", &"trumpet_windup": &"trumpet_blast",
	&"bell_forte_windup": &"bell_forte", &"bell_piano_windup": &"bell_piano",
	&"conductor_lunge_windup": &"conductor_lunge", &"conductor_wave_windup": &"conductor_wave",
	&"conductor_brass_windup": &"conductor_brass", &"conductor_timpani_roll": &"conductor_timpani_in",
	&"conductor_cadence_windup": &"conductor_cadence", &"conductor_baton_lit": &"conductor_forte_hit",
	&"clerk_windup": &"clerk_hit", &"courier_windup": &"courier_hit", &"shredder_pull_windup": &"shredder_chew",
	&"shredder_chew_windup": &"shredder_chew", &"nomen_spin_windup": &"nomen_hit", &"nomen_slam_windup": &"nomen_slam",
	&"typist_aim": &"typist_burst",
}
## §13.4: who gives way when the voices are short - the bosses' (5), the hits on the hero and the warnings (4), the
## enemies' blows and deaths (3), the things, the common windups and the marks (2), the steps and the small (1); the
## lowest goes.
const PRIORITY_OF_GROUP: Dictionary[StringName, int] = {BOSSES: 5, DEATHS: 3, BLOWS: 3, MARKS: 2, &"things": 2}
## What tells the hero he is hit or about to be.
const TOLD := 4
## The windups of the crowd's common blows: small, many at once - no warnings.
const COMMON_WINDUPS: Array[StringName] = [&"creep_windup", &"corps_windup", &"clerk_windup"]
const HERO_HITS: Array[StringName] = [
	&"creep_hit", &"shock_hit", &"brute_charge_hit", &"brute_throw_down", &"loader_hit", &"loader_drop",
	&"rivet_hit", &"inspector_seal", &"welder_sizzle", &"jumper_land",
	&"corps_hit", &"ballerina_cut", &"violin_hit", &"bell_forte",
	&"clerk_hit", &"courier_hit", &"nomen_hit", &"letter_hit",
]
const SMALL: Array[StringName] = [
	&"brute_step", &"metal_knock", &"shock_plan", &"creep_feint", &"corps_feint", &"billet_cool", &"chunk_crumble", &"wet_steps",
	&"shooter_reload", &"enemy_rise", &"piano_step",
	&"clerk_feint", &"courier_run", &"typist_key", &"typist_ribbon",
]
## §13.1: the sounds that swell to their end and may begin with no attack (every MARKS id among them), over the
## three tables (SfxPlayer.entry() knows each).
const RISING: Array[StringName] = [
	&"synth_shot", &"cleaner_charge_windup", &"loader_aim", &"keys_flight", &"brute_charge_run", &"psy_breakdown",
	&"enemy_rise", &"entry_knock", &"elite_spawn", &"phantom_appear", &"whistle",
	&"corps_windup", &"ballerina_aim", &"violin_aim", &"piano_windup", &"trumpet_windup", &"bell_forte_windup",
	&"bell_piano_windup", &"chandelier_warn", &"batten_warn", &"trap_warn",
	&"conductor_lunge_windup", &"conductor_wave_windup", &"conductor_brass_windup", &"conductor_timpani_roll",
	&"conductor_cadence_windup", &"trophy_mark",
	&"clerk_windup", &"courier_windup", &"shredder_pull_windup", &"shredder_chew_windup", &"nomen_spin_windup",
	&"chief_spin_windup", &"nomen_slam_windup", &"chief_slam_windup", &"chief_folders_windup",
	&"chief_reprimand_windup", &"kadr_stamp_windup", &"kadr_sheets_windup", &"kadr_ring_windup",
	&"kadr_resolution_windup", &"kadr_sign_windup", &"kadr_seal_windup", &"kadr_archive_windup", &"typist_aim",
	&"courier_run", &"chief_reprimand",
]


## §13.4: the priority of sound `id` of voice group `group` (PRIORITY_OF_GROUP,
## HERO_HITS, WINDUP_OF, SMALL).
static func priority_of(id: StringName, group: StringName) -> int:
	if SMALL.has(id):
		return 1
	if COMMON_WINDUPS.has(id):
		return 2
	if HERO_HITS.has(id) or (is_warning(id) and group != BOSSES):
		return TOLD
	return PRIORITY_OF_GROUP.get(group, 3)


## A dangerous blow's windup or a falling thing's warning: as tools/audio/levels.py listed them (WARNINGS), at whose
## level it plays.
static func is_warning(id: StringName) -> bool:
	return LEVEL_TABLE.WARNINGS.has(id)


## The deaths of the bodies that are no role of the registry, by their Actor.role (§13.8: the roof's core and its
## antennas); a role's death is its row's (RoleDef.death; the creep's and the phantom's in SfxPlayer.SOUNDS).
const DEATHS_BY_ROLE: Dictionary[StringName, StringName] = {&"antenna": &"antenna_fall", &"house_core": &"core_fall"}

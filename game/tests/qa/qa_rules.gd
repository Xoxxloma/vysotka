## The rules' numbers as the acceptance expects them, from docs/features/drum-brawl/design.md, never the game code:
## its Numbers table (and the numbers of sections 1-8 it names), then the numbers other suites read from their
## knobs, by owner with their §. One registry: qa_base.RULES; test_qa_numbers checks each in the running game.
extends RefCounted

const RULES: Dictionary[StringName, float] = {
	&"drum/cooldown": 6.0,
	&"drum/misfire_per_strong": 0.1,
	## 3 and 8 before 8ya-a.1: 0 with the floor (test_qa_numbers reads RULES_22).
	&"psychosis/base_normal": 3.0,
	&"psychosis/base_handmade": 8.0,
	## §8яу.1: no cursed chamber - psychosis/per_glitch and black_recharge_low/high gone.
	&"psychosis/glitch_mid": 40.0,
	&"psychosis/glitch_high": 70.0,
	&"loot/module_chance": 0.0,
	&"drum/enabled": 1.0,
	&"player/max_hp": 120.0,  # §8в.15
	&"player/speed": 7.0,
	## Rules 1.2 as 8g.13 changed it: 3.5 m in 0.2 s.
	&"player/dash_speed": 17.5,
	&"player/dash_duration": 0.2,
	&"player/dash_cooldown": 0.6,
	&"player/hurt_invuln": 0.0,
	&"player/casing_invuln": 0.6,
	&"room/heal": 0.0,
	&"rest/heal": 0.0,
	&"fists/damage": 10.0,
	&"fists/finisher_damage": 15.0,
	&"fists/range": 2.2,
	&"fists/arc_deg": 110.0,
	&"fists/interval": 0.28,
	&"fists/combo_window": 0.6,
	&"fists/finisher_recovery": 0.45,
	&"fists/knockback": 3.0,
	&"fists/finisher_knockback": 12.0,
	&"shaft/min_speed": 6.0,
	&"enemy/knockback_friction": 30.0,
	&"psychosis/start_accumulated": 0.0,
	## §8яу.1: no blindness after the cursed shot, nor the glitches' shock and rage (glitch/blind_sec,
	## glitch/shock_*, glitch/enrage_* gone).
	&"creep/hp": 30.0,
	&"creep/speed": 6.6,
	&"creep/damage": 8.0,
	&"creep/attack_range": 2.0,
	&"creep/windup": 0.4,
	&"creep/lunge_speed": 12.0,
	&"creep/lunge_duration": 0.2,
	&"creep/hit_range": 1.6,
	&"creep/hit_arc_deg": 100.0,
	&"creep/recovery": 0.4,
	&"creep/stagger": 0.3,
	&"brute/hp": 120.0,
	## Rules 7 D-041: 0.9 of the creep's walk.
	&"brute/speed": 6.0,
	&"brute/damage": 25.0,
	&"brute/attack_range": 3.0,
	## Rules §7, the numbers table.
	&"brute/telegraph": 0.65,
	&"brute/slam_radius": 3.2,
	&"brute/recovery": 0.8,
	&"brute/knockback_scale": 0.25,
	# The healer of D-039 (rules 7); its beam replaced by an aura (§8як.18, test_qa_aura28).
	&"support/hp": 35.0,
	&"support/speed": 4.9,
	&"support/keep_min": 6.0,
	&"support/keep_max": 9.0,
	&"elite/hp_scale": 2.0,
	## Rules 7 (D-043): x1.2.
	&"elite/size_scale": 1.2,
	&"wave/timeout": 45.0,
	&"wave/spawn_telegraph": 0.7,
	&"mod/ram_distance": 7.0,
	&"mod/ram_duration": 0.27,
	&"mod/ram_width": 1.6,
	&"mod/ram_damage": 30.0,
	&"mod/ram_knockback": 10.0,
	&"mod/uppercut_arc_deg": 120.0,
	&"mod/uppercut_range": 3.0,
	&"mod/uppercut_damage": 15.0,
	&"mod/uppercut_stun": 1.0,
	&"mod/chain_damage": 35.0,
	&"mod/arson_tick_sec": 0.25,
	&"mod/stim_heal": 30.0,
	&"mod/casing_hits": 2.0,
	## §8яу.3: «Синтез» overclocked always - its +10 is psychosis/overclock_shot's.
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
	&"mod/rewind_sec": 3.0,
	## Rules 8g.15: 60 ms and 100 ms.
	&"feel/punch_stop": 0.06,
	&"feel/finisher_stop": 0.10,
	&"feel/kill_stop": 0.09,
	&"feel/drum_stop": 0.06,
	&"feel/player_hit_stop": 0.12,
	&"feel/punch_shake": 0.15,
	&"feel/finisher_shake": 0.35,
	&"feel/kill_shake": 0.3,
	&"feel/drum_shake": 0.3,
	&"feel/glitch_shake": 0.5,
	&"feel/player_hit_shake": 0.5,
	## The numbers other suites read from their knobs (they check the behaviour, these the defaults): by owner, its §.
	## ai: Numbers, §7.
	&"ai/circle_max": 4.0, &"ai/circle_min": 3.0, &"ai/leap_tokens": 1.0, &"ai/melee_tokens": 3.0,
	&"ai/shot_tokens": 2.0,
	## aug/chapaev: §8яу, §8б.11.
	&"aug/chapaev/damage": 20.0, &"aug/chapaev/down": 1.0, &"aug/chapaev/min_speed": 6.0, &"aug/chapaev/push": 8.0,
	## aug/counter: §8яу, §8яя.
	&"aug/counter/pass": 1.0, &"aug/counter/stun": 1.0,
	## aug/five_year: §8яя.4.
	&"aug/five_year/cut": 0.5, &"aug/five_year/most": 1.5,
	## aug/kinetic: §8б.11, §8яу.
	&"aug/kinetic/damage": 10.0, &"aug/kinetic/push": 10.0, &"aug/kinetic/radius": 2.5,
	## aug/neverov_break: §8яу.19.
	&"aug/neverov_break/blows": 3.0, &"aug/neverov_break/cooldown": 15.0, &"aug/neverov_break/scale": 2.0,
	## aug/nozzle: §8яу, §8б.11.
	&"aug/nozzle/boost": 0.2, &"aug/nozzle/sec": 2.0,
	## aug/utilizer: §8б.11, §8яу.
	&"aug/utilizer/heal": 5.0,
	## bars: §8яд.5б, §8яд.5а.
	&"bars/dim": 0.35, &"bars/hurt_sec": 3.0, &"bars/trail_hold": 0.4,
	## boss: §7а.4, §7а.9, §7а.11.
	&"boss/creeps_max": 8.0, &"boss/death_sec": 1.45, &"boss/fall_glitch": 1.5, &"boss/hp": 2700.0,
	## boss/cleaner: §7а.4, §8ян.8, §7а.3.
	&"boss/cleaner/charge_damage": 20.0, &"boss/cleaner/charge_speed": 18.0, &"boss/cleaner/charge_stun": 2.0,
	&"boss/cleaner/charge_windup": 0.7, &"boss/cleaner/charge_windup_late": 0.6, &"boss/cleaner/collapse_aimed": 3.0,
	&"boss/cleaner/collapse_big_max": 3.0, &"boss/cleaner/collapse_big_min": 2.0,
	&"boss/cleaner/collapse_big_radius_max": 1.5, &"boss/cleaner/collapse_block": 2.0,
	&"boss/cleaner/collapse_damage": 12.0, &"boss/cleaner/collapse_damage_big": 16.0,
	&"boss/cleaner/collapse_max": 10.0, &"boss/cleaner/collapse_min": 6.0, &"boss/cleaner/collapse_radius_min": 0.5,
	&"boss/cleaner/collapse_shadow": 0.6, &"boss/cleaner/collapse_windup": 0.9,
	&"boss/cleaner/collapse_windup_late": 0.8, &"boss/cleaner/speed": 0.6, &"boss/cleaner/sweep_damage": 18.0,
	&"boss/cleaner/sweep_push": 12.0, &"boss/cleaner/sweep_radius": 3.5, &"boss/cleaner/sweep_recover": 0.6,
	&"boss/cleaner/sweep_windup": 0.75, &"boss/cleaner/sweep_windup_late": 0.6, &"boss/cleaner/wet_cap": 6.0,
	&"boss/cleaner/wet_damage": 4.0, &"boss/cleaner/wet_every": 0.5, &"boss/cleaner/wet_max": 3.0,
	&"boss/cleaner/wet_min": 2.0, &"boss/cleaner/wet_radius": 1.5, &"boss/cleaner/wet_slow": 0.45,
	## boss/concierge: §7а.4, §7а.3, §7а.5.
	&"boss/concierge/break_speed": 6.0, &"boss/concierge/check_max": 6.0, &"boss/concierge/check_min": 4.0,
	&"boss/concierge/check_not_before_change": 5.0, &"boss/concierge/check_stun": 2.0,
	&"boss/concierge/check_windup": 0.7, &"boss/concierge/check_windup_late": 0.6, &"boss/concierge/keep_max": 8.0,
	&"boss/concierge/keep_min": 6.0, &"boss/concierge/keys_crowd": 4.0, &"boss/concierge/keys_damage": 8.0,
	&"boss/concierge/keys_pause_crowd": 10.0, &"boss/concierge/keys_pause_max": 4.0,
	&"boss/concierge/keys_pause_min": 3.0, &"boss/concierge/keys_reach": 9.0, &"boss/concierge/keys_windup": 0.7,
	&"boss/concierge/keys_windup_late": 0.5, &"boss/concierge/leave_sec": 2.0, &"boss/concierge/speed": 0.8,
	&"boss/concierge/whistle_doors_max": 3.0, &"boss/concierge/whistle_doors_min": 2.0,
	&"boss/concierge/whistle_every_max": 10.0, &"boss/concierge/whistle_every_min": 8.0,
	&"boss/concierge/whistle_max": 5.0, &"boss/concierge/whistle_min": 4.0, &"boss/concierge/whistle_windup": 0.7,
	&"boss/concierge/whistle_windup_late": 0.6,
	## boss/cook: §8ян.8, §7а.4.
	&"boss/cook/boil_puddle_radius": 1.5, &"boss/cook/knives_count": 7.0, &"boss/cook/knives_damage": 6.0,
	&"boss/cook/knives_fan": 70.0, &"boss/cook/knives_speed": 18.0, &"boss/cook/knives_windup": 0.5,
	## break: §2а, §2а.1.
	&"break/cover_hits": 3.0, &"break/debris_max": 60.0, &"break/debris_sec": 6.0,
	## brute: §8в.13, §8яд.5, Numbers, §7, §8ж.4.
	&"brute/armor_fist_scale": 0.25, &"brute/armor_hits": 10.0, &"brute/charge_cooldown": 2.5,
	&"brute/charge_damage": 20.0, &"brute/charge_knockback": 10.0, &"brute/charge_length": 10.0,
	&"brute/charge_min_range": 6.0, &"brute/charge_speed": 14.0, &"brute/charge_stun": 1.75,
	&"brute/charge_windup": 0.7, &"brute/grab_damage_frac": 0.25, &"brute/grab_hold": 0.5, &"brute/grab_range": 1.6,
	&"brute/grab_windup": 0.7, &"brute/scale": 1.2,
	## chronotrail: §8яо.4.
	&"chronotrail/dps": 10.0, &"chronotrail/sec": 3.0,
	## creep: §8яю, Numbers.
	&"creep/cut_share": 0.5, &"creep/poise_sec": 2.0, &"creep/poise_staggers": 2.0, &"creep/poise_window": 3.0,
	## decoy: §8яо.1.
	&"decoy/radius": 8.0, &"decoy/sec": 4.0,
	## decree: §8ям.4, §8яу.1.
	&"decree/enabled": 1.0, &"decree/force": 0.0, &"decree/per_tier": 2.0, &"decree/roulette_overclock_weight": 1.0,
	## drum: §8ян.7, Numbers.
	&"drum/cooldown_scale": 0.75,
	## easter: §8яяа.2.
	&"easter/chance": 0.15, &"easter/force": 0.0,
	## elite: §8ж.4, §7, §8в.14.
	&"elite/brute_scale": 1.15, &"elite/damage_scale": 1.3, &"elite/shield_arc_deg": 120.0,
	&"elite/shield_break_speed": 6.0, &"elite/shield_share": 0.5,
	## feel: §8ял, Numbers.
	&"feel/player_hit_gap": 0.6,
	## fists: §8б, §Числа.
	&"fists/damage_scale": 1.0, &"fists/finisher_lock": 0.45,
	## fused: §8як, §стр. 2846), §8як.9.
	&"fused/aura_radius": 13.5, &"fused/hp": 100.0, &"fused/strike": 1.0,
	## hard_landing: §8яо.5.
	&"hard_landing/radius": 2.5,
	## holo: §8д.17.
	&"holo/chance": 0.6,
	## led: §8н.15.
	&"led/hall_speed": 5.0,
	## meta: §8а.14а, §8яс.24а.
	&"meta/hp_price": 25.0, &"meta/module_price": 40.0, &"meta/start_preset": 0.0,
	## meta prices: §8л.15, §8яс.24/24а, §8яс.24, §8л, §8яс.24а.
	&"meta/aim/price_1": 55.0, &"meta/aim/price_2": 85.0, &"meta/aim/price_3": 195.0, &"meta/calibration/price_1": 75.0,
	&"meta/calibration/price_2": 125.0, &"meta/cock/price_1": 85.0, &"meta/cock/price_2": 135.0,
	&"meta/dash_charge/price_1": 610.0, &"meta/drive/price_1": 50.0, &"meta/drive/price_2": 75.0,
	&"meta/drive/price_3": 160.0, &"meta/fists/price_1": 50.0, &"meta/fists/price_2": 80.0,
	&"meta/fists/price_3": 180.0, &"meta/guard/price_1": 80.0, &"meta/guard/price_2": 120.0,
	&"meta/guard/price_3": 260.0, &"meta/head_start/price_1": 480.0, &"meta/head_start/price_2": 1140.0,
	&"meta/health/price_1": 40.0, &"meta/health/price_2": 55.0, &"meta/health/price_3": 90.0,
	&"meta/health/price_4": 150.0, &"meta/health/price_5": 240.0, &"meta/long_dash/price_1": 65.0,
	&"meta/long_dash/price_2": 105.0, &"meta/mod_arson/price_1": 150.0, &"meta/mod_casing/price_1": 200.0,
	&"meta/mod_chain/price_1": 150.0, &"meta/mod_decoy/price_1": 150.0, &"meta/notebook/price_1": 40.0,
	&"meta/notebook/price_2": 60.0, &"meta/price_scale": 1.0, &"meta/profit/price_1": 200.0,
	&"meta/profit/price_2": 510.0, &"meta/purge/price_1": 270.0, &"meta/ratchet/price_1": 180.0,
	&"meta/reroll/price_1": 270.0, &"meta/reroll/price_2": 680.0, &"meta/rest/price_1": 60.0,
	&"meta/rest/price_2": 130.0, &"meta/rest/price_3": 280.0, &"meta/scouting/price_1": 170.0,
	&"meta/stabilizer/price_1": 70.0, &"meta/stabilizer/price_2": 100.0, &"meta/threshold/price_1": 170.0,
	&"meta/threshold/price_2": 410.0,
	## meta/feed: §8м.
	&"meta/feed/heal": 3.0, &"meta/feed/kills": 15.0,
	## meta/trail: §8м.
	&"meta/trail/immune": 2.0, &"meta/trail/life": 1.0, &"meta/trail/sec": 1.5, &"meta/trail/slow": 0.5,
	&"meta/trail/width": 1.2,
	## module/harpoon: §8яу.32.
	&"module/harpoon/damage": 30.0, &"module/harpoon/pull_speed": 24.0, &"module/harpoon/reach": 14.0,
	&"module/harpoon/splash": 15.0, &"module/harpoon/splash_radius": 2.0, &"module/harpoon/stun": 1.5,
	## module/rail: §8яу.32.
	&"module/rail/damage": 40.0, &"module/rail/length": 18.0, &"module/rail/width": 1.2,
	## music: §13 музыка.
	&"music/variants": 1.0,
	## night: §8яяа.3, §8яяа, §8яяа.5.
	&"night/count_max": 12.0, &"night/count_min": 8.0, &"night/pixel": 4.0, &"night/tries": 3.0,
	## notebook: §8л.12.
	&"notebook/active": 3.0,
	## path: §8а, §8яв.
	&"path/stairs_scrap": 1.5, &"path/vent_rewards": 0.7,
	## perk/teacher: §8л, §стр. 1436).
	&"perk/teacher/otlichnik_every": 4.0,
	## player: §Числа.
	&"player/dash_strike": 1.0, &"player/dash_strike_damage": 15.0, &"player/dash_strike_lunge": 1.5,
	&"player/dash_strike_window": 0.15,
	## props: §8г.1.
	&"props/scale": 1.3, &"props/scale_appliance": 1.0, &"props/scale_furniture": 1.0, &"props/scale_junk": 1.0,
	## reward: §8а.9, §8а.
	&"reward/drum_cooldown": 0.1, &"reward/heal": 30.0, &"reward/max_hp": 15.0, &"reward/module_scrap": 5.0,
	&"reward/psychosis": 20.0, &"reward/punch": 0.1, &"reward/scrap": 10.0,
	## run: §8а.
	&"run/max_minutes": 12.0, &"run/rewards": 1.0,
	## slowtime: §8яо.2, §8яу.
	&"slowtime/boss_share": 0.5, &"slowtime/sec": 1.0, &"slowtime/slow": 0.8,
	## strike: §8в.1, §8ящ, §8яс, §3037).
	&"strike/arc_deg": 110.0, &"strike/brute_knockback_scale": 0.5, &"strike/range": 2.4, &"strike/solo_cooldown": 1.0,
	&"strike/solo_damage": 30.0, &"strike/solo_guard": 1.0, &"strike/solo_knockback": 17.0, &"strike/torsion": 0.0,
	&"strike/torsion_sec": 4.0, &"strike/windup": 0.25,
	## support: §8як.18.
	&"support/aura_heal": 0.04, &"support/aura_radius": 5.0, &"support/aura_rage": 0.25, &"support/death_stun": 0.5,
	## t2: §8ял.6, §8а.
	&"t2/late_density": 1.2, &"t2/stair_heal": 0.0,
	## t2boss: §8яц, §8у.
	&"t2boss/chain_rehit": 0.8, &"t2boss/fire_sec": 3.0, &"t2boss/star_settle": 0.75,
	## telegraph: §10.
	&"telegraph/fill_alpha": 0.3,
	## thorns: §8яу.
	&"thorns/share": 0.3,
	## tier: §8в.15, §8яв.4.
	&"tier/wave_next_share": 0.6, &"tier/wave_timeout": 20.0, &"tier/wide_corridor_weight": 1.0,
	## trophy/coupling: §8яф.13.
	&"trophy/coupling/sec": 4.0, &"trophy/coupling/share": 0.25,
	## trophy/desync: §8яф.18.
	&"trophy/desync/amp": 0.25, &"trophy/desync/sec": 6.0,
	## trophy/hot_shop: §8яф.18.
	&"trophy/hot_shop/damage": 70.0, &"trophy/hot_shop/flight": 0.6, &"trophy/hot_shop/push": 8.0,
	&"trophy/hot_shop/radius": 2.0, &"trophy/hot_shop/reach": 8.0,
	## trophy/ram: §8яф.13.
	&"trophy/ram/far": 0.5,
	## trophy/smoke_break: §8яф.13.
	&"trophy/smoke_break/away": 4.0, &"trophy/smoke_break/back": 0.25, &"trophy/smoke_break/window": 4.0,
	## trophy/thermo_loop: §8яф.13.
	&"trophy/thermo_loop/crit": 0.05, &"trophy/thermo_loop/radius": 1.5, &"trophy/thermo_loop/share": 0.3,
	## trophy/watch_code: §8яф.7.
	&"trophy/watch_code/damage": 5.0, &"trophy/watch_code/most": 2.0,
	## upgrade: §8яу.18, §8ян.7, §8яс, §3037).
	&"upgrade/nobrakes_per": 0.005, &"upgrade/power": 1.5, &"upgrade/torsion_sec": 4.0,
	## wave: §8а; Числа.
	&"wave/shooter_grace": 3.0,
	## welder: §8яв.
	&"welder/damage": 16.0,
}

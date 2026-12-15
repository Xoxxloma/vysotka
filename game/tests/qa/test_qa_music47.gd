## Acceptance, rules §13.11 (task 47.8, the author: «тема и бой звучат хорошо»; df9e197b,
## cb30e6c5; game-developer2's MusicDirector of 92f601fc): the game's music.
## - The main menu and its settings: menu_theme; leaving the menu for the game it fades out
##   over 1.5 s.
## - A fight of tier 1: tier1_fight - in over `music/fade_in` 1.5 s from its waves' start, out
##   over `music/fade_out` 3 s once the room is cleared or the hero dies; out of a fight none.
## - The pause: the music `music/pause_db` -12 dB under; the drum's shot dips the sounds, never
##   the music.
## - Psychosis spoils the Music bus too; its slider «Музыка» at 0 - silence; a track with no
##   file - silence, no ERROR (the gate's ERROR lines).
## The places (6629e891): the shelter and a neighbour's room shelter_calm, tier 2 and the roof tier2_fight, the bosses theirs.
## Read by game-developer2's names: MusicDirector (the tree root's «MusicDirector»: playing(),
## fade_of(), player_of(), MENU, FIGHT, MENU_OUT_SEC), AudioBuses (MUSIC, apply_psychosis),
## Settings.set_volume(), SfxPlayer.is_ducking().
extends "res://tests/qa/qa_base.gd"

const BOOT := "res://boot.tscn"
const STEP := 1.0 / 60.0
## The drum as the game has it (test_qa_loop10's): the loop, the rewards' drum («Волна» alone), no grab,
## no bonus of psychosis.
const LOOP := {&"drum/preset": 7.0, &"run/rewards": 1.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0}

var _boot: Node
var _settings_path := ""


func _music() -> MusicDirector:
	return tree.root.get_node_or_null(^"MusicDirector") as MusicDirector


func _settings() -> Node:
	return tree.root.get_node_or_null(^"Settings")


## The boot's menu up (test_qa_menu47's way: its own settings.cfg, the warning seen).
func _start_boot() -> void:
	MetaStore.path = qa_meta_path("music47")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	_settings_path = "user://qa_settings_music47_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	_settings().set(&"path", _settings_path)
	_settings().call(&"reload")
	_settings().call(&"set_flash_seen", true)
	var node := (load(BOOT) as PackedScene).instantiate()
	var script := node.get_script() as GDScript
	script.set(&"menu_in_headless", true)
	script.set(&"leaves", false)
	tree.root.add_child(node)
	await frames(3)
	_boot = node


func _stop_boot() -> void:
	if is_instance_valid(_boot):
		var script := _boot.get_script() as GDScript
		_boot.queue_free()
		await frames(1)
		script.set(&"menu_in_headless", false)
		script.set(&"leaves", true)
	_boot = null


func _clean() -> void:
	_settings().set(&"path", "")
	_settings().call(&"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## Frames for `seconds` of the music's own clock (its process delta, unscaled).
func _seconds(seconds: float) -> void:
	await frames(roundi(seconds / STEP))


## 1: the knobs as the rules have them.
func test_the_music_knobs() -> bool:
	check_near(MusicDirector.TUNING[&"music/fade_in"], 1.5, "§13.11 music/fade_in 1.5 s", 0.001)
	check_near(MusicDirector.TUNING[&"music/fade_out"], 3.0, "§13.11 music/fade_out 3 s", 0.001)
	check_near(MusicDirector.TUNING[&"music/pause_db"], -12.0, "§13.11 music/pause_db -12 dB", 0.001)
	check_near(MusicDirector.MENU_OUT_SEC, 1.5, "§13.11 the menu's theme out over 1.5 s", 0.001)
	return true


## 2: the menu's theme in the menu and its settings; out over 1.5 s as the menu goes.
func test_the_menu_theme() -> bool:
	await _start_boot()
	var music := _music()
	check(music != null, "control: the MusicDirector under the root")
	if music == null:
		await _stop_boot()
		_clean()
		return true
	await _seconds(1.6)
	check_eq(music.playing(), MusicDirector.MENU, "§13.11 the main menu: menu_theme")
	check(music.fade_of(MusicDirector.MENU) > 0.95, "§13.11 the menu's theme full: %.2f" % music.fade_of(MusicDirector.MENU))
	var settings := _boot.get(&"settings") as SettingsScreen
	if settings != null:
		settings.open()
		await frames(10)
		check_eq(music.playing(), MusicDirector.MENU, "§13.11 the menu's settings: menu_theme still")
		settings.close()
		await frames(3)
	# Into the game: the menu gone, its theme out over 1.5 s.
	await _stop_boot()
	await _seconds(0.75)
	var half := music.fade_of(MusicDirector.MENU)
	check(half > 0.3 and half < 0.7, "§13.11 leaving the menu: its theme half out at 0.75 s: %.2f" % half)
	await _seconds(0.9)
	check(music.fade_of(MusicDirector.MENU) <= 0.0 and music.player_of(MusicDirector.MENU) == null, "§13.11 out within 1.5 s: %.2f" % music.fade_of(MusicDirector.MENU))
	_clean()
	return true


## 3: a fight of tier 1 - tier1_fight in over 1.5 s from its waves, out over 3 s once the
## room is cleared; none after it.
func test_the_fight_music_in_and_out() -> bool:
	await start_main(47811, {&"run/structure": 1.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	var music := _music()
	check(music != null, "control: the MusicDirector")
	if music == null:
		await finish()
		return true
	var until := clock.now + 5.0
	while clock.now < until and music.playing() != MusicDirector.FIGHT:
		await physics_frames(1)
	check_eq(music.playing(), MusicDirector.FIGHT, "§13.11 a fight of tier 1: tier1_fight")
	var began := music.fade_of(MusicDirector.FIGHT)
	await _seconds(0.75)
	var half := music.fade_of(MusicDirector.FIGHT)
	check(half - began > 0.35 and half - began < 0.65, "§13.11 in over 1.5 s: %.2f in 0.75 s" % (half - began))
	await _seconds(1.0)
	check(music.fade_of(MusicDirector.FIGHT) > 0.95, "§13.11 then full: %.2f" % music.fade_of(MusicDirector.FIGHT))
	await clear_room(120.0)
	await frames(2)
	check_eq(music.playing(), &"", "§13.11 the room cleared: the fight's music going out")
	await _seconds(1.5)
	var out_half := music.fade_of(MusicDirector.FIGHT)
	check(out_half > 0.3 and out_half < 0.7, "§13.11 out over 3 s: half at 1.5 s: %.2f" % out_half)
	await _seconds(1.7)
	check(music.player_of(MusicDirector.FIGHT) == null, "§13.11 out within 3 s, no music out of a fight")
	await finish()
	return true


## 4: the hero's death - the fight's music out.
func test_the_hero_s_death_ends_the_fight_music() -> bool:
	await start_main(47812, {&"run/structure": 1.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0})
	no_hit_stop()
	var music := _music()
	var until := clock.now + 5.0
	while music != null and clock.now < until and music.playing() != MusicDirector.FIGHT:
		await physics_frames(1)
	check(music != null and music.playing() == MusicDirector.FIGHT, "control: the fight's music on")
	var lethal := HitInfo.make(100000.0, HitInfo.KIND_AREA)
	lethal.true_damage = true
	player.health.invulnerable = false
	player.health.apply_hit(lethal)
	await frames(3)
	check(music != null and music.playing() == &"", "§13.11 the hero dies: the fight's music going out")
	await finish()
	return true


## 5: the pause - the music 12 dB under; the drum's shot dips the sounds, not the music.
## The shot is the game's own (LOOP: rules §8в.6-7 - the strong strike with the drum charged fires the
## chamber under the hammer at its blow; «Волна», no direction, so one press). A misfire is no shot and
## dips nothing (§13.5 «на выстреле барабана»). Till 14 Dec the shot was F of the drum as before
## (`drum/preset` -1) on its roulette: a loaded chamber by the seed's luck among seven, the empty chamber 1
## among the six of §8яу.1 (e3eb534b) - a misfire, the control red since.
func test_the_pause_dips_the_music_the_drum_does_not() -> bool:
	await start_main(47813, LOOP.merged({&"run/structure": 1.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0}))
	no_hit_stop()
	var music := _music()
	var until := clock.now + 5.0
	while music != null and clock.now < until and music.fade_of(MusicDirector.FIGHT) < 0.99:
		await physics_frames(1)
	var track := music.player_of(MusicDirector.FIGHT) if music != null else null
	check(track != null, "control: the fight's music full")
	if track == null:
		await finish()
		return true
	var full := track.volume_db
	# The drum's shot: the sounds dip, the music not. The room's own enemies go (no room_cleared: the
	# fight's music stays), one stands by the hero and does no harm - the drum works while it lives.
	await stage()
	var bag := spawn(&"creep", player.global_position + Vector3.RIGHT * 1.5)
	until = clock.now + 1.5
	while not bag.is_active() and clock.now < until:
		await physics_frames(1)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await physics_frames(1)
	aim(Vector3.RIGHT)
	var from := fired.size()
	await tap(&"grab")
	var files: Node = main.get_node(^"AudioDirector").get(&"files")
	var ducked := false
	var music_moved := 0.0
	# The windup 0.25 s (§8в.1), the blow and the shot with it, its dip 0.15 s (§13.5).
	for i in 60:
		await frames(1)
		if bool(files.call(&"is_ducking")):
			ducked = true
			music_moved = maxf(music_moved, absf(track.volume_db - full))
		elif ducked:
			break
	var outcomes: Array = fired.slice(from).map(func(shot: Dictionary) -> Variant: return shot.get("outcome", &""))
	check(outcomes == [Drum.OUT_MODULE], "control: the strong strike fired the chamber, one shot: %s" % [outcomes])
	check(ducked, "control: the drum's shot dipped the sounds")
	check(music_moved < 0.5, "§13.11 the drum's shot does not dip the music: it moved %.2f dB" % music_moved)
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(PauseOverlay.is_menu_open(tree), "control: the pause")
	check_near(track.volume_db - full, -12.0, "§13.11 the pause: the music 12 dB under", 0.3)
	await press_key(KEY_ESCAPE)
	await frames(3)
	check_near(track.volume_db - full, 0.0, "§13.11 the pause closed: the music back", 0.3)
	await finish()
	return true


## 6: psychosis spoils the Music bus as the effects' bus; the slider «Музыка» at 0 - silence;
## a track with no file - none, silently.
func test_psychosis_the_slider_and_a_missing_track() -> bool:
	await start_main(47814)
	var music := _music()
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	check(bus >= 0 and AudioServer.get_bus_effect_count(bus) >= 3, "control: the Music bus with its effects")
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) >= 3:
		AudioBuses.apply_psychosis(0.0, false, 0.0)
		check(not AudioServer.is_bus_effect_enabled(bus, 0), "§13.11 no psychosis: the Music bus clean")
		AudioBuses.apply_psychosis(50.0, false, 0.0)
		check(AudioServer.is_bus_effect_enabled(bus, 0), "§13.11, §13.6 psychosis 50: the Music bus's reverb on")
		AudioBuses.apply_psychosis(0.0, false, 0.0)
	var settings := _settings()
	var before := int(settings.call(&"volume", AudioBuses.MUSIC))
	settings.call(&"set_volume", AudioBuses.MUSIC, 0)
	check(AudioServer.get_bus_volume_db(bus) <= -79.0 or AudioServer.is_bus_mute(bus), "§13.11 «Музыка» at 0: silence (%.1f dB)" % AudioServer.get_bus_volume_db(bus))
	settings.call(&"set_volume", AudioBuses.MUSIC, before)
	if music != null:
		music.call(&"_want", &"no_such_track_47", true)
		await frames(2)
		check(music.player_of(&"no_such_track_47") == null, "§13.11 a track with no file: silence")
	await finish()
	return true


## 7 (6629e891, the author's second picks): the music by its place - the shelter (the basement)
## shelter_calm `music/shelter_db` -6 dB quiet; a neighbour's room out of a fight the same; a
## fight its tier's (tier1_fight; tier2_fight on tier 2 and the roof); the Trio's trio_boss and
## the Brigade's brigade_boss (4214723a: their files came). All six tracks there and looped.
func test_the_music_by_its_place() -> bool:
	for id: StringName in [MusicDirector.MENU, MusicDirector.SHELTER, MusicDirector.FIGHT, MusicDirector.FIGHT_2, MusicDirector.TRIO, MusicDirector.BRIGADE]:
		check(MusicDirector.is_there(id), "§13.11 (4214723a) %s is in the game" % id)
		var stream := load(MusicDirector.DIR % id) as AudioStream if MusicDirector.is_there(id) else null
		check(stream != null and bool(stream.get(&"loop")), "§13.11 (4214723a) %s imported looped" % id)
	var rows := [
		["a neighbour's room out of a fight", false, {"type": TierPlan.EVENT, "level": 1}, MusicDirector.SHELTER],
		["a fighting room of tier 1 out of a fight", false, {"type": TierPlan.FIGHT, "level": 1}, &""],
		["a fight of tier 1", true, {"type": TierPlan.FIGHT, "level": 1}, MusicDirector.FIGHT],
		["a fight of tier 2", true, {"type": TierPlan.FIGHT, "level": 2}, MusicDirector.FIGHT_2],
		["a fight on the roof", true, {"type": TierPlan.FIGHT, "level": 3}, MusicDirector.FIGHT_2],
		["the Trio's fight", true, {"type": TierPlan.BOSS, "level": 1}, MusicDirector.TRIO],
		["the Brigade's fight", true, {"type": TierPlan.FIGHT, "level": 2, "layout": AssemblyHall.ID}, MusicDirector.BRIGADE],
	]
	for row: Array in rows:
		check_eq(MusicDirector.track_for(false, bool(row[1]), null, row[2]), row[3], "§13.11 (6629e891) %s: %s" % [row[0], row[3]])
	# The shelter itself, as the game opens it: shelter_calm, quiet.
	await start_main(47815, {&"run/basement": 1.0, &"run/structure": 1.0})
	var music := _music()
	await _seconds(1.8)
	check(music != null and music.playing() == MusicDirector.SHELTER, "§13.11 (6629e891) the shelter: shelter_calm: %s" % [music.playing() if music != null else "none"])
	var calm := music.player_of(MusicDirector.SHELTER) if music != null else null
	if calm != null:
		# §13.4 (48.2, 13c49406): the shelter's music brought to -27 LUFS from its own (the levels' table).
		var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
		check(own.has(MusicDirector.SHELTER), "control: shelter_calm's loudness measured")
		var want := -27.0 - float(own.get(MusicDirector.SHELTER, -27.0))
		check_near(calm.volume_db - linear_to_db(maxf(music.fade_of(MusicDirector.SHELTER), 0.0001)), want, "§13.4 shelter_calm at -27 LUFS: %+.1f dB" % want, 0.3)
	await finish()
	return true


## 8 (4214723a): the Trio's fight as the game opens it (`run/start_at_boss`, no entry) -
## trio_boss, not the tier's.
func test_the_trio_s_fight_plays_her_waltz() -> bool:
	await start_main(47816, {&"boss/intro": 0.0, &"run/structure": 1.0, &"run/start_at_boss": 1.0, &"run/end_screen": 0.0, &"player/max_hp": 100000.0, &"creep/damage": 0.0})
	no_hit_stop()
	var music := _music()
	var until := clock.now + 6.0
	while music != null and clock.now < until and music.playing() == &"":
		await physics_frames(1)
	check(music != null and music.playing() == MusicDirector.TRIO, "§13.11 (4214723a) the Trio's fight: trio_boss: %s" % [music.playing() if music != null else "none"])
	await finish()
	return true

## engineering §9.4, §8.5: the tests run only in a user:// of their own - a folder under a .logs folder; the
## played game's own user:// (its saves, run logs and settings) the runner refuses, exit 2.
extends TestCase

const Runner := preload("res://tests/test_runner.gd")


func test_the_played_games_user_dir_is_refused() -> bool:
	check(not Runner.private_user_dir("C:/Users/someone/AppData/Roaming/Godot/app_userdata/Высотка"),
			"the game's own user:// with APPDATA unset (Windows)")
	check(not Runner.private_user_dir("C:\\Users\\someone\\AppData\\Roaming\\Godot\\app_userdata\\Высотка"),
			"the same in Windows' separators")
	check(not Runner.private_user_dir("C:/Users/someone/AppData/Roaming/Vysotka"), "the export's own folder")
	check(not Runner.private_user_dir("/Users/someone/Library/Application Support/Godot/app_userdata/Высотка"),
			"a Mac's")
	check(not Runner.private_user_dir("C:/projects/cyber/.logs_old/appdata/Godot/app_userdata/Высотка"),
			"a folder only named like .logs")
	return true


func test_a_runs_own_user_dir_is_taken() -> bool:
	check(Runner.private_user_dir(
			"C:\\Users\\someone\\projects\\cyber\\.logs\\check-1\\appdata-c1\\Godot\\app_userdata\\Высотка"),
			"a chunk of the gate (tools/check.ps1)")
	check(Runner.private_user_dir("C:/Users/someone/projects/cyber/.logs/game-developer/t/appdata/Godot/app_userdata/Высотка"),
			"a role's own run")
	check(Runner.private_user_dir(OS.get_user_data_dir()), "this run's: %s" % OS.get_user_data_dir())
	return true

## Acceptance, rule 8a.14 «Смерть и победа»: the scrap is kept between launches in user://meta.cfg.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("test")


func _use_test_meta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = META_PATH


func _drop_test_meta() -> void:
	MetaStore.path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


## 14: the scrap is kept between launches (its own file in the test).
func test_the_scrap_is_kept_between_launches() -> bool:
	_use_test_meta()
	var before := float(MetaStore.scrap())
	MetaStore.add_scrap(15)
	check_near(float(MetaStore.scrap()), before + 15.0, "§8a.14 the scrap adds up")
	var config := ConfigFile.new()
	check_eq(config.load(META_PATH), OK, "§8a.14 it is written to its file")
	check_near(float(config.get_value("meta", "scrap", -1)), before + 15.0, "§8a.14 the file holds it ([meta] scrap)")
	_drop_test_meta()
	return true

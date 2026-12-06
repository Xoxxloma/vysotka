## Acceptance, rules 8ch with the critic's 8ch.6 (task 21, idea 9, D-066; game-developer2's d070d89,
## e946db2, f1dbf97): the teacher's archive - the notes.
## 1, 6: the notes from reality (21-24) only after breakthrough 2; by psychosis - weight 0 under 40,
##    x1 from 40, x2 from 70 (story.md «чем выше психоз, тем чаще»).
## Mutation (the lead): a reality note under psychosis 40.
## The code by name: Archive.next_note(tier, rng, real_due, psychosis), NOTES_REAL; MetaStore
## (set_breakthroughs) on a meta file of the test's own.
extends "res://tests/qa/qa_base.gd"

const MARK := "static func real_weight"
const REAL: Array[int] = [21, 22, 23, 24]
const DRAWS := 600


func _fresh(breakthroughs: int) -> void:
	MetaStore.path = qa_meta_path("archive21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.set_breakthroughs(breakthroughs)


func _done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The share of real notes in DRAWS draws of tier 1's next note at `psychosis`.
func _real_share(psychosis: float, seed: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var real := 0
	for i in DRAWS:
		if REAL.has(int((Archive as Script).call(&"next_note", 1, rng, false, psychosis))):
			real += 1
	return float(real) / float(DRAWS)


## 1, 6: after breakthrough 2 - none at psychosis 0 and 39, some at 40-69, twice the weight at
## 70+ (of 10 notes of the tier and 4 real ones: 4/14 = 0.29, then 8/18 = 0.44); before
## breakthrough 2 none even at 80.
func test_reality_notes_by_breakthrough_and_psychosis() -> bool:
	if not awaits_text(MARK, "rules 8ch.6: the notes from reality"):
		return true
	_fresh(2)
	for psychosis: float in [0.0, 39.0]:
		check_near(_real_share(psychosis, 9101), 0.0, "§8ч.6 (M) psychosis %.0f (under 40): no note from reality" % psychosis, 0.0001)
	var mid := _real_share(50.0, 9102)
	var high := _real_share(80.0, 9103)
	check_near(mid, 4.0 / 14.0, "§8ч.6 psychosis 50: weight x1 (4 of 14): %.3f" % mid, 0.06)
	check_near(high, 8.0 / 18.0, "§8ч.6 psychosis 80: weight x2 (8 of 18): %.3f" % high, 0.06)
	_done()
	_fresh(1)
	check_near(_real_share(80.0, 9104), 0.0, "§8ч.1 before breakthrough 2 none, even at psychosis 80", 0.0001)
	_done()
	return true

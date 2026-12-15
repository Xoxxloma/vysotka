## Rules §8яц.1 (task 59, the author on build task-58: «будто бы нужно пару секунд
## окно … потом перегрев 2-3 секунды»; «от 2 до 5 атак потом перегрев»; on the
## critic's options: «2 / 3 / 4 по фазе, в „досрочно“ +1»): the Brigade's overheat,
## in place of task 33.3's long break and its draw. The Brigade runs N formations
## in its order (a torn one counts), the phase's break between them; after the N-th
## the break is the overheat, t2boss/overheat_sec: they stand, the chain slack,
## t2boss/overheat_takes taken, no billets, no Stakhanovites (their turn counts the
## ordinary breaks only). N = t2boss/overheat_after_<phase> (2 / 3 / 4), +
## t2boss/overheat_rush while «досрочно» runs; the phase changed in the count - the
## new phase's N, the formations done kept (done already: the overheat after this
## one). After it the count from nought.
## Seen: N white marks under the HUD's «ПЛАН» (OverheatMarks), lit as formations
## end; more steam off their backs with each (BrigadeLook.set_heat); in it dense
## steam, they sag, the foreman's line BOSS2_OVERHEAT_<n> (the scriptwriter's,
## 032683f6), «ПЕРЕГРЕВ» on the wall's board; the last
## t2boss/overheat_wake the steam cut and they straighten. A hiss as it begins, a
## clank as it ends. Its record (§8яц.1): record().
## The Brigade's child "Overheat": it asks after() at each formation's end.
extends Node

## It began (`seconds` long) and ended - the Brigade's next formation, or its fall.
signal began(seconds: float)
signal ended

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/overheat_sec": 2.5,
	&"t2boss/overheat_after_1": 2.0,
	&"t2boss/overheat_after_2": 3.0,
	&"t2boss/overheat_after_3": 4.0,
	&"t2boss/overheat_rush": 1.0,
	&"t2boss/overheat_takes": 1.25,
	&"t2boss/overheat_wake": 0.5,
}
## Each phase's knob of N.
const AFTER: Array[StringName] = [&"t2boss/overheat_after_1", &"t2boss/overheat_after_2", &"t2boss/overheat_after_3"]
const BOARD_TEXT := &"LED_OVERHEAT"
const LINES := "BOSS2_OVERHEAT_%d"
## Steam's hiss as it begins, iron's clank as it ends (sounds there are).
const START_SOUND := &"press_hiss"
const END_SOUND := &"metal_knock"
const MARKS := preload("res://ui/overheat_marks.gd")

## Its Brigade (its parent).
var brigade: Brigade
## The overheats this fight; the formations since the last; on now.
var count: int = 0
var done: int = 0
var active: bool = false
## §8яц.1's record: the bar's damage in it and out of it, the hero's damage in it,
## each overheat's seconds from its start to the hero's first blow on a worker.
var bar_in: float = 0.0
var bar_out: float = 0.0
var hero_in: float = 0.0
var first_blow: Array[float] = []
var _since: float = 0.0
var _blown: bool = false
var _marks: Control


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	name = "Overheat"
	brigade = get_parent() as Brigade
	# Its knobs known (F1, a test's read) from the Brigade's coming in.
	for key: StringName in TUNING:
		tuned(key)
	if brigade == null:
		return
	brigade.health.damaged.connect(_on_bar_hit)
	for worker in brigade.workers:
		worker.health.damaged.connect(_on_worker_hit)
	Events.player_hit.connect(_on_player_hit)


## The formations that make the next overheat now: by the phase, one more in «досрочно».
func need() -> int:
	var phase := clampi(brigade.phase if brigade != null else 1, 1, 3)
	var n := roundi(tuned(AFTER[phase - 1]))
	if brigade != null and brigade.hurry > 1.0:
		n += roundi(tuned(&"t2boss/overheat_rush"))
	return maxi(n, 1)


## A formation ended: its break's seconds - the overheat after the N-th, else
## `short` (the phase's own).
func after(short: float) -> float:
	done += 1
	if done < need():
		return short
	done = 0
	count += 1
	active = true
	_since = 0.0
	_blown = false
	return tuned(&"t2boss/overheat_sec")


## What a hit on a worker is worth in it.
func takes() -> float:
	return tuned(&"t2boss/overheat_takes")


## Its last t2boss/overheat_wake: the steam cut, they straighten (still ×takes()).
func waking() -> bool:
	return active and brigade != null and brigade.time_left() <= tuned(&"t2boss/overheat_wake")


## Its break begun (Brigade._begin_break): the board, the line, the hiss.
func begin(seconds: float) -> void:
	began.emit(seconds)
	var boss := brigade.foreman()
	Events.sfx.emit(START_SOUND, boss.global_position if is_instance_valid(boss) else brigade.global_position)
	brigade.say_one(LINES)
	brigade.show_on_wall(Strings.of(BOARD_TEXT), seconds, true)


func _physics_process(delta: float) -> void:
	if brigade == null:
		return
	if active:
		_since += WorldTime.delta(self, delta)
		if brigade.form != Brigade.Form.BREAK or not brigade.is_active():
			_end()
	_show()


func _end() -> void:
	active = false
	var boss := brigade.foreman()
	Events.sfx.emit(END_SOUND, boss.global_position if is_instance_valid(boss) else brigade.global_position)
	ended.emit()


## The marks under the plan and the steam on the five.
func _show() -> void:
	var heat := 1.0 if active else float(done) / float(need())
	var sag := active and not waking()
	for worker in brigade.workers:
		if not is_instance_valid(worker):
			continue
		var look := worker.visual.get_node_or_null(^"Look") as BrigadeLook if worker.visual != null else null
		if look != null:
			look.set_heat(0.0 if active and not sag else heat, sag)
	if not is_instance_valid(_marks):
		var hud := get_tree().get_first_node_in_group(GameHud.GROUP) as GameHud
		_marks = MARKS.attach(hud) if hud != null else null
	if is_instance_valid(_marks):
		_marks.call(&"show_count", need(), need() if active else done, brigade.is_active())


func _on_bar_hit(hit: HitInfo) -> void:
	if active:
		bar_in += hit.amount
	else:
		bar_out += hit.amount


## The hero's first blow on a worker in it: how much of it the way there took.
func _on_worker_hit(hit: HitInfo) -> void:
	if active and not _blown and hit != null and is_instance_valid(hit.source) and hit.source == brigade.target:
		_blown = true
		first_blow.append(snappedf(_since, 0.01))


func _on_player_hit(hit: HitInfo) -> void:
	if active and hit != null and brigade.is_active():
		hero_in += hit.amount


## §8яц.1's record (the tier's "boss2"): the overheats, the bar's damage in and out
## of them, the hero's in them, the seconds to his first blow in each.
func record() -> Dictionary:
	return {
		"count": count, "bar_in": snappedf(bar_in, 0.1), "bar_out": snappedf(bar_out, 0.1),
		"hero_in": snappedf(hero_in, 0.1), "first_blow": first_blow.duplicate(),
	}

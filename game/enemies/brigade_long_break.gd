## Rules §8яц.1 (task 59, the author on build task-58: «будто бы нужно пару секунд
## окно … потом перегрев 2-3 секунды»; «от 2 до 5 атак потом перегрев»; on the
## critic's options: «2 / 3 / 4 по фазе, в „досрочно“ +1»): the Brigade's overheat,
## in place of task 33.3's long break and its draw. The Brigade runs N formations
## in its order (a torn one counts), the phase's break between them; after the N-th
## the break is the overheat, t2boss/overheat_sec: they stand, the chain slack,
## t2boss/overheat_takes taken, no billets, no Stakhanovites (their turn counts the
## ordinary breaks only). N = t2boss/overheat_after_<phase> (task 78.6: a range, below), +
## t2boss/overheat_rush while «досрочно» runs; the phase changed in the count - the
## new phase's N, the formations done kept (done already: the overheat after this
## one). After it the count from nought.
## Seen: N white marks under the HUD's «ПЛАН» (OverheatMarks), lit as formations
## end; more steam off their backs with each (BrigadeLook.set_heat); in it dense
## steam, they sag, the foreman's line BOSS2_OVERHEAT_<n> (the scriptwriter's,
## 032683f6), «ПЕРЕГРЕВ» on the wall's board; the last
## t2boss/overheat_wake the steam cut and they straighten. A hiss as it begins, a
## clank as it ends. Its record (§8яц.1): record().
## Task 78.6 (docs/tasks/78_difficulty_length.md; the author on build task-77: «у бригады перегрев после каждой
## атаки»; «ножницы один раз сделали - перегрев»; 78.4: «я не люблю точные цифры это вгоняет в тоску и ты будешь
## отсчитывать атаки - делай везде какой то ренж например 3-4-5 минимум но n*2 макс»): N is drawn for each series by
## the run's seed out of the phase's range - t2boss/overheat_after_<phase> 3 / 4 / 5 to t2boss/overheat_most_<phase>
## 6 / 7 / 8 (the phase changed in the count - drawn again by the new phase's); the overheat 4 s, ×1.5 taken. The
## marks show the phase's least (all lit, the overheat may come at any formation now), not the N drawn.
## The Brigade's child "Overheat": it asks after() at each formation's end.
extends Node

## It began (`seconds` long) and ended - the Brigade's next formation, or its fall.
signal began(seconds: float)
signal ended

const TUNING: Dictionary[StringName, float] = {
	# Task 78.6: the window only after a series - longer, more taken (was 2.5 s, ×1.25).
	&"t2boss/overheat_sec": 4.0,
	# Task 78.6: each phase's series - from this many formations (was N 2 / 3 / 4)...
	&"t2boss/overheat_after_1": 3.0,
	&"t2boss/overheat_after_2": 4.0,
	&"t2boss/overheat_after_3": 5.0,
	# ...to this many (about 2n; fewer late, the fight's defence kept within reach).
	&"t2boss/overheat_most_1": 6.0,
	&"t2boss/overheat_most_2": 7.0,
	&"t2boss/overheat_most_3": 8.0,
	&"t2boss/overheat_rush": 1.0,
	&"t2boss/overheat_takes": 1.5,
	&"t2boss/overheat_wake": 0.5,
}
## Each phase's knobs of N: its least, its most.
const AFTER: Array[StringName] = [&"t2boss/overheat_after_1", &"t2boss/overheat_after_2", &"t2boss/overheat_after_3"]
const MOST: Array[StringName] = [&"t2boss/overheat_most_1", &"t2boss/overheat_most_2", &"t2boss/overheat_most_3"]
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
## Task 78.6: this series' N drawn (0 - to draw); each series' N so far (the record).
var drawn: int = 0
var lengths: Array[int] = []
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
	# The phase changed in the count: N drawn again by the new phase's range (the done kept).
	brigade.phase_changed.connect(func(_phase: int) -> void: drawn = 0)
	for worker in brigade.workers:
		worker.health.damaged.connect(_on_worker_hit)
	Events.player_hit.connect(_on_player_hit)


## The formations that make the next overheat now: this series' N (drawn by the phase), one more in «досрочно».
func need() -> int:
	if drawn <= 0:
		var least := _least()
		var rng: RandomNumberGenerator = brigade._rng if brigade != null else null
		drawn = rng.randi_range(least, maxi(roundi(tuned(MOST[_phase() - 1])), least)) if rng != null else least
	return maxi(drawn + _rush(), 1)


## The phase's least N, one more in «досрочно» (the marks: what is sure).
func least() -> int:
	return maxi(_least() + _rush(), 1)


func _least() -> int:
	return maxi(roundi(tuned(AFTER[_phase() - 1])), 1)


func _phase() -> int:
	return clampi(brigade.phase if brigade != null else 1, 1, 3)


func _rush() -> int:
	return roundi(tuned(&"t2boss/overheat_rush")) if brigade != null and brigade.hurry > 1.0 else 0


## A formation ended: its break's seconds - the overheat after the N-th, else
## `short` (the phase's own).
func after(short: float) -> float:
	done += 1
	if done < need():
		return short
	lengths.append(done)
	done = 0
	drawn = 0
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


## The marks under the plan and the steam on the five: by the phase's least (task 78.6: the N drawn not shown).
func _show() -> void:
	var sure := least()
	var heat := 1.0 if active else float(mini(done, sure)) / float(sure)
	var sag := active and not waking()
	for worker in brigade.workers:
		if not is_instance_valid(worker):
			continue
		var look := worker.visual.get_node_or_null(^"Look") as BrigadeLook if worker.visual != null else null
		if look != null:
			look.set_heat(0.0 if active and not sag else heat, sag)
	if not is_instance_valid(_marks):
		var hud := get_tree().get_first_node_in_group(Groups.GAME_HUD) as GameHud
		_marks = MARKS.attach(hud) if hud != null else null
	if is_instance_valid(_marks):
		_marks.call(&"show_count", sure, sure if active else mini(done, sure), brigade.is_active())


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
		"lengths": lengths.duplicate(),
	}

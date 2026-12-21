## Task 71, S7 (design.md §8ях.5, the author's line in tasks/tier3.md: «строчит
## очередью букв из пишущей машинки, затем пауза — меняет ленту»; «бить в паузе»):
## the typist, tier 3's shooter. The shooter's ways on her own numbers (its
## shooter/* keys read as typist/*): she keeps `typist/keep_min` 6 -
## `typist/keep_max` 9 m from the hero, backs off nearer than `typist/flee` 4 m,
## steps out to see him; her first burst `typist/first` 2 s after she comes.
## Her attack: the red aim line `typist/aim` 0.6 s (the shooter's telegraph), then
## a burst of `typist/burst` 8 letters (TypistLetter) `typist/burst_gap` 0.12 s
## apart, each flying `typist/letter_speed` 15 m/s and hurting
## `typist/letter_damage` 4; the line follows the hero no faster than
## `typist/turn` 40° a second. Then the ribbon: `typist/reload` 3 s she stands
## where she is - no shot, no step back, no cover (the shooter hides in its
## reload; she does not): the hero's window. Her shot token is the shooter's
## (`ai/shot_tokens`, §8ях.10).
##
## Her look (TypistLook, the model's Typing clip, 2 s: the keys pressed up to
## TYPING_END, then the hands off and the carriage back): the aim holds her
## hands on the keys (windup to the clip's first frame), the burst plays the
## keys' part in the burst's time, the ribbon the clip's tail slowed to the
## pause.
class_name Typist
extends Shooter

const ROLE := &"typist"
const TUNING_OWN: Dictionary[StringName, float] = {
	&"typist/hp": 40.0,
	&"typist/speed": 4.5,
	&"typist/keep_min": 6.0,
	&"typist/keep_max": 9.0,
	&"typist/flee": 4.0,
	&"typist/first": 2.0,
	&"typist/aim": 0.6,
	&"typist/turn": 40.0,
	&"typist/burst": 8.0,
	&"typist/burst_gap": 0.12,
	&"typist/letter_speed": 15.0,
	&"typist/letter_damage": 4.0,
	&"typist/reload": 3.0,
	# Task 71, the lead (tier 3's elites): an elite's burst and ribbon.
	&"typist/elite_burst": 12.0,
	&"typist/elite_reload": 2.0,
}
## Its blows (rules §7, §8яу.39: Enemy.tune scales them) - its own; its base's besides (deals).
const DEALT_OWN: Array[StringName] = [&"typist/letter_damage"]
## The shooter's keys its machinery reads, read as the typist's.
const KEYS: Dictionary[StringName, StringName] = {
	&"shooter/hp": &"typist/hp", &"shooter/speed": &"typist/speed",
	&"shooter/keep_min": &"typist/keep_min", &"shooter/keep_max": &"typist/keep_max",
	&"shooter/flee_range": &"typist/flee", &"shooter/first_shot": &"typist/first",
	&"shooter/aim": &"typist/aim", &"shooter/turn_deg": &"typist/turn",
	&"shooter/burst": &"typist/burst", &"shooter/burst_gap": &"typist/burst_gap",
	&"shooter/rivet_speed": &"typist/letter_speed", &"shooter/rivet_damage": &"typist/letter_damage",
	&"shooter/reload": &"typist/reload",
}
## Her model's Typing clip (tools/models/typist.py, 48 frames at 24): the keys are
## pressed fully up to this second, then the hands lift and the carriage goes back.
const TYPING_END := 1.2

## Bursts she began (tests, the record).
var bursts: int = 0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	if health == null:
		return
	# Engineering §7: her letters' look (a Label3D's material, the glyphs) drawn
	# once at the room's build, under the floor with her warm-up.
	if EnemyWarmup.is_warmup(self):
		(func() -> void: TypistLetter.warm(self)).call_deferred()


func deals(key: StringName) -> bool:
	return DEALT_OWN.has(key) or super.deals(key)


func _tuning() -> Dictionary[StringName, float]:
	var all: Dictionary[StringName, float] = Shooter.TUNING.duplicate()
	all.merge(TUNING_OWN, true)
	return all


## The shooter's keys read as her own.
func tune(key: StringName) -> float:
	var own: StringName = KEYS.get(key, key)
	if is_elite and (own == &"typist/burst" or own == &"typist/reload"):
		own = StringName(String(own).replace("typist/", "typist/elite_"))
	return super.tune(own)


func _max_hp() -> float:
	return tune(&"typist/hp")


## No bottle: her letters alone.
func _mode() -> int:
	return MODE_RIVETS


## True while she changes the ribbon (stands, no shot): the hero's window.
func is_changing_ribbon() -> bool:
	return state == State.RELOAD


## The ribbon: she stands where she is, facing the hero - no step back, no cover.
func _hide(_delta: float) -> void:
	stop()
	if has_live_target():
		face(direction_to_target())


func _enter(next: State) -> void:
	if next == State.BURST:
		bursts += 1
	super._enter(next)
	if state == State.RELOAD:
		# She stands: the others step round her, she is not pushed off her spot.
		separation_enabled = false
	_show(state)


## Her look for the state she is in now (BURST may have gone on to RELOAD at once).
func _show(now: State) -> void:
	var look := _look()
	if look == null:
		return
	match now:
		State.AIM:
			look.windup(tune(&"typist/aim"))
		State.BURST:
			look.attack(maxf(tune(&"typist/burst"), 1.0) * tune(&"typist/burst_gap"), 0.0, TYPING_END)
		State.RELOAD:
			look.attack(maxf(_state_left, 0.05), TYPING_END)
		_:
			look.stop_attack()


func _look() -> TypistLook:
	return visual.get_node_or_null(^"Look") as TypistLook if visual != null else null


## One letter along the line as it points now (a typewriter: no flash at the muzzle).
func _fire() -> void:
	_shots_left -= 1
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	var letter := TypistLetter.new()
	letter.setup(self, muzzle(), _aim_direction, tune(&"typist/letter_speed"), tune(&"typist/letter_damage"), exclude, Rivet.room_of(self))
	letter.glyph_index = roundi(tune(&"typist/burst")) - _shots_left - 1
	var parent := get_parent()
	if parent != null:
		parent.add_child(letter)

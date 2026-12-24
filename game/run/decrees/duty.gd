## «Ответственное лицо» (rules §8яэ.3), tiers 3-4: one ordinary enemy of the room answers for all - while he lives the
## hero's blows and the drum do `decree/duty_share` of their damage to every other enemy, the whole of it to him. He
## falls: `decree/duty_gap` seconds of whole damage to all, then the next one is named - the one farthest from the hero.
## The first is named once the wave is in the room, no later than that gap into the fight.
## Over for good in the last wave with `decree/duty_least` alive. Once one was named, a line tells while nobody answers. Pits and the room's hazards ask no one. The record:
## `named`, `fell`, `halved` (the blows that landed dull).
extends Decree

## §8ям.4: its place in the decrees' order (`decree/force` 12).
const ORDER := 12

const KNOBS := {
	&"decree/duty_share": 0.5,
	&"decree/duty_gap": 4.0,
	&"decree/duty_least": 2.0,
}
const LOOK := preload("res://art/duty_look.gd")
## §8ям.3: the boards as the next one is named; by the decree's mark while the one named is gone and nobody answers.
const NAMED_KEY := &"DECREE_DUTY_BOARD_1"
const OPEN_KEY := &"DECREE_DUTY_OPEN"
## The kinds of the hero's blows, whoever carries them on (an enemy he threw into another).
const HERO_KINDS: Array[StringName] = [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM]

var _charged: Actor
var _named := false
var _over := false
## OPEN_KEY's line is shown.
var _told_open := false
var _gap := 0.0
## The rule on each enemy's Health, by the Health's instance id.
var _rules: Dictionary[int, Callable] = {}
var _mark: LOOK


func begin() -> void:
	for what: String in ["named", "fell", "halved"]:
		counters[what] = 0.0
	_gap = knob(&"decree/duty_gap")
	_mark = LOOK.new()
	own(_mark)
	Events.enemy_hit.connect(_on_enemy_hit)


func end() -> void:
	if Events.enemy_hit.is_connected(_on_enemy_hit):
		Events.enemy_hit.disconnect(_on_enemy_hit)
	for key in _rules:
		var health := instance_from_id(key) as Health
		if health != null:
			health.remove_hit_interceptor(_rules[key])
	_rules.clear()
	_charged = null
	super()


func cleared() -> void:
	_stop()
	_tell_open(false)


func tick(delta: float) -> void:
	if _over or not is_instance_valid(waves):
		return
	delta *= WorldTime.of(self)  # §8яо.2: its gap at the world's pace.
	var living := _living()
	for enemy in living:
		_cover(enemy)
	if _is_last_stand(living):
		_stop()
		var named: float = counters["named"]
		_tell_open(named > 0.0)
	elif _named:
		if not _stands():
			_fallen()
	else:
		_gap -= delta
		if _gap <= 0.0 or _is_first_in(living):
			_name_one(_farthest(living))


## The one who answers is on his feet.
func _stands() -> bool:
	return is_instance_valid(_charged) and not _charged.health.is_dead()


## The room's enemies on their feet or on their way in.
func _living() -> Array[Actor]:
	var out: Array[Actor] = []
	for body in waves.get_enemies():
		var enemy := body as Actor
		if enemy != null and enemy.health != null and not enemy.health.is_dead():
			out.append(enemy)
	return out


## The last wave all in and `decree/duty_least` of the room or fewer left: from here it would only drag the fight out.
func _is_last_stand(living: Array[Actor]) -> bool:
	return waves.wave_index >= waves.wave_count - 1 and waves.pending_count() == 0 \
			and living.size() <= roundi(knob(&"decree/duty_least"))


## Nobody named yet and the wave all in, on its feet: the farthest is told from all of them, not from the first in.
func _is_first_in(living: Array[Actor]) -> bool:
	return counters["named"] == 0.0 and waves.pending_count() == 0 \
			and living.all(func(enemy: Actor) -> bool: return enemy.is_active())


## The ordinary one of `living` farthest from the hero: never an elite or a boss (the target is plain without the
## rule); null with none.
func _farthest(living: Array[Actor]) -> Actor:
	if not is_instance_valid(player):
		return null
	var best: Actor = null
	var far := -1.0
	for enemy in living:
		if enemy.is_elite or enemy.has_trait(Traits.BOSS_BODY) or not enemy.is_active():
			continue
		var distance := Flat.distance(enemy.global_position, player.global_position)
		if distance > far:
			far = distance
			best = enemy
	return best


func _name_one(enemy: Actor) -> void:
	if enemy == null:
		return
	_charged = enemy
	_named = true
	_mark.stand_over(enemy)
	_tell_open(false)
	# The first one's line is the decree's own, said as the hero comes in.
	if counters["named"] > 0.0:
		tell_event(Strings.of(NAMED_KEY))
	count("named")


func _fallen() -> void:
	_charged = null
	_named = false
	_gap = knob(&"decree/duty_gap")
	_mark.leave()
	count("fell")
	_tell_open(true)


## The line that every blow is whole again, by the decree's mark alone: longer than a board, it would run on there
## past the next one's naming.
func _tell_open(open: bool) -> void:
	if open == _told_open:
		return
	_told_open = open
	if is_inside_tree():
		count_told.emit(Strings.of(OPEN_KEY) if open else "")


func _stop() -> void:
	_over = true
	_charged = null
	_named = false
	if is_instance_valid(_mark):
		_mark.leave()


func _cover(enemy: Actor) -> void:
	var key := enemy.health.get_instance_id()
	if not _rules.has(key):
		_rules[key] = _on_blow.bind(enemy)
		enemy.health.add_hit_interceptor(_rules[key])


## Health's interceptor on every enemy of the room: a blow of the hero's on `enemy` while another answers for him.
func _on_blow(hit: HitInfo, enemy: Actor) -> bool:
	if not _stands() or enemy == _charged or not _is_heros(hit):
		return true
	hit.amount *= clampf(knob(&"decree/duty_share"), 0.0, 1.0)
	hit.muffled = true
	return true


## The hero's fists, throws and drum, whatever he struck with; the room's things he set off are the room's.
func _is_heros(hit: HitInfo) -> bool:
	if hit.tag == HitInfo.TAG_SHAFT or EnvTarget.is_env_tag(hit.tag):
		return false
	return HERO_KINDS.has(hit.kind) or (is_instance_valid(player) and hit.source == player)


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.muffled and is_instance_valid(enemy) and _rules.has(enemy.health.get_instance_id()):
		count("halved")
		_mark.answer()

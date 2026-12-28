## The words of a build (BuildWords) as they happen: what the player's hand did and what came of it, for the chamber's own
## passives (PassiveEffect.hear). Two hands (rules §8яяг.17): a dash, a strike and a crit are the player's own alone,
## never one at second hand (HitInfo.second_hand); a wall and a death count whatever the hero's sent the body there.
class_name BuildFacts
extends RefCounted

## DASH: one began; `flight` - the chamber's (the flight, the way back, the hero drawn), not the player's own.
signal dashed(flight: bool)
## The same dash is over, the hero where it took him.
signal dash_over(flight: bool)
## STRIKE: the strong strike landed on `enemy`.
signal strike_landed(enemy: Actor, hit: HitInfo)
## CRIT: the fists' (`hit.crit`) or the shot's (its first alone, `hit.shot_crit` over 1).
signal crit_landed(enemy: Actor, hit: HitInfo)
## WALL: `enemy` took the blow of a wall or of another he was sent into, each of the two is told; whom nothing sends
## anywhere - a boss, an elite (Traits.DAZE_PROOF) - takes the hero's strong strike in its place (`hit` is that strike).
signal walled(enemy: Actor, hit: HitInfo)
## KILL: `enemy` died, its state still on it.
signal killed(enemy: Actor, hit: HitInfo)
## HURT: `blocked` - the blow was stopped whole; else it took his health or his armour.
signal hero_struck(hit: HitInfo, blocked: bool)
## WEAK: `shot`'s first blow is about to land on `enemy`, weakened before that shot (ShotMight).
signal weak_met(shot: Shot, enemy: Actor)

var _hero: Hero
var _by_word: Dictionary[StringName, Signal] = {}
## The dash under way is a flight.
var _flight: bool = false
## The shot's crit is judged and not told yet.
var _crit_due: bool = false


## Of `hero`; `shot_judged` (crit: bool) - his shots' crits (ModuleEffects).
func _init(hero: Hero, shot_judged: Signal) -> void:
	_hero = hero
	_by_word = {
		BuildWords.DASH: dashed, BuildWords.STRIKE: strike_landed, BuildWords.CRIT: crit_landed, BuildWords.WALL: walled,
		BuildWords.KILL: killed, BuildWords.HURT: hero_struck, BuildWords.WEAK: weak_met,
	}
	shot_judged.connect(_on_shot_judged)
	Events.player_dashed.connect(_on_dashed)
	Events.player_dash_ended.connect(_on_dash_ended)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.hit_blocked.connect(_on_hit_blocked)


## The signal `word` is told by.
func of(word: StringName) -> Signal:
	return _by_word[word]


## Its host's: a shot meets one weakened before it (Passives).
func meet_weakened(shot: Shot, enemy: Actor) -> void:
	weak_met.emit(shot, enemy)


func _on_dashed() -> void:
	_flight = _hero.flying_as_dash
	dashed.emit(_flight)


func _on_dash_ended() -> void:
	dash_over.emit(_flight)


func _on_shot_judged(crit: bool) -> void:
	_crit_due = crit


func _on_enemy_hit(enemy: Actor, hit: HitInfo) -> void:
	if hit.source != _hero or hit.second_hand:
		return
	var by_shot := _crit_due and hit.shot_crit > 1.0
	if by_shot:
		_crit_due = false
	if hit.crit or by_shot:
		crit_landed.emit(enemy, hit)
	if hit.tag == HitInfo.TAG_STRIKE:
		strike_landed.emit(enemy, hit)
		if enemy.has_trait(Traits.DAZE_PROOF):
			walled.emit(enemy, hit)


func _on_wall_slammed(enemy: Actor, hit: HitInfo) -> void:
	if hit.source == _hero:
		walled.emit(enemy, hit)


func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	# A death may come of no blow (hit null).
	if hit != null and hit.source == _hero:
		killed.emit(enemy, hit)


func _on_player_hit(hit: HitInfo) -> void:
	hero_struck.emit(hit, false)


func _on_hit_blocked(hit: HitInfo, _by: StringName) -> void:
	hero_struck.emit(hit, true)

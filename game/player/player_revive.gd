## Task 80 (rules §8л, «Возрождение»): the hero's extra lives. «Вторая попытка» gives
## them as he leaves the shelter (give(), RunDirector.lay_meta); at 0 health with one
## left he does not die - Health asks before_death() (Health.before_death), the one
## place every blow that may kill him comes through, a fall's too: he stands up where
## he is with «Живучесть»'s share of his most health (MetaPerks.revive_share_now, 25 %
## without it), one life less, `revive/invuln` seconds invulnerable (his blink of the
## i-frames), and a wave of no damage throws the enemies within `revive/wave_radius`
## away. A fall down the shaft or off the edge: the fall has set him on the safe floor
## by its edge before its blow lands, so he stands up there. With none left he dies
## as ever. Events.lives_changed for the HUD, Events.player_revived for the run log.
## Player holds it (revive). No class_name: preload("res://player/player_revive.gd").
extends RefCounted

const DASH_BLAST := preload("res://art/dash_blast_look.gd")

## The revive's knobs (F1); its health without «Живучесть» is MetaPerks' (revive/hp_share).
const TUNING: Dictionary[StringName, float] = {
	&"revive/invuln": 2.0,
	&"revive/wave_radius": 4.0,
	## m/s of the push, as a strong strike's order (no damage).
	&"revive/wave_push": 12.0,
}
## Close to the hero than this, an enemy is thrown along his aim.
const POINT_BLANK := 0.2

var p: Player
## The extra lives left this run.
var lives: int = 0


func _init(host: Player) -> void:
	p = host
	for key: StringName in TUNING:
		tuned(key)


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The run's lives as he leaves the shelter (MetaPerks.lives()); the wave's look warmed
## with any (engineering §7: no shader compiled in the fight).
func give(count: int) -> void:
	lives = maxi(count, 0)
	Events.lives_changed.emit(lives)
	if lives > 0 and p.is_inside_tree():
		DASH_BLAST.warm(p.get_parent(), p.global_position)


## Health.before_death: true - he stood up (the blow stays a blow, `died` never comes).
func before_death(hit: HitInfo) -> bool:
	if lives <= 0:
		return false
	lives -= 1
	var health := p.health
	health.heal(maxf(health.max_hp * MetaPerks.revive_share_now(), Health.NON_LETHAL_FLOOR))
	p.invulnerable_for(tuned(&"revive/invuln"))
	_wave()
	Events.lives_changed.emit(lives)
	Events.player_revived.emit(hit, health.hp, lives)
	Events.sfx.emit(&"kinetic_wave", Vector3.INF)
	return true


## Every enemy within `revive/wave_radius` thrown away from him, no damage.
func _wave() -> void:
	if not p.is_inside_tree():
		return
	var centre := Player._flat(p.global_position)
	var radius := maxf(tuned(&"revive/wave_radius"), 0.0)
	var push := maxf(tuned(&"revive/wave_push"), 0.0)
	for node in p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_inside_tree() or enemy.health.is_dead():
			continue
		var offset := Player._flat(enemy.global_position) - centre
		if offset.length() > radius:
			continue
		var away := p.get_aim_direction() if offset.length() < POINT_BLANK else offset.normalized()
		enemy.apply_knockback(away * push)
	DASH_BLAST.kinetic(p.get_parent(), centre, radius)

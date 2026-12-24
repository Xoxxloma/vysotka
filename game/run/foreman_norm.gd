## Rules §8яц.3 «Норма»: the foreman's competition's elite alone (his deal puts it on him, run/residents/foreman.gd): health
## ×event/foreman/hp_scale, a front shield standing again event/foreman/shield_back after it broke,
## a plan step every event/foreman/step_sec. record_into(): the fight's seconds, his blows, his shield.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"event/foreman/hp_scale": 3.0,
	&"event/foreman/shield": 1.0,
	&"event/foreman/shield_back": 4.0,
	&"event/foreman/step_sec": 1.5,
}

var rival: Shock
var hits: int = 0
var damage: float = 0.0
var shield_broken: int = 0
var fight_sec: float = -1.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## «Норма» on `enemy` (the competition's elite, just in): true when it took.
func apply(enemy: Node) -> bool:
	rival = enemy as Shock
	if rival == null or rival.health == null:
		return false
	for key: StringName in TUNING:
		tuned(key)
	rival.step_sec = tuned(&"event/foreman/step_sec")
	rival.health.set_max_hp(rival.health.max_hp * tuned(&"event/foreman/hp_scale"), true)
	rival.health.restore_to(1.0)
	if tuned(&"event/foreman/shield") >= 0.5:
		var shield := shield_of(rival)
		if shield == null:
			shield = EliteShield.attach(rival)
		shield.regrow_sec = tuned(&"event/foreman/shield_back")
	Events.player_hit.connect(_on_player_hit)
	Events.guard_broken.connect(_on_guard_broken)
	rival.health.died.connect(func(_hit: HitInfo) -> void: fight_sec = snappedf(rival.lived, 0.1), CONNECT_ONE_SHOT)
	return true


## `enemy`'s elite shield, null without one.
static func shield_of(enemy: Enemy) -> EliteShield:
	for holder: Node in [enemy.visual, enemy]:
		if holder != null:
			var found := holder.get_node_or_null(^"Shield") as EliteShield
			if found != null:
				return found
	return null


func _on_player_hit(hit: HitInfo) -> void:
	if hit != null and is_instance_valid(rival) and hit.source == rival:
		hits += 1
		damage += hit.amount


func _on_guard_broken(enemy: Actor, kind: StringName, _cause: StringName) -> void:
	if enemy == rival and kind == Guards.SHIELD:
		shield_broken += 1


## The fight's record into `deal` (§8яц.3); the signals let go.
func record_into(deal: EventDeal) -> void:
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)
	if Events.guard_broken.is_connected(_on_guard_broken):
		Events.guard_broken.disconnect(_on_guard_broken)
	deal.competed = true
	deal.fight_sec = fight_sec
	deal.hits = hits
	deal.hero_damage = snappedf(damage, 0.1)
	deal.shield_broken = shield_broken

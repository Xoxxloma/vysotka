## Performs a glitch of the drum: takes DrumController.glitch_cast and punishes
## the player by the tier the controller chose (psychosis at the moment of the shot).
##   0 - nothing (§8яу.1, task 50: the blindness is gone with the cursed chamber);
##   1 - a shock: exact damage past every defence that never kills, and a stun;
##   2 - the shock, and every enemy in the room is enraged.
## Rules: docs/features/drum-brawl/design.md, section 6. Since §8яу.1 no black
## chamber fires a glitch: nothing emits glitch_cast - the node waits for the
## lead's word (Stage.add_drum makes it) to go.
class_name Glitches
extends Node

## Keys this script owns. What the rage does to enemies (`glitch/enrage_speed`,
## `glitch/enrage_recovery`) belongs to Enemy.
const TUNING: Dictionary[StringName, float] = {
	&"glitch/shock_damage": 10.0,
	&"glitch/shock_stun": 0.5,
	&"glitch/enrage_sec": 5.0,
}

const ENEMY_GROUP := &"enemies"
const TIER_BLIND := 0
const TIER_SHOCK := 1
const TIER_ENRAGE := 2
## HitInfo.tag of the shock.
const SHOCK_TAG := &"shock"

var _controller: DrumController
var _player: Node3D
var _health: Health


func _ready() -> void:
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in TUNING:
		_tune(key)


## Whose glitches these are. `player` needs a Health child; stun() is called when it is there.
func setup(controller: DrumController, player: Node3D) -> void:
	if is_instance_valid(_controller) and _controller.glitch_cast.is_connected(cast):
		_controller.glitch_cast.disconnect(cast)
	_controller = controller
	_player = player
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if controller != null:
		controller.glitch_cast.connect(cast)


## Performs the glitch of `tier` now.
func cast(tier: int) -> void:
	if tier <= TIER_BLIND:
		return
	_shock()
	if tier >= TIER_ENRAGE:
		_enrage_everyone()


## Exactly `glitch/shock_damage`: past psychosis and the casing (true damage),
## past the i-frames of a dash or a hit, and never the last point of health.
func _shock() -> void:
	if not is_instance_valid(_player) or _health == null or _health.is_dead():
		return
	var hit := HitInfo.make(_tune(&"glitch/shock_damage"), HitInfo.KIND_GLITCH, null, Vector3.ZERO, 0.0, SHOCK_TAG)
	hit.true_damage = true
	hit.non_lethal = true
	var shielded := _health.invulnerable
	_health.invulnerable = false
	_health.apply_hit(hit)
	if shielded:
		# Whatever shielded the player still does; when nothing did, the i-frames
		# the hit itself has just started are the player's own business.
		_health.invulnerable = true
	if _player.has_method(&"stun"):
		_player.call(&"stun", _tune(&"glitch/shock_stun"))
	else:
		push_warning("Glitches: the player has no stun()")


func _enrage_everyone() -> void:
	var seconds := _tune(&"glitch/enrage_sec")
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		if node.is_queued_for_deletion() or not node.has_method(&"enrage"):
			continue
		var health := node.get_node_or_null(^"Health") as Health
		if health != null and health.is_dead():
			continue
		node.call(&"enrage", seconds)


func _tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])

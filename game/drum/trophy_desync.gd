## Rules §8яф.18 (task 56; the author: «добавить по 4 трофею каждому боссу чтобы
## закрыть локальные дыры», «психоз это же и есть любитель хрома»): «Рассинхрон»'s
## book - the Trio's fourth trophy, the branch of the overclocked shot. Which
## modules' last shot was an overclocked one (shot(): Events.drum_fired - the one
## that adds psychosis: an overclocked chamber's or a module overclocked always),
## which blows are such a shot's (is_hot(): its own, its blast, its burning on, its
## repeat by «Дублёр»; «Рикошет»'s by the last shot fired), and the enemies it put
## out of sync with their seconds left (mark(): again is its seconds again, never
## stronger). Trophies owns one and does the rest: the knobs, the added blow, the
## record. For the look: all(), left().
class_name TrophyDesync
extends RefCounted

## The enemies out of sync: instance id -> seconds left.
var _out: Dictionary[int, float] = {}
## A module's last shot was an overclocked one (its id, the tag of its blows).
var _hot: Dictionary[StringName, bool] = {}
## The last shot fired was an overclocked one («Рикошет» repeats it under its own tag).
var _last_hot: bool = false


## A shot of the drum (Events.drum_fired's `result`): a module's - remembered as
## overclocked or plain; a misfire, a passive's: nothing.
func shot(result: Dictionary) -> void:
	if result.get("outcome", &"") != Drum.OUT_MODULE:
		return
	var id: StringName = result.get("module", ModuleDb.NONE)
	_last_hot = bool(result.get("overclocked", false)) or ModuleDb.always_overclocked(id)
	_hot[id] = _last_hot


## True for a blow of an overclocked shot's: a module's blow (the drum's kind) of a
## module whose last shot was overclocked. A chamber that deals no damage has none.
func is_hot(hit: HitInfo) -> bool:
	if hit == null or hit.kind != HitInfo.KIND_DRUM:
		return false
	if hit.tag == ShooterEffects.RICOCHET_TAG:
		return _last_hot
	return bool(_hot.get(hit.tag, false))


## True while `enemy` is out of sync.
func is_out(enemy: Node) -> bool:
	return is_instance_valid(enemy) and _out.has(enemy.get_instance_id())


## Seconds `enemy` stays out of sync (0: it is not).
func left(enemy: Node) -> float:
	return maxf(float(_out.get(enemy.get_instance_id(), 0.0)), 0.0) if is_instance_valid(enemy) else 0.0


## `enemy` out of sync for `seconds` from now (one out already: its time again, no
## more). True when it was not out before.
func mark(enemy: Node, seconds: float) -> bool:
	if not is_instance_valid(enemy) or seconds <= 0.0:
		return false
	var id := enemy.get_instance_id()
	var fresh := not _out.has(id)
	_out[id] = seconds
	return fresh


## The enemies out of sync now (alive, in the tree).
func all() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for id: int in _out:
		var enemy := alive_of(id)
		if enemy != null:
			out.append(enemy)
	return out


## Their seconds on by `delta`; one whose time ran out, dead or gone is in sync again.
func advance(delta: float) -> void:
	for id: int in _out.keys():
		_out[id] -= delta
		if _out[id] <= 0.0 or alive_of(id) == null:
			_out.erase(id)


## Nobody out of sync, no shot remembered (a door, a new run).
func clear() -> void:
	_out.clear()
	_hot.clear()
	_last_hot = false


## The enemy of instance `id` still there: alive and in the tree; null gone.
static func alive_of(id: int) -> Node3D:
	var enemy := instance_from_id(id) as Node3D
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or not enemy.is_inside_tree():
		return null
	var health := enemy.get_node_or_null(^"Health") as Health
	return null if health != null and health.is_dead() else enemy

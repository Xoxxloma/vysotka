## Global signal bus (autoload `Events`). Owned by the architect: ask before adding signals.
## Emitters own the meaning; listeners must not assume an order between listeners.
extends Node

## A player attack damaged an enemy. `enemy` is the actor root node.
signal enemy_hit(enemy: Node3D, hit: HitInfo)
signal enemy_died(enemy: Node3D, hit: HitInfo)
signal player_hit(hit: HitInfo)
signal player_died(hit: HitInfo)
signal ammo_changed(current: int, maximum: int)
## The player's gun fired a round (hit or miss).
signal player_shot(from: Vector3, to: Vector3)
## The player started a melee swing (hit or miss).
signal player_swung
## The player pulled the trigger on an empty magazine.
signal player_dry_fired
signal player_dashed
## `index` starts at 0.
signal wave_started(index: int, total: int)
## Last wave is dead and the clear beat has passed.
signal room_cleared
## Short gameplay freeze and camera shake requests (stage 2 game feel).
signal hit_stop_requested(duration_sec: float)
signal camera_shake_requested(trauma: float)

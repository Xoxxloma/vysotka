## Global signal bus (autoload `Events`). Owned by the architect: ask before adding signals.
## Emitters own the meaning; listeners must not assume an order between listeners.
extends Node

## A player attack damaged an enemy. `enemy` is the actor root node.
signal enemy_hit(enemy: Node3D, hit: HitInfo)
signal enemy_died(enemy: Node3D, hit: HitInfo)
signal player_hit(hit: HitInfo)
signal player_died(hit: HitInfo)
signal ammo_changed(current: int, maximum: int)
## Short gameplay freeze and camera shake requests (stage 2 game feel).
signal hit_stop_requested(duration_sec: float)
signal camera_shake_requested(trauma: float)

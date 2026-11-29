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
## The house hunts the player (docs/features/hunt/design.md). Emitted by HuntDirector.
## `level` is 0..1: how close the next call for reinforcements is.
signal hunt_level_changed(level: float)
## A loudspeaker started calling; a bullet in it within `duration_sec` stops the call.
signal hunt_call_started(speaker: Node3D, duration_sec: float)
signal hunt_call_interrupted(speaker: Node3D)
## The call ran out: `count` enemies are arriving.
signal hunt_reinforcements_called(speaker: Node3D, count: int)
## The hunt on this floor is over (cleared, death, next floor): drop whatever shows or sounds it.
signal hunt_stopped
## A snitch broke away and runs to `speaker` to call the house. Emitted by the runner.
signal hunt_runner_started(runner: Node3D, speaker: Node3D)
## `caller` reached `speaker` and asks for a call. HuntDirector answers with
## hunt_call_started when the call begins; no answer means the call was refused.
signal hunt_call_requested(caller: Node3D, speaker: Node3D)
## Leaving a floor of a level (docs/features/levels/design.md). Emitted by ExitDirector.
## The player came to the lift doors: they open in `wait_sec`.
signal exit_lift_called(lift: Node3D, wait_sec: float)
## The doors are open; `cargo_count` enemies step out of the cabin.
signal exit_lift_opened(lift: Node3D, cargo_count: int)
## `count` enemies ride in the lift and have not stepped out yet.
signal exit_cargo_changed(count: int)
signal exit_slab_broken(slab: Node3D)
## The player left the floor: `kind` is &"lift" or &"hole".
signal exit_taken(kind: StringName)
## A carrier died at `at`. Emitted by the enemy.
signal carrier_died(enemy: Node3D, at: Vector3)
## An implant case lies on the floor. Emitted by RunDirector.
signal implant_case_dropped(case: Node3D)
## The player picked the case up. Emitted by the case.
signal implant_case_taken(case: Node3D)
## The house speaks: one line of text for the player to read (the lift is called,
## a floor begins). Shown for a few seconds; never during a dodge.
signal house_said(text: String)
## The lift left without the player: it has to be called again.
signal exit_lift_left(lift: Node3D)

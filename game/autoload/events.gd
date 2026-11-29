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

# --- The drum-and-brawl prototype (docs/features/drum-brawl/design.md) -------------
## The player took hold of `enemy`.
signal grab_started(enemy: Node3D)
## The hold is over: `reason` is &"throw", &"timeout", &"broken" or &"died".
signal grab_ended(enemy: Node3D, reason: StringName)
## The player tried to take an enemy that cannot be grabbed.
signal grab_refused(enemy: Node3D)
signal enemy_thrown(enemy: Node3D)
## A thrown enemy flew into `victim`.
signal throw_hit(victim: Node3D, thrown: Node3D)
## `enemy` went down the lift shaft at `at`.
signal enemy_fell(enemy: Node3D, at: Vector3)
signal elite_spawned(enemy: Node3D)
## A drum action resolved. Keys: outcome (&"module", &"misfire", &"glitch", &"skip"),
## module (id or &""), chamber (0..6), tier (glitch only: 0, 1, 2).
signal drum_fired(result: Dictionary)
## The drum was spun (nagan mode).
signal drum_spun
## The cooldown ran out.
signal drum_ready
## A drum key was pressed while the drum could not act.
signal drum_denied
## Chambers, the glitch, the hammer, the install mark or the active state changed: redraw.
signal drum_changed
signal psychosis_changed(total: float, base: float, accumulated: float)
## A glitch darkens the screen for `seconds`.
signal blind_requested(seconds: float)
signal player_stunned(seconds: float)
## Charges of the casing module left on the player.
signal casing_changed(charges: int)
## A module lies on the floor.
signal module_dropped(pickup: Node3D)
## The player dealt with a module: `action` is &"install", &"scrap", &"leave" or &"limit";
## `chamber` is 0..5 for an install, otherwise -1.
signal module_resolved(module_id: StringName, action: StringName, chamber: int)
## Big text in the middle of the screen for a second: `kind` is &"module", &"misfire",
## &"glitch", &"skip" or &"info".
signal caption_requested(text: String, kind: StringName)
## The player walked through a door: `kind` is &"next", &"fight" or &"rest".
signal door_taken(kind: StringName)
## The player was healed by the run (room cleared, new level), not by a module.
signal player_healed(amount: float)

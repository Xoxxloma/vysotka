## The hero's contract (docs/engineering.md §3.3): what enemies, room hazards, the drum and the interface ask of
## him, typed. Player (player/player.gd) is the hero of the game and overrides every method; a test's stand-in
## extends tests/stubs/hero_stub.gd. The defaults here are a body that does nothing of its own: no dash, no
## stun, no armour, in control, aiming forward. A body in a fight (Actor) as an enemy is. Names nothing above
## the core.
class_name Hero
extends Actor

## His body's radius, m (the room's hazards set him out by it).
const BODY_RADIUS := 0.4
const WAY_OUT := preload("res://core/way_out.gd")
const ROOM_WATCH := preload("res://core/room_watch.gd")
## His dash charges now, whatever gave them (cards, purchases, deals), and the most he may have of them all together.
const DASH_CHARGES := &"player/dash_charges"
const TUNING_DASHES: Dictionary[StringName, float] = {
	DASH_CHARGES: 1.0,
	&"player/dash_charges_max": 3.0,
}

## A flight of his (launch): PLAIN - a body carried; OVER_PITS - it passes the rail of a shaft as a dash does (the
## ram); AS_DASH - it counts as a dash for all that asks (is_dashing) and hears of one (Events.player_dashed), and
## spends no charge of it (rules §8яъ, a chamber that carries him).
enum Flight { PLAIN, OVER_PITS, AS_DASH }

## The number of dash charges or its maximum changed (HUD pips); Player emits it.
@warning_ignore("unused_signal")
signal dash_charges_changed(current: int, maximum: int)

## False stops movement, dash and aim input (death, cutscenes, talks). A dash in progress finishes.
var control_enabled: bool = true
## The dash under way is a chamber's flight (Flight.AS_DASH), not his own: the log and his look tell the two apart.
var flying_as_dash: bool = false
## His way out of the room through a door that took him (Door.see_out begins it, teleport() ends it).
var way_out := WAY_OUT.new()
## The net under his body: out of the room's walls by no door, he is put back and it is told (the run's log hears it).
var room_watch := ROOM_WATCH.new()


## Puts him at `to` (a point of the world).
func teleport(to: Vector3) -> void:
	way_out.stop()
	if is_inside_tree():
		global_position = to
	else:
		position = to


## Out of a wall, a thing or an enemy his body stands in, as a dash ended in one takes him (§8ял.4, §8г.9):
## ahead along `along` first (zero: the nearest free point round him).
func step_out(_along: Vector3) -> void:
	pass


## In a dash, or in a flight that counts as one (Flight.AS_DASH).
func is_dashing() -> bool:
	return false


## True while the gamepad aims; false while the mouse does.
func is_gamepad_mode() -> bool:
	return false


## Flat, normalized direction he aims. Never zero.
func get_aim_direction() -> Vector3:
	return Vector3.FORWARD


## The point on the floor he aims at.
func get_aim_point() -> Vector3:
	return (global_position if is_inside_tree() else position) + get_aim_direction()


## «Заслон»: `ready` - the next hit is taken whole as a charge of the casing is.
func set_screen(_ready_now: bool) -> void:
	pass


## The most dash charges he may have, all their givers together (rules §8б.15).
static func dash_charges_cap() -> int:
	return maxi(roundi(Tuning.f(&"player/dash_charges_max", TUNING_DASHES[&"player/dash_charges_max"])), 1)


## He has them all: one more charge gives nothing, so no card and no deal offers it.
static func dashes_full() -> bool:
	return roundi(Tuning.f(DASH_CHARGES, TUNING_DASHES[DASH_CHARGES])) >= dash_charges_cap()


func get_dash_charges() -> int:
	return 0


func get_max_dash_charges() -> int:
	return 0


## Gives `count` charges of the dash back, never past the most. How many came back.
func give_dash_charges(_count: int) -> int:
	return 0


## The charge being recharged, its share done (0 with all ready).
func dash_recharge_share() -> float:
	return 0.0


## The casing module's charges: each absorbs one hit whole.
func get_casing() -> int:
	return 0


func set_casing(_charges: int) -> void:
	pass


## A flight of `distance` metres in `duration` seconds along `direction`, of the kind `flight`.
func launch(_direction: Vector3, _distance: float, _duration: float, _flight: Flight = Flight.PLAIN) -> void:
	pass


func is_launching() -> bool:
	return false


## Calm (the shelter, §8к.7): no fight - his weapons start nothing.
func is_calm() -> bool:
	return false


## Calm on or off (RunDirector by its state: the shelter, the hall); a body with no fight of its own ignores it.
func set_calm(_on: bool) -> void:
	pass


## A short push of `distance` metres in `duration` seconds along `direction`.
func lunge(_direction: Vector3, _distance: float, _duration: float) -> void:
	pass


## «Броня»: his armour now and its most.
func armor() -> float:
	return 0.0


func max_armor() -> float:
	return 0.0


## His armour full again.
func refill_armor() -> void:
	pass


## Seconds since the last dash, or a flight that counts as one, ended (INF before the first).
func time_since_dash_end() -> float:
	return INF


## Seated in a chair at `seat`, facing `facing`.
func sit(_seat: Vector3, _facing: Vector3 = Vector3.BACK) -> void:
	pass


func is_seated() -> bool:
	return false


## The i-frames of a dash are on now, a flight's that counts as one too (Flight.AS_DASH).
func is_dash_invulnerable() -> bool:
	return false


## True while his input is obeyed.
func has_control() -> bool:
	return control_enabled


## The walk the player asks for now: flat, at most 1 long; zero while his input is not obeyed. Doors read it.
func get_move_input() -> Vector3:
	return Vector3.ZERO

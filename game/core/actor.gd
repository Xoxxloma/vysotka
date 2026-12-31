## A body in a fight (docs/engineering.md §3.3): what the room's hazards and a wave's spawner (WaveDirector) ask of
## the hero and of an enemy, typed. Enemy (enemies/enemy.gd) and Hero (core/hero.gd) extend it. The defaults are a
## body nobody throws, holds, routes or spawns - the hero's. Names nothing above the core.
class_name Actor
extends CharacterBody3D

const FLASH_PACE := preload("res://core/flash_pace.gd")

## A room machine's blow (the press, a tier-4 machine) lands on it now: what of it such a blow breaks listens
## (a brute's armour, §8в.13). The hazard emits it, before its hit.
@warning_ignore("unused_signal")
signal machine_blow

## Radius of the body capsule, m: an enemy's sizes its spawn mark and picks its route grid (its scene's); the
## hero's is Hero.BODY_RADIUS, the same.
@export var body_radius: float = 0.4
## Its name on the death screen as the killer's, in the log and the summary: one of its own (own_name), else its role's
## of the strings table (ENEMY_<ROLE>); "" for a role with none.
var display_name: String:
	get:
		return own_name if not own_name.is_empty() else Strings.word(Strings.key_of(&"ENEMY", role))
	set(value):
		own_name = value
## The name of a body that goes by another than its role's. Apart from display_name: a scene inherited with another
## script carries the exported values over, and a role's word read there would stay as the heir's own.
@export var own_name: String = ""

## Its role in the registry of roles (Roles: &"creep", &"brute", ...; &"" the hero's): the loot, the run's log and the
## waves read it. An enemy sets it in _init(). Not stored with a scene: a scene that swaps its base's script (the
## chief over the Nomenklatura man) would carry the base's role over its own.
var role: StringName = &""
## Its traits (Traits: a boss's body, metal, ...): set by its own script or its role's row; has_trait() reads them.
var traits: Array[StringName] = []
var health: Health
var hurtbox: Hurtbox
## How often it may light up (§8г.15): the one count its model and whatever guards it ask.
var flash_pace := FLASH_PACE.new()
## An elite (§7, Enemy.make_elite): its look's spot redder and wider (CharacterVisual); the hero never is.
var is_elite: bool = false
## §8ц.3: the module the house guards it against (HouseGuard.put, enemies/house_guard.gd); &"" with none.
var house_guard: StringName = &""
## «Неваляшка» (§8яс.11, player/tumbler.gd): no push moves it and no blow but the heavy ones (Strike.BREAK_TAGS)
## breaks its windup off; who set it takes it back.
var unpushable: bool = false
## The scene the waves made it of (WaveDirector): the waves know their own by it; null - not of the waves.
var wave_scene: PackedScene = null
## A copier's copy (§8ях.7, Copier): the share of its original's health and blows; 0 - no copy.
var copy_share: float = 0.0
## A warm-up's build (EnemyWarmup, the bestiary's figure): built, stopped, never fighting - no bar, nothing over it.
var warmup: bool = false
## Something of the hero's eats at it: a wound, a fire (drum/wounds.gd lays it and takes it back).
var wounded: bool = false:
	set(value):
		if value:
			note_weakened()
		wounded = value
## Of `wounded`: a wound that bleeds, a fire is none (drum/wounds.gd keeps it): what its health bar marks.
var bleeding: bool = false
## The number of its stretch of being weakened (is_weakened): one more each time it is weakened anew (Crit's «Уклон»
## counts its sure blows by it).
var weak_stretch: int = 0
## Its place in the order the bodies came into the fight: an enemy sets it entering the tree, one past the highest of
## the enemies there (1 the first); 0 none (the hero, an ally). What spreads bodies of a kind (a creep's place round
## the hero, the frame of its wall check, its clip's phase) reads it, no part of the run's chance: the same fight
## gives the same numbers whatever else the process made (an object's instance id does not).
var appearance: int = 0


## True when `node` (a hit's source, perhaps freed) is a body the house guards against `module` (§8ц.3).
static func guarded_against(node: Variant, module: StringName) -> bool:
	return module != &"" and is_instance_valid(node) and node is Actor and (node as Actor).house_guard == module


## True when it has trait `id` (Traits, docs/engineering.md §14 П10): what a system asks of a body instead of a
## list of roles or classes.
func has_trait(id: StringName) -> bool:
	return traits.has(id)


## False while it is no part of the fight yet or any more (an enemy under its spawn mark, dying).
func is_active() -> bool:
	return true


## For `seconds` it does not act: an enemy neither moves nor attacks, the hero has no control.
func stun(_seconds: float) -> void:
	pass


## True while a stun holds it (stun()).
func is_stunned() -> bool:
	return false


## A flat velocity impulse in m/s.
func apply_knockback(_impulse: Vector3) -> void:
	pass


## Heavy (rules §2.17): «Чапаев» does not knock it down, a room's hazard (a hatch, a panel, a pipe) does not
## take it.
func stops_thrown() -> bool:
	return false


## Its flight (a throw of the hero's) ends here, without a landing: a hazard took it.
func end_flight() -> void:
	pass


## True while a strong push of the hero's carries it (rules §8яа.8а).
func is_knocked() -> bool:
	return false


## The push carrying it now, m/s, flat: what it rams others with, so none of a pull that strikes nobody.
## `with_pulls`: such a pull too - for one who asks whether it is carried, not what it hits with.
func knockback_velocity(_with_pulls: bool = false) -> Vector3:
	return Vector3.ZERO


## The push stops here.
func clear_knockback() -> void:
	pass


## Its route looked for again now (the room's floor changed under it).
func repath_now() -> void:
	pass


## Slowed: its walk, windup and blow at `scale` of their pace for `seconds` (Enemy.slow; «Неваляшка», §8яс.11).
func slow(_seconds: float, _scale: float) -> void:
	pass


## True while a slow holds it (slow()).
func is_slowed() -> bool:
	return false


## Weakened (rules §8яяг.17): stunned, slowed, burning or wounded.
func is_weakened() -> bool:
	return is_stunned() or is_slowed() or wounded


## A stun, a slow or a wound is about to be laid on it: a new stretch when it was not weakened.
func note_weakened() -> void:
	if not is_weakened():
		weak_stretch += 1


## Frozen by its healer's popped aura (§8як.18, Enemy.freeze): its look holds its pose.
func is_frozen() -> bool:
	return false


## Its look took `model` (CharacterVisual): what the body puts on it - an enemy's red line and its silhouette
## through a column (§8як.11, §8як.13).
func dress_model(_model: Node3D) -> void:
	pass


## It died and its look leaves `model` as a corpse: what dress_model put on comes off (no danger any more).
func undress_model(_model: Node3D) -> void:
	pass


## A boss's: where the trophy of its fall lies (the world), asked as it falls (BossRoom.felled); `_spot_of` gives the
## free floor nearest a point.
func trophy_spot(spot_of: Callable) -> Vector3:
	return _trophy_spot(spot_of)


## A boss's own answer to trophy_spot(): where it stands, unless it knows better.
func _trophy_spot(_spot_of: Callable) -> Vector3:
	return Flat.of(global_position)


## The attack its state now begins - the second word of the run log's "<role>_<attack>" (its tried attacks,
## §8яж; the hit of it is named the same); "" when its state begins none. The log asks it as the state changes.
func attack_tried() -> String:
	return ""


## §8ям.6: in one of its own committed moves (a wind-up, a charge, a grab, a leap, a lit fuse, a beam, a stamp, a
## seal in flight) - «Капремонт»'s cracked section does not move it off, it stays and falls.
func in_swing() -> bool:
	return false


# --- a wave's spawner (WaveDirector) ------------------------------------------

## Who to fight and how to get there; the spawner calls it before add_child(). `_nav` is a RoomNav (rooms/, a
## layer above the core: untyped here, an override types it).
@warning_ignore("untyped_declaration")
func setup(_target: Node3D, _nav) -> void:
	pass


## It comes an elite (Enemy.make_elite); the spawner calls it before add_child().
func make_elite() -> void:
	pass


## After add_child(): `seconds` under its spawn mark, no actions and no damage taken.
func spawn_in(_seconds: float) -> void:
	pass


## Instead of spawn_in() (§8, A4): it comes in by the way `entry` (Arena.entry_points()) for `seconds`. A body with
## no walk-in of its own comes under its mark.
func enter_from(_entry: Dictionary, seconds: float) -> void:
	spawn_in(seconds)

## The registry of the enemy roles (docs/engineering.md §2.5): each role once - its name, scene, script, the tier
## whose force brings it, whether it may come elite. Rules: design.md §7, §8, §8т, §8ях, §8яэ.
class_name Roles
extends RefCounted

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
const SHOOTER := &"shooter"
## Rules §7, §8в.15: the tier's late specials.
const JUMPER := &"jumper"
const KAMIKAZE := &"kamikaze"
## Rules §8т: the workshops' roles - the fixer (control), the fused (a still threat), the shock-worker (haste);
## §8яв.1: tier 2's three of its own - the loader (the brute's place), the welder (the shooter's), the
## inspector (the healer's).
const FIXER := &"fixer"
const FUSED := &"fused"
const SHOCK := &"shock"
const LOADER := &"loader"
const WELDER := &"welder"
const INSPECTOR := &"inspector"
## §8ях: tier 3's - «Отдел», the typist, the Nomenklatura man, the copier, the courier, the shredder; the
## chief, the boss of his room (ChiefRoom).
const DEPARTMENT := &"department"
const TYPIST := &"typist"
const NOMENKLATURA := &"nomenklatura"
const COPIER := &"copier"
const COURIER := &"courier"
const SHREDDER := &"shredder"
const CHIEF := &"chief"
## Tier 4's (docs/levels/tier4.md): the corps de ballet, the violinist, the piano, the trumpeter, the
## ballerina, «Колокол»'s singer.
const CORPS := &"corps_ballet"
const VIOLIN := &"violinist"
const PIANO := &"piano"
const TRUMPET := &"trumpeter"
const BALLERINA := &"ballerina"
const BELL := &"bell_singer"

## The kinds of a role in TABLE: plain; may come elite; a room's boss (RoleDef.boss).
const KIND_PLAIN := 0
const KIND_ELITE := 1
const KIND_BOSS := 2
## role -> [its scene, its script, its tier, its kind]. The scenes by path, loaded as the run warms them
## (RunDirector.setup): a preload would close a load cycle (creep.tscn -> enemy.gd -> ... -> the run).
const TABLE: Dictionary[StringName, Array] = {
	CREEP: ["res://enemies/creep.tscn", "res://enemies/creep.gd", 1, KIND_ELITE],
	BRUTE: ["res://enemies/brute.tscn", "res://enemies/brute.gd", 1, KIND_ELITE],
	SUPPORT: ["res://enemies/support.tscn", "res://enemies/support.gd", 1, KIND_ELITE],
	SHOOTER: ["res://enemies/shooter.tscn", "res://enemies/shooter.gd", 1, KIND_ELITE],
	JUMPER: ["res://enemies/jumper.tscn", "res://enemies/jumper.gd", 1, KIND_PLAIN],
	KAMIKAZE: ["res://enemies/kamikaze.tscn", "res://enemies/kamikaze.gd", 1, KIND_PLAIN],
	FIXER: ["res://enemies/fixer.tscn", "res://enemies/fixer.gd", 2, KIND_ELITE],
	FUSED: ["res://enemies/fused.tscn", "res://enemies/fused.gd", 2, KIND_PLAIN],
	SHOCK: ["res://enemies/shock.tscn", "res://enemies/shock.gd", 2, KIND_ELITE],
	LOADER: ["res://enemies/loader.tscn", "res://enemies/loader.gd", 2, KIND_ELITE],
	WELDER: ["res://enemies/welder.tscn", "res://enemies/welder.gd", 2, KIND_ELITE],
	INSPECTOR: ["res://enemies/inspector.tscn", "res://enemies/inspector.gd", 2, KIND_PLAIN],
	DEPARTMENT: ["res://enemies/department.tscn", "res://enemies/department.gd", 3, KIND_PLAIN],
	NOMENKLATURA: ["res://enemies/nomenklatura.tscn", "res://enemies/nomenklatura.gd", 3, KIND_ELITE],
	CHIEF: ["res://enemies/chief.tscn", "res://enemies/chief.gd", 3, KIND_BOSS],
	TYPIST: ["res://enemies/typist.tscn", "res://enemies/typist.gd", 3, KIND_ELITE],
	COPIER: ["res://enemies/copier.tscn", "res://enemies/copier.gd", 3, KIND_PLAIN],
	COURIER: ["res://enemies/courier.tscn", "res://enemies/courier.gd", 3, KIND_PLAIN],
	SHREDDER: ["res://enemies/shredder.tscn", "res://enemies/shredder.gd", 3, KIND_ELITE],
	CORPS: ["res://enemies/corps_ballet.tscn", "res://enemies/corps_ballet.gd", 4, KIND_PLAIN],
	BALLERINA: ["res://enemies/ballerina.tscn", "res://enemies/ballerina.gd", 4, KIND_PLAIN],
	BELL: ["res://enemies/bell_singer.tscn", "res://enemies/bell_singer.gd", 4, KIND_PLAIN],
	VIOLIN: ["res://enemies/violinist.tscn", "res://enemies/violinist.gd", 4, KIND_ELITE],
	TRUMPET: ["res://enemies/trumpeter.tscn", "res://enemies/trumpeter.gd", 4, KIND_ELITE],
	PIANO: ["res://enemies/piano.tscn", "res://enemies/piano.gd", 4, KIND_ELITE],
}
## Rules §7а: the Trio's scene, the tier boss's role (&"boss") - not in TABLE: no force gives her out, her room
## asks for her (the director's bosses part), the run's start preloads her (PropPreload).
const BOSS_SCENE := "res://enemies/boss.tscn"

## TABLE as RoleDefs, made on the first ask.
static var _built: Dictionary[StringName, RoleDef] = {}


## Role `role`'s entry; null for a name the registry has not got.
static func of(role: StringName) -> RoleDef:
	return _defs().get(role, null)


## Every role, in TABLE's order.
static func all() -> Array[RoleDef]:
	var out: Array[RoleDef] = []
	out.assign(_defs().values())
	return out


## The scene of role `role` by path; "" for one the registry has not got.
static func scene_of(role: StringName) -> String:
	var def := of(role)
	return def.scene if def != null else ""


## The roles tier `tier`'s force gives out (its room's boss with `bosses`), in TABLE's order.
static func of_tier(tier: int, bosses: bool = false) -> Array[StringName]:
	var out: Array[StringName] = []
	for def: RoleDef in _defs().values():
		if def.tier == tier and (bosses or not def.boss):
			out.append(def.id)
	return out


## The roles of tier `tier` that may come elite.
static func elites(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for def: RoleDef in _defs().values():
		if def.tier == tier and def.elite:
			out.append(def.id)
	return out


## True when role `role` is one of tier `tier`'s that may come elite.
static func may_be_elite(role: StringName, tier: int) -> bool:
	var def := of(role)
	return def != null and def.tier == tier and def.elite


static func _defs() -> Dictionary[StringName, RoleDef]:
	if _built.is_empty():
		for role: StringName in TABLE:
			var row: Array = TABLE[role]
			var scene: String = row[0]
			var script_path: String = row[1]
			var tier: int = row[2]
			var kind: int = row[3]
			_built[role] = RoleDef.new(role, scene, script_path, tier, kind == KIND_ELITE, kind == KIND_BOSS)
	return _built

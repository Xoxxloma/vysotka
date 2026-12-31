## The registry of the enemy roles (docs/engineering.md §2.5, §14 П4): each role once, one row - its scene, script, the
## tier whose force brings it, whether it may come elite, its place in the line, its card, its sounds, its draw
## (RoleDef); a role joins at run time by give(). Rules: design.md §7, §8, §8т, §8ях, §8яэ.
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
## The practice mannequin of the class (rules §8яяв): of no tier - no force gives it out, its lesson brings it.
const MANNEQUIN := &"mannequin"

## The kinds of a role in TABLE: plain; may come elite; a room's boss (RoleDef.boss).
const KIND_PLAIN := RoleDef.KIND_PLAIN
const KIND_ELITE := RoleDef.KIND_ELITE
const KIND_BOSS := RoleDef.KIND_BOSS
const MASS := RoleDef.MASS
const LINE := RoleDef.LINE
const HEAVY := RoleDef.HEAVY
const HEALER := RoleDef.HEALER
const RUNNER := RoleDef.RUNNER
const BLAST := RoleDef.BLAST
## role -> [its scene, its script, its tier, its kind, {its own: RoleDef.OWN_KEYS}]. The scenes by path, loaded as
## the run warms them (RunDirector.setup): a preload would close a load cycle (creep.tscn -> enemy.gd -> ... -> the
## run). A tier's specials (their "mix") stand in the order its draw takes them (TierComposer).
const TABLE: Dictionary[StringName, Array] = {
	CREEP: ["res://enemies/creep.tscn", "res://enemies/creep.gd", 1, KIND_ELITE, {"slot": MASS, "card": "CREEP", "death": &"creep_death"}],
	BRUTE: ["res://enemies/brute.tscn", "res://enemies/brute.gd", 1, KIND_ELITE, {"slot": HEAVY, "card": "BRUTE", "death": &"brute_death"}],
	SUPPORT: ["res://enemies/support.tscn", "res://enemies/support.gd", 1, KIND_ELITE, {"slot": HEALER, "card": "HEALER", "death": &"support_death"}],
	SHOOTER: ["res://enemies/shooter.tscn", "res://enemies/shooter.gd", 1, KIND_ELITE, {"slot": LINE, "card": "SHOOTER", "death": &"shooter_death"}],
	JUMPER: ["res://enemies/jumper.tscn", "res://enemies/jumper.gd", 1, KIND_PLAIN, {"slot": RUNNER, "card": "JUMPER", "death": &"jumper_death"}],
	KAMIKAZE: ["res://enemies/kamikaze.tscn", "res://enemies/kamikaze.gd", 1, KIND_PLAIN, {"slot": BLAST, "card": "KAMIKAZE"}],
	FIXER: ["res://enemies/fixer.tscn", "res://enemies/fixer.gd", 2, KIND_ELITE, {"slot": BLAST, "card": "FIXER", "death": &"fixer_death"}],
	FUSED: ["res://enemies/fused.tscn", "res://enemies/fused.gd", 2, KIND_PLAIN, {"slot": BLAST, "card": "FUSED", "death": &"fused_death"}],
	SHOCK: ["res://enemies/shock.tscn", "res://enemies/shock.gd", 2, KIND_ELITE, {"slot": MASS, "card": "SHOCK", "death": &"creep_death"}],
	LOADER: ["res://enemies/loader.tscn", "res://enemies/loader.gd", 2, KIND_ELITE, {"slot": HEAVY, "card": "LOADER", "death": &"loader_death"}],
	WELDER: ["res://enemies/welder.tscn", "res://enemies/welder.gd", 2, KIND_ELITE, {"slot": LINE, "card": "WELDER", "death": &"welder_death"}],
	INSPECTOR: ["res://enemies/inspector.tscn", "res://enemies/inspector.gd", 2, KIND_PLAIN, {"slot": HEALER, "card": "INSPECTOR", "death": &"inspector_death"}],
	DEPARTMENT: ["res://enemies/department.tscn", "res://enemies/department.gd", 3, KIND_PLAIN, {"slot": MASS, "death": &"department_death"}],
	NOMENKLATURA: ["res://enemies/nomenklatura.tscn", "res://enemies/nomenklatura.gd", 3, KIND_ELITE, {"slot": HEAVY, "mix": &"t3/mix_nomen", "most": &"t3/nomen_max", "from": 2, "death": &"nomenklatura_death"}],
	CHIEF: ["res://enemies/chief.tscn", "res://enemies/chief.gd", 3, KIND_BOSS],
	TYPIST: ["res://enemies/typist.tscn", "res://enemies/typist.gd", 3, KIND_ELITE, {"slot": LINE, "death": &"typist_death"}],
	SHREDDER: ["res://enemies/shredder.tscn", "res://enemies/shredder.gd", 3, KIND_ELITE, {"slot": BLAST, "mix": &"t3/mix_shredder", "most": &"t3/shredder_max", "death": &"shredder_death"}],
	COURIER: ["res://enemies/courier.tscn", "res://enemies/courier.gd", 3, KIND_PLAIN, {"slot": RUNNER, "mix": &"t3/mix_courier", "most": &"t3/courier_max", "death": &"courier_death"}],
	COPIER: ["res://enemies/copier.tscn", "res://enemies/copier.gd", 3, KIND_PLAIN, {"slot": HEALER, "mix": &"t3/mix_copier", "most": &"t3/copier_max", "from": 2, "death": &"copier_death"}],
	CORPS: ["res://enemies/corps_ballet.tscn", "res://enemies/corps_ballet.gd", 4, KIND_PLAIN, {"slot": MASS, "death": &"corps_death"}],
	VIOLIN: ["res://enemies/violinist.tscn", "res://enemies/violinist.gd", 4, KIND_ELITE, {"slot": LINE, "death": &"violin_death"}],
	PIANO: ["res://enemies/piano.tscn", "res://enemies/piano.gd", 4, KIND_ELITE, {"slot": HEAVY, "mix": &"t4/mix_piano", "most": &"t4/piano_max", "from": 2, "death": &"piano_death"}],
	TRUMPET: ["res://enemies/trumpeter.tscn", "res://enemies/trumpeter.gd", 4, KIND_ELITE, {"slot": BLAST, "mix": &"t4/mix_trumpet", "most": &"t4/trumpet_max", "death": &"trumpet_death"}],
	BALLERINA: ["res://enemies/ballerina.tscn", "res://enemies/ballerina.gd", 4, KIND_PLAIN, {"slot": RUNNER, "mix": &"t4/mix_ballerina", "most": &"t4/ballerina_max", "death": &"ballerina_death"}],
	BELL: ["res://enemies/bell_singer.tscn", "res://enemies/bell_singer.gd", 4, KIND_PLAIN, {"death": &"bell_death"}],
	MANNEQUIN: ["res://enemies/mannequin.tscn", "res://enemies/mannequin.gd", 0, KIND_PLAIN, {"traits": [Traits.HARMLESS]}],
}
## Rules §7а: the Trio's scene, the tier boss's role (&"boss") - not in TABLE: no force gives her out, her room
## asks for her (the director's bosses part), the run's start preloads her (PropPreload).
const BOSS_SCENE := "res://enemies/boss.tscn"

## TABLE as RoleDefs, made on the first ask, then the roles given at run time (give) after them.
static var _built: Dictionary[StringName, RoleDef] = {}
## The roles give() added (a test's own), taken out by take().
static var _given_registered: Array[StringName] = []
## The roles' scenes loaded (packed_scene_of), each once a process.
static var _scenes: Dictionary[StringName, PackedScene] = {}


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


## The scene of role `role`, loaded once a process - the warm-up of the roles, a role given at run time too; null
## for one the registry has not got.
static func packed_scene_of(role: StringName) -> PackedScene:
	if not _scenes.has(role):
		var path := scene_of(role)
		if path == "":
			return null
		_scenes[role] = load(path) as PackedScene
	return _scenes[role]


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


## Role `def` joins the registry for this run of the game, after TABLE's (its tier's force gives it out, the run
## warms its scene); take() takes it out. A role the registry has got already is refused.
static func give(def: RoleDef) -> void:
	if def == null or _defs().has(def.id):
		push_error("Roles.give: %s" % [def.id if def != null else &"null"])
		return
	_built[def.id] = def
	_given_registered.append(def.id)
	# Its script's knobs are the game's from now on (F1, the tiers' scale, the defaults its tier's draw reads).
	Knob.give(load(def.script_path) as Script)


## Takes out a role give() added; TABLE's stay.
static func take(role: StringName) -> void:
	if _given_registered.has(role):
		Knob.take(load(_built[role].script_path) as Script)
		_given_registered.erase(role)
		_built.erase(role)


## Body `body` takes its role's row's traits beside its own (RoleDef.traits; Actor.traits, docs/engineering.md §14 П10).
static func give_traits(body: Actor) -> void:
	var def := of(body.role)
	if def == null:
		return
	for each: StringName in def.traits:
		if not body.traits.has(each):
			body.traits.append(each)


## The role of tier `tier` that takes the place of `role` (a tier below's: its slot's on `tier`, the first of TABLE's
## order); `role` itself where it is of `tier` or above, has no slot, or `tier` has nobody in its place.
static func in_place_of(role: StringName, tier: int) -> StringName:
	var def := of(role)
	if def == null or def.tier >= tier or def.slot == RoleDef.NONE:
		return role
	for other: RoleDef in _defs().values():
		if other.tier == tier and other.slot == def.slot and not other.boss:
			return other.id
	return role


static func _defs() -> Dictionary[StringName, RoleDef]:
	if _built.is_empty():
		for role: StringName in TABLE:
			_built[role] = RoleDef.from_row(role, TABLE[role])
	return _built

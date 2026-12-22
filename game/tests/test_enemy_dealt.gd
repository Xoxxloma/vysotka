## Rules §7 (an elite's blows ×elite/damage_scale), §8яу.39 («Злые»: the enemies' damage
## ×ladder/angry), §8ях.7 (a copy's blows ×its share): an enemy's blows are named (Enemy.deals),
## never told by a knob's name (docs/engineering.md §5.5). Every key of an enemy's tables (its
## scripts' and the helpers' they preload) that says "damage" is a blow it deals or one of
## NOT_DEALT; a blow is scaled by the elite and the copy, nothing else is.
extends TestCase

const ENEMIES_DIR := "res://enemies/"
const ENEMY_SCRIPT := preload("res://enemies/enemy.gd")
## The keys that say "damage" and are no blow of the enemy's: what each is.
const NOT_DEALT: Dictionary[StringName, String] = {
	&"elite/damage_scale": "the elite's factor itself",
	&"boss/glitch_damage": "the factor of the damage the boss takes in her glitch (§7а)",
	&"host/copy_damage": "what a copy's death takes off the Host's own rating (§8яе.2)",
}
## A base's blow its heirs strike as a plain one's (neither the elite's nor a copy's) or never: the
## key, the bases whose heirs. The loader's body brushing the hero beside its forks (rules §7,
## §8яв.1); the piano has no charge.
const NOT_DEALT_BY_HEIRS: Dictionary[StringName, Array] = {
	&"brute/charge_damage": [preload("res://enemies/loader.gd"), preload("res://enemies/piano.gd")],
}
const SHARE := 0.5


## Every enemy scene's damage keys: each a blow (deals) or NOT_DEALT, never both; the Brigade is no
## Enemy - its blows are scaled where they strike (Enemy.damage_scale_of(null)).
func test_every_damage_key_is_a_blow_or_named_not() -> bool:
	var seen := 0
	for file in _scenes():
		var node := (load(ENEMIES_DIR + file) as PackedScene).instantiate()
		var enemy := node as Enemy
		if enemy != null:
			for key in _keys(node.get_script() as Script):
				if String(key).contains("damage"):
					seen += 1
					check(enemy.deals(key) != _not_dealt(enemy, key), "%s %s: a blow it deals or NOT_DEALT, one of them" % [file, key])
		node.free()
	check(seen > 50, "the enemies' damage keys were read (%d)" % seen)
	for key: StringName in Enemy.BASE_TUNING:
		if String(key).contains("damage"):
			check(Enemy.COPY_SCALED.has(key) != NOT_DEALT.has(key), "(enemy) %s: a copy's share or NOT_DEALT, one of them" % key)
	return true


## §7, §8ях.7: a blow of an elite ×elite/damage_scale (an enemy never elite as ever), of a copy
## ×its share; the keys NOT_DEALT by neither; COPY_SCALED by the copy's share alone.
func test_the_blows_scale_by_the_elite_and_the_copy() -> bool:
	var elite_scale := Tuning.f(&"elite/damage_scale", Enemy.BASE_TUNING[&"elite/damage_scale"])
	for file in _scenes():
		var plain := _enemy(file)
		if plain == null:
			continue
		var elite := _enemy(file)
		elite.make_elite()
		var copy := _enemy(file)
		copy.set_meta(Enemy.COPY_META, SHARE)
		for key in _keys(plain.get_script() as Script):
			if plain.deals(key):
				var base := plain.tune(key)
				check_near(elite.tune(key), base * (elite_scale if elite.is_elite else 1.0), "§7 %s %s: an elite's blow" % [file, key])
				check_near(copy.tune(key), base * SHARE, "§8ях.7 %s %s: a copy's blow" % [file, key])
			elif _not_dealt(plain, key):
				var base := plain.tune(key)
				check_near(elite.tune(key), base, "%s %s: no blow, the elite's as ever" % [file, key])
				check_near(copy.tune(key), base, "%s %s: no blow, the copy's as ever" % [file, key])
		for key in Enemy.COPY_SCALED:
			check_near(elite.tune(key), plain.tune(key), "%s %s: not the elite's" % [file, key])
			check_near(copy.tune(key), plain.tune(key) * SHARE, "§8ях.7 %s %s: the copy's share" % [file, key])
		plain.free()
		elite.free()
		copy.free()
	return true


static func _not_dealt(enemy: Enemy, key: StringName) -> bool:
	if NOT_DEALT.has(key):
		return true
	for base: Script in NOT_DEALT_BY_HEIRS.get(key, []):
		if is_instance_of(enemy, base):
			return true
	return false


func _enemy(file: String) -> Enemy:
	var node := (load(ENEMIES_DIR + file) as PackedScene).instantiate()
	if node is Enemy:
		return node as Enemy
	node.free()
	return null


static func _scenes() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(ENEMIES_DIR):
		if file.get_extension() == "tscn":
			out.append(file)
	out.sort()
	return out


## The keys of the *TUNING* tables of `top` and its bases up to Enemy, and of the scripts `top`
## keeps as constants but other enemies' (the helpers whose tables it merges: the boss's moves,
## the brute's leap).
static func _keys(top: Script) -> Array[StringName]:
	var out: Array[StringName] = []
	var constants := top.get_script_constant_map()
	for name: String in constants:
		var value: Variant = constants[name]
		if value is Script and not _is_enemy(value as Script):
			_tables_into(value as Script, out)
	var at := top
	while at != null and at != ENEMY_SCRIPT:
		_tables_into(at, out)
		at = at.get_base_script()
	return out


## True for Enemy's script or a role's: another enemy's tables are not this one's.
static func _is_enemy(script: Script) -> bool:
	var at := script
	while at != null:
		if at == ENEMY_SCRIPT:
			return true
		at = at.get_base_script()
	return false


static func _tables_into(script: Script, out: Array[StringName]) -> void:
	var constants := script.get_script_constant_map()
	for name: String in constants:
		if not name.contains("TUNING") or constants[name] is not Dictionary:
			continue
		for key: Variant in constants[name]:
			var key_name := StringName(str(key))
			if not out.has(key_name):
				out.append(key_name)

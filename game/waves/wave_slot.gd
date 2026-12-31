## One enemy's slot in a wave (docs/engineering.md §3.5): its role and whether it is an elite. A wave's rows are
## dictionaries the waves read ("role", "elite" and the keys they add, e.g. "way"); a slot stands for one row
## and writes its role back, a slot made anew brings a new row.
class_name WaveSlot
extends RefCounted

var role: StringName
var elite: bool
## The row it stands for; {} for a slot made anew (into_rows makes its row).
var row: Dictionary


func _init(p_role: StringName = &"", p_elite: bool = false, p_row: Dictionary = {}) -> void:
	role = p_role
	elite = p_elite
	row = p_row


## The slots of `rows` (waves of row dictionaries), wave by wave.
static func of_rows(rows: Array) -> Array[Array]:
	var out: Array[Array] = []
	for wave: Array in rows:
		var slots: Array[WaveSlot] = []
		for enemy: Dictionary in wave:
			var role_now: StringName = enemy.get("role", &"")
			var elite_now: bool = enemy.get("elite", false)
			slots.append(WaveSlot.new(role_now, elite_now, enemy))
		out.append(slots)
	return out


## `waves` back into `rows` in place: each wave's rows in its slots' order, each row with its slot's role; a slot
## made anew as a new row {"role", "elite"}.
static func into_rows(waves: Array[Array], rows: Array) -> void:
	for index in rows.size():
		var wave: Array = rows[index]
		wave.clear()
		for slot: WaveSlot in waves[index]:
			wave.append(slot.to_row())


## Its row with its role (and its elite where that changed); a new row for a slot made anew.
func to_row() -> Dictionary:
	if row.is_empty():
		return {"role": role, "elite": elite}
	_write(row)
	return row


## What its row would read now, the row untouched (two slots alike read the same).
func as_row() -> Dictionary:
	if row.is_empty():
		return {"role": role, "elite": elite}
	var out := row.duplicate()
	_write(out)
	return out


func _write(into: Dictionary) -> void:
	into["role"] = role
	var was: bool = into.get("elite", false)
	if elite != was:
		into["elite"] = elite

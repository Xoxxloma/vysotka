## The table of implants. Adding an implant is adding a row to ROWS:
## no code changes unless it needs a Tuning key nobody reads yet.
## Design and numbers: docs/features/implants/design.md.
class_name ImplantDb
extends RefCounted

const ADD := Tuning.Op.ADD
const MUL := Tuning.Op.MUL
const SET := Tuning.Op.SET

## id, tag, title, text, then modifiers as [key, op, value].
const ROWS: Array[Dictionary] = [
	{
		"id": &"return_feed", "tag": &"gun", "title": "Обратная подача",
		"text": "Убийство выстрелом возвращает 1 патрон.",
		"mods": [[&"gun/ammo_per_gun_kill", ADD, 1.0]],
	},
	{
		"id": &"extended_mag", "tag": &"gun", "title": "Расширенный магазин",
		"text": "+3 патрона в магазине.",
		"mods": [[&"gun/ammo_max", ADD, 3.0]],
	},
	{
		"id": &"piercer", "tag": &"gun", "title": "Пробойник",
		"text": "Выстрел пробивает одного врага насквозь.",
		"mods": [[&"gun/pierce", ADD, 1.0]],
	},
	{
		"id": &"heavy_caliber", "tag": &"gun", "title": "Тяжёлый калибр",
		"text": "Выстрел: +2 урона и сильное отбрасывание, но вдвое реже.",
		"mods": [[&"gun/damage", ADD, 2.0], [&"gun/knockback", MUL, 4.0], [&"gun/cooldown", MUL, 2.0]],
	},
	{
		"id": &"last_round", "tag": &"gun", "title": "Последний патрон",
		"text": "Последний патрон в магазине бьёт втрое сильнее.",
		"mods": [[&"gun/last_round_mult", SET, 3.0]],
	},
	{
		"id": &"emergency_feed", "tag": &"melee", "title": "Аварийная подача",
		"text": "Пока магазин пуст, удар возвращает вдвое больше патронов.",
		"mods": [[&"gun/empty_refill_mult", SET, 2.0]],
	},
	{
		"id": &"long_arm", "tag": &"melee", "title": "Длинная рука",
		"text": "Удар достаёт на 35 % дальше, дуга шире на 40°.",
		"mods": [[&"melee/range", MUL, 1.35], [&"melee/arc_deg", ADD, 40.0]],
	},
	{
		"id": &"overclock", "tag": &"melee", "title": "Разгон",
		"text": "Удары на 30 % чаще.",
		"mods": [[&"melee/cooldown", MUL, 0.7]],
	},
	{
		"id": &"wide_swing", "tag": &"melee", "title": "Широкий взмах",
		"text": "Взмах, задевший двух и более врагов, даёт ещё 1 патрон.",
		"mods": [[&"melee/multi_hit_bonus", ADD, 1.0]],
	},
	{
		"id": &"collector", "tag": &"melee", "title": "Сборщик",
		"text": "Каждое третье убийство ударом лечит 1 hp.",
		"mods": [[&"melee/kills_per_heal", SET, 3.0]],
	},
	{
		"id": &"blade_dash", "tag": &"dash", "title": "Клинок-рывок",
		"text": "Рывок проходит сквозь врагов и режет их на 2 урона. Считается ударом: возвращает патроны.",
		"mods": [[&"dash/damage", SET, 2.0]],
	},
	{
		"id": &"second_wind", "tag": &"dash", "title": "Второе дыхание",
		"text": "Второй заряд рывка.",
		"mods": [[&"player/dash_charges", ADD, 1.0]],
	},
	{
		"id": &"afterburner", "tag": &"dash", "title": "Форсаж",
		"text": "Бег на 15 % быстрее, рывок на 25 % длиннее.",
		"mods": [[&"player/speed", MUL, 1.15], [&"player/dash_duration", MUL, 1.25]],
	},
	{
		"id": &"subdermal", "tag": &"body", "title": "Подкожная броня",
		"text": "+2 к здоровью, сразу лечит на 2.",
		"mods": [[&"player/max_hp", ADD, 2.0]],
	},
	{
		"id": &"grounding", "tag": &"body", "title": "Заземление",
		"text": "Получив урон, отбрасываешь всех рядом. Неуязвимость после урона вдвое дольше.",
		"mods": [[&"player/hurt_shockwave", SET, 1.0], [&"player/hurt_invuln", MUL, 2.0]],
	},
]


static func all() -> Array[ImplantDef]:
	var out: Array[ImplantDef] = []
	for row in ROWS:
		out.append(_from_row(row))
	return out


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in ROWS:
		out.append(row["id"])
	return out


## Null when there is no implant with this id.
static func find(id: StringName) -> ImplantDef:
	for row in ROWS:
		if row["id"] == id:
			return _from_row(row)
	return null


static func _from_row(row: Dictionary) -> ImplantDef:
	var implant := ImplantDef.new()
	implant.id = row["id"]
	implant.tag = row["tag"]
	implant.title = row["title"]
	implant.text = row["text"]
	for entry: Array in row["mods"]:
		implant.modifiers.append({"key": entry[0], "op": entry[1], "value": entry[2]})
	return implant

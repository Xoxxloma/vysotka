## The table of drum modules. Adding a module is adding a row
## to ROWS or PRESET_ROWS (a ModuleDef: everything about it in that row, its effect's script by path - "effect",
## drum/effects/), a preset's numbers to PRESET_TUNING; or, at run time, give() it.
## Rules: docs/features/drum-brawl/design.md, sections 3.1, 4 and 8.10.
class_name ModuleDb
extends RefCounted

## No module: an empty chamber, nothing dropped.
const NONE := &""

const IMPACT := &"impact"
const ELEMENTAL := &"elemental"
const BODY := &"body"
const MAD := &"mad"
const RARE := &"rare"

## The category of the passive augments (rules §8б.11): not one of the
## module categories of the loot (CATEGORIES).
const PASSIVE := ModuleDef.PASSIVE
## Rules §8щ: the bosses' trophies - a category of their own (their frame a gear in cold white, §8щ.4: old
## power, torn out of the house).
const TROPHY := ModuleDef.TROPHY
## Cold white, a little blue: the trophies' rim on the circle and their gear.
const TROPHY_COLOR := Color(0.82, 0.9, 1.0)
## The styles' step (§8яс.11: step 2's rows) and the teacher's perks' styles - the cards' model under the drum.
const MARKS := preload("res://run/card_marks.gd")

const CATEGORIES: Array[StringName] = [IMPACT, ELEMENTAL, BODY, MAD, RARE]
const CATEGORY_TITLES: Dictionary[StringName, String] = {
	IMPACT: "ударный",
	ELEMENTAL: "стихийный",
	BODY: "телесный",
	MAD: "безумный",
	RARE: "редкий",
	PASSIVE: "пассивная",
	TROPHY: "трофей",
}

## The colour of a category: the rim and the letters of its chamber on the widget (the chamber itself is the
## hero's teal), the block of a module on the floor, its name on the install screen. Neutral colours only (art
## bible, section 2): no red or teal, and no gold, which is the allies'.
const CATEGORY_COLORS: Dictionary[StringName, Color] = {
	IMPACT: Palette.ORANGE,
	ELEMENTAL: Palette.YELLOW,
	BODY: Palette.GREEN,
	MAD: Palette.WHITE,
	RARE: Palette.GREY,
	PASSIVE: Palette.GREY,
	TROPHY: TROPHY_COLOR,
}

## Names: the catalog (docs/catalog.md, rules §8б.23) for the seven modules it
## has; the rest (ram, uppercut, stim, rage, rewind) only in the old drum. Each row a ModuleDef (from_row: its keys
## checked) - its style (§8яс, the catalog's «Стили»), its sound (§8яб.8), its aim (§8ящ), its place among the active
## augments (§8б.8) and in the start's choice (§8л.10), its card's line (§8б.21) and its levels' knobs and numbers
## (§8б, drum/module_levels.gd, drum/module_lines.gd).
const ROWS: Array[Dictionary] = [
	{
		"id": &"wave", "title": "Импульс Гарина", "short": "Импульс", "category": IMPACT,
		"level_stun": true,
		"strong": false, "handmade": false, "effect": "res://drum/effects/wave.gd",
		"text": "Ранит и отбрасывает всех вокруг героя.",
		"style": &"heavy", "augment": 1, "starts_open": true, "line": "Волна вокруг героя отбрасывает толпу.",
		"levels": [&"module/wave/radius", &"module/wave/stun"],
		"numbers": ["Радиус %s м, урон %s.", [[&"module/wave/radius", ModuleDef.DECIMAL], [&"module/wave/damage", ModuleDef.DAMAGE]]],
		"extras": [[3, "Попадание оглушает на %s с.", [[&"module/wave/stun", ModuleDef.DECIMAL]]]],
	},
	{
		"id": &"ram", "title": "Таран", "category": IMPACT,
		"cast_sound": &"ram_cast",
		"strong": false, "handmade": true, "effect": "res://drum/effects/ram.gd",
		"text": "Рывок по прицелу, герой неуязвим в полёте; ранит и разбрасывает всех на пути.",
	},
	{
		"id": &"uppercut", "title": "Апперкот", "category": IMPACT,
		"cast_sound": &"uppercut_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/uppercut.gd",
		"text": "Подбрасывает врагов в дуге перед героем: они не действуют.",
	},
	{
		"id": &"chain", "title": "Разрядник", "category": ELEMENTAL,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_STOP, "guard_stun": true,
		"effect": "res://drum/effects/chain.gd",
		"text": "Бьёт ближайшего врага и перескакивает на следующего ближайшего.",
		"style": &"shooter", "sound": &"bolt_shot", "augment": 4, "line": "Молния прыгает с врага на врага и оглушает каждого.",
		"levels": [&"module/chain/targets"],
		"numbers": ["До %s врагов, урон %s каждому.", [[&"module/chain/targets", ModuleDef.WHOLE], [&"module/chain/damage", ModuleDef.DAMAGE]]],
	},
	{
		"id": &"arson", "title": "Керогаз", "category": ELEMENTAL,
		"strong": false, "handmade": true, "guard": ModuleDef.GUARD_STOP, "effect": "res://drum/effects/arson.gd",
		"text": "Огненная зона перед героем; героя не жжёт.",
		"style": &"heavy", "sound": &"canister_shot", "thrown": true, "augment": 5,
		"line": "Канистра в точку прицела: лужа огня, враги в ней догорают.",
		"levels": [&"module/arson/sec", &"mod/canister_radius"],
		"numbers": ["Лужа горит %s с, %s урона в секунду.", [[&"module/arson/sec", ModuleDef.DECIMAL], [&"module/arson/tick_damage", ModuleDef.PER_SECOND, &"module/arson/tick_sec"]]],
		"extras": [[3, "Лужа шире: %s м.", [[&"mod/canister_radius", ModuleDef.DECIMAL]]]],
	},
	{
		"id": &"stim", "title": "Стимулятор", "category": BODY,
		"cast_sound": &"stim_cast",
		"strong": false, "handmade": false, "effect": "res://drum/effects/stim.gd",
		"text": "Мгновенно лечит.",
	},
	{
		"id": &"casing", "title": "Панцирь", "category": BODY,
		"strong": false, "handmade": false, "effect": "res://drum/effects/casing.gd",
		"text": "Поглощает следующие удары целиком.",
		"sound": &"casing_shot", "augment": 6, "line": "Несколько следующих ударов по герою не проходят.",
		"levels": [&"module/casing/hits", &"module/casing/push"],
		"numbers": ["Ударов: %s.", [[&"module/casing/hits", ModuleDef.WHOLE]]],
		"extras": [[3, "Поглощённый удар отбрасывает ударившего на %s м/с.", [[&"module/casing/push", ModuleDef.WHOLE]]]],
	},
	{
		"id": &"heartburst", "title": "Синтез Корчатова", "short": "Синтез", "category": MAD,
		"strong": true, "handmade": true, "guard": ModuleDef.GUARD_HALF, "effect": "res://drum/effects/heartburst.gd",
		"text": "Огромный взрыв вокруг героя; добавляет психоз.",
		"style": &"psych", "thrown": true, "always_overclocked": true, "augment": 7, "starts_open": true,
		"line": "Ядро в точке прицела 1,5 с стягивает врагов и взрывается. Всегда перепрошит: +10 психоза за выстрел.",
		"levels": [&"mod/synth_radius"],
		"numbers": ["Взрыв %s м, урон %s.", [[&"mod/synth_radius", ModuleDef.DECIMAL], [&"mod/synth_damage", ModuleDef.DAMAGE]]],
	},
	{
		"id": &"rage", "title": "Ярость", "category": MAD,
		"cast_sound": &"rage_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/rage.gd",
		"text": "Удвоенный урон кулаков на несколько секунд; добавляет психоз.",
	},
	{
		"id": &"rewind", "title": "Перемотка", "category": RARE,
		"cast_sound": &"rewind_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/rewind.gd",
		"text": "Возвращает героя туда, где он был несколько секунд назад, со здоровьем того момента.",
	},
]

## Modules only the drum presets load (rules §3а): not in the pool of the old
## drum (ids(), the loot), but known to get_def() and has().
const PRESET_ROWS: Array[Dictionary] = [
	{
		"id": &"lunge", "title": "Стриж", "category": IMPACT,
		"level_stun": true,
		"strong": false, "handmade": false, "guard": ModuleDef.GUARD_HALF_STILL, "effect": "res://drum/effects/lunge.gd",
		"text": "Герой пролетает 9 м по прицелу, неуязвим; полоса за ним взрывается — 30 каждому, в конце взрыв 30 в 2,5 м.",
		"style": &"agile", "sound": &"lunge_shot", "directed": true, "augment": 2, "starts_open": true,
		"line": "Герой пролетает 9 м по прицелу. Полоса за ним и место посадки взрываются.",
		"levels": [&"module/lunge/stun"],
		"numbers": ["Полоса — %s урона, взрыв — %s в %s м.", [[&"module/lunge/lane_damage", ModuleDef.DAMAGE], [&"module/lunge/splash_damage", ModuleDef.DAMAGE], [&"module/lunge/splash_radius", ModuleDef.DECIMAL]]],
		"extras": [[3, "Попадание оглушает на %s с.", [[&"module/lunge/stun", ModuleDef.DECIMAL]]]],
	},
	{
		"id": &"stun", "title": "Помеха", "category": ELEMENTAL,
		"strong": true, "handmade": false, "effect": "res://drum/effects/stun.gd", "guard_stun": true,
		"text": "Конус по прицелу: все в нём оглушены, начатые атаки сорваны.",
		"style": &"shooter", "sound": &"jam_shot", "directed": true, "augment": 3, "starts_open": true,
		"line": "Конус по прицелу: все в нём оглушены, их замахи сорваны.",
		"levels": [&"module/stun/cone_deg", &"module/stun/range", &"module/stun/seconds"],
		"numbers": ["Конус %s°, %s м, оглушение %s с, урон %s.", [[&"module/stun/cone_deg", ModuleDef.WHOLE], [&"module/stun/range", ModuleDef.DECIMAL], [&"module/stun/seconds", ModuleDef.DECIMAL], [&"module/stun/damage", ModuleDef.DAMAGE]]],
	},
	# Rules §8яо.1: the hero's grey projection at the aim (Decoy).
	{
		"id": &"decoy", "title": "Манекен", "category": BODY,
		"cast_sound": &"decoy_cast",
		"strong": false, "handmade": false, "effect": "res://drum/effects/decoy.gd",
		"text": "Серая проекция героя в точке прицела: 4 с враги в 8 м бьют её, а не героя.",
		"style": &"agile", "thrown": true, "augment": 8,
		"line": "Серая копия героя в точке прицела: враги в 8 м бьют её, пока она стоит.",
		"levels": [&"decoy/sec", &"decoy/burst"],
		"numbers": ["Стоит %s с.", [[&"decoy/sec", ModuleDef.DECIMAL]]],
		"extras": [[3, "Уходя, бьёт %s в %s м.", [[&"decoy/burst", ModuleDef.WHOLE], [&"decoy/burst_radius", ModuleDef.DECIMAL]]]],
	},
	# Rules §8яо.2: the world slower, the hero as ever (drum/slowtime.gd, WorldTime).
	{
		"id": &"slowtime", "title": "Четвёртое измерение", "short": "Измерение", "category": RARE,
		"cast_sound": &"slowtime_cast",
		"strong": true, "handmade": false, "effect": "res://drum/effects/slowtime.gd",
		"text": "1 с всё вокруг медленнее на 80 %: враги, снаряды, лучи, опасности. Герой — как был; с боссом — вдвое короче.",
		"augment": 9, "starts_open": true,
		"line": "Всё вокруг ненадолго почти замирает, герой — нет. С боссом в комнате — вдвое короче.",
		"levels": [&"slowtime/sec", &"slowtime/slow"],
		"numbers": ["%s с, медленнее на %s.", [[&"slowtime/sec", ModuleDef.DECIMAL], [&"slowtime/slow", ModuleDef.PERCENT]]],
	},
	# Rules §8яу.32: the long-range two (drum/effects/), amber - the technics' (reach_fx.gd).
	{
		"id": &"rail", "title": "Гиперболоид", "short": "Гиперболоид", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/rail.gd", "reach_look": true,
		"text": "Луч по прицелу на 18 м сквозь всех и сквозь стены: 40 каждому на линии.",
		"style": &"shooter", "sound": &"rail_shot", "directed": true, "augment": 10, "starts_open": true,
		"line": "Луч по прицелу на 18 м бьёт всех на линии, сквозь стены.",
		"levels": [&"module/rail/width"],
		"numbers": ["Урон %s каждому, ширина %s м.", [[&"module/rail/damage", ModuleDef.DAMAGE], [&"module/rail/width", ModuleDef.DECIMAL]]],
	},
	{
		"id": &"harpoon", "title": "Гарпун", "short": "Гарпун", "category": IMPACT,
		"strong": false, "handmade": false, "effect": "res://drum/effects/harpoon.gd", "reach_look": true,
		"text": "Крюк по прицелу до 14 м: первого врага на линии — 30 и к герою, оглушён 1,5 с; у героя — 15 и отброс всем в 2 м.",
		"style": &"heavy", "sound": &"harpoon_shot", "directed": true, "augment": 11, "starts_open": true,
		"line": "Крюк по прицелу до 14 м тянет врага к герою и оглушает. Всех рядом с ним бьёт и отбрасывает.",
		"levels": [&"module/harpoon/splash", &"module/harpoon/hooks"],
		"numbers": ["Первому %s, всем рядом %s.", [[&"module/harpoon/damage", ModuleDef.DAMAGE], [&"module/harpoon/splash", ModuleDef.DAMAGE]]],
		"extras": [[3, "Тянет двух первых.", []]],
	},
	# Rules §8яу.19: the fourth style's chamber, bought from the engineer (a screen's discharge, Shot.discharge).
	{
		"id": &"white_noise", "title": "Белый шум", "short": "Шум", "category": MAD,
		"strong": false, "handmade": false, "effect": "res://drum/effects/white_noise.gd",
		"text": "Разряд помех по каждому врагу на экране: 15; перепрошит всегда: +10 психоза.",
		"style": &"psych", "always_overclocked": true, "augment": 12,
		"line": "Бьёт каждого врага на экране. Всегда перепрошит: +10 психоза за выстрел.",
		"numbers": ["Урон %s каждому.", [[&"mod/white_noise_damage", ModuleDef.DAMAGE]]],
	},
]

## The numbers of the modules of the drum presets (rules §3а), Tuning's defaults: the hero's chambers
## (ModuleEffects) and a copy's (CopyCasts, §8яе.3) read them by this one table.
const PRESET_TUNING: Dictionary[StringName, float] = {
	&"module/wave/radius": 5.0,
	&"module/wave/damage": 25.0,
	&"module/wave/knockback": 14.0,
	## The brute is thrown this fast whatever its weight.
	&"module/wave/brute_knockback": 7.0,
	## «Стриж» flies this far along the aim (short of a wall or a pit), this fast, untouchable.
	&"module/lunge/lane": 9.0,
	&"module/lunge/speed": 32.0,
	## The lane he has passed, this wide, blows up behind him: this much to each in it,
	## once, thrown aside off its axis this fast.
	&"module/lunge/width": 2.0,
	&"module/lunge/lane_damage": 30.0,
	&"module/lunge/lane_knockback": 10.0,
	## Where he lands, a blast this wide: this much to each in it, thrown away.
	&"module/lunge/splash_radius": 2.5,
	&"module/lunge/splash_damage": 30.0,
	&"module/lunge/splash_knockback": 10.0,
	&"module/stun/cone_deg": 90.0,
	&"module/stun/range": 7.0,
	&"module/stun/seconds": 2.0,
	&"module/stun/damage": 10.0,
	## Step 3 and on (rules §3а): the chain, the arson, the casing, stronger than §4.
	&"module/chain/targets": 5.0,
	&"module/chain/damage": 25.0,
	&"module/chain/first_range": 8.0,
	&"module/chain/jump_range": 6.0,
	&"module/chain/stun": 1.0,
	&"module/arson/length": 6.0,
	&"module/arson/width": 3.0,
	&"module/arson/sec": 4.0,
	&"module/arson/tick_damage": 4.0,
	&"module/arson/tick_sec": 0.25,
	## One who left the fire burns on this much a second, this long.
	&"module/arson/afterburn_dps": 8.0,
	&"module/arson/afterburn_sec": 3.0,
	## Blows the casing takes whole (levels 2-3 in module_levels.gd).
	&"module/casing/hits": 2.0,
}
## The presets' metres «Дальнобой» and an overclock lengthen: reaches, ranges, radii, widths, no angle (Knob.REACH).
const PRESET_KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"module/wave/radius": Knob.REACH, &"module/chain/first_range": Knob.REACH, &"module/chain/jump_range": Knob.REACH,
	&"module/lunge/lane": Knob.REACH, &"module/lunge/width": Knob.REACH, &"module/lunge/splash_radius": Knob.REACH,
	&"module/stun/range": Knob.REACH, &"module/arson/length": Knob.REACH, &"module/arson/width": Knob.REACH,
}

## The passive augments (rules §8б.11, the catalog): each takes a chamber, its
## effect on while it is there (Augments), a shot from it a misfire. In the
## psychosis base as an ordinary module (§8б.6). Not in the loot pool (ids()). Each row a ModuleDef of the PASSIVE
## kind: its style, its levels' knobs and its card's numbers as the fired ones'.
const PASSIVE_ROWS: Array[Dictionary] = [
	{"id": &"kinetic", "title": "Кинетик", "short": "Кинетик",
		"text": "Рывок оставляет ударную волну в точке старта.",
		"style": &"agile", "levels": [&"aug/kinetic/radius", &"aug/kinetic/damage"],
		"numbers": ["Волна %s м, урон %s.", [[&"aug/kinetic/radius", ModuleDef.DECIMAL], [&"aug/kinetic/damage", ModuleDef.WHOLE]]]},
	{"id": &"nozzle", "title": "Сопло Кораблева", "short": "Сопло",
		"text": "После рывка герой ненадолго бегает и бьёт быстрее.",
		"style": &"agile", "levels": [&"aug/nozzle/boost", &"aug/nozzle/sec"],
		"numbers": ["%s с, +%s.", [[&"aug/nozzle/sec", ModuleDef.DECIMAL], [&"aug/nozzle/boost", ModuleDef.PERCENT]]]},
	{"id": &"chapaev", "title": "Чапаев", "short": "Чапаев",
		"text": "Отброшенный враг сбивает тех, в кого врезался.",
		"style": &"heavy", "levels": [&"aug/chapaev/damage", &"aug/chapaev/push"],
		"numbers": ["Урон %s, отброс %s м/с.", [[&"aug/chapaev/damage", ModuleDef.WHOLE], [&"aug/chapaev/push", ModuleDef.WHOLE]]]},
	{"id": &"utilizer", "title": "Утилизатор", "short": "Утилизатор",
		"text": "Враг, отброшенный в опасность и погибший там, лечит героя.",
		"style": &"heavy", "levels": [&"aug/utilizer/heal", &"aug/utilizer/scrap"],
		"numbers": ["Лечит %s.", [[&"aug/utilizer/heal", ModuleDef.WHOLE]]],
		"extras": [[3, "И +%s лома.", [[&"aug/utilizer/scrap", ModuleDef.WHOLE]]]]},
	{"id": &"neverov_break", "title": "Эффект Неверова", "short": "Неверов",
		"text": "После перепрошитого выстрела несколько следующих ударов — двойной урон. Потом перерыв.",
		"style": &"psych", "levels": [&"aug/neverov_break/blows", &"aug/neverov_break/cooldown"],
		"numbers": ["Ударов: %s, раз в %s с.", [[&"aug/neverov_break/blows", ModuleDef.WHOLE], [&"aug/neverov_break/cooldown", ModuleDef.DECIMAL]]]},
	{"id": &"counter", "title": "Встречный", "short": "Встречный",
		"text": "Рывок впритирку мимо врага в замахе оглушает его.",
		"style": &"agile", "levels": [&"aug/counter/stun", &"aug/counter/pass", &"aug/counter/radius"],
		"numbers": ["Оглушение %s с, впритирку — до %s м.", [[&"aug/counter/stun", ModuleDef.DECIMAL], [&"aug/counter/pass", ModuleDef.DECIMAL]]],
		"extras": [[3, "Оглушены и все в %s м от него.", [[&"aug/counter/radius", ModuleDef.DECIMAL]]]]},
	{"id": &"screen", "title": "Заслон", "short": "Заслон",
		"text": "Щелчок вертушки ставит заслон: он гасит удар по герою.",
		"levels": [&"aug/screen/push", &"aug/screen/hits"],
		"numbers": ["Ударов: %s.", [[&"aug/screen/hits", ModuleDef.WHOLE]]],
		"extras": [[2, "Ударивший отброшен на %s м/с.", [[&"aug/screen/push", ModuleDef.WHOLE]]]]},
	{"id": &"five_year", "title": "Пятилетка", "short": "Пятилетка",
		"text": "Удар врага о стену или о другого врага снимает время с перезарядки барабана.",
		"style": &"shooter", "levels": [&"aug/five_year/cut"],
		"numbers": ["−%s с за удар, до %s с за действие.", [[&"aug/five_year/cut", ModuleDef.DECIMAL], [&"aug/five_year/most", ModuleDef.DECIMAL]]]},
	# Rules §8яо.3: Augments._on_hero_hit.
	{"id": &"thorns", "title": "Колючка", "short": "Колючка",
		"text": "Кто бьёт героя вблизи, получает часть урона обратно и отлетает.",
		"style": &"heavy", "levels": [&"thorns/share", &"thorns/push"],
		"numbers": ["Назад %s, отброс %s м/с.", [[&"thorns/share", ModuleDef.PERCENT], [&"thorns/push", ModuleDef.WHOLE]]]},
	# Rules §8яс.11 (step 2: the shooter's, StyleCards' shooter.gd): offered at upgrade/styles_step 2 only
	# (passive_ids); no icon of their own yet (the dial's letters), as the new cards' posters.
	{"id": &"doubler", "title": "Дублёр", "short": "Дублёр", "step": 2,
		"text": "Время от времени выстрел повторяется сам через 0,5 с, слабее.",
		"style": &"shooter", "levels": [&"doubler/every", &"doubler/scale"],
		"numbers": ["Каждый %s-й выстрел, %s силы.", [[&"doubler/every", ModuleDef.WHOLE], [&"doubler/scale", ModuleDef.PERCENT]]]},
	{"id": &"ricochet", "title": "Рикошет", "short": "Рикошет", "step": 2,
		"text": "Выстрел, убивший врага, перескакивает на ближайшего соседа, слабее. Один раз.",
		"style": &"shooter", "levels": [&"ricochet/scale", &"ricochet/radius"],
		"numbers": ["%s силы, до %s м.", [[&"ricochet/scale", ModuleDef.PERCENT], [&"ricochet/radius", ModuleDef.DECIMAL]]]},
	# Rules §8яу.19: the fourth style's two (Augments), step 2 as its cards.
	{"id": &"vent", "title": "Инжектор", "short": "Инжектор", "step": 2,
		"text": "После укола ампулы герой не открыт, кобальт растёт меньше обычного.",
		"style": &"psych", "levels": [&"aug/vent/floor", &"aug/vent/heal"],
		"numbers": ["Кобальт от ампулы +%s.", [[&"aug/vent/floor", ModuleDef.WHOLE]]],
		"extras": [[3, "Укол лечит %s.", [[&"aug/vent/heal", ModuleDef.WHOLE]]]]},
	{"id": &"whisper", "title": "Обратная связь", "short": "Связь", "step": 2,
		"text": "Каждый фантом, убитый героем, поднимает психоз.",
		"style": &"psych", "levels": [&"aug/whisper/psychosis", &"aug/whisper/burst"],
		"numbers": ["+%s психоза.", [[&"aug/whisper/psychosis", ModuleDef.WHOLE]]],
		"extras": [[3, "Фантом лопается: %s урона.", [[&"aug/whisper/burst", ModuleDef.WHOLE]]]]},
]

## Rules §8щ, §8яф (§8яф.12-17, §8яф.14; §8яф.18: a fourth trophy a boss): the bosses' trophies (docs/catalog.md, its lines word for word) -
## all passive (is_passive), each in its boss's slot of the drum outside the chambers (Drum.take_trophy), at
## work while it is there (Trophies); none fires, none misfires. Never in an elite's offer or the loot; a
## boss's four after its fall (trophies_of_tier: all four shown), one taken.
## "boss": whose - its id (BossDef.id; a tier's boss: TierDef.tier_boss).
const TROPHY_ROWS: Array[Dictionary] = [
	{"id": &"thermo_loop", "title": "Термоконтур", "short": "Термоконтур", "boss": &"trio",
		"text": "Шанс крита +5%. Крит оставляет кипяток: 3 с лужа жжёт на 30% урона удара, поровну на всех в ней."},
	{"id": &"ram_drive", "title": "Таран-привод", "short": "Таран-привод", "boss": &"trio",
		"text": "Сильный удар бьёт шире, до 4 м: дальним — 50% урона, полный отброс. 5 с пол скользкий: отброс в 1,5 раза дальше."},
	{"id": &"watch_code", "title": "Код вахты", "short": "Вахта", "boss": &"trio",
		"text": "Каждый выстрел барабана зовёт жильца: 5 с он дерётся за героя."},
	{"id": &"desync", "title": "Рассинхрон", "short": "Рассинхрон", "boss": &"trio",
		"text": "Перепрошитый выстрел сбивает задетых врагов с такта: 6 с они получают на 25% больше урона."},
	{"id": &"coupling", "title": "Сцепка", "short": "Сцепка", "boss": &"brigade",
		"text": "Рывок сквозь врагов сцепляет их на 4 с: 25% урона по одному делится поровну на остальных."},
	{"id": &"counter_plan", "title": "Встречный план", "short": "План", "boss": &"brigade",
		"text": "Убийство выстрелом — +10% плана. На 100% выстрел бьёт вдвое, без перезарядки, и тратит 100%. Излишек копится."},
	{"id": &"smoke_break", "title": "Перекур", "short": "Перекур", "boss": &"brigade",
		"text": "После удара по герою: если за 4 с в 4 м вокруг не останется врагов, вернётся 25% урона. Только в бою."},
	{"id": &"hot_shop", "title": "Горячий цех", "short": "Цех", "boss": &"brigade",
		"text": "Убитый героем фантом швыряет раскалённую заготовку в ближайшего врага: 70 урона и отброс всем в 2 м."},
	# §8яф.22: the Kadrovik's trophies, a style's branch each.
	{"id": &"flourish", "title": "Росчерк", "short": "Росчерк", "boss": &"kadrovik",
		"text": "Ушёл рывком от удара — ударившему ответный росчерк: 60 урона и оглушение на 0,5 с."},
	{"id": &"rubber_stamp", "title": "Штемпель", "short": "Штемпель", "boss": &"kadrovik",
		"text": "Враг, впечатанный в стену или в другого врага, получает сверху печать: 40% урона удара всем на плите и оглушение на 0,5 с."},
	{"id": &"penalty", "title": "Взыскание", "short": "Взыскание", "boss": &"kadrovik",
		"text": "Каждое третье попадание выстрела по одному врагу бьёт вдвое."},
	{"id": &"personal_file", "title": "Личное дело", "short": "Дело", "boss": &"kadrovik",
		"text": "Каждые 10 психоза в бою — лист в дело. Срыв или укол ампулы бросает все листы во врагов: 80 урона каждый."},
	# §8яф.24: the Conductor's trophies, each its effect in a file of its own.
	{"id": &"extra_arms", "title": "Лишние руки", "short": "Руки", "boss": &"conductor",
		"text": "Крит кулаком — и рука из-за спины бьёт того же врага на 35% этого урона.",
		"effect": "res://drum/trophies/extra_arms.gd"},
	{"id": &"kettledrums", "title": "Литавры", "short": "Литавры", "boss": &"conductor",
		"text": "Через 0,6 с после сильного удара от места расходится кольцо: 80% урона поровну на всех в 5 м и отброс.",
		"effect": "res://drum/trophies/kettledrums.gd"},
	{"id": &"mark", "title": "Метка", "short": "Метка", "boss": &"conductor",
		"text": "Выстрел метит задетых на 3 с. По помеченным шанс крита выстрела и кулаков +25%.",
		"effect": "res://drum/trophies/mark.gd"},
	{"id": &"six_batons", "title": "Шесть палочек", "short": "Палочки", "boss": &"conductor",
		"text": "Перепрошитый выстрел зажигает три палочки из шести: каждая даёт +4% урона, любой удар по тебе гасит все.",
		"effect": "res://drum/trophies/six_batons.gd"},
]

## The modules and trophies given at run time (give(): the extension point of a new one, docs/engineering.md §14 П4),
## rows as PRESET_ROWS' (fired, known to get_def(), not in the loot) or TROPHY_ROWS' (ModuleDef.kind_of).
static var _given_registry: Array[Dictionary] = []


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in ROWS:
		out.append(row["id"])
	return out


## Every module that fires (ROWS, then PRESET_ROWS, then the given ones): the ones with an effect.
static func module_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _fired_rows():
		out.append(row["id"])
	return out


## Module `row` (a ModuleDef row of the fired kind, or a trophy's: its keys checked) known from now on as PRESET_ROWS'
## or TROPHY_ROWS' are; false, with an error, for a wrong row or an id already known. take() forgets it.
static func give(row: Dictionary) -> bool:
	var wrong := ModuleDef.row_errors(row, ModuleDef.kind_of(row))
	var id: StringName = row.get("id", NONE)
	if not wrong.is_empty() or has(id):
		push_error("ModuleDb.give %s: %s" % [id, ", ".join(wrong) if not wrong.is_empty() else "known"])
		return false
	_given_registry.append(row.duplicate(true))
	return true


static func take(id: StringName) -> void:
	for index: int in range(_given_registry.size() - 1, -1, -1):
		if _given_registry[index]["id"] == id:
			_given_registry.remove_at(index)


static func has(id: StringName) -> bool:
	for row in _fired_rows() + PASSIVE_ROWS + _trophy_rows():
		if row["id"] == id:
			return true
	return false


## Null when there is no module with this id.
static func get_def(id: StringName) -> ModuleDef:
	for row in _fired_rows():
		if row["id"] == id:
			return ModuleDef.from_row(row)
	for row in PASSIVE_ROWS:
		if row["id"] == id:
			return ModuleDef.from_row(row, ModuleDef.PASSIVE)
	for row in _trophy_rows():
		if row["id"] == id:
			return ModuleDef.from_row(row, ModuleDef.TROPHY)
	return null


## The passive augments' ids, in the catalog's order. Rules §8яс.11: a row of step 2
## (its "step" 2: the shooter's «Дублёр», «Рикошет») only at upgrade/styles_step 2.
static func passive_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in PASSIVE_ROWS:
		if int(row.get("step", 1)) <= MARKS.step():
			out.append(row["id"])
	return out


## True for a passive augment's id - and a boss's trophy's (§8яф.4: all six passive).
static func is_passive(id: StringName) -> bool:
	return passive_ids().has(id) or is_trophy(id)


## Rules §8щ: true for a boss's trophy.
static func is_trophy(id: StringName) -> bool:
	for row in _trophy_rows():
		if row["id"] == id:
			return true
	return false


## Every boss's trophy, the registry's order.
static func all_trophies() -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _trophy_rows():
		out.append(row["id"])
	return out


## The trophies of `boss` (&"trio", &"brigade", &"kadrovik"), in the catalog's order.
static func trophy_ids(boss: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in _trophy_rows():
		if row["boss"] == boss:
			out.append(row["id"])
	return out


## The trophies the boss of tier `level` gives (§8щ.1, TierDef.tier_boss; none for a tier without them).
static func trophies_of_tier(level: int) -> Array[StringName]:
	var boss := TierDef.tier_boss(level)
	return trophy_ids(boss.id) if boss != null else ([] as Array[StringName])


## Rules §8яф.2-3: the slot of the drum trophy `id` stands in - its boss's tier's less one, tier 1's the first (0);
## -1 for no trophy.
static func trophy_slot(id: StringName) -> int:
	for row in _trophy_rows():
		if row["id"] == id:
			for tier: int in TierDef.TABLE:
				var boss := TierDef.tier_boss(tier)
				if boss != null and boss.id == row["boss"]:
					return tier - 1
			return -1
	return -1


## The boss whose trophy slot `slot` takes (tier slot + 1's, TierDef.tier_boss); &"" while the game has no boss of
## that tier with trophies yet (§8яф.2: the slot is closed).
static func slot_boss(slot: int) -> StringName:
	var boss := TierDef.tier_boss(slot + 1)
	return boss.id if boss != null and not trophy_ids(boss.id).is_empty() else &""


## The active augments' ids (rules §8б.8): the modules whose row has a place among them (`augment`), by it.
static func augment_actives() -> Array[StringName]:
	var placed: Array[ModuleDef] = []
	for id in module_ids():
		var def := get_def(id)
		if def != null and def.augment > 0:
			placed.append(def)
	placed.sort_custom(func(a: ModuleDef, b: ModuleDef) -> bool: return a.augment < b.augment)
	var out: Array[StringName] = []
	for def in placed:
		out.append(def.id)
	return out


## The words of an augment's card (§8б.21): the catalog's effect - an active
## one's its row's `line`, a passive one's (and a trophy's) its text (the catalog's already). Its card's line
## by level - drum/module_lines.gd augment_line.
static func augment_words(id: StringName) -> String:
	var def := get_def(id)
	if def == null:
		return ""
	return def.line if not def.line.is_empty() else def.text


## Rules §8яу.3: true for a module overclocked always (its row's `always_overclocked`).
static func always_overclocked(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.always_overclocked


## §8ящ: a chamber F fires at the cursor at once - a throw or one with a direction (ModuleDef.at_cursor); false for
## no module.
static func at_cursor(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.at_cursor()


## Level 3's stun (its row's `level_stun`): module `id`'s hit stuns `module/<id>/stun` seconds; false for no module.
static func level_stun(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.level_stun


## §8ящ: a chamber with a direction (its row's `directed`): its aim drawn on the floor.
static func directed(id: StringName) -> bool:
	var def := get_def(id)
	return def != null and def.directed


## The style's mark of module or teacher's perk `id` (rules §8яс): a module's its row's, a perk's CardMarks.PERK_STYLES'; &"" a
## neutral one, a boss's trophy, anything else (a card's: Styles.style_of).
static func style_of(id: StringName) -> StringName:
	var def := get_def(id)
	if def != null:
		return def.style
	return MARKS.PERK_STYLES.get(id, &"")


## Every module and teacher's perk with a style's mark (style_of), the modules' first.
static func marked_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for row: Dictionary in _fired_rows() + PASSIVE_ROWS:
		if row.get("style", &"") != &"":
			out.append(row["id"])
	for id: StringName in MARKS.PERK_STYLES:
		out.append(id)
	return out


## The knobs module `id`'s level moves (its row's `levels`); none for a trophy or no module.
static func levels_of(id: StringName) -> Array[StringName]:
	var def := get_def(id)
	return def.levels if def != null else ([] as Array[StringName])


## The category name shown to the player; empty for an unknown category.
static func category_title(category: StringName) -> String:
	return CATEGORY_TITLES.get(category, "")


## The colour of the module's category; white for an unknown module.
static func color_of(id: StringName) -> Color:
	var def := get_def(id)
	if def == null:
		return Color.WHITE
	return CATEGORY_COLORS.get(def.category, Color.WHITE)


## The rows of the modules that fire: ROWS, PRESET_ROWS, the given ones.
static func _fired_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(ROWS)
	out.append_array(PRESET_ROWS)
	out.append_array(_given_of(ModuleDef.FIRED))
	return out


## The rows of the bosses' trophies: TROPHY_ROWS, the given ones.
static func _trophy_rows() -> Array[Dictionary]:
	return TROPHY_ROWS + _given_of(ModuleDef.TROPHY)


## The rows given at run time of `kind`.
static func _given_of(kind: StringName) -> Array[Dictionary]:
	return _given_registry.filter(func(row: Dictionary) -> bool: return ModuleDef.kind_of(row) == kind)

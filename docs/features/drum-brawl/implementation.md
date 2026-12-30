# Бой и барабан: implementation

**Updated:** 2026-11-29 · [Design](design.md) · [Testing](testing.md)

## Approach

Godot 4.7.2, GDScript, 3D с фиксированной наклонной камерой, геймплей на плоскости. Общее устройство — один путь урона, шина `Events`, ручки `Tuning`, сборка сцены в `main.gd` — описано в [ARCHITECTURE.md](../../ARCHITECTURE.md); здесь только карта кода по разделам правил.

Барабан и психоз — чистые модели без узлов и времени (`Drum`, `Psychosis`, `ModuleDb`, `LevelTable`), их ведёт узел `DrumController`; эффекты модулей и сбои исполняют отдельные узлы. Так правила барабана проверяются тестами без сцены, а сцена только подключает их к вводу и времени. Отвергнуто: барабан внутри игрока — тогда тестовая комната и главная сцена собирали бы его по-разному.

## Code map

| Раздел правил | Файлы |
| --- | --- |
| §1 герой, рывок, оглушение, «Кожух» | `game/player/player.gd`, `player.tscn` |
| §2 удар, захват, бросок | `game/combat/fists.gd`, `grab.gd`, `weapon_base.gd`, `player_damage.gd` |
| §2 шахта | `game/rooms/arena.gd`, `room_layout.gd`, `room_templates.gd`; падение — `game/enemies/enemy.gd` |
| §3 барабан | `game/drum/drum.gd`, `drum_controller.gd` |
| §4 модули | `game/drum/module_db.gd`, `module_def.gd`, `module_effects.gd` |
| §5 психоз | `game/drum/psychosis.gd`; модификаторы урона — `drum_controller.gd` |
| §6 сбои | `game/drum/glitches.gd`, `game/ui/blind_overlay.gd` |
| §7 враги | `game/enemies/enemy.gd`, `creep.gd`, `brute.gd`, `support.gd`, `telegraph.gd` |
| §8 забег, двери, лут | `game/run/run_director.gd`, `run_state.gd`, `level_table.gd`, `game/waves/*`, `game/rooms/door.gd`, `game/pickups/module_pickup.gd` |
| §9 управление | `tools/gen_input_map.gd` → `game/project.godot` |
| §9 инструменты ведущего | `game/ui/run_overlay.gd` (сессии), `debug_hud.gd` (F1), `pause_overlay.gd` |
| §10 интерфейс | `game/ui/game_hud.gd`, `hud_case.gd`, `hud_chamber.gd`, `drum_widget.gd`, `psychosis_bar.gd`, `shot_caption.gd`, `install_screen.gd`, `end_screen.gd` |
| §11 сочность | `game/feel/feel_director.gd`, `game/audio/audio_director.gd`, `sfx_synth.gd` |
| §12 лог и настройки | `game/run/run_log.gd`, `game/autoload/tuning.gd`; сводка — `tools/summarize_runs.py` |
| Тестовая комната | `game/playground.gd`, `game/stage.gd` (`Stage.add_drum`) |

## Data and config

- **Числа:** все — ручки `Tuning` с именами из раздела Numbers правил; дефолт ключа живёт в словаре констант скрипта-владельца (`TUNING`, `DEFAULTS`, `BASE_TUNING`).
- **Таблицы:** модули — `ModuleDb`, комнаты, волны и места элит — `LevelTable`, шаблоны комнат — `RoomTemplates`.
- **Сохранение:** между забегами ничего. Рядом с exe (из исходников — в `.logs/`): `tuning.cfg` — ручки ведущего, `host.cfg` — метка игрока, `logs/` — JSON забегов, формат 2.

## Deviations from design

Нет: расхождения, найденные приёмкой, либо исправлены, либо записаны в правила как решения (`docs/qa/acceptance.md`).

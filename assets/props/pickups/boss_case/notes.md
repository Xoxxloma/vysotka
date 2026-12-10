# Ящик — трофей босса

Находка на полу, задание 35.8 (`tasks/35-neighbours.md`, «Находки на полу»). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_1.png` — концепт, `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Модель

- тяжёлый металлический кейс с янтарным замком; сделана 10 декабря из `concept_1.png` (smart topology, ~1500 треугольников, одна текстура).
- Задачи Meshy: text-to-image `01a25d10-08cc-768b-9f6c-ca6a4afe4a6e`, image-to-3d `01a25d1b-50ee-71da-ba06-a989ea5d4052`.

## В игре

- `game/art/props/pickup_case/model.glb` — копия `model.glb` без правок; импорт Godot по умолчанию.
- Облик собирает `game/pickups/find_look.gd` (`FindLook.Kind.CASE`): длинная сторона 0.85 м, модель стоит на полу, `PropLight.lift` как у пропов.
- Янтарные кольцо и свет (исключение art-bible §2 от лида). Голограмма — имена трофеев яруса холодным белым: своих иконок у трофеев нет.
- Одна модель без света и голограммы — `FindLook.model(kind)`, для стопок и рядов у соседей (35.7).
- Механика находки (дальность, подпись, подсказка E) — прежняя, в `UpgradePickup` / `AugmentPickup`.

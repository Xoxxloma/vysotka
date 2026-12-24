---
paths:
  - "game/tests/**"
---

# Тесты игры

Выжимка. Подробности — `docs/engineering.md` §8 и §14 (П8). Автомат — `tools/code_rules.py`: правила `call`, `has-method`, `private`, `test-reads`, `test-skip`, `test-default-literal`, `legacy-pins`, `test-only-api`.

## Что проверяет тест

1. Тест проверяет правило и поведение, которое видит игрок. Исходники, `design.md`, `catalog.md` и файлы заданий он не читает (§8.1).
2. Тест правила формулирует правило: «у каждого модуля есть эффект», «каждый враг яруса входит в волну». Число строк реестра в ожидании запрещено: оно краснеет от каждой новой вещи.
3. Тест на баг сначала красный на старом коде. В сообщении коммита — «был красный на <хэш>» (§8.7).
4. Числа — из `design.md` (QA) или из задачи (разработчик). Расходится с кодом — вопрос lead; ожидание под код не подгонять.

## На умолчаниях игры

5. Тест идёт на умолчаниях игры и проходит начало забега как игрок: `start_main` — подвал, вступление, холл, комната 1; начало забега — `start_shelter`; вход босса — `past_the_entrance()`.
6. Пин — только ручка, без которой правило не проверить, в своём `pinned()`, с причиной в одну строку:

```gdscript
## The run straight into tier 1's rooms: the basement's way out is a rule of its own, not this room's.
func pinned() -> Dictionary:
	return {&"run/basement": 0.0}            # так: tests/extension/test_extension_room.gd
```

Общий набор пинов (`LEGACY_PINS`, список файлов под пинами) запрещён — правило `legacy-pins`. Пин без причины и пин «чтобы прошло» запрещены.

7. Умолчание ручки литералом не проверяется — по любому входу. Проверяется поведение при этом значении, ожидание считается от ручки или формулы правила:

```gdscript
check_near(Tuning.default_of(&"corps/hp"), 62.0, "§2.2 corps/hp 62")           # нельзя: tests/test_corps_ballet105.gd:88
check_near(MusicDirector.TUNING[&"music/fade_in"], 1.5, "§13.11 ...", 0.001)   # нельзя: tests/qa/test_qa_music47.gd:69, тот же литерал другим входом
var before := Tuning.f(&"crit/chance", 0.0)                                     # так: tests/extension/test_extension_card.gd:94
check_near(Tuning.f(&"crit/chance", 0.0) - before, TABLE.TUNING[TABLE.KEY] * power, "its modifier on its knob at level 1")
```

## Вход и доступ

8. Сцена и комната строятся публичным входом директора. Строковые вызовы и чужое приватное запрещены:

```gdscript
var zone := float(brute.call(&"_zone", key))     # нельзя: tests/qa/test_qa_brute14.gd:69
player.call(&"_fall", arena)                     # нельзя: tests/qa/test_qa_meta18_armour.gd:158
jumper.get(&"_state_left")                       # нельзя; has_method — тоже
```

Так: проверь последствие, которое видит игрок (урон, положение, сигнал), или вызови публичную функцию, которой пользуется сама игра.

9. В игре нет функций и веток «для тестов». Публичная функция игры, которую называют только тесты, — правило `test-only-api`, счёт по файлу игры: новая такая функция красит хук. Ветка по `headless`, ручка-выключатель «под `TestCase`», подстройка игры под заглушку запрещены.
10. Заглушка наследует контракт (`Actor`, `Hero`, `RunLive`, `DrumLive`) и лежит в `tests/stubs/` (`hero_stub.gd`, `stub_enemy.gd`, `contracts.gd`). Игра под заглушку не меняется.

## Проба расширения

11. Новый род вещи или новая точка расширения приходит вместе с пробой в `game/tests/extension/`: ненастоящая вещь входит в игру только через точку расширения (`Roles.give/take`, `ModuleDb.give/take`, `TierDef.give_boss/take_boss`, `TierDef.give_decree`, `RoomForms.add/remove`, `screens.give/take`, `Knob.give/take`), проходит бой на умолчаниях, ни один файл игры при этом не правится. Образец — `test_extension_enemy.gd` и `probe_enemy.gd`.
12. Доработка существующего рода не должна менять пробу своего рода. Проба покраснела или её пришлось править — это место рода (б) из `docs/engineering.md` §0.4: чини архитектуру, пробу не ослабляй.

## Гигиена

13. Файл теста называется по системе (`test_brigade.gd`); номер задания в имени запрещён (§8.8). Общие помощники — в `tests/stubs/`, копия помощника в очередном файле запрещена.
14. Тест убирает за собой: ручки (`Tuning.remove_modifiers(SOURCE)`), узлы, строки реестров (`take`), файлы `user://`. Утечка `Tuning` между тестами — красный.
15. `pending(...)` — с хозяином и причиной, условие пропуска живое. `check(true, ...)` запрещён (правило `test-skip`).
16. Функция теста — до 80 строк кода; длиннее — ошибка автомата.
17. Перед коммитом: `check.ps1 -Filter <свои тесты и тесты задетых систем>` зелёный, строк `ERROR` нет; своя `APPDATA` под `.logs` — `.claude/rules/process.md`.

# Анимации Mixamo — погрузчик (и Бригада для оглушения)

Скачаны 7 декабря 2026 ведущим из аккаунта автора на mixamo.com (вход автора в браузере, задание 28: дыры листа анимаций и шесть клипов вопроса 26 — вместо платной библиотеки Meshy). Персонаж X Bot, FBX Binary, Without Skin, 30 кадров/с, без сокращения ключей. Кости `mixamorig:*`; ретаргет на `fixed_t28.glb` — `MixamoClip`, как у остальных врагов. Лицензия — как в `assets/characters/hero/anims/mixamo/README.md`: в игре можно, отдельно раздавать нельзя.

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `dizzy_idle.fbx` | Dizzy Idle — «Rocking Back And Forth As If Dizzy» | оглушение — основной (погрузчик после стены, Бригада) |
| `injured_stumble_idle.fbx` | Injured Stumble Idle — «Injured Stumbling Idle» | оглушение — запасной |
| `stunned.fbx` | Stunned — «Male Knocked Down From A Punch» | начало оглушения (удар и падение), если нужен вход |
| `run_to_stop.fbx` | Run To Stop — «Fast Stop From Full Run» | занос после промаха тарана; In Place у клипа нет — корень едет вперёд, по полу двигает игра |
| `run_to_stop_wall.fbx` | Run To Stop — «Run To Stop Against Object» | таран в стену — остановка об препятствие; In Place нет |
| `jogging_stumble.fbx` | Jogging Stumble — «Brief Stumble While Jogging», In Place | занос — запасной |
| `running_carrying.fbx` | Running — «Running While Carrying Someone», In Place | бег-кандидат: руки вперёд и вниз, как на вилах |
| `sprint_standard.fbx` | Sprint — «Standard Sprint», In Place | бег-кандидат (спринт; по гифкам dev1 бега быстрее нужного — скорее запас) |
| `two_cycle_sprint.fbx` | Two Cycle Sprint — «Full Speed Sprint For Two Cycles», In Place | бег-кандидат (спринт, запас) |

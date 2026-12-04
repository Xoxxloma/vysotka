# Анимации Mixamo

Скачаны 3 декабря 2026 из аккаунта автора на mixamo.com (Adobe): персонаж X Bot, FBX Binary, Without Skin, 30 кадров/с, без сокращения ключей. Кости — `mixamorig:*`, те же имена, что у скелетов наших персонажей после Meshy и `fix_meshy_rig.py`.

Лицензия Mixamo: анимации можно использовать в коммерческой игре; сами файлы анимаций нельзя раздавать отдельно от игры. Пока репозиторий закрытый, это соблюдается. Если репозиторий станет открытым — эту папку убрать из него.

## Удары героя (задание 12, §8г.16)

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `jab.fbx` | Punching — «Jab Punch» | 1-й удар серии |
| `cross.fbx` | Cross Punch — «A Cross Punch» | 2-й удар серии |
| `hook.fbx` | Hook Punch — «A Hook Punch» | 3-й удар серии |
| `uppercut.fbx` | Uppercut — «Standing Left Uppercut Punch» | сильный удар (ПКМ) |
| `elbow_step.fbx` | Elbow Punch — «Illegal Elbow Rear Arm With Forward Step» | удар из рывка; в клипе шаг вперёд — движение корня по полу снять, героя двигает игра |
| `hook_lead.fbx` | Punching — «Hook With The Lead Hand» | запас |
| `hook_long.fbx` | Hook — «Long Hook Punch To The Head» | запас, сильный удар с разворота |
| `cross_alt.fbx` | Punching — «Cross Punch» | запас |

## Стойка героя

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `idle_boxing.fbx` | Idle — «Bouncing Boxing Idle» | стойка на месте (у героя её не было), пружинит на ногах |
| `idle_fight.fbx` | Fighting Idle — «Male Fight Idle Boxing Stance» | запас, спокойнее |

## Урон и смерть героя

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `hurt_small.fbx` | Standing React Small From Front | лёгкий удар по герою (слоем на корпус — ноги бегут) |
| `hurt_large.fbx` | Standing React Large From Front | тяжёлый удар: громила, босс, взрыв |
| `hurt_body.fbx` | Hit Reaction — «Receive Punch To The Body» | удар в корпус, запас |
| `death_knee.fbx` | Dying — «Front Impact To The Head And Fall On One Knee» | смерть: валится на колено и на пол |
| `death_flyback.fbx` | Flying Back Death — «Dying Flying Backward» | смерть от сильного удара: отлетает назад |

## Герой в убежище (задание 16, design.md §8к.7)

Скачаны 4 декабря 2026 из аккаунта автора (персонаж Exo Red, остальное как выше; кости `mixamorig:*`). Ходьба — **In Place**: по полу героя двигает игра, скорость — ручка `hero/shelter_speed` под клип. Боевой позы нет. Основной выбор — первая строка каждой пары, остальные — запас: какая лучше смотрится на герое, решает тот, кто ставит.

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `walk_calm.fbx` | Walking — «Male Standard Walk» | ходьба в убежище, основная |
| `walk_unarmed.fbx` | Unarmed Walk Forward — «Walking Forward» | запас, ровнее |
| `walk_sad.fbx` | Sad Walk — «Walking Forward In A Sad Disposition» | запас, усталый |
| `idle_breathing.fbx` | Breathing Idle | стойка в убежище, основная |
| `idle_weight_shift.fbx` | Idle — «Weight Shift Idle» | запас, переминается |
| `idle_look_around.fbx` | Standing Idle 02 — «Standing Idle Looking Around» | запас, оглядывается |

Бег крипов — `assets/characters/creep_blades/anims/mixamo/README.md`, походки Трёхликой — `assets/characters/boss_triple/anims/mixamo/README.md`.

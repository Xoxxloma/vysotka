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

5 декабря 2026 автор попросил ходить по убежищу минимум вдвое быстрее (design.md §8к.10, `hero/shelter_speed` 1.75 м/с). `walk_calm` на такой скорости играется вдвое быстрее и похож на перемотку. Поэтому скачаны бодрые ходьбы, у которых своя скорость ближе к 1.75 (тот же аккаунт, Exo Red, In Place). Какую взять основной — решает тот, кто ставит, по скорости клипа на герое и по кадрам.

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `walk_hurried.fbx` | Walking — «Male Hurried Walk» | бодрая ходьба по убежищу, кандидат в основные |
| `walk_forward.fbx` | Standing Walk Forward — «Walking Forwards» | кандидат, ровная ходьба |
| `jog.fbx` | Jogging — «Jogging» | запас, если нужна скорость выше 2 м/с |
| `walk_hurried_long.fbx` | Walking — «Male Hurried Walk», Stride 100 (на сайте; по умолчанию 50) | шаг длиннее: на герое `walk_hurried` идёт только 1.24–1.33 м/с в опоре |
| `walk_hurried_long_quick.fbx` | то же, Stride 100, Speed 75 | шаг длиннее и чаще |

7 декабря 2026 автор после второго плейтеста: «анимация передвижения по убежищу плохая, нужно видимо брать новую» (design.md §8яд.6). На `hero/shelter_speed` 2.6 м/с бодрая ходьба играла ×1.72 (суета), поэтому в убежище шёл боевой бег ×0.52 — замедленная съёмка. Ведущий скачал пять кандидатов со своей скоростью около 2.6 м/с (X Bot, In Place, FBX Binary, Without Skin, 30 кадров/с, без сокращения ключей; ползунки по умолчанию: Overdrive 50, Character Arm-Space 50). Без выбора автора до конца сессии плана 26 стоит `jog_forward`; остальные кандидаты лежат в `.logs/lead/shelter_clips/`.

| Файл | В Mixamo | Для чего |
| --- | --- | --- |
| `jog_forward.fbx` | Jog Forward — «Soccer Jog Forward», ползунки по умолчанию | бег по убежищу, основной: своя скорость на герое 1.98 м/с, шаг 0.82 м; на 2.6 м/с играется ×1.31, 3.15 шага в секунду |

Бег крипов — `assets/characters/creep_blades/anims/mixamo/README.md`, походки Трёхликой — `assets/characters/boss_triple/anims/mixamo/README.md`.

## Каморы барабана (задание 23, §8яб.7)

Скачаны 6 декабря 2026 из аккаунта автора на mixamo.com, ведущим по его просьбе: X Bot, FBX Binary, Without Skin, 30 кадров/с, без сокращения ключей. Автор: «не копировать дословно, а поискать, есть ли что-то интересное, чтобы было разнообразнее».

| Файл | В Mixamo | Камора |
| --- | --- | --- |
| `pulse_ground.fbx` | Standing 2H Magic Area Attack 01 — двумя руками в пол | «Импульс Гарина» |
| `cursed_cast.fbx` | Standing 2H Magic Area Attack 02 | проклятая |
| `jam_cast.fbx` | Standing 1H Magic Attack 01 — рука вперёд | «Помеха» |
| `bolt_cast.fbx` | Standing 1H Magic Attack 03 — выброс руки | «Разрядник» |
| `casing_brace.fbx` | Magic Heal — руки к груди | «Панцирь» |
| `synth_throw.fbx` | Throwing | «Синтез Корчатова» |
| `canister_throw.fbx` | Throw | «Керогаз» |
| `ram_swing.fbx` | Standing Melee Attack Horizontal — широкий мах | «Таран-привод» |

В клипах с шагом движение корня по полу снять: героя двигает игра. Рука с барабаном — по клипу; если клип бросает другой рукой — зеркалить (`Mirror` в Mixamo или при ретаргете).


## Ход спиной и стрейфы (задание 25, раздел 8)

Скачаны 6 декабря 2026 для слоя ног героя: под ударом он идёт или бежит спиной вперёд или вбок. Настройки: X Bot, In Place, FBX Binary, Without Skin, 30 fps, без прореживания.

| Файл | Клип Mixamo |
| --- | --- |
| `walk_back.fbx` | Walking Backwards (Male Walk Backwards) |
| `run_back.fbx` | Running Backward (Backwards Running) |
| `strafe_left.fbx` | Left Strafe Walking |
| `strafe_right.fbx` | Right Strafe Walking |

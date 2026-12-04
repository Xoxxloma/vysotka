# Инженер — у верстака, стоя — Mixamo

Скачаны 4 декабря 2026 из аккаунта автора на mixamo.com: персонаж Exo Red, FBX Binary, Without Skin, 30 кадров/с, не In Place (клипы на месте). Кости `mixamorig:*`; ретаргет на `fixed.glb` — `MixamoClip`, как у врагов. Лицензия — как в `assets/characters/hero/anims/mixamo/README.md`: в игре можно, отдельно раздавать нельзя.

Правила — design.md §8и (D-052). «работа» — рабочий цикл (случайный, не тот же подряд), «разговор» — пока идёт разговор с героем.

| Файл | В Mixamo | Для чего | Что делает |
| --- | --- | --- | --- |
| `working_device.fbx` | Working On Device — «Man Working On Device» | работа | чинит что-то на верстаке |
| `kneeling_inspect.fbx` | Kneeling Inspecting — «Kneeling And Inspecting Element With Hands» | работа | присел к механизму, осматривает |
| `wiping_sweat.fbx` | Wiping Sweat — «Wiping Sweat Idle» | работа | вытирает пот |
| `picking_up.fbx` | Picking Up — «Picking Up An Object» | работа | поднимает деталь |
| `putting_down.fbx` | Putting Down — «Putting Down An Object» | работа | кладёт деталь |
| `talk_general.fbx` | Talking — «General Conversation» | разговор | говорит |
| `talk_one_hand.fbx` | Talking — «Asking A Question With One Hand» | разговор | спрашивает, одной рукой |

Правая рука механическая: клипы на неё ложатся как на обычную (fix_meshy_rig.py --mechanical-arm Right). Молотка, сварки и ключа в Mixamo нет.

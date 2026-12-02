# Бег крипов — Mixamo

Скачаны 3 декабря 2026 из аккаунта автора на mixamo.com: X Bot, FBX Binary, Without Skin, 30 кадров/с, **In Place** (по полу двигает игра). Кости `mixamorig:*`. Лицензия — как в `assets/characters/hero/anims/mixamo/README.md`: в игре можно, отдельно раздавать нельзя.

Автор (3 декабря): «крипы бегают все одинаково», «можно каждому подобрать уникальный бег». Каждый крип при появлении берёт один бег из набора, плюс свой сдвиг фазы и небольшой разброс скорости клипа — толпа не шагает в ногу. Нынешний `Lean_Forward_Sprint` из Meshy остаётся в наборе.

| Файл | В Mixamo | Характер |
| --- | --- | --- |
| `run_injured.fbx` | Injured Run — «Injured Running» | хромает |
| `run_fast.fbx` | Fast Run — «Running Fast» | быстрый, ровный |
| `run_drunk.fbx` | Drunk Run Forward — «Running Forward While Drunk» | шатается |
| `run_mutant.fbx` | Mutant Run — «Mutant Running» | сгорбленный, тяжёлый |
| `run_weighted.fbx` | Running — «Male Weighted Run» | грузный |
| `run_intent.fbx` | Running — «Running With Intention» | напористый, корпус вперёд |

## Замах с телеграфом

Своего долгого замаха у крипа не было (notes.md: «Своего замаха с долгим предупреждением в библиотеке нет»). Кандидаты — выбрать по игровой камере, какой читается лучше как «сейчас ударит»; замах растягивается на время телеграфа крипа, удар — в момент удара по правилам.

| Файл | В Mixamo | Как выглядит |
| --- | --- | --- |
| `attack_horizontal.fbx` | Standing Melee Attack Horizontal — «Right To Left Attack With Axe» | широкий замах в сторону и мах поперёк — сверху видно лучше всего |
| `attack_downward.fbx` | Standing Melee Attack Downward — «Downward Attack With Axe» | рука высоко над головой, удар сверху |
| `attack_swipe.fbx` | Mutant Swiping — «Mutant Attacking With Left Hand» | хищный мах «когтями» — к лезвиям на руках |

# Задание 47.7 — каких звуков врагов не хватает

QA, 11 декабря 2026, по коду `experimental` на 456d80b6. Только список: код не менялся, звуки не искались и не генерировались. Задание — [47_playtest_task47.md](47_playtest_task47.md), §47.7. Сверено с design.md §13 и [11_sound.md](11_sound.md).

## Как читать

**Момент в коде** — файл в `game/enemies/` (другая папка указана), строка и функция, где звук должен начаться.

**Вызов** — есть ли в коде место, откуда звук сыграет:
- **Ф** — вызов и файл есть, звук слышен.
- **С** — вызов есть, но идёт в синтезатор `AudioDirector.play()`. Синтезатор выключен (`audio/synth` 0, §13.9), поэтому звук молчит. Нужен файл и вызов `SfxPlayer`.
- **Сиг** — сигнал `Events` испускается, но `AudioDirector` на него не подписан.
- **Нет** — ни сигнала, ни вызова: в этой функции нужен новый вызов.
- **Готов** — подходящий файл уже есть, нужен только вызов.

**Пр.** — приоритет:
- 1 — громила, крип, Трёхликая, Бригада: их игрок слышит чаще всего, плюс боссы;
- 2 — остальные атаки;
- 3 — мелочи.

**Вар.** — сколько вариантов файла.

**Шина** — по §13.2. Звуки врагов позиционные: это `AudioStreamPlayer3D` в `SfxPlayer`.

## Таблица

| № | Враг | Действие | Момент в коде | Сейчас | Вызов | Описание | Запрос (EN) | с | Вар. | Пр. | Шина |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | все | метка появления | `enemy.gd:484 spawn_in` → `Events.enemy_spawning` → `audio_director.gd _on_enemy_spawning` | `enemies/spawn_mark_01` | Ф | нарастающий гул под полом; один вариант на всю волну, звучит штампом | rising electrical hum from under the floor, analog transformer buzz building up, ends abruptly | 0.7 | +2 | 3 | World |
| 2 | все | враг встал из метки | `enemy.gd:1241 _finish_spawn` | — | Нет | щелчок реле и короткий пневмовыдох: тело «собралось» | short heavy relay clack and pneumatic exhale, a machine body locking into place, dry, close | 0.4 | 3 | 3 | Enemies |
| 3 | все | кулак героя попал по врагу | `Events.enemy_hit` → `audio_director.gd _on_enemy_hit` | `hero/fist_hit_01–04`; синтез `melee_hit`/`finisher_hit` молчит | Ф | общий звук попадания героя; своего отклика у врагов нет | — | — | — | — | — |
| 4 | металлические: погрузчик, сварщик, контролёр, наладчик, Бригада, ядро, антенны | свой отклик на удар | `enemy.gd:1376 _on_damaged` | — | Нет | короткий металлический призвук корпуса поверх `fist_hit` | short hollow metal chassis knock, robot body ringing briefly, low and dull | 0.25 | 3 | 3 | Enemies |
| 5 | все | оглушён (выстрел барабана, бросок) | `enemy.gd:604 stun` | — | Нет | сухой электрический треск сбоя, сервоприводы проседают | short electrical sputter and servo motors winding down, analog glitch crackle | 0.5 | 2 | 3 | Enemies |
| 6 | все | отброшен в стену | `enemy.gd:1437 _slam_into_wall` → `Events.wall_slammed` | — | Сиг | тяжёлый удар тела о бетон (в 11_sound — «враг об стену») | heavy body slammed into a concrete wall, deep thud with crunch | 0.5 | 3 | 2 | Enemies |
| 7 | все | упал в шахту, люк, с края | `enemy_flight.gd` → `Events.enemy_fell` | синтез `shaft_fall` молчит | С | падение вниз, затем глухой далёкий удар (в 11_sound — «люк, край галереи») | body falling down a deep shaft, rush of air then a distant heavy thud | 1.5 | 2 | 2 | World |
| 8 | все | брошенный врагом задел другого | `enemy_flight.gd` → `Events.throw_hit` | синтез `throw_hit` молчит | С | столкновение двух тел, глухо и тяжело | two heavy bodies colliding, dull meaty thump with metal rattle | 0.4 | 3 | 2 | Enemies |
| 9 | все | стук у входа, откуда придёт враг | `Events.entry_announced` → `audio_director.gd:137` | синтез `throw_hit` (заглушка) молчит | С | глухой стук по двери или решётке с той стороны | heavy knock on a metal door from the other side, two dull bangs, muffled | 0.6 | 2 | 2 | World |
| 10 | все кроме крипа и фантома | смерть | `enemy.gd:1394 _on_died` → `Events.enemy_died` → `audio_director.gd _on_enemy_died` | синтез `enemy_death` молчит; `creep_death` только у роли `creep` и фантомов | С | у каждого своя, строки ниже | — | — | — | — | — |
| 11 | крип | замах (0.4 с, зона на полу) | `creep.gd:219 _enter(WINDUP)` | — | Нет | короткий скрип сервопривода, нога упирается | short servo whine and a foot scuffing concrete as a fighter braces, light, gritty | 0.4 | 3 | 1 | Enemies |
| 12 | крип | выпад | `creep.gd:219 _enter(LUNGE)` | — | Нет | короткий свист рывка тела | quick light whoosh of a body lunging forward, cloth flap, very short | 0.2 | 3 | 1 | Enemies |
| 13 | крип | удар попал по герою | `creep.gd:353 _strike` (take_hit) | `hero/hurt` — общий звук урона героя | Нет | шлепок кулака по телу с металлическим щелчком костяшек (в 11_sound — «крип: удар») | light punch to the body, dull slap with a small metallic knuckle tick | 0.25 | 4 | 1 | Enemies |
| 14 | крип | финт: подскок и назад | `creep.gd:332 _feint` | — | Нет | шарканье подскока | quick shuffle hop and step back on concrete, cloth rustle | 0.3 | 2 | 3 | Enemies |
| 15 | крип | замах сорван ударом героя | `creep.gd:215 _interrupt` | — | Нет | сбитый рывок: сдавленный выдох, лязг | breath knocked out mid-lunge, short grunt and metal jolt, no words | 0.3 | 3 | 3 | Enemies |
| 16 | крип | смерть | `_on_enemy_died` | `enemies/creep_death_01–04`, не больше 4 сразу | Ф | хруст и падение тела | — | — | — | — | — |
| 17 | стахановец | замах и выпад | как у крипа: `creep.gd:219 _enter` | — | Нет | общие файлы с крипом (№ 11–12) или те же, ниже по высоте | — | — | — | 2 | Enemies |
| 18 | стахановец | удар попал | `creep.gd:353 _strike` | `hero/hurt` | Нет | удар тяжелее крипа, с жужжанием мотора | heavier punch to the body with a short electric motor whirr, metallic | 0.3 | 3 | 2 | Enemies |
| 19 | стахановец | шаг роста плана (каждые 4 с) | `shock.gd:121 _show_growth` | — | Нет | тихий щелчок счётчика и короткий подъём гула | soft mechanical counter click with a short rising electric hum, quiet | 0.4 | 1 | 3 | Enemies |
| 20 | стахановец | смерть | `_on_enemy_died` (роль `shock`, не `creep`) | синтез `enemy_death` молчит; `creep_death` не играет | Готов | `creep_death` подойдёт: он тоже мелкий боец | — | — | — | 2 | Enemies |
| 21 | громила | замах круга (0.8 с) | `brute.gd:419 _enter(TELEGRAPH)` | — | Нет | тяжёлый вдох поршней, нарастающий гидравлический гул | heavy hydraulic pressure building up, deep rising mechanical groan, ends on a click | 0.8 | 2 | 1 | Enemies |
| 22 | громила | удар кругом | `brute.gd:572 _slam` | — (только тряска камеры) | Нет | тяжёлый удар по бетону, дрожь, мелкий мусор | heavy ground slam on concrete, deep thud, short rumble and debris rattle | 0.9 | 3 | 1 | Enemies |
| 23 | громила | замах поршня (0.9 с) | `brute.gd:442` → `Events.brute_piston_windup` | синтез `hiss` молчит | С | шипение нагнетания давления | hydraulic pressure build-up hiss, rising, industrial | 0.9 | 2 | 1 | Enemies |
| 24 | громила | удар поршня | `brute.gd:595 _piston` | — (тряска камеры) | Нет | гидравлический толчок, лязг металла | heavy hydraulic piston punch, metal clank, short brutal impact | 0.5 | 3 | 1 | Enemies |
| 25 | громила | поршень заклинило (1.4 с, окно) | `brute.gd:369 _enter(JAMMED)` | — | Нет | заевший поршень: прерывистое шипение и скрежет | jammed hydraulic piston, stuttering hiss and grinding clunk | 1.4 | 1 | 2 | Enemies |
| 26 | громила | замах рывка (1 с, присел) | `brute.gd:459` → `Events.brute_charge_windup` | синтез `hiss` молчит | С | сброс пара и рёв поршня перед рывком | steam piston hiss and engine rev, a heavy machine crouching to charge | 1.0 | 2 | 1 | Enemies |
| 27 | громила | бег рывка (до 1.2 с) | `brute.gd:689 _run` | — | Нет | тяжёлый топот по бетону, нарастающий | heavy metal-shod footsteps charging fast on concrete, thundering, accelerating | 1.2 | 2 | 1 | Enemies |
| 28 | громила | рывок попал в героя | `brute.gd:777 _charge_hit` | `hero/hurt` | Нет | таран: глухой удар тела с лязгом | heavy body ram impact, metal against flesh, deep thump | 0.5 | 2 | 1 | Enemies |
| 29 | громила | рывок в стену | `brute.gd:734 _crash` | — (тряска) | Нет | удар в бетон, хруст рамы, пыль | heavy crash into a concrete wall, metal frame crunch, dust falling | 0.9 | 2 | 1 | Enemies |
| 30 | громила | захват | `brute.gd:495 _seize` | — | Нет | гидравлическая клешня хватает | heavy hydraulic clamp grabbing, metal jaws closing, strain | 0.4 | 2 | 1 | Enemies |
| 31 | громила | бросок героя об пол | `brute.gd:541 _throw_down` | — (тряска) | Нет | тело о бетон, тяжело | body slammed onto a concrete floor, heavy thud and crunch | 0.6 | 2 | 1 | Enemies |
| 32 | громила | кулак по броне | `_on_enemy_hit` | `enemies/brute_armor_hit_01–03` | Ф | глухой бессильный лязг | — | — | — | — | — |
| 33 | громила | броня сломана | `brute_armor.gd` → `Events.guard_broken` | `enemies/brute_armor_break_01` | Ф | треск, пластины со звоном | — | — | — | — | — |
| 34 | громила | шаги | нет события: по шагу анимации ходьбы | — | Нет | тяжёлые шаги, громилу слышно издалека | heavy slow footsteps of a big machine-man, metal-shod boots on concrete | 0.4 | 4 | 2 | Enemies |
| 35 | громила | смерть | `_on_enemy_died` | синтез `enemy_death` молчит | С | падение тяжёлой машины, лязг брони, выдох гидравлики | heavy machine-man collapsing, armor plates crashing to the floor, hydraulic sigh | 1.2 | 2 | 1 | Enemies |
| 36 | погрузчик | прицел (1 с, полоса на полу) | `loader.gd:279 _aim` | — | Нет | гул разгона мотора погрузчика | electric forklift motor spooling up, rising whine with a heavy clunk | 1.0 | 2 | 2 | Enemies |
| 37 | погрузчик | таран (10 м) | `loader.gd:288 _ram` | — | Нет | разгон тяжёлой машины, гремят вилы | heavy forklift ramming forward, electric motor roar and rattling steel forks | 1.0 | 2 | 2 | Enemies |
| 38 | погрузчик | таран попал в героя | `loader.gd:324 _strike_hero` | `hero/hurt` | Нет | удар стальными вилами по телу | steel forks slamming into a body, heavy metal impact | 0.5 | 2 | 2 | Enemies |
| 39 | погрузчик | врезался (стена, колонна, станок) | `loader.gd:478 _crash` | — (тряска) | Нет | лобовой удар в бетон, лязг, пыль | heavy forklift crashing head-on into concrete, metal crunch and dust | 1.0 | 2 | 2 | Enemies |
| 40 | погрузчик | занос на открытом полу | `loader.gd:488 _skid` | — | Нет | визг колёс, скрежет | heavy machine skidding to a stop, rubber squeal and metal scrape | 0.8 | 1 | 2 | Enemies |
| 41 | погрузчик | подхватил и бросил героя | `loader.gd:402 _carry`, `:428 _throw_down` | — | Нет | вилы поднимают, тело об пол | hydraulic forks lifting with a whine, then a body dropped hard on concrete | 1.0 | 2 | 2 | Enemies |
| 42 | погрузчик | броня: удар и поломка | `_on_enemy_hit`, `_on_guard_broken` | `brute_armor_hit`, `brute_armor_break` | Ф | общие с громилой | — | — | — | — | — |
| 43 | погрузчик | смерть | `_on_enemy_died` | синтез молчит | С | машина глохнет и оседает | electric machine dying, motor whine winding down, heavy metal settling | 1.2 | 1 | 2 | Enemies |
| 44 | прыгун | прыжок (взлёт) | `jumper.gd:155 _enter(LEAP)` | — | Нет | толчок пружины и свист | springy launch, metal spring twang and rising whoosh | 0.4 | 2 | 2 | Enemies |
| 45 | прыгун | полёт (0.8 с, прицел на полу) | там же | — | Нет | свист падения сверху, нарастает к приземлению | descending whistle of a heavy body falling from above, growing louder | 0.8 | 1 | 2 | Enemies |
| 46 | прыгун | приземление (удар) | `jumper.gd:245 _land` | — (тряска) | Нет | тяжёлое приземление, бетон | heavy landing impact on concrete, thud with metal crunch | 0.5 | 3 | 2 | Enemies |
| 47 | прыгун | смерть | `_on_enemy_died` | синтез молчит | С | лёгкое тело, звенит пружина | light body falling, loose springs rattling | 0.8 | 2 | 2 | Enemies |
| 48 | камикадзе | запал (1.2 с) | `kamikaze.gd:80 light` | — | Нет | ускоряющиеся щелчки реле, без бипов | relay clicking faster and faster, mechanical timer ticking, analog, no beeps | 1.2 | 1 | 2 | Enemies |
| 49 | камикадзе | взрыв | `kamikaze_blast.gd` → `Events.kamikaze_blasted` | `enemies/kamikaze_blast_01` | Ф | короткий взрыв в помещении | — | — | +1 | 3 | Enemies |
| 50 | стрелок | прицел (0.8 с, красная линия) | `shooter.gd:299 _enter(AIM)` | — | Нет | подкачка компрессора клепальника | pneumatic rivet gun pressurizing, short compressor whine and click | 0.8 | 2 | 2 | Enemies |
| 51 | стрелок | очередь из 6 | `shooter.gd:319` → `Events.shooter_burst` | `enemies/shooter_burst_01–02`, не больше 2 сразу | Ф | клепальный пистолет | — | — | — | — | — |
| 52 | стрелок | заклёпка попала: герой, стена, щит | `rivet.gd:161 _strike` | — | Нет | металлический удар (в 11_sound — «попадание заклёпки») | small rivet impact, metal ping on concrete or a sharp hit, very short | 0.2 | 3 | 2 | Enemies |
| 53 | стрелок | перезарядка (1.5 с) | `shooter.gd:299 _enter(RELOAD)` | — | Нет | щелчки магазина клепальника | rivet gun reloading, metal magazine clicks and a pneumatic hiss | 1.0 | 1 | 3 | Enemies |
| 54 | стрелок | замах бутылки (0.6 с) | `shooter.gd:299 _enter(WINDUP)` | — | Нет | вспыхнул фитиль бутылки | cloth wick catching fire on a bottle, small whoosh of flame | 0.6 | 1 | 3 | Enemies |
| 55 | стрелок | бросок бутылки | `shooter.gd:617 _throw_bottle` | — | Нет | свист летящей бутылки | glass bottle thrown, short spinning whoosh | 0.4 | 2 | 2 | Enemies |
| 56 | стрелок | бутылка разбилась | `bottle_look.gd` → `Events.bottle_broke` | `enemies/bottle_break_01` | Ф | стекло и огонь | — | — | — | — | — |
| 57 | стрелок | огненная лужа горит (5 с) | `fire_puddle.gd` | — | Нет | треск пламени на полу, петля | small fire burning on a concrete floor, crackling flames, seamless loop | 2.0 петля | 1 | 2 | World |
| 58 | стрелок | смерть | `_on_enemy_died` | синтез молчит | С | падение, гремит клепальник | body falling, a metal rivet gun clattering on the floor | 0.9 | 2 | 2 | Enemies |
| 59 | сварщик | предупреждение (0.6 с) | `welder.gd:261 _enter`, `:290 _draw_line` | — | Нет | поджиг горелки | welding torch ignition, gas pop and rising hiss | 0.6 | 1 | 2 | Enemies |
| 60 | сварщик | луч (2 с) | `welder.gd:436 _show_beam` | — (шипение только при попадании, № 61) | Нет | ровный треск электросварки, петля | electric arc welding crackle and buzz, steady, seamless loop | 2.0 петля | 1 | 2 | Enemies |
| 61 | сварщик | герой в луче | `welder.gd:302 _burn` → `Events.welder_burned` | `enemies/welder_sizzle_01`, не больше 2 сразу | Ф | шипение | — | — | — | — | — |
| 62 | сварщик | луч сорван ударом | `welder.gd:280 _on_hit_taken` | — | Нет | горелка гаснет с хлопком | welding torch cutting out, sputtering pop | 0.3 | 1 | 3 | Enemies |
| 63 | сварщик | смерть | `_on_enemy_died` | синтез молчит | С | падение, баллон шипит | body falling, gas cylinder hissing out | 1.0 | 1 | 2 | Enemies |
| 64 | лекарь | аура вокруг себя | `support.gd:247 _aura_tick` | — | Нет | мягкий ровный медицинский гул, петля (в 11_sound был «хилер: луч», луча больше нет: §8як.18) | soft steady electric hum of a medical device, warm, seamless loop | 2.0 петля | 1 | 2 | Enemies |
| 65 | лекарь | смерть, аура лопнула | `support.gd:305 _on_died` | синтез молчит | С | гул обрывается хлопком | electric hum cut off by a sharp pop and a short static burst | 0.6 | 2 | 2 | Enemies |
| 66 | контролёр ОТК | поднял штамп (0.5 с) | `inspector.gd:613 _raise` | — | Нет | взвод тяжёлого штампа | heavy rubber stamp mechanism cocking, spring click | 0.5 | 1 | 2 | Enemies |
| 67 | контролёр ОТК | печать летит (0.3 с) | `inspector.gd:499 _launch_seal` | — | Нет | короткий свист | short sharp whoosh of a small flying object | 0.3 | 1 | 2 | Enemies |
| 68 | контролёр ОТК | печать «БРАК» на герое | `inspector.gd:547 _end_seal` | — | Нет | удар печати с гудком отбраковки | loud rubber stamp thump on paper with a short reject buzzer, analog | 0.6 | 1 | 2 | Enemies |
| 69 | контролёр ОТК | свой удар | `inspector.gd:560 _begin_blow`, `:575 _swing` | — | Нет | замах длинной рукой и удар | long metal arm swing, heavy whoosh and dull impact | 0.6 | 2 | 2 | Enemies |
| 70 | контролёр ОТК | смерть | `_on_enemy_died` | синтез молчит | С | длинное тело складывается | tall metal figure collapsing, joints clattering | 1.0 | 1 | 2 | Enemies |
| 71 | наладчик | ставит зону (0.5 с) | `fixer.gd:96 _set_zone` | — | Нет | треск настройки радиопомехи | radio tuning static sweep, rising interference crackle | 0.5 | 1 | 2 | Enemies |
| 72 | наладчик | зона помех стоит (5 с) | `fixer_zone.gd:195 _show` | — | Нет | гул помех, петля | low radio interference hum with faint static, seamless loop | 2.0 петля | 1 | 2 | World |
| 73 | наладчик | настройка сорвана ударом | `fixer.gd:106 _on_hit_taken`, `fixer_zone.gd:147 cancel` | — | Нет | помеха обрывается щелчком | radio static cut off with a sharp switch click | 0.3 | 1 | 3 | Enemies |
| 74 | наладчик | смерть | `_on_enemy_died` | синтез молчит | С | антенны падают, треск | metal antennas clattering down, short electric crackle | 0.9 | 1 | 2 | Enemies |
| 75 | приросший | аура (13.5 м) | `fused.gd` (аура лекаря) | — | Нет | низкий заводской гул, тяжелее лекаря, петля | low heavy industrial hum, machine and body fused, throbbing, seamless loop | 2.0 петля | 1 | 2 | Enemies |
| 76 | приросший | замах (0.9 с) | `fused.gd:190 _tick` | — | Нет | стон механизма | strained mechanical groan of a machine arm winding up | 0.9 | 1 | 2 | Enemies |
| 77 | приросший | удар дугой | `fused.gd:227 _strike` | — | Нет | тяжёлый взмах станочной руки | heavy machine arm sweep, whoosh and metal impact | 0.6 | 2 | 2 | Enemies |
| 78 | приросший | ушёл в пол и вырос ближе | `fused_regroup.gd` | — | Нет | скрежет и гул подъёма | grinding metal sinking into the floor, then rising with a hydraulic hum | 1.2 | 1 | 3 | Enemies |
| 79 | приросший | смерть, аура лопнула | `fused.gd:288 power_off` | синтез молчит | С | машина глохнет, гул обрывается | heavy machine powering off, hum dropping out, final metal clunk | 1.2 | 1 | 2 | Enemies |
| 80 | элитный (любой роли) | появился элитным | `enemy.gd:1276 _apply_elite` → `Events.elite_spawned` | синтез `elite` молчит | С | низкий удар и короткий рёв мотора | deep low impact hit with a short engine roar, ominous | 1.0 | 1 | 2 | Enemies |
| 81 | элитный со щитом | кулак в щит спереди | `elite_shield.gd:97 _clank` | — | Нет | звонкий удар по щиту (в 11_sound — «щит элитки: блок») | punch hitting a metal energy shield, bright clang with a hum | 0.3 | 2 | 2 | Enemies |
| 82 | элитный со щитом | щит сломан | `elite_shield.gd:119 break_now` → `Events.guard_broken` | — (`_on_guard_broken` играет только для брони) | Сиг | треск и рассыпание | metal energy shield shattering, crack and scattering shards | 0.8 | 1 | 2 | Enemies |
| 83 | фантом | появился | `phantom.gd:62 _enter_tree` | — | Нет | шёпот, уходящий в цифровой треск | ghostly whisper dissolving into digital glitch crackle, short, eerie | 0.8 | 2 | 2 | Enemies |
| 84 | фантом | смерть | `phantom.gd:153 _on_died`, `_on_enemy_died` | `creep_death` как заглушка | Ф | своя: смерть, рассыпающаяся в помехи | body falling apart into digital static noise, glitch fade out | 0.9 | 2 | 2 | Enemies |
| 85 | Трёхликая | замах любой атаки | `boss.gd:974 _windup` | — | Нет | общий короткий звук замаха, по личности ниже | — | — | — | 1 | Enemies |
| 86 | Трёхликая | голос личности на ударе | `boss.gd:1049 _strike` → `boss_figure.gd:514 _voice` | синтез `boss_cook`/`boss_cleaner`/`boss_whistle` молчит | С | короткий выкрик на ударе, три голоса; голоса — отдельное задание (11_sound) | — | — | — | 2 | Enemies |
| 87 | Трёхликая | смена личности | `boss.gd:869 _glitch` (синтез `drum_glitch` :906); `boss_figure.gd:408, 430 _cue` | синтез `drum_glitch`, `drum_spin`, `drum_skip` молчит | С | поворот барабана голов: тяжёлый щелчок и искажённый вдох | heavy mechanical drum turning with a ratchet clunk, then a distorted sharp female inhale | 1.2 | 1 | 1 | Enemies |
| 88 | Трёхликая — кухарка | черпак, серия | `boss.gd:1150 _ladle_hit` | — | Нет | металлический удар черпаком | metal ladle strike, hollow pot clang, kitchen steel | 0.4 | 3 | 1 | Enemies |
| 89 | Трёхликая — кухарка | черпак сверху в пол | `boss.gd:1164 _slam_hit` | — | Нет | черпак в бетон, звон | heavy ladle slammed into a concrete floor, metal ring and thud | 0.7 | 2 | 1 | Enemies |
| 90 | Трёхликая — кухарка | бросок кипятка | `boss.gd:1049 _strike(BOIL)` → `boss_boil.gd` | — | Нет | выплеск воды | bucket of boiling water thrown, wet splashing whoosh | 0.6 | 2 | 1 | Enemies |
| 91 | Трёхликая — кухарка | кипяток упал (через 0.6 с) | `boss_boil.gd` (BoilDrop) | — | Нет | всплеск и шипение | hot water splashing onto concrete with a sharp sizzle | 0.6 | 3 | 1 | World |
| 92 | Трёхликая — кухарка | лужа кипятка (6 с) | `water_puddle.gd` | — | Нет | бульканье и пар, петля | low bubbling and steam hiss of a hot water puddle, seamless loop | 2.0 петля | 1 | 1 | World |
| 93 | Трёхликая — кухарка | ножи веером (7 шт.) | `boss.gd:1187 _throw_knives` | — | Нет | серия свистов | fan of kitchen knives thrown, quick overlapping whooshes | 0.5 | 2 | 1 | Enemies |
| 94 | Трёхликая — кухарка | нож попал: стена, герой | `boss_knife.gd:197 _strike` | — | Нет | нож втыкается, звон | knife thunking into a wall, short metal ting | 0.2 | 3 | 1 | Enemies |
| 95 | Трёхликая — уборщица | мах шваброй | `boss.gd:1202 _sweep` | — | Нет | тяжёлый мокрый свист | heavy wet mop swing, swoosh with water spray | 0.7 | 2 | 1 | Enemies |
| 96 | Трёхликая — уборщица | мокрые пятна легли | `boss.gd:1224 _spots_round` | — | Нет | шлепок разлитой воды | wet slap of water spreading on a floor | 0.5 | 2 | 1 | World |
| 97 | Трёхликая — уборщица | герой идёт по мокрому | `boss.gd:1278 _tick_wet` | — | Нет | хлюпанье под ногами | footsteps in a shallow puddle, splashing | 0.3 | 3 | 2 | World |
| 98 | Трёхликая — уборщица | обвал: замах (0.9 с), пыль с потолка | `boss.gd:1302 _collapse` | — | Нет | треск потолка, сыплется пыль | ceiling cracking, plaster dust trickling down, ominous creak | 0.9 | 1 | 1 | World |
| 99 | Трёхликая — уборщица | кусок упал | `boss_chunk.gd:127 _land` | — (тряска) | Нет | грохот бетона и штукатурки | chunk of concrete and plaster crashing onto the floor, debris scatter | 0.8 | 3 | 1 | World |
| 100 | Трёхликая — уборщица | кусок рассыпался (через 2 с) | `boss_chunk.gd:145 _crumble` | — | Нет | осыпается в пыль | plaster crumbling into dust, soft trickle | 0.6 | 1 | 3 | World |
| 101 | Трёхликая — уборщица | рывок: замах (0.9 с) | `boss.gd:1408 _start_charge` | — | Нет | скрип и рёв разгона | heavy figure bracing to charge, creak and engine rev | 0.9 | 1 | 1 | Enemies |
| 102 | Трёхликая — уборщица | бег рывка | `boss.gd:1417 _tick_charge` | — | Нет | тяжёлый бег с ведром, петля | heavy running footsteps with a rattling bucket, fast, seamless loop | 1.0 петля | 1 | 1 | Enemies |
| 103 | Трёхликая — уборщица | рывок попал | `boss.gd:1456 _hit_ahead` | `hero/hurt` | Нет | таран тела | heavy body ram impact, dull thump | 0.5 | 2 | 1 | Enemies |
| 104 | Трёхликая — уборщица | врезалась: стена, колонна, кусок | `boss.gd:1492 _crash` | — | Нет | удар в бетон, ведро гремит | heavy crash into a concrete wall, metal bucket clattering | 0.9 | 2 | 1 | Enemies |
| 105 | Трёхликая — уборщица | поскользнулась | `boss.gd:1475 _slip` | — | Нет | скольжение по мокрому | wet skid on a tiled floor, squeak and splash | 0.6 | 1 | 2 | Enemies |
| 106 | Трёхликая — вахтёрша | ключи-бумеранг | `boss.gd:1556 _throw_keys`, `:1571 _keys_back` | — | Нет | связка ключей звенит по кругу | big bunch of keys spinning through the air, jingling whoosh, out and back | 1.2 | 2 | 1 | Enemies |
| 107 | Трёхликая — вахтёрша | ключи попали | `boss_keys.gd:90 _strike` | — | Нет | удар связкой | heavy bunch of keys smacking a body, metal jingle hit | 0.3 | 2 | 1 | Enemies |
| 108 | Трёхликая — вахтёрша | свисток (зовёт крипов) | `boss.gd:1579 _whistle` | — | Нет | резкий свисток | sharp shrill whistle blast, long single blow | 0.8 | 2 | 1 | Enemies |
| 109 | Трёхликая — вахтёрша | проверка документов, щит поднят | `boss.gd:1592 _check_documents`, `:1651 _raise_shield` | — | Нет | шелест бумаги и удар печати | paper rustle and a heavy rubber stamp thump | 0.8 | 1 | 1 | Enemies |
| 110 | Трёхликая — вахтёрша | щит сломан | `boss.gd:1701 _break_shield` | — | Нет | щит лопается | amber energy shield shattering, glassy crack and hum dropping out | 0.8 | 1 | 1 | Enemies |
| 111 | Трёхликая | падение в мусоропровод | `boss.gd:1864 _begin_fall` (синтез `drum_glitch` :1887), `:1895 _chute` | синтез молчит | С | грохот по железной трубе вниз | body tumbling down a metal trash chute, rumbling clatter fading away | 2.5 | 1 | 1 | Enemies |
| 112 | Бригада | сбор строя, цепь провисла | `brigade.gd:601 _begin`, `:665 _gather` | — | Нет | гремит цепь, роботы перестраиваются | heavy chain rattling as robots regroup, metal footsteps | 1.0 | 2 | 1 | Enemies |
| 113 | Бригада | телеграф строя (0.5–0.9 с) | `brigade.gd:1229 _show_telegraph` | — | Нет | цепь натянулась рывком | heavy chain snapping taut, links clanking, tension creak | 0.6 | 2 | 1 | Enemies |
| 114 | Бригада | строй идёт, цепь натянута | `brigade.gd:702 _run` | — | Нет | гул натянутой цепи и мерный шаг пяти роботов, петля | taut chain humming and dragging, five robots marching in step, seamless loop | 2.0 петля | 1 | 1 | Enemies |
| 115 | Бригада | цепь ударила героя | `brigade_chain.gd:162 _strike` | `hero/hurt` | Нет | хлёст цепью | heavy chain lash, metal whip crack on a body | 0.4 | 3 | 1 | Enemies |
| 116 | Бригада | бросок заготовки | `brigade.gd:1071 throw_billet` | — | Нет | низкий свист стального бруска | heavy steel bar tossed, low whoosh | 0.4 | 2 | 1 | Enemies |
| 117 | Бригада | заготовка упала | `brigade_billet.gd:135 _land`, `:148 _strike` | — | Нет | раскалённая сталь о бетон, звон и шип | red-hot steel bar thudding onto concrete, clang and sizzle | 0.8 | 3 | 1 | Enemies |
| 118 | Бригада | заготовка остывает | `brigade_billet.gd` (COOL_SEC) | — | Нет | тихое потрескивание остывающего металла | hot metal cooling, soft ticking and faint hiss | 1.5 | 1 | 3 | World |
| 119 | Бригада | рабочий оглушён | `brigade.gd:1524 _on_worker_stunned` | — | Нет | робот проседает, сервоприводы глохнут | robot powering down with a stutter, servo whine dropping | 0.6 | 2 | 1 | Enemies |
| 120 | Бригада | выстрел барабана по неоглушаемому рабочему | `_on_enemy_hit` (KIND_DRUM, `clanged`) | `enemies/brute_armor_hit` | Ф | лязг стали (§8яд.7) | — | — | — | — | — |
| 121 | Бригада | «досрочно»: план выполнен | `brigade.gd:1373 _plan_done` (:1391) | синтез `elite` молчит | С | заводской звонок конца смены | old factory shift bell ringing, analog, short | 1.2 | 1 | 1 | World |
| 122 | Бригада | новая фаза | `brigade.gd:1253 _check_phase` | — | Нет | короткий заводской гудок | short factory klaxon blast, deep, industrial | 1.0 | 1 | 2 | World |
| 123 | Бригада | долгая передышка | `brigade.gd:642 _begin_break` | — | Нет | выдох машин, цепь ослабла | machines exhaling steam, chain going slack with a clink | 0.8 | 1 | 3 | Enemies |
| 124 | Бригада | падение Бригады | `brigade.gd:1589 _on_died` | синтез `enemy_death` молчит | С | пятеро роботов валятся, гремит цепь, гаснут моторы | five robots collapsing, chain clattering to the floor, motors powering down | 2.5 | 1 | 1 | Enemies |
| 125 | ядро | луч: телеграф (1 с) | `house_core.gd:239 _fire_beam` → `roof_beam.gd:41 setup` | — | Нет | нарастающий высоковольтный визг | rising high voltage charge whine, analog capacitor | 1.0 | 1 | 2 | Enemies |
| 126 | ядро | луч метёт (3 с) | `roof_beam.gd:133 _physics_process` | — | Нет | треск мощного луча, петля | intense crackling energy beam sweeping, high voltage buzz, seamless loop | 3.0 петля | 1 | 2 | Enemies |
| 127 | ядро | луч задел | `roof_beam.gd:179 _strike` | `hero/hurt` (если героя) | Нет | электрический ожог | electric burn zap on a body, short crackle | 0.4 | 2 | 2 | Enemies |
| 128 | ядро | удар по ядру под антеннами: «НЕТ УРОНА» | `house_core.gd:223 _no_damage` | — | Нет | глухой бессильный звон защиты | dull muffled clank against a force field, no damage | 0.3 | 2 | 2 | Enemies |
| 129 | ядро | антенна сломана | `roof_antenna.gd:134 _die` | синтез молчит | С | мачта валится, искрит | radio mast toppling, metal lattice crash and sparking | 1.5 | 2 | 2 | Enemies |
| 130 | ядро | антенны выросли заново | `house_core.gd:255 _rebuild` | — | Нет | гидравлика поднимает мачту | hydraulic lift raising a metal mast, extending clanks | 1.5 | 1 | 2 | Enemies |
| 131 | ядро | падение ядра, город гаснет | `house_core.gd:291 _die` → `Events.roof_core_fell` | синтез молчит | С | трансформаторы умирают, гул сходит на нет | massive power down, transformers dying, electric hum winding down to silence | 3.0 | 1 | 2 | World |
| 132 | ведущий (ярус 3) | копия: удары серии | `host_copy.gd:417 _strike_blow` | — | Готов | взмах и попадание героя: `fist_swing`, `fist_hit`, но позиционно и не на шине героя | — | — | — | 2 | Enemies |
| 133 | ведущий (ярус 3) | копия: таран, выстрелы каморы | `host_copy.gd:285 _ram`, `:233 _fire_shot`, `copy_casts.gd` | — | Готов | выстрелы барабана героя (`drum/*_shot`) — те же файлы, только вызов | — | — | — | 2 | Enemies |
| 134 | ведущий (ярус 3) | «АПЛОДИСМЕНТЫ» / «ТИШИНА В СТУДИИ» | `host.gd:285 _applause`, `:269 _on_copy_died` | — | Нет | короткие аплодисменты студии / гул тишины | short studio audience applause burst, old TV studio | 1.5 | 2 | 3 | World |

## Есть в правилах, но не подключено или не слышно

1. **Заглушки синтезатора молчат.** `audio/synth` 0 (§13.9), поэтому все вызовы `AudioDirector.play()` по врагам беззвучны:
   - `hiss` на замахах поршня и рывка громилы (`audio_director.gd:139–140`);
   - `enemy_death` на смерти всех, кроме крипа и фантома;
   - `elite` на появлении элиты и на «досрочно» Бригады;
   - `shaft_fall`, `throw_hit` (на падении, на броске и на стуке у входа), `grab_refused`;
   - `boss_cook`, `boss_cleaner`, `boss_whistle` — голос Трёхликой на каждом ударе (`boss_figure.gd:514`);
   - `drum_glitch`, `drum_spin`, `drum_skip` — её смена личности и падение.

   Это строки «С» в таблице.
2. **Строки врагов из 11_sound.md (приоритет 2) не сделаны.** Нет ни файла, ни вызова:
   - удар крипа;
   - попадание заклёпки;
   - громила: удар кругом и поршень;
   - щит элитки: блок и поломка;
   - запал камикадзе;
   - прыгун;
   - появление фантома, его смерть — заглушкой `creep_death`;
   - враг об стену;
   - люк и край.

   Из «Трёхликой» не сделана ни одна из 11 строк. Строка «хилер: луч» устарела: луча нет, теперь аура (§8як.18).
3. **«Враг об стену».** Сигнал `Events.wall_slammed` испускается, `AudioDirector` на него не подписан.
4. **Стахановец умирает молча.** `creep_death` играет только при `role == &"creep"` (`audio_director.gd _on_enemy_died`). Стахановец — подкласс крипа с ролью `shock`.
5. **Щит элиты ломается молча.** `_on_guard_broken` играет `brute_armor_break` только для `Guards.ARMOR`, для щита (`Guards.SHIELD`) — ничего.
6. **Сильный удар по целой броне звучит как по телу.** Для `Strike.TAG` `_on_enemy_hit` выходит до проверки брони, а `_on_struck` играет `strike_uncharged` или `fist_hit`. По §13.8 кулак по бронированному громиле — `brute_armor_hit`. Нужно ли это сильному удару, решает ведущий.
7. **Луч сварщика сам беззвучен.** Шипение `welder_sizzle` слышно, только когда герой стоит в луче (`welder_burned`). Предупреждение и луч молчат.
8. **Лимиты и голоса.**
   - По §13.4 одновременно звучат не больше 4 `creep_death`, 2 `shooter_burst`, 2 `welder_sizzle` и 3 `fist_hit`, лишние не играются. В волне из 6 крипов, убитых одним выстрелом, пятой и шестой смерти не слышно — так задумано.
   - У `SfxPlayer` 12 позиционных голосов (`SPACE_VOICES`), а у `spawn_mark` нет лимита. Метки волны из 8 врагов на 0.74 с занимают 8 голосов из 12. Когда все заняты, новый звук обрывает самый старый.
   - Со 118 новыми звуками врагов (210 файлов) 12 голосов не хватит. Частым звукам нужны свои лимиты (№ 11–13, 22, 24, 52, 115): иначе замахи крипов будут обрывать смерти и удары громилы.
9. **Петли.** Петлю `SfxPlayer` умеет делать только для `cursed_next` (`_looped`). Строкам «петля» нужен код: запуск, остановка и голос на всё время звучания. Ауры, луч сварщика, зона наладчика, лужи, бег рывка, строй Бригады и луч ядра — это 9 петель.

## Сколько звуков нужно по шинам

Считаются новые файлы по строкам «Нет», «С», «Сиг» и «+N». Строки «Ф» и «Готов» не считаются.

| Шина | Пр. 1 | Пр. 2 | Пр. 3 | Всего файлов |
| --- | --- | --- | --- | --- |
| Enemies | 80 | 81 | 21 | 182 |
| World | 11 | 11 | 6 | 28 |
| Всего | 91 | 92 | 27 | 210 |

Звуков (строк) по приоритету: 1 — 45, 2 — 56, 3 — 17.

## Какой формат принимает игра

- **Только WAV.** `SfxPlayer.paths_of` собирает путь `res://audio/sfx/<группа>/<id>_NN.wav`. Файл `.ogg` игра не найдёт без правки кода. Новый звук — это строка в `SfxPlayer.SOUNDS`: папка, число вариантов, шина, позиционный ли, уровень.
- **48 кГц, моно, 16 бит.** Так записаны все 14 файлов `enemies/` и `hero/fist_hit_01` (проверено по заголовкам). Моно обязательно: звуки врагов позиционные (`AudioStreamPlayer3D`: полная громкость в 9 м от героя, тишина за 45 м). Генератор часто отдаёт 44.1 кГц стерео — сводить в 48 кГц моно.
- **Громкость.**
  - Пик −1 dBFS: так нормирует `tools/sfx/fsound.py` (`build_one`, строка 296). По LUFS не нормируется.
  - Атака в первом кадре, тишину в начале обрезать.
  - Баланс между звуками — ручка `sfx/<id>` (линейная, 0–1; сейчас 0.3–1.0) в `SfxPlayer.SOUNDS`, её видно в F1.
- **Варианты (§13.3).** Вариант выбирается случайно, один и тот же не играет дважды подряд; высота ±5 %, громкость ±1.5 дБ. Поэтому 2–4 варианта на частый звук хватает.
- **Учёт.** Каждый файл — строка в `assets/audio/SOURCES.csv`. Для сгенерированного: сервис и запрос (11_sound.md, «Учёт»). Ключ сервиса — только в переменной окружения.
- **Хвост ко всем запросам.** По стилю 11_sound.md: `realistic foley, physical and mechanical, no music, no voice, no 8-bit, no chiptune`. Для генерации петли добавить `seamless loop`.

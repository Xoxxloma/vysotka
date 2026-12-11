# Задание 47.7б — каких звуков не хватает кроме врагов

QA, 11 декабря 2026, по коду `experimental` на ebbd23e7. Продолжение [47_sounds.md](47_sounds.md) (враги). Здесь герой, барабан с аугментациями, мир и интерфейс. Голоса Трёхликой и Управдома — отдельное задание, фоны (гул дома, лестница, вентиляция, квартиры, цеха, крыша, убежище) делает ведущий; их здесь нет. Код не менялся, звуки не искались и не генерировались.

## Как читать

**Момент в коде** — файл в `game/` и функция или сигнал, где звук должен начаться.

**Вызов** — коды как в [47_sounds.md](47_sounds.md):
- **Ф** — вызов и файл есть, звук слышен; **Ф (заглушка)** — играет чужой файл;
- **С** — вызов идёт в синтезатор `AudioDirector.play()`, он выключен (`audio/synth` 0, §13.9) — молчит;
- **Сиг** — сигнал `Events` испускается, `AudioDirector` на него не подписан;
- **Нет** — ни сигнала, ни вызова: нужен новый вызов в этой функции;
- **Id** — вызов `SfxPlayer.play(id)` в коде уже есть, но такого id нет в `SfxPlayer.SOUNDS` и файла нет: достаточно файла и строки в `SOUNDS`;
- **Готов** — подходит уже готовый файл, нужен только вызов.

**id** — имя звука для `SfxPlayer.SOUNDS` и файла `game/audio/sfx/<группа>/<id>_<nn>.wav` (группа — `hero`, `drum`, `world`, `ui`).

**Запрос (EN)** — по [звуковой библии](../sound-bible.md) §3: одна фраза, один звук; к каждому запросу дописывается хвост `dry close-mic, no music, no voice`, к петлям — `seamless loop`. Составной звук (шипение, потом щелчок) — две генерации, слоями при обработке.

**Пр.** — приоритет:
- 1 — то, что игрок слышит всё время: шаги, добивающий удар, смерть и лечение, лом, стартовые модули барабана, зачистка комнаты, выбор карты, разрушение пропов, взрыв бочки;
- 2 — остальные модули, аугментации, опасности, двери, лифт, указы, магазин, меню;
- 3 — мелочи.

**Шина** — по §13.2: `Hero` (герой и барабан, не позиционные), `World` (мир, позиционные), `UI` (интерфейс).

## Уже есть (не в таблице)

`hero/`: fist_swing, fist_hit, strike_uncharged, dash, dash_appear, hurt. `drum/`: charge_tick, drum_ready, shot_wave, misfire, q_spin, cursed_next, cursed_shot и свои выстрелы lunge, stun (jam_shot), chain (bolt_shot), casing, heartburst (synth_shot и взрыв ядра synth_blast), arson (canister_shot), ram_drive (ram_shot), coupling. Отказ сильного удара в паузе играет `misfire`.

## Таблица

| № | Раздел | Действие | Момент в коде | Сейчас | Вызов | id | Описание | Запрос (EN) | с | Вар. | Пр. | Шина |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | герой | шаги: бетон (подвал, убежище, лестница, цеха) | нет события: по пути героя, шаг на ~0.75 м (`player/player.gd _physics_process`), покрытие — по месту комнаты | — | Нет | step_concrete | тяжёлый ботинок по бетону, сухо | single heavy boot footstep on bare concrete, gritty, short | 0.25 | 4 | 1 | Hero |
| 2 | герой | шаги: железо (вентиляция) | то же, место «вентиляция» | — | Нет | step_metal | ботинок по жестяному коробу, гулко | single boot footstep on thin sheet metal duct floor, hollow, short | 0.3 | 4 | 2 | Hero |
| 3 | герой | шаги: паркет (квартиры) | то же, место «квартиры» | — | Нет | step_wood | ботинок по старому паркету, скрип | single boot footstep on old creaky parquet floor, short | 0.3 | 4 | 2 | Hero |
| 4 | герой | шаги: решётчатый настил (цеха, крыша) | то же, ярус 2 и крыша | — | Нет | step_grate | ботинок по стальной решётке, звон | single boot footstep on steel grating, light metallic ring, short | 0.3 | 4 | 2 | Hero |
| 5 | герой | шаги: вода (потоп, мокрые пятна) | то же, в `Flood.in_water` и в мокрой луже | — | Нет | step_water | шлёп по мелкой воде | single boot step splashing in shallow water on concrete, short | 0.3 | 3 | 2 | Hero |
| 6 | герой | добивающий удар серии (третий) | `Events.enemy_hit`, tag `Fists.FINISHER_TAG` → `audio/audio_director.gd _on_enemy_hit` | синтез `finisher_hit` молчит; играет обычный `fist_hit` | С | finisher_hit | тяжелее обычного: глухой удар железом и хруст | heavy iron fist final blow to a body, deep thud with bone crunch | 0.5 | 3 | 1 | Hero |
| 7 | герой | смерть | `Events.player_died` → `_on_player_died` | синтез `player_death` молчит | С | hero_death | тело падает, железная рука звенит о бетон, последний выдох | body collapsing onto concrete with an iron arm clanging on the floor, last exhale | 2.0 | 1 | 1 | Hero |
| 8 | герой | лечение (отдых, лечение этажа) | `run/director/rooms.gd:246` → `Events.player_healed`; «Стимулятор» лечит мимо сигнала (`drum/module_effects.gd:423`, его звук — № 23) | — | Сиг | hero_heal | шип инъектора, выдох облегчения | medical auto-injector hiss, short pressurized injection | 0.8 | 2 | 1 | Hero |
| 9 | герой | отдых снял психоз | `drum/drum_controller.gd:730` → `Events.psychosis_drained` → `_play_file(&"rest_sigh")` | — | Id | rest_sigh | долгий спокойный выдох, гул в ушах стихает | long calm relieved exhale with a fading low hum | 1.5 | 1 | 2 | Hero |
| 10 | герой | упал в шахту | `Events.player_fell` | — | Сиг | hero_fall | падение вниз, глухой удар | body falling down a shaft, rush of air then a heavy distant thud | 1.5 | 1 | 2 | Hero |
| 11 | герой | оглушён | `Events.player_stunned` → `_on_player_stunned` | синтез `stun` молчит | С | hero_stun | звон в голове, сбой сервопривода | short electric buzz of a servo arm glitching with ringing in the ears | 0.6 | 2 | 2 | Hero |
| 12 | герой | схвачен громилой или погрузчиком | `Events.player_seized` | — | Сиг | hero_seized | тело в клещах, сдавленный выдох | body grabbed by a hydraulic clamp, cloth and metal squeeze, short | 0.5 | 2 | 2 | Hero |
| 13 | герой | сильный удар: замах сорван | `Events.strike_broken` → `_play_file(&"strike_broken")` | — | Id | strike_broken | сбитый замах: срыв поршня | pneumatic piston cut short with a sputtering hiss | 0.4 | 2 | 2 | Hero |
| 14 | герой | отброшен сильным толчком | `player/player.gd apply_knockback` (толчок ≥ 6 м/с) | — | Нет | hero_knocked | тело отлетает, шаркнув по полу | body knocked back sliding on concrete, cloth scrape and thump | 0.5 | 2 | 3 | Hero |
| 15 | герой | захват, бросок, промах захвата (захват выключен: `grab/enabled` 0) | `Events.grab_started`, `enemy_thrown`, `grab_refused` | синтез `grab`, `throw`, `grab_refused` молчит | С | grab, throw, grab_refused | хват, мах, сухой щелчок | heavy hand grabbing cloth and metal / body thrown, heavy whoosh / dry empty grab click | 0.4 | 2 | 3 | Hero |
| 16 | герой | подбор лома (награда комнаты, лом за модуль) | `pickups/reward_pickup.gd:58` taken; `run/run_director.gd _add_scrap` | — | Нет | scrap_pick | горсть металлолома в сумку | handful of scrap metal pieces dropped into a canvas bag, metallic clinks | 0.5 | 3 | 1 | UI |
| 17 | герой | подобрал записку | `pickups/note_pickup.gd:97` taken | — | Нет | note_pick | шелест сложенной бумаги | folded paper note picked up, crisp paper rustle | 0.5 | 2 | 2 | UI |
| 18 | герой | подобрал модуль (E на лежащем) | `run/director/purchases.gd:527` → `Events.module_picked` | — | Сиг | module_pick | щелчок защёлки, короткий гул | small metal module picked up, latch click and short electric hum | 0.5 | 2 | 2 | Hero |
| 19 | герой | «Панцирь» поглотил удар | `Events.casing_changed` | — | Сиг | casing_absorb | глухой удар по пластинам, гул поля | blow absorbed by metal armor plates, dull clank with a low force field hum | 0.4 | 3 | 2 | Hero |
| 20 | герой | «Заслон» не пустил первый удар комнаты | `Events.screen_changed` (ready false) | — | Сиг | screen_block | звонкий удар по щиту, гул гаснет | punch stopped by an energy screen, bright clang with the hum cutting out | 0.5 | 2 | 2 | Hero |
| 21 | барабан | барабан не готов (нажатие при перезарядке) | `Events.drum_denied` | синтез `drum_denied` молчит | С | drum_denied | сухой щелчок храповика вхолостую | dry ratchet click of an unready revolver cylinder | 0.2 | 2 | 2 | Hero |
| 22 | барабан | выстрел «Таран» (стартовый) | `drum/module_effects.gd:366 _cast_module` → `Events.drum_fired` → `shot_sound` | играет `shot_wave` | Ф (заглушка) | ram_cast | толчок гидравлики и рёв рывка | hydraulic launch thrust with a roaring rush of air | 0.8 | 2 | 1 | Hero |
| 23 | барабан | выстрел «Стимулятор» (стартовый) | то же | `shot_wave` | Ф (заглушка) | stim_cast | укол инъектора и удар сердца | auto-injector stab hiss followed by one strong heartbeat thump | 0.8 | 2 | 1 | Hero |
| 24 | барабан | выстрел «Апперкот» | то же | `shot_wave` | Ф (заглушка) | uppercut_cast | взмах снизу и подброс | rising heavy uppercut whoosh with a body launched upward | 0.6 | 2 | 2 | Hero |
| 25 | барабан | выстрел «Ярость» | то же | `shot_wave` | Ф (заглушка) | rage_cast | разгон сервоприводов, рык мотора | servo motors spinning up to overdrive, mechanical roar | 1.0 | 1 | 2 | Hero |
| 26 | барабан | выстрел «Перемотка»: исчез и появился | то же | `shot_wave` | Ф (заглушка) | rewind_cast | плёнка мотается назад, щелчок | magnetic tape rewinding fast with a reel stop click | 1.0 | 1 | 2 | Hero |
| 27 | барабан | выстрел «Манекен»: проекция встала | то же | `shot_wave` | Ф (заглушка) | decoy_cast | гудение проектора, проекция вспыхивает | old film projector lamp buzzing on with a soft electric flicker | 0.8 | 1 | 2 | Hero |
| 28 | барабан | «Манекен» погас (через 4 с) | `drum/module_throws.gd` (Decoy, конец) | — | Нет | decoy_end | проектор гаснет с треском | projector lamp switching off with a crackle | 0.5 | 1 | 3 | World |
| 29 | барабан | выстрел «Четвёртое измерение»: мир замедлился | то же | `shot_wave` | Ф (заглушка) | slowtime_cast | звук тянется вниз, как замедленная плёнка | tape slowing down, pitch sliding deep, time stretching | 1.0 | 1 | 2 | Hero |
| 30 | барабан | «Четвёртое измерение» кончилось (3 с) | `WorldTime` (конец замедления) | — | Нет | slowtime_end | плёнка разгоняется обратно | tape speeding back up to normal, pitch rising | 0.6 | 1 | 2 | Hero |
| 31 | барабан | «Керогаз»: лужа огня горит (4 с) | `drum/module_effects.gd` (огненная зона arson) | — | Нет | arson_fire | треск пламени на полу, петля | kerosene fire burning on a concrete floor, crackling flames, seamless loop | 2.0 петля | 1 | 2 | World |
| 32 | барабан | «Разрядник»: каждый перескок молнии | `drum/module_effects.gd` (цепь chain) | общий `bolt_shot` | Нет | chain_jump | короткий треск дуги | short electric arc snap, sharp crackle | 0.2 | 3 | 3 | World |
| 33 | аугм. | «Кинетик»: волна в точке старта рывка | `drum/augments.gd:242 _on_dashed` | — | Нет | kinetic_wave | глухая ударная волна | low concussive air shockwave thump | 0.5 | 2 | 2 | Hero |
| 34 | аугм. | «Сопло Кораблева»: +30 % после рывка | `drum/augments.gd:242 _on_dashed` (NOZZLE) | — | Нет | nozzle_boost | короткий выхлоп сопла | short jet nozzle exhaust burst, pneumatic | 0.4 | 1 | 3 | Hero |
| 35 | аугм. | «Чапаев»: отброшенный сбил других | `drum/augments.gd:278 _fly` | — | Нет | chapaev_hit | тела сталкиваются | two heavy bodies colliding, dull meaty thump | 0.4 | 3 | 2 | World |
| 36 | аугм. | «Утилизатор»: убийство в опасность лечит | `drum/augments.gd:314 _on_enemy_died` | — | Готов | hero_heal | короткий укол лечения (№ 8, hero_heal) | — | — | — | 3 | Hero |
| 37 | аугм. | «Срыв Неверова»: удары заряжены после проклятой | `drum/augments.gd:258 _on_glitch` | — | Нет | neverov_armed | искажённый гул заряда в руке | distorted low electric charge humming up in a metal arm | 0.8 | 1 | 2 | Hero |
| 38 | аугм. | «Встречный»: рывок сквозь атаку оглушил | `drum/augments.gd:327 _on_dodged` | — | Нет | counter_stun | резкий электрический хлопок | sharp electric pop of a stun discharge | 0.4 | 2 | 2 | Hero |
| 39 | аугм. | «Пятилетка»: стопка урона +10 % | `drum/augments.gd:381 _on_module_cast` | — | Нет | five_year_stack | щелчок счётчика плана | mechanical tally counter click, solid | 0.2 | 1 | 3 | Hero |
| 40 | аугм. | «Колючка»: урон вернулся бьющему | `drum/augments.gd:346 _on_hero_hit` | — | Нет | thorns_hit | электрический укус шипов | short electric zap of metal spikes, biting crackle | 0.3 | 2 | 2 | World |
| 41 | аугм. | «Дублёр», «Рикошет»: модуль повторился вполсилы | `drum/shooter_effects.gd:272`, `:294` | — | Готов | выстрел модуля | тот же выстрел модуля тише на 6 дБ | — | — | — | 3 | Hero |
| 42 | трофей | «Термоконтур»: плеск кипятка | `drum/trophies.gd:194 _on_swing_resolved` → `:259 _splash` | — | Нет | thermo_splash | плеск горячей воды с шипением | hot water splash with a sharp sizzle | 0.6 | 2 | 2 | World |
| 43 | трофей | «Код вахты»: пришли двое жильцов | `drum/trophies.gd:454 _call_residents` | — | Нет | watch_call | свисток вахтёра и топот | short brass whistle blow from a building warden | 0.6 | 1 | 2 | World |
| 44 | трофей | «Встречный план»: план 100 % | `drum/trophies.gd:219 _on_enemy_died` | — | Нет | plan_full | заводской звонок, коротко | old factory bell ring, short | 1.0 | 1 | 2 | Hero |
| 45 | трофей | «Перекур»: лечит в тишине | `drum/trophies.gd:167 _smoke` | — | Нет | smoke_break | щелчок зажигалки и затяжка | lighter flick and a slow cigarette drag exhale | 1.2 | 1 | 3 | Hero |
| 46 | барабан | проклятая камора распечатана | `drum/drum_controller.gd:1054 _unseal_if_due` | — | Нет | cursed_unseal | срыв печати, искажённый гул | metal seal snapping open with a warped distorted hum | 1.0 | 1 | 2 | Hero |
| 47 | барабан | установка модуля в камору | `run/director/purchases.gd:399` → `Events.module_resolved` (install) | — | Сиг | module_install | щелчок защёлки, короткий гул (11_sound) | metal latch locking a module into a revolver chamber, short hum | 0.6 | 2 | 1 | Hero |
| 48 | барабан | модуль в лом | `run/director/purchases.gd:420` → `module_resolved` (scrap) | — | Сиг | module_scrap | модуль бросают в кучу лома | small metal part tossed onto a scrap pile, clatter | 0.5 | 2 | 2 | UI |
| 49 | барабан | перестановка камор | `ui/chamber_reorder_screen.gd:134` (swap) | — | Нет | chamber_swap | храповик проворачивает барабан на шаг | heavy ratchet turning a revolver cylinder one step | 0.4 | 2 | 2 | UI |
| 50 | барабан | выбор каморы | `ui/chamber_choice_screen.gd:171 choose` | — | Нет | chamber_pick | щелчок фиксатора каморы | detent click of a revolver chamber locking | 0.2 | 2 | 2 | UI |
| 51 | барабан | прицел броска открыт («Синтез», «Керогаз») | `Events.throw_aim` | — | Сиг | aim_open | тихий взвод | soft mechanical cocking click | 0.3 | 1 | 3 | Hero |
| 52 | психоз | порог 40 и 70 | `Events.psychosis_changed` (пересечение) | — | Сиг | psy_threshold | провал звука и низкий удар (11_sound) | sudden muffled audio dropout with a deep low thud | 1.0 | 1 | 2 | Hero |
| 53 | психоз | срыв (психоз 100) | `drum/psychosis_loop.gd:289 _show_breakdown` | — | Нет | psy_breakdown | нарастающий гул, звон (11_sound) | rising overwhelming drone with high pitched ringing | 4.0 | 1 | 2 | Hero |
| 54 | мир | разрушение: дерево | `env/breakable.gd:139` → `Events.thing_broken`; `rooms/arena.gd:283` → `obstacle_broken` | — | Сиг | break_wood | треск и разлёт досок | wooden furniture smashing, splintering planks | 0.8 | 3 | 1 | World |
| 55 | мир | разрушение: стекло | то же | — | Сиг | break_glass | бьющееся стекло | glass bottles and jars shattering | 0.8 | 4 | 1 | World |
| 56 | мир | разрушение: металл | то же | — | Сиг | break_metal | лязг и звон | metal bucket and pipe knocked over, clanging | 0.8 | 3 | 1 | World |
| 57 | мир | разрушение: керамика | то же | — | Сиг | break_ceramic | звон и рассыпание | ceramic plates and a sink breaking, scattering shards | 0.8 | 3 | 2 | World |
| 58 | мир | разрушение: бетон (колонна, плита) | то же (`break_class` bearing) | — | Сиг | break_concrete | грохот бетона | concrete slab breaking, deep low dull thud with rubble | 1.0 | 2 | 2 | World |
| 59 | мир | опасность: щиток бьёт током | `rooms/env_target.gd:305 _shock` | — | Нет | panel_shock | треск и разряд | electrical panel short circuit, loud spark zap | 0.6 | 2 | 2 | World |
| 60 | мир | опасность: труба шипит (1 с предупреждения) | `rooms/env_target.gd is_hissing` (`env/pipe_hiss`) | — | Нет | pipe_hiss | нарастающее шипение | steam pipe hissing louder, pressure building | 1.0 | 1 | 2 | World |
| 61 | мир | опасность: струя пара (1.5 с) | `rooms/env_target.gd:341 _tick_jet` | — | Нет | pipe_jet | резкий выброс пара | violent steam jet blasting from a broken pipe | 1.5 | 2 | 2 | World |
| 62 | мир | опасность: бочка или баллон взрывается | `rooms/env_target.gd:320 _explode` | — | Нет | barrel_blast | взрыв в помещении, осколки | gas cylinder explosion in a concrete room, deep blast with metal debris | 1.5 | 2 | 1 | World |
| 63 | мир | пресс цехов: шипение и удар | `rooms/machine_press.gd:172` (hiss), `:220` (удар) | синтез `hiss`, `throw_hit` молчит | С | press_hiss, press_slam | гидравлика и удар плиты | industrial hydraulic press hiss / heavy press plate slamming down, metal impact | 1.0 | 2 | 2 | World |
| 64 | мир | враг брошен в опасность | `rooms/env_target.gd:285` → `Events.env_took` | — | Сиг | — | звук самой опасности (№ 59–62) | — | — | — | 3 | World |
| 65 | мир | комната зачищена, двери открылись | `Events.room_cleared` | синтез `room_cleared` молчит | С | room_clear | лязг замков дверей и тишина после боя | heavy door locks releasing with a metal clunk | 1.0 | 1 | 1 | World |
| 66 | мир | проход в дверь подъезда или квартиры | `run/director/doors.gd:142` → `Events.door_taken` | — | Сиг | door_wood | тяжёлая деревянная дверь, скрип и хлопок | old wooden door creaking open | 1.0 | 2 | 2 | World |
| 67 | мир | проход на лестницу | то же (kind stairs) | — | Сиг | door_stairs | гулкие шаги вверх | footsteps climbing concrete stairs in a stairwell | 1.2 | 1 | 2 | World |
| 68 | мир | проход в вентиляцию: решётка | то же (kind vent) | — | Сиг | vent_grate | лязг снятой решётки | metal vent grate pulled off, rattling clank | 0.6 | 1 | 2 | World |
| 69 | мир | дверь заперта на профилактику, герой толкает | `rooms/door.gd:404 _player_pushes_in` | — | Нет | door_locked | дверь дёргается, не открывается | locked metal door handle rattling | 0.5 | 1 | 3 | World |
| 70 | мир | лифт: предупреждение, проезд, стук стыка | `Events.lift_warned`, `lift_passed`, `lift_clanged` | синтез `lift_hum`, `lift_clang`, `lift_thud` молчит | С | lift_hum, lift_pass, lift_thud | гул мотора, лязг клети, стук | freight elevator motor hum / elevator cage passing with a metal clang / cable joint thud | 2.0 / 1.5 / 0.4 | 1 | 2 | World |
| 71 | мир | указ Управдома объявлен в комнате | `run/decree.gd:286 begin` | — | Нет | decree_on | щелчок радиоточки и шипение эфира | old soviet wall radio switching on with static hiss | 1.2 | 1 | 2 | World |
| 72 | мир | указ «Потоп»: вода по колено | `run/decrees/flood.gd:64 begin` | — | Нет | flood_loop | плеск воды в комнате, петля | shallow flood water lapping in a room, seamless loop | 3.0 петля | 1 | 2 | World |
| 73 | мир | волна началась | `Events.wave_started` | — | Сиг | wave_start | короткий тревожный гудок реле | short analog alarm buzzer, relay click | 0.6 | 1 | 2 | World |
| 74 | мир | табло: новая строка | `art/led_board.gd:442 show_still`, `:472 flash` | — | Нет | board_tick | щелчки реле табло | electromechanical display board clicking relays | 0.5 | 2 | 3 | World |
| 75 | интерфейс | карточка: наведение | `ui/card_choice_screen.gd` (фокус карты) | — | Нет | card_hover | тихий щелчок тумблера | small toggle switch click, quiet | 0.1 | 2 | 2 | UI |
| 76 | интерфейс | карточка: выбор | `ui/card_choice_screen.gd:204 choose` | — | Нет | card_pick | щелчок реле и короткий гул | heavy relay click with a short electric hum | 0.5 | 2 | 1 | UI |
| 77 | интерфейс | карта показана после сделки (очередь) | `ui/event_choice_screen.gd show_card` (`Events.card_shown`) | — | Сиг | card_shown | штамп выдачи | rubber stamp thump on paper | 0.4 | 1 | 3 | UI |
| 78 | интерфейс | выбор строки сделки, отдыха, замены | `ui/event_choice_screen.gd choose`, `ui/rest_choice_screen.gd:96`, `ui/upgrade_swap_screen.gd:119` | — | Нет | — | как № 76 | — | — | — | 2 | UI |
| 79 | интерфейс | магазин союзника: покупка | `run/meta_perks.gd:359` → `Events.meta_bought` | — | Сиг | shop_buy | счёты и штамп | wooden abacus beads clacking with a stamp thump | 0.6 | 2 | 2 | UI |
| 80 | интерфейс | магазин: не хватает лома | `run/director/purchases.gd:273 _buyable` (отказ) | — | Нет | shop_denied | глухой отказной щелчок | dull rejected button click, low buzz | 0.3 | 1 | 2 | UI |
| 81 | интерфейс | сброс прокачки | `Events.meta_reset` | — | Сиг | shop_reset | шелест страниц и штамп | papers shuffled and a stamp thump | 0.8 | 1 | 3 | UI |
| 82 | интерфейс | тетрадь учителя: страница | `ui/perk_shop_screen.gd` (archive_read) | — | Сиг | notebook_page | перелистывание страницы | notebook page turning, paper | 0.4 | 2 | 2 | UI |
| 83 | интерфейс | задание учителя выполнено | `run/teacher_tasks.gd:314` → `Events.teacher_task_done` | — | Сиг | task_done | звонок школьного звонка, коротко | short old school bell ring | 1.0 | 1 | 2 | UI |
| 84 | интерфейс | главное меню: перемещение и нажатие | `ui/main_menu.gd` (фокус, нажатие) | — | Нет | menu_move, menu_ok | тумблер / тяжёлый тумблер | small toggle switch click / heavy toggle switch thrown | 0.2 | 1 | 2 | UI |
| 85 | интерфейс | итог забега | `ui/end_screen.gd:58 show_summary` | — | Нет | run_end | щелчок радиоточки, долгое эхо отключения | old radio switching off with a fading tone | 1.5 | 1 | 2 | UI |
| 86 | интерфейс | пауза открыта | `ui/pause_overlay.gd set_paused` | — | Нет | — | без файла: фильтр на шине Master (11_sound) | — | — | — | 3 | UI |
| 87 | интерфейс | настройки: громкость эффектов | `ui/settings_screen.gd` (ползунок SFX) | — | Готов | fist_hit | проба громкости — любой файл эффектов | — | — | — | 3 | UI |

## Найдено по пути

1. **Синтезатор молчит.** Все заглушки `AudioDirector.play()` по герою, миру и интерфейсу беззвучны (`audio/synth` 0, §13.9). Это строки «С»: смерть героя, добивающий удар, оглушение, захват, бросок, зачистка комнаты, лифт, пресс цехов, отказ барабана.
2. **Два id без файла.** `rest_sigh` (отдых) и `strike_broken` (сорванный замах) уже вызываются через `SfxPlayer.play()`, но их нет в `SfxPlayer.SOUNDS`. Как только появятся файлы и строки — зазвучат.
3. **Семь активных модулей играют выстрел «Импульса».** «Таран», «Стимулятор», «Апперкот», «Ярость», «Перемотка», «Манекен» и «Четвёртое измерение» звучат `shot_wave` — их нет в `AudioDirector.SHOT_SOUNDS`. «Таран» и «Стимулятор» — в стартовом барабане, их слышно с первой комнаты.
4. **Пассивные аугментации и трофеи молчат все.** Ни одна из одиннадцати пассивных и четырёх пассивных трофеев не вызывает звука, когда срабатывает.
5. **Шагов нет совсем.** Ни события шага, ни покрытия пола в коде: место комнаты (лестница, вентиляция, квартиры, цеха, крыша, убежище) — путь забега, его и надо читать.
6. **У пропов нет материала.** `thing_broken` и `obstacle_broken` несут размер (`small`, `cover`, `bearing`), а не материал. Для звуков дерева, стекла, металла и керамики (№ 54–58) пропу нужна пометка материала — по `notes.md` ассета или по набору.

## Сколько звуков нужно по шинам

Считаются новые файлы по строкам «Нет», «С», «Сиг», «Id» и «Ф (заглушка)»; «Ф», «Готов» и строки без вариантов не считаются.

| Шина | Пр. 1 | Пр. 2 | Пр. 3 | Всего файлов |
| --- | --- | --- | --- | --- |
| Hero | 16 | 48 | 12 | 76 |
| World | 13 | 33 | 7 | 53 |
| UI | 5 | 19 | 2 | 26 |
| Всего | 34 | 100 | 21 | 155 |

Звуков (id) по приоритету: 1 — 14, 2 — 59, 3 — 14. Строки с несколькими id (№ 15, 63, 70, 84) — по файлу на каждый id.

## Формат

Как в [47_sounds.md](47_sounds.md): WAV 48 кГц, моно, 16 бит, пик −1 dBFS, атака в первом кадре, путь `game/audio/sfx/<группа>/<id>_<nn>.wav`, строка в `SfxPlayer.SOUNDS` и в `assets/audio/SOURCES.csv`. Звуки мира — позиционные (моно обязательно); героя и интерфейса — нет. Петли (№ 31, 72) требуют кода петли, как петли врагов.

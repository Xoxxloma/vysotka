# Комиксы: вступление и прорывы — раскадровки

> **Черновик.** Прорывы: план автора 26, пункт А2; основа — черновик `lead`, переписал `scriptwriter` 7 декабря 2026, правки критика. Вступление и общий стиль: задание 27, раздел 1 (`tasks/27_combined.md`). Источники — только `docs/story.md` и `docs/characters.md`; у каждой панели прорыва указано, откуда она взята. Чего нет в источниках — вопрос автору в конце, а не выдумка. Картинки генерирует автор; в игре пока кадры из движка и серые заглушки с подписью.

Решение автора (6 декабря): «сделаем через комиксы». Комиксы заменяют сцены прорывов на движке (задание 19, design.md §8яг.7). Задание 27 добавляет вступление перед первым пробуждением в подвале: вступление и прорывы — один комикс, в одном стиле.

**Когда какой** (§8яг: прохождение — падение ядра на крыше):

| Когда | Комикс | Файл |
| --- | --- | --- |
| «Новая игра», перед подвалом; повтор — из меню | 0. Вступление | `game/story/comics/intro_c.json` (вариант В, в игре); вариант Г без героя — черновик ниже (задание 49) |
| прохождение 1 | 1. «Перед делом» | `game/story/comics/before_the_job.json` |
| прохождение 2 | 2. «Дело» | `game/story/comics/the_job.json` |
| прохождение 3 | 3. «Кузов» | `game/story/comics/the_van.json` |
| прохождение 4 | 4. «Время» | `game/story/comics/the_time.json` |
| прохождение 5 | выбор на крыше, в самом мире (§8х.4, §8х.10); «очнуться» → 5. «Пробуждение», затем титры | `game/story/comics/wake.json` |
| прохождение 5, «остаться» | 6. «Остаться»: дом, потом реальность; дальше подвал | `game/story/comics/stay.json` |

## Стиль (задание 27, раздел 1)

Референс автора — комиксные вставки нуарного боевика нулевых:
- почти фотографические рисованные панели, жёсткие тени;
- подписи в рамках;
- **страница из 2–4 панелей**, панели открываются по одной.

Так сделаны и вступление, и все пять прорывов. Страниц из одной панели нет.

В описаниях для генерации — только приёмы, без названий игр, фильмов и художников. **Ракурсы свободные, как в нуарном комиксе,** без привязки к игровой камере (автор, 7 декабря 2026). Персонажи — по утверждённым концептам:
- Рыжий — `assets/characters/hero/concept.png`, лицо крупно не показываем;
- учитель — `assets/characters/teacher/concept_v3_1.png`;
- инженер — `assets/characters/engineer/concept_v1_1.png`;
- врач — `assets/characters/doctor/concept_v3_tech_eye_1.png`.

**Хвост запроса — вступление** (город, память Рыжего):

```
Style: painted photo-real graphic novel panel, noir, hard shadows, deep blacks, cold desaturated night palette. The city's technology glows dim amber; windows are warm or cold white. No red anywhere, no teal or cyan, no purple. The hero matches the approved hero concept, but his lenses do not glow. Leave clean empty space for a caption box but do not draw it. No text, no letters, no numbers, no speech balloons.
```

**Хвост запроса — вступление, вариант Г** (только город, героя нет; задание 49):

```
Style: painted photo-real graphic novel panel, noir, hard shadows, deep blacks, cold desaturated night palette. The city's technology glows dim amber; windows are warm or cold white. No red anywhere, no warning lights, no teal or cyan, no purple. Only the city and its residents: no lone hooded figure, no figure on a rooftop, no iron fists, no faces in close-up. Leave clean empty space for a caption box but do not draw it. No text, no letters, no numbers, no speech balloons.
```

**Хвост запроса — прорывы** (реальность):

```
Style: painted photo-real graphic novel panel, noir, hard shadows, deep blacks, cold desaturated night palette; warm incandescent light is the only warmth, and the three companions wear warm ochre tones. The city's technology — screens and small lights — glows dim amber, as in the game. Metal is grey steel. No red anywhere, no teal or cyan, no purple, no glowing outlines or rim light. Leave clean empty space for a caption box but do not draw it. No text, no letters, no numbers, no speech balloons.
```

Для панели 2.3 вместо «no purple» — «the only purple is the branching lightning discharge along his arm; the wall panel glows dim amber».

## Правила для всех комиксов

- **Без диалогов.** В прорыве не больше одной реплики. Во вступлении — только подписи-монолог Рыжего (в варианте Г — голос нижних этажей, «мы», героя нет совсем; задание 49). Голосов нет (story.md: голоса реального мира не используем): реплика — субтитр или надпись на самой панели.
- **Звука нет.** Голосов и звуков реального мира нет (задание 27, «Рамки для всех текстов»): комиксы — в тишине или под музыку автора, шумов места тоже нет.
- **Цвет:**
  - красного нет совсем;
  - фиолетовый — только разряд в «Деле», это и есть сбой;
  - **бирюзы у Рыжего нет — ни во вступлении, ни в прорывах: линзы и барабан не светятся** (автор, 7 декабря 2026, задание 27);
  - сигналов дома нет: ни табло, ни глаза, ни плакатов, ни голограмм;
  - тепло — только у реальности: лампа салона, фары, тёплая охра одежды троих (арт-библия §2). Ночь холодная;
  - янтарь — техника города и в реальности: экраны и огни, тусклые, как в игре (автор, 7 декабря 2026); в «Деле» янтарём горит панель умного дома (2.3, 2.4).
- **Облик:**
  - в каждом кадре должно читаться то, по чему троих узнают в подвале (story.md, «Подвал: трое»): у учителя очки с треснувшей линзой и бабочка из кабеля, у инженера механическая рука больше, чем у Рыжего, и сварочная маска на лбу, у врача перчатки водителя и куртка со светоотражающими полосами;
  - лицо Рыжего крупно не показываем;
  - **барабан в реальности — на шесть камор** (characters.md: «шесть камор, в каморах кассеты-отмычки»), серая сталь. Седьмой, фиолетовой, нет: проклятая камора — это психоз (story.md, «Механика = сюжет»);
  - **во вступлении барабана нет** — левой руки Рыжего на панелях не видно (автор, 7 декабря 2026): его собрали для дела, а дело открывают прорывы. В варианте Г героя на панелях нет вовсе (автор, 11 декабря 2026, задание 49).
- **Машина** — одна во всех прорывах: машина врача (story.md): старый ржавый фургон без опознавательных знаков, с кузовом сзади (автор, 7 декабря 2026). На черновых кадрах — `van_half`, как в сценах на движке. По §8х.10 фары в комиксах 1, 3 и 4 горят одинаково: по ним на крыше узнают свет.
- **Двор** — один и тот же (story.md: «тот же двор»). Панели 1.1, 3.1 и три кадра двора в «Времени» сняты с одной точки: меняются машина, время суток и люди. Это рифма: игрок узнаёт кадр.
- **Ночь.** Вступление и прорывы — ночью (автор, 7 декабря 2026: город ночью); день — только в кадрах 4.1 и 4.3 «Времени».
- **Длительность.** Панель прорыва — 2,5–4 с, прорыв целиком — 13–15 с без входа и затемнения (story.md: «несколько секунд»; сцены на движке были по 12–15 с, §8х.2). Панель вступления — 4–7 с, всё вступление — около минуты (задание 27). Пропуск — удержание E или Esc.

## Как устроено

Формат данных — проигрыватель `game-developer2`:
- комикс состоит из страниц, страница — из панелей;
- панели появляются по одной, камера показывает текущую крупно и едет по ней;
- в конце страницы камера отъезжает и показывает её целиком (`hold`).

Раскладка — по числу панелей или своя (`slot`). От неё зависит формат кадра для генерации:

| Раскладка | Где | Формат кадра |
| --- | --- | --- |
| 3 панели: широкая сверху, две под ней | вступление, стр. 1–2; «Пробуждение» | сверху 32:9, внизу 16:9 |
| 4 панели: широкая сверху, три под ней (`slot`) | «Перед делом», «Дело» | сверху 32:9, внизу 6:5 |
| 4 панели: сетка 2×2 | «Кузов», «Время» | 16:9 |
| 3 панели: высокая слева, две справа (`slot`) | вступление, стр. 3 | слева 5:7, справа 2:1 |

**Камера** — в словах формата: *неподвижно*; *наезд* к точке; *отъезд* от точки на всю панель; *проезд* от точки к точке; *резкий наезд* — наезд, потом кадр дрожит. Точки в описаниях («справа внизу») совпадают с точками камеры в JSON: композицию картинки нужно держать такой же.

**Вход и выход.**
- Вступление начинается из темноты и уходит в темноту. За ним сразу камера игры на Рыжем в подвале (story.md, «Начало игры»).
- Прорыв начинается с фиолетового распада кадра, как смерть, и кончается затемнением. После него — помехи, Рыжий приходит в себя в подвале (§8х.3).
- «Пробуждение» начинается из белого: экран уже залит светом фар.

---

## 0. Вступление

*Игрок узнаёт: город высоток, кто такой Рыжий — и что он не помнит, как оказался внутри.*

Сейчас игра начинается сразу в подвале (story.md, «Начало игры»). Вступление идёт перед этим при «Новой игре». Три страницы по три панели, чтение около минуты, пропуск удержанием E или Esc.

**Монолог** — голос Рыжего, подписи в рамках, одна-две на панель. Варианта два, выбирает автор:
- **А — «сухо»:** короткие утверждения, как в характере («одно-два слова»);
- **Б — «с усмешкой»:** те же факты с чёрной иронией.

Чего в монологе нет (задание 27): дела, команды, сообщников, машины, сбоя имплантов — это открывают прорывы. Лекции о мире нет: только то, что на панели, и мысль Рыжего о нём.

| # | Стр. | Размер | Что на панели | Камера | Подпись А | Подпись Б | с |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0.1 | 1 | широкая | Ночь, город с большой высоты: сотни сталинских высоток до горизонта. Свет — кварталами: один квартал горит, соседний тёмный. | проезд слева направо | «Сотни высоток. Сверху кажется — весь мир.» · «Может, так и есть.» | 7 |
| 0.2 | 1 | узкая | Улица у подножия высоток, сверху. Мёртвый дрон на мокром тротуаре, люди его обходят; экраны на стенах погасли, светит один. | наезд на дрон | «Техника встала. Свет — кварталами, как повезёт.» | 5 |
| 0.3 | 1 | узкая | Подворотня под фонарём: худой человек держится за голову, дешёвый имплант у виска в изоленте сыплет искрами. Прохожие не оборачиваются. | наезд на висок | «Железо в голове у каждого. Хорошее — у тех, кто повыше.» · «У нас — какое по карману. Не все с ним в своём уме.» | 7 |
| 0.4 | 2 | широкая | Рыжий на краю крыши, спиной к нам, капюшон. Под ним город. | медленный наезд | «Вор. С улиц. Всю жизнь.» · «Лез туда, куда не лезут: по трубам, по лестницам, на крыши.» | 7 |
| 0.5 | 2 | узкая | Крупно: его руки на ржавом парапете — старые железные кулаки, сбитая кожа, под ней сталь. | неподвижно | «Кличка — Рыжий. Не за волосы. За ржавчину.» | 5 |
| 0.6 | 2 | узкая | С крыши вдаль: высотки, ряд за рядом, края нет. | проезд к горизонту | «Залезь повыше — увидишь, где кончается.» · «Я залезал. Не кончается.» | 6 |
| 0.7 | 3 | высокая, во всю высоту | Одна высотка из всех, со шпилем, во весь рост; окна почти все тёмные. | проезд сверху вниз, от шпиля к подножию | «Высотка как высотка. Сотни таких.» | 5 |
| 0.8 | 3 | узкая | Подножие той же высотки: тяжёлая дверь, у земли подвальное окно, внутри черно. | наезд в темноту двери | «Как вошёл — не помню.» | 5 |
| 0.9 | 3 | узкая | Почти чёрная панель: темнота подвала, у нижнего края тонкая полоска света, как из-под двери. | неподвижно | «Дальше — темно.» | 4 |

Каждая страница в конце показывается целиком, 1.5 с. Всего около 55 с. Потом затемнение, и игра начинается с подвала.

**Откуда:**
- город, 2091 год, половина техники не работает, импланты у всех, дешёвые сводят с ума — story.md («Мир — правда»);
- свет кварталами — story.md («интернет жив только очагами»);
- вор с улиц, бедный — story.md («Герой — правда»);
- кличка — от ржавчины старых железных кулаков, story.md («Имена»);
- «лез туда, куда другие не лезут» и крыша, с которой хотел увидеть, где кончается город, — characters.md («Прошлое», Рыжий);
- «не помнит, как попал» — story.md («Психоз — во что играет игрок»).

Мёртвый дрон и человек с имплантом — то, как показан мир на панели, а не новый факт. Дрон взят из арт-библии («сломанный дрон», техника эпохи AGI).

**Для генерации**
1. *32:9.* A night panorama seen from very high above: hundreds of monumental Stalinist skyscrapers with stepped tiers and spires stretch to the horizon in every direction. Electricity survives only in patches — one district glows with dim amber screens and lit windows, the next is completely dark. Smog hangs low between the towers under a starless sky.
2. *16:9.* A street canyon at the foot of the skyscrapers, seen from above at a steep angle. A dead delivery drone lies broken on the wet pavement and people in worn coats walk around it without looking. The screens on the walls are dark except one that still glows dim amber, reflected in the puddles.
3. *16:9.* A narrow alley under a single cold streetlight. A thin man in a worn jacket leans against the wall clutching his head; a cheap implant patched with electrical tape at his temple throws a few cold white sparks. People passing the mouth of the alley do not turn their heads.
4. *32:9.* The hero, seen from behind and slightly above, crouches on the edge of a skyscraper roof at night, his pale hood up, looking out over the endless city. A rusty parapet and the top of a fire escape ladder beside him; his left forearm is out of frame. The city lights below are scattered and patchy.
5. *16:9.* Close-up of two old iron fists resting on a rusted parapet: scraped skin over grey steel knuckles, cheap and repaired many times. Hard light from one distant lamp, the rest in deep shadow.
6. *16:9.* The view from the rooftop toward the horizon: skyscraper after skyscraper, row after row, no edge and no open land. The farthest towers fade into the smog.
7. *5:7, tall.* One Stalinist skyscraper singled out from the rest: a stepped tower with a spire filling the full height of the frame, almost every window dark. The neighbouring towers are only black shapes around it.
8. *2:1.* The foot of the same skyscraper, close: heavy old entrance doors and a low basement window at ground level, all dark inside. Wet stone and one weak lamp above the door.
9. *2:1.* Almost total darkness — the black of a basement, with only a faint thin line of light along the bottom edge, like the gap under a door.


### Вариант В — связный рассказ (третья редакция)

Автор о варианте Б (7 декабря 2026): «это очень рвано и абстрактно. У нас есть прописанная библия, которая описывает мир. Мы можем её уместить в рассказ с самого начала, иначе откуда игрок узнает, что за сеттинг». Первая редакция В читалась как справка. Вторая (по навыкам sw-dialogue и sw-scene-craft) — «читается уже лучше, но всё равно какой-то обрывок. „Привычка воровская“ звучит просто отвратительно».

Третья редакция:
- рамки «проверить, что при мне / всё при мне» больше нет;
- **нуарная закадровая речь**: длинные связные фразы, одна тянет за собой следующую, абзац вытекает из абзаца («…построенных на века, — Союз разваливаться не собирался» → «И не развалился: он сделал себе ИИ…»);
- короткая фраза — только как удар, их две: «Нас, внизу, откатывать было некуда.» и последняя «А дальше — темнота.»;
- мир рассказан глазами человека снизу: «за нас и раньше думали другие», «лечат это за деньги, а денег внизу нет».

Панели 7–8 — вариант Б из трёх, выбор автора («Я и есть те самые „мы“…», «Кулаки я давно поставил железные…»): без анкеты и перечня, движение от форточек к крышам ведёт прямо в 9.

12 панелей на 4 страницах, около 1 мин 35 с. Файл — `game/story/comics/intro_c.json`, подписи — `COMIC_INTRO_C_<панель>_<N>`.

| # | Стр. | Размер | Что на панели | Камера | Подписи | с |
| --- | --- | --- | --- | --- | --- | --- |
| В.1 | 1 | широкая | Ночь, город с большой высоты: сотни сталинских высоток до горизонта, свет кварталами. | проезд слева направо | «Этот город целиком видно только с крыши: сотни сталинских высоток до горизонта, построенных на века, — Союз разваливаться не собирался.» | 7.5 |
| В.2 | 1 | узкая | Огромный машинный зал эпохи ИИ: ряды вычислительных шкафов под сводами с гербом, холодный белый свет, крошечные люди. | наезд | «И не развалился: он сделал себе ИИ, чтобы тот думал за него, а ИИ вырос и стал думать лучше всех людей вместе.» · «Внизу этого почти не заметили: за нас и раньше думали другие.» | 10 |
| В.3 | 1 | узкая | Город сверху под резким холодным белым светом бесчисленных экранов на фасадах. | наезд | «А потом он довёл мир до катастрофы — какой именно, во дворах рассказывают каждый по-своему, и я давно перестал выбирать, кому верить.» | 7.5 |
| В.4 | 2 | широкая | Та же панорама, что В.1, с той же точки, но тёмная: ни окна, ни экрана. | проезд справа налево | «Его отключили, и вместе с ним встало всё, что на нём держалось: мир откатился в технике лет на пятьдесят.» · «Нас, внизу, откатывать было некуда.» | 9 |
| В.5 | 2 | узкая | Улица: мёртвый дрон на мокром тротуаре, стоящий лифт в подъезде; экраны погасли, под единственным живым, тускло-янтарным, тесно стоят люди. | наезд на людей у экрана | «Теперь половина техники стоит, а сеть ловится очагами, и там, где она ловится, всегда толпа.» · «Мир, говорят, пытается устоять, и пока высотки стоят, в это можно верить.» | 10 |
| В.6 | 2 | узкая | Подворотня под фонарём: худой человек держится за голову, дешёвый имплант у виска в изоленте сыплет искрами. | наезд на висок | «Импланты теперь у всех, только у тех, кто живёт повыше, они хорошие, а у нас — дешёвые и палёные, и от таких сходят с ума.» · «Лечат это за деньги, а денег внизу нет.» | 9.5 |
| В.7 | 3 | широкая | Рыжий на краю крыши, спиной к нам, капюшон. Под ним город. Левой руки не видно. | медленный наезд | «Я и есть те самые «мы»: подростком лазил в чужие форточки, потом — туда, куда за мной никто не полезет, по трубам и пожарным лестницам до самых крыш.» | 8 |
| В.8 | 3 | узкая | Крупно: его руки на ржавом парапете — старые железные кулаки, рыжие от ржавчины, сбитая кожа. | неподвижно | «Кулаки я давно поставил железные, дешёвые, чтобы лазить и драться, и от их ржавчины меня прозвали Рыжим.» | 7.5 |
| В.9 | 3 | узкая | С крыши вдаль: высотки, ряд за рядом, края нет. | проезд к горизонту | «С крыш я всё хотел разглядеть, где кончается город, но за последней высоткой всегда начиналась следующая.» | 6.5 |
| В.10 | 4 | высокая, во всю высоту | Одна высотка из всех, со шпилем, во весь рост; окна почти все тёмные. | проезд от шпиля к подножию | «Одна из них ничем не отличалась от сотен других — та же лепнина, те же тёмные окна, тот же шпиль.» | 6 |
| В.11 | 4 | узкая | Подножие той же высотки: тяжёлая дверь, у земли подвальное окно, внутри черно. | наезд в темноту двери | «Как я в неё вошёл, не помню: сколько ни пытаюсь, память обрывается раньше, чем я дохожу до двери.» | 6 |
| В.12 | 4 | узкая | Почти чёрная панель: темнота, у нижнего края тонкая полоска света, как из-под двери. | неподвижно | «А дальше — темнота.» | 3 |

Каждая страница в конце показывается целиком, 1 с. Потом затемнение, и игра начинается с подвала.

**Откуда:**
- Союз не распался; создал ИИ, тот вырос в AGI и привёл мир к катастрофе; его отключили, мир откатился в технике на 50 лет; сейчас пик кризиса: половина техники не работает, интернет жив очагами, мир пытается устоять — story.md, «Мир — правда»; concept.md, «Сеттинг»;
- сотни сталинских высоток до горизонта — там же;
- импланты у всех, дешёвые и палёные сводят с ума, лечение дорогое — там же («Импланты — болезнь бедных»);
- вор всю жизнь, с улиц, бедный — story.md, «Герой — правда»; кличка — от ржавчины старых железных кулаков, story.md, «Имена»;
- «лез туда, куда другие не лезут», подростком — форточником, первые дешёвые железные кулаки «поставил, чтобы лазить и драться», крыша, с которой хотел увидеть, где кончается город, — characters.md, «Прошлое», Рыжий;
- как попал в высотку — не помнит — story.md, «Психоз — во что играет игрок».

Не факты, а голос и тон:
- высотки «построены на века» и «Союз разваливаться не собирался»;
- «за нас и раньше думали другие», «нас, внизу, откатывать было некуда», «я давно перестал выбирать, кому верить»;
- «память обрывается раньше, чем я дохожу до двери» — так звучит «не помнит, как попал».

Что за катастрофа, библия не говорит, поэтому Рыжий этого не рассказывает. Зал с машинами и белый свет — постановка кадра. Холодный белый — цвет техники старой власти, партийного AGI (арт-библия, «Три слоя времени»).

Чего нет, как и раньше:
- дела, команды, сообщников, машины врача;
- сбоя его собственных имплантов: «дешёвые» — о его старых кулаках, а сходят с ума «от таких» вообще;
- ни слова о том, что дом — психоз;
- слова «машина» — разум назван «ИИ».

**Для генерации**
1. *32:9.* A night panorama seen from very high above: hundreds of monumental Stalinist skyscrapers with stepped tiers and spires stretch to the horizon in every direction. Electricity survives only in patches — one district glows with dim amber screens and lit windows, the next is completely dark. Smog hangs low between the towers under a starless sky.
2. *16:9.* A vast Soviet machine hall of the AI era: endless rows of tall standardized computing cabinets with stencilled inventory numbers under a monumental vaulted ceiling bearing a state emblem in relief. Everything is lit by cold neutral white light, no blue tint. A few tiny figures in work coats stand dwarfed at the far end.
3. *16:9.* The skyline of Stalinist skyscrapers from above under a harsh cold neutral white glare: the screens on every facade shine at once with the same blank white light. Long hard shadows fall across empty streets.
4. *32:9.* The same night panorama as panel 1, from exactly the same viewpoint, but completely dark: no lit window and no screen anywhere, only the silhouettes of towers and spires against a slightly lighter sky.
5. *16:9.* A street at the foot of the skyscrapers at night. A dead delivery drone lies broken on the wet pavement, a stopped lift stands open and dark in a doorway, and the wall screens are dark, except one dim amber screen on a corner; under it a small crowd in worn coats stands close together, faces lit by it, some holding up old handheld devices.
6. *16:9.* A narrow alley under a single cold streetlight. A thin man in a worn jacket leans against the wall clutching his head; a cheap implant patched with electrical tape at his temple throws a few cold white sparks. People passing the mouth of the alley do not turn their heads.
7. *32:9.* The hero, seen from behind and slightly above, crouches on the edge of a skyscraper roof at night, his pale hood up, looking out over the endless city. A rusty parapet and the top of a fire escape ladder beside him; his left forearm is out of frame. The city lights below are scattered and patchy.
8. *16:9.* Close-up of two old iron fists resting on a rusted parapet: scraped skin over steel knuckles gone reddish with rust, cheap and repaired many times. Hard light from one distant lamp, the rest in deep shadow.
9. *16:9.* The view from the rooftop toward the horizon: skyscraper after skyscraper, row after row, no edge and no open land. The farthest towers fade into the smog.
10. *5:7, tall.* One Stalinist skyscraper singled out from the rest: a stepped tower with a spire filling the full height of the frame, almost every window dark. The neighbouring towers are only black shapes around it.
11. *2:1.* The foot of the same skyscraper, close: heavy old entrance doors and a low basement window at ground level, all dark inside. Wet stone and one weak lamp above the door.
12. *2:1.* Almost total darkness, with only a faint thin line of light along the bottom edge, like the gap under a door.


### Вариант Г — только город, без героя (задание 49, черновик)

Автор (11 декабря 2026): «я хочу сделать вступление без ГГ / все виды комиксов это о городе с фоновыми словами / так чтобы если мы переделаем дизайн гг или еще что не нужно было бы менять». Задание — `docs/tasks/49_intro_lore.md`. Хронология и высотки-коммуны — `docs/lore/union_2091.md`, разделы 3 и 6.

- **На картинках только город:** стройка, столовая коммуны, коридор ячеек, цех, машинный зал, проходная, высотка, подвал. Героя нет нигде: ни силуэта, ни рук, ни фигуры на крыше. Люди на панелях — жильцы, толпой и издали, без лиц крупно.
- **Голос — нижние этажи, «мы», а в конце «я».** Почти до конца говорит безымянный житель низа: «мы живём внизу, во дворах и гаражах», «у нас — дешёвые и палёные», «вот мы туда и лазим». На последней странице он называет себя (решение lead по вопросу критика: автор убрал изображение героя, знание о нём остаётся): «Я и есть те самые «мы»» — вор, лазил по крышам, не помнит, как вошёл в эту высотку. О внешности героя нет ни слова: ни кулаков, ни ржавчины, ни роста, ни капюшона, ни барабана. Сменится облик героя — подписи останутся. Тон тот же, что у одобренного В. Подписи В.6, В.7, В.11 и В.12 перешли в Г слово в слово. **Задание 116 (автор, 24 декабря):** шесть подписей — Г.5 первая, обе Г.7, обе Г.8, Г.10 первая — переписаны и теперь объясняют, почему в высотках всё работает, а людей нет (`docs/tasks/116_lore.md`). В.3 получила год вместо «потом» и «в каждой высотке» вместо «во дворах» (автор: «не во дворах, а в коммунах-высотках»), её конец «и я давно перестал выбирать, кому верить» стал «и кому верить, решай сам». В.10 теперь в настоящем времени, и перед ней строка о 2091 годе.
- **Порядок — по годам:** высотки-коммуны (1950-е–2050-е) → первый ИИ (~2060) → AGI (2071) и чипы в головах, старую технику списали → катастрофа (2080) → отключили, но в каждой высотке остался его кусок → дома затихали, целы те, у кого чипа нет → импланты → 2091, вылазки → одна высотка из сотен → кто говорит: вор с крыш, который не помнит, как вошёл → темнота.
- **Рифмы.** Г.1 и Г.7 сняты с одной точки: в Г.1 стройка под прожекторами, в Г.7 та же высотка достроена, и темно во всём массиве. «Отбой» в Г.7 стоит под погасшим городом: темнота читается как команда. Очередь под дождём в Г.8 — те, кто живёт внизу.
- **Стиль 48.7:** связная речь, в каждом предложении от трёх слов, нет «не X, а Y» и «дефицита», о психозе ни слова. Проверка — `.logs/scriptwriter/intro_g.py`.
- **Раскладка как у В:** 4 страницы по 3 панели, на стр. 1–3 широкая сверху и две под ней, на стр. 4 высокая слева и две справа. Новый файл можно собрать из `intro_c.json`, поменяв подписи, заглушки и время. Ключи подписей и файл назовёт lead; предложение — `COMIC_INTRO_D_<панель>_<N>`, `intro_d.json`.
- **Длительность:** около 2 мин (у В — 1 мин 35 с). Мира в Г больше: коммуны, ИИ и AGI по годам, почему откат, ячейки, и в конце — кто говорит. Темп у всех панелей один, около 18 знаков в секунду, как у В. Если нужно короче, без Г.3 выходит на 6,5 с меньше, без второй подписи Г.10 — на 5 с.

| # | Стр. | Размер | Что на панели | Камера | Подписи | с |
| --- | --- | --- | --- | --- | --- | --- |
| Г.1 | 1 | широкая | Ночь, стройка массива с большой высоты: ряды готовых сталинских высоток с горящими окнами до горизонта, на первом плане недостроенная высотка того же проекта в лесах, два башенных крана, прожекторы. | проезд слева направо | «Сто лет, с пятидесятых годов прошлого века, Союз строил этот город по одному проекту, высотку за высоткой, и разваливаться не собирался.» | 8 |
| Г.2 | 1 | узкая | Столовая коммуны на нижнем этаже высотки, вечерняя смена: длинные столы рядами, сотни жильцов в рабочей одежде едят разом, на дальней стене мозаика со строителями, часы над раздачей. | наезд на раздачу | «Люди ехали к заводам быстрее, чем росли улицы, и город поставили вертикально: в каждой высотке-коммуне свои столовая, поликлиника, школа и клуб.» | 8.5 |
| Г.3 | 1 | узкая | Коридор жилого этажа: одинаковые двери ячеек с пустыми табличками уходят в точку схода, вдоль стены трубы пневмопочты, лампы горят через одну. Людей нет. | наезд в глубину коридора | «Квартира по проекту называлась жилой ячейкой, и таких ячеек в каждой высотке были тысячи, одинаковых, как соты.» | 5.9 |
| Г.4 | 2 | широкая | Рабочий этаж внутри высотки: лепной карниз над низким потолком, длинные ряды станков, у каждого рабочий, от затылка к станку тянется кабель. Над рядами — казённые ИИ-модули с тусклыми янтарными огнями. Сверху, рабочие мелкие и одинаковые. | проезд вдоль ряда | «План считали люди и ЭВМ, пока в 2060-м не появился первый ИИ: думать он ещё не умел, зато считал быстрее всех.» · «Он посчитал дорогу на работу простоем, перенёс заводы в те же высотки и подключил рабочих к станкам вместо датчиков.» (вторая — с 7.0 с) | 13 |
| Г.5 | 2 | узкая | Машинный зал эпохи AGI: ряды вычислительных шкафов под сводами с гербом, холодный белый свет, крошечные люди (= В.2). | наезд | «В 2071-м ИИ вырос в AGI, и людям в голову поставили чипы: железо слушалось, с ума никто не сходил, и все были довольны.» · «Ему отдали всё, а старые станки, ЭВМ и ручное управление за десять лет списали и разобрали за ненадобностью.» (с 7.9 с) | 13.5 |
| Г.6 | 2 | узкая | Город сверху под резким холодным белым светом всех экранов на фасадах (= В.3). | наезд | «А в 2080-м он довёл мир до катастрофы: какой именно, в каждой высотке рассказывают по-своему, и кому верить, решай сам.» | 6.4 |
| Г.7 | 3 | широкая | Та же точка, что Г.1: высотка из лесов достроена, кранов нет, во всём массиве ни окна, ни экрана — только силуэты шпилей (как В.4). | проезд справа налево | «Его отключили, но в каждой высотке остался его кусок, и дом зажил дальше, как до отключения: смена, обед, отбой, точно по часам.» · «И людей завёл вместе со станками.» (с 8.1 с) | 9.5 |
| Г.8 | 3 | узкая | Проходная высотки ночью: тяжёлая дверь с пустой табличкой номера, турникет с тускло-янтарным считывателем, стеклянная будка коменданта с настольной лампой и толстой раскрытой книгой списка; за турникетом тихая очередь жильцов с карточками пайка. | наезд на книгу списка | «Чипы в головах слушались его по-прежнему, и дома затихали по одному: свет горит, станки работают, а людей внутри уже нет.» · «Целы остались те, кому чипа не досталось. Мы живём внизу, во дворах и гаражах.» (с 7.8 с) | 12 |
| Г.9 | 3 | узкая | Подворотня под фонарём: немолодой небритый человек держится за голову, дешёвый имплант у виска в изоленте сыплет искрами, прохожие не оборачиваются (= В.6; человек старше, чтобы его не приняли за героя). | наезд на висок | «Импланты теперь у всех, только у тех, кто живёт повыше, они хорошие, а у нас — дешёвые и палёные, и от таких сходят с ума.» · «Лечат это за деньги, а денег внизу нет.» (с 7.4 с) | 8.9 |
| Г.10 | 4 | высокая, во всю высоту | Одна высотка из всех, со шпилем, во весь рост; окна почти все тёмные (= В.10). | проезд от шпиля к подножию | «Сейчас 2091 год. Наверху полные склады, внизу пустые тарелки, вот мы туда и лазим.» · «Одна из них ничем не отличается от сотен других: та же лепнина, те же тёмные окна, тот же шпиль.» (с 7.8 с) | 13 |
| Г.11 | 4 | узкая | Подножие той же высотки: тяжёлая дверь, у земли подвальное окно, внутри черно (= В.11). | наезд в темноту двери | «Я и есть те самые «мы»: подростком лазил в чужие форточки, потом — туда, куда за мной никто не полезет, по трубам и пожарным лестницам до самых крыш.» · «Как я в неё вошёл, не помню: сколько ни пытаюсь, память обрывается раньше, чем я дохожу до двери.» (с 9.2 с) | 14 |
| Г.12 | 4 | узкая | Почти чёрная панель, у нижнего края тонкая полоска света, как из-под двери (= В.12). | неподвижно | «А дальше — темнота.» | 3 |

Каждая страница в конце показывается целиком, 1 с. Всего около 2 мин. Потом затемнение, и игра начинается с подвала.

**Откуда:**
- сто лет индустриализации, один проект, высотки-коммуны и жилые ячейки, почему всё в одном доме — `docs/lore/union_2091.md`, раздел 3 (задание 49); story.md, «Мир — правда»;
- Союз не распался; ИИ ~2060, AGI 2071, катастрофа 2080; чипы и осколки в высотках — story.md, «Мир — правда»; лор, раздел 6;
- первый ИИ перенёс заводы в высотки и подключил рабочих вместо датчиков — лор, разделы 3 и 6; `NOTE_17` (провод в затылке), `NOTE_20` («двадцать лет я тут»); characters.md, «Прошлое», инженер;
- AGI отдали всё, старую технику за десять лет списали — лор, раздел 6 (задание 49, замечание автора); story.md, «Мир — правда»;
- какая катастрофа — в каждой высотке рассказывают своё — лор, раздел 5 (три слуха);
- дома затихали по одному, люди без чипов живут внизу, вылазки — лор, раздел 3 (задание 116);
- импланты, дешёвые сводят с ума, лечение за деньги — story.md, «Мир — правда»;
- вор с улиц, подростком форточник, потом по трубам и пожарным лестницам до крыш; не помнит, как вошёл, — подписи В.7 и В.11, выбор автора; story.md, «Герой — правда» и «Психоз — во что играет игрок»; characters.md, «Прошлое», Рыжий.

Чего нет:
- героя на картинках и его внешности в подписях; «я» — только на последней странице, о том, кто он;
- дела, команды, сообщников, машины врача;
- ни слова о том, что дом — психоз;
- слова «машина» в подписях: разум назван «ИИ» и «AGI», как в В.

**Что из В идёт в Г.** Картинок вступления в проекте пока нет: В играется на серых заглушках. Повторно идут описания для генерации и часть подписей.

| В | В Г | Что поменять |
| --- | --- | --- |
| В.2 машинный зал | Г.5 | ничего |
| В.3 город под белым светом экранов | Г.6 | ничего |
| В.4 тёмная панорама | Г.7 | точка съёмки та же, что у Г.1 (стройка) |
| В.6 подворотня, имплант | Г.9 | человек старше, небритый: чтобы не путали с героем |
| В.10 одна высотка | Г.10 | ничего |
| В.11 подножие, дверь | Г.11 | ничего; подпись В.11 — тоже |
| В.12 полоска света | Г.12 | ничего |
| В.1, В.5, В.9 | — | город без героя, в Г не вошли; в запасе |
| В.7, В.8 | — | на них герой; подпись В.7 перешла в Г.11, картинка — нет |

Новые описания: Г.1, Г.2, Г.3, Г.4, Г.8.

**Для генерации** (хвост — «вступление, вариант Г» в начале файла)
1. *32:9.* A night panorama from very high above over a Soviet city being built: rows of finished monumental Stalinist skyscrapers with stepped tiers and spires stretch to the horizon, their windows lit warm and cold white. In the foreground a half-built skyscraper of the same design stands in scaffolding, with two tower cranes over it and harsh white floodlights on the site. Smog hangs low between the towers.
2. *16:9.* A vast communal dining hall on a lower floor of a Stalinist skyscraper in the evening: long tables in rows, hundreds of residents in work clothes eating at the same time, a monumental mosaic of builders and workers on the far wall, tall dark windows, a big round clock above the serving counter. Dim warm light; nobody looks at the viewer.
3. *16:9.* A long residential corridor inside a Stalinist skyscraper: identical apartment doors with small blank number plates recede to a vanishing point, pneumatic mail tubes run along the wall, every other ceiling lamp is out. Worn parquet, peeling paint, no people.
4. *32:9.* A factory floor inside a Stalinist skyscraper, seen from a high angle: a stucco cornice under a low ceiling, long rows of heavy machine tools, and at every machine a worker standing still with a cable running from the back of the head into the machine. Standardized Soviet computing modules with blank stencilled plates and dim amber indicators hang above the rows. The workers are small and identical.
5. *16:9.* A vast Soviet machine hall of the AGI era: endless rows of tall standardized computing cabinets with stencilled inventory numbers under a monumental vaulted ceiling bearing a state emblem in relief. Everything is lit by cold neutral white light, no blue tint. A few tiny figures in work coats stand dwarfed at the far end.
6. *16:9.* The skyline of Stalinist skyscrapers from above under a harsh cold neutral white glare: the screens on every facade shine at once with the same blank white light. Long hard shadows fall across empty streets.
7. *32:9.* Exactly the same viewpoint as panel 1, years later: the half-built skyscraper is finished and the cranes are gone, and the whole city is completely dark — no lit window and no screen anywhere, only the silhouettes of towers and spires against a slightly lighter sky.
8. *16:9.* The entrance hall of a Stalinist skyscraper at night: heavy old doors with a small blank number plate, a steel turnstile with a dim amber card reader, a commandant's glass booth with a desk lamp and a thick open ledger. Behind the turnstile a quiet queue of residents in worn coats holds ration cards, lit only by the lamp.
9. *16:9.* A narrow alley under a single cold streetlight. A grey-stubbled middle-aged man with a bare head (no hood, no bandana, no goggles) in a worn jacket leans against the wall clutching his head; a cheap implant patched with electrical tape at his temple throws a few cold white sparks. People passing the mouth of the alley do not turn their heads.
10. *5:7, tall.* One Stalinist skyscraper singled out from the rest: a stepped tower with a spire filling the full height of the frame, almost every window dark. The neighbouring towers are only black shapes around it.
11. *2:1.* The foot of the same skyscraper, close: heavy old entrance doors and a low basement window at ground level, all dark inside. Wet stone and one weak lamp above the door.
12. *2:1.* Almost total darkness, with only a faint thin line of light along the bottom edge, like the gap under a door.

**Решено автором:** героя убираем только из пролога («я имел в виду только пролог, там убрать изображения ГГ»). Шесть других комиксов задание 49 не трогает. Идея показать их глазами Рыжего отложена на потом — `docs/tasks/49_intro_lore.md`.

---

## 1. «Перед делом»

*Игрок узнаёт: у него есть команда, и они шли на дело.*

Одна страница: широкая сверху и три под ней.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 1.1 | широкая сверху | Ночь. Двор между сталинскими высотками, высотки до горизонта. Во дворе — машина с горящими фарами. | медленный наезд на машину | — | 3.5 |
| 1.2 | внизу слева | Учитель на заднем сиденье над бумажным планом квартиры; на плане карандашом обведён квадратик — сейф. Рация на колене. | наезд на план | — | 3 |
| 1.3 | внизу посередине | Механическая рука инженера держит руку Рыжего и проворачивает барабан: шесть камор, в них кассеты-отмычки. | наезд на барабан | — | 3 |
| 1.4 | внизу справа | Зеркало заднего вида: в нём глаза врача за рулём и трое сзади — учитель над планом, инженер над барабаном, Рыжий в капюшоне. | отъезд от зеркала на весь кадр | — | 3.5 |

Страница в конце — целиком, 1.5 с. Кадр 1.3 нужен репликам троих после прорыва 1: инженер отвечает на него («Чего ты так на барабан смотришь?», characters.md). План с обведённым сейфом и барабан рядом читаются как дело.

**Откуда:**
- 1.1 — story.md («ночь, двор между высотками, машина»), фары — §8х.10;
- 1.2 — story.md («учитель над планом», «лист плана учителя»), рация и «где сейф» — characters.md («Учитель — В ночь дела»);
- 1.3 — story.md, шесть камор и кассеты — characters.md («Инженер — В ночь дела»);
- 1.4 — постановка; люди и места — story.md («врач за рулём»).

**Для генерации**
1. *32:9.* A night courtyard enclosed by monumental Stalinist skyscrapers, seen steeply from a high window of a neighbouring tower, more towers behind them to the horizon; few windows are lit. Wet asphalt and one cold street lamp by the wall. A single old rusty van with no markings and a cargo body at the back stands right of centre in the lower half with both headlights on, throwing warm beams across the asphalt.
2. *6:5.* Inside the van at night, from slightly above: a short intellectual in a patched tweed jacket, a bow tie made of cable and glasses with one cracked lens leans over a paper floor plan of an apartment. One small square on the plan is circled again and again in pencil. A handheld radio rests on his knee; dim warm cabin light.
3. *6:5.* Close-up inside the van: a huge mechanical arm of grey steel holds the hero's left forearm and turns the drum mounted on it — a steel disc with six chambers, a lockpick cassette in each, nothing glowing. The hero's old iron fist is clenched, scraped skin over steel; his face is out of frame. At the edge, a welding mask pushed up on a big man's forehead.
4. *6:5.* Over the driver's shoulder: in the rear-view mirror at the centre, the driver's eyes with a small implant beside one of them, and behind them the back of the van — the bespectacled man over his plan, the big man bent over the hero's arm, the hero in a pale hood with his face in shadow. The driver's gloved hand on the wheel and a sleeve with a reflective stripe frame the mirror; warm light inside, night outside.

## 2. «Дело»

*Игрок узнаёт: на деле он сломался, и отсюда «посторонний».*

Одна страница: широкая сверху и три под ней.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 2.1 | широкая сверху | Ночь. Богатая квартира в настоящей высотке. Рыжий у сейфа, врач у двери, инженер у щитка. В шкафах за стеклом — старая техника. | медленный наезд на Рыжего | — | 3.5 |
| 2.2 | внизу слева | Крупно: барабан у замка сейфа провернулся и искрит. | наезд на барабан | — | 2.5 |
| 2.3 | внизу посередине | По руке бежит белый шум, Рыжий падает навзничь. Вверху на стене загорается панель умного дома. | резкий наезд на панель | «Обнаружен посторонний» (`SCENE_JOB_LINE`) — надписью на панели, когда камера доехала (с 1.2 с, 2.5 с на экране) | 4 |
| 2.4 | внизу справа | Врач и инженер выносят Рыжего за дверь. Сейф закрыт. | проезд от сейфа к двери | — | 3.5 |

Страница в конце — целиком, 1.5 с. Комикс кончается выносом: сломался — и стал посторонним.

**Расходится с лором (автор, 24.12):** дело шло в аппаратной с узлом дома, а нарисована богатая квартира. Перерисовка панелей 2.1–2.4 — после слова автора.

**Откуда:**
- 2.1 — story.md (квартира, кто где; учитель «знал квартиру и цену старой техники»); вещи на полках — characters.md (музей учителя: «приёмник, арифмометр, плёночный фотоаппарат»; его купил хозяин квартиры «для интерьера»);
- 2.2 — story.md («дешёвый барабан искрит»), characters.md («барабан провернулся, заискрил»);
- 2.3 — story.md (разряд, падение, умный дом квартиры: «Обнаружен посторонний»);
- 2.4 — story.md («врач и инженер выносят его»), characters.md («дело сорвалось, ушли ни с чем»).

Искры в 2.2 белые: янтарь панели в 2.3 — первый сигнал дома.

**Для генерации**
1. *32:9.* A rich apartment in a Stalinist skyscraper at night, a wide shot from a dark corner of the room a little above head height: moulded ceiling, parquet, carpet, heavy curtains, tall windows full of city lights, glass cabinets displaying old technology as decor — a valve radio, a mechanical calculator, a film camera. Lower left, the hero kneels at a safe set into the wall; a lean man in a jacket with reflective stripes stands by the front door looking out; in the hall a big man with a mechanical arm works at an open electrical panel. The chandelier is off — the only light is the cold glow of the city through the windows.
2. *6:5.* Close side view: the hero's left forearm presses the six-chamber drum against the lock of an expensive steel safe door. The drum has just turned and a burst of white and pale yellow sparks sprays from one chamber. His iron fist is clenched.
3. *6:5.* From above: the hero falls backwards onto the parquet as a branching purple lightning discharge crawls up his arm from the drum to the shoulder. High on the wall above him a flat smart-home panel lights up with a dim, even amber glow, its screen blank. The last sparks die on the floor.
4. *6:5.* From above: the big man with the mechanical arm holds the unconscious hero under the arms, the lean man in the reflective-striped jacket holds his legs, and they carry him toward an open door onto a dark staircase at upper right. The hero's arm with the drum hangs limp. At lower left the safe stands closed, nothing taken; the smart-home panel on the wall still glows dim amber.

## 3. «Кузов»

*Игрок узнаёт: он не в высотке, а трое из подвала — его люди.*

Одна страница 2×2.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 3.1 | слева вверху | Тот же двор, тот же кадр, что 1.1. Вместо машины — её ржавый остов на кирпичах. Фары горят. | медленный наезд на остов | — | 3.5 |
| 3.2 | справа вверху | Остов через открытую боковую дверь. Рыжий в автомобильном сиденье под капельницей, над ним врач. Инженер у капота, учитель у окна. | проезд от капота к окну | — | 4 |
| 3.3 | слева внизу | Учитель у окна остова смотрит во двор. Треснувшая линза. | наезд на лицо | — | 3 |
| 3.4 | справа внизу | Врач крупно. Поднял голову от Рыжего к остальным. | неподвижно | «Ещё держится» (`SCENE_VAN_LINE`) — субтитр, врач | 3.5 |

Страница в конце — целиком, 1.5 с.

**Откуда:**
- 3.1 — story.md («тот же двор, остов той же машины»), колёса — characters.md («После дела»), фары — §8х.10 (автор: аккумулятор не продан, фары горят);
- 3.2 — story.md (вся расстановка; «лечит, усаживая Рыжего в автомобильное сиденье»), characters.md (врач в реальности: «капельница, пульс, сиденье»);
- 3.3 — story.md («учитель смотрит в окно»);
- 3.4 — story.md (врач: «Ещё держится»).

**Для генерации**
1. *16:9 — правка кадра 1.1, двор и ракурс те же.* The same night courtyard from the same high viewpoint as panel 1.1. The van is now a rusted hulk with no wheels, propped on bricks, its bonnet raised. Both headlights are still on, throwing the same warm beams.
2. *16:9.* The rusted hulk seen from outside through its open side door. Through the windscreen, the big man leans into the raised bonnet, his mechanical arm inside; in the middle the hero half-lies in a car seat under a drip bag hung on a hook, the tube running to his arm, the six-chamber drum dark, while the lean man bends over him with long gloved fingers on his wrist. At the back the bespectacled man sits by a side window looking out; one warm lamp inside, the yard cold.
3. *16:9.* Seen from outside through the hulk's side window: the bespectacled man sits with his face close to the glass, looking out into the yard. A crack across one lens, a bow tie made of cable. The night courtyard and the headlight glow are reflected in the glass.
4. *16:9.* A close three-quarter portrait of the lean, wiry man in a jacket with reflective stripes, a small implant beside one eye. He has just raised his head from the patient and looks aside at the others, unsmiling. A warm lamp lights him from the side.

## 4. «Время»

*Игрок узнаёт: прошло много времени, и его не бросили.*

Одна страница 2×2. Три кадра двора — с одной точки, как 1.1 и 3.1; меняются только свет и люди. Врач во всех трёх на одном месте, у открытой двери остова, рядом с сиденьем: «врач не отходит от сиденья» (characters.md).

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 4.1 | слева вверху | Тот же двор днём. Остов. Врач у открытой двери, инженер у капота, учитель на ящике с тетрадью. | неподвижно | — | 2.5 |
| 4.2 | справа вверху | Тот же кадр ночью, фары горят. Инженер спит на капоте, учитель дремлет на ящике. Врач у двери. | неподвижно | — | 2.5 |
| 4.3 | слева внизу | Снова день, тот же кадр. Все трое на своих местах, сгорбленные. | неподвижно | — | 2.5 |
| 4.4 | справа внизу | Крупно: тетрадь в клетку, ряды зачёркнутых клеток-дней. Рука учителя зачёркивает ещё одну. | наезд на руку с карандашом | — | 3.5 |

Страница в конце — целиком, 2 с: четыре кадра рядом и есть «прошло много времени».

**Откуда:**
- 4.1 — story.md («тот же двор — день, ночь, снова день»), characters.md (врач «не отходит от сиденья»);
- 4.2, 4.3 — story.md («инженер спит на капоте»; «команда вымоталась, но никуда не ушла»);
- 4.4 — story.md («учитель зачёркивает дни в тетради в клетку»; «в психозе неизвестно сколько времени» — поэтому без счёта).

**Для генерации** (кадры двора — цепочкой правок одной картинки: 1.1 → 3.1 → 4.1 → 4.2, 4.3)
1. *16:9 — правка 3.1.* The same courtyard by grey diffuse daylight, headlights off. The hulk's side door is open and the lean man sits on a crate beside it, the car seat visible inside. The big man stands at the bonnet; the bespectacled man sits on a crate by the hulk with a notebook on his knees.
2. *16:9 — правка 4.1.* Night, the headlights on. The big man sleeps sprawled on the closed bonnet, his mechanical arm hanging down; the bespectacled man dozes sitting up, notebook on his knees. The lean man by the open door is awake.
3. *16:9 — правка 4.1.* Day again, everyone in the same places, all three more hunched and worn.
4. *16:9.* A close-up from above of an open squared notebook: rows of squares, each crossed out with an X, one for every day, no numbers or words, the earlier pages filled the same way. A hand with a pencil crosses out one more; the sleeve of a patched tweed jacket. Grey daylight.

## 5. «Пробуждение» (выбор «очнуться»)

Выбор на крыше — в самом мире (§8х.4, §8х.10): на севере свет фар, на юге люк вниз. Комикс начинается после шага в свет: экран уже залит белым. Одна страница: широкая сверху и две под ней.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 5.1 | широкая сверху | Белый свет. Из него проступают две фары — фары той машины. | отъезд из середины света | — | 3.5 |
| 5.2 | внизу слева | Глазами Рыжего: веки открываются. Над ним, размыто, трое. | неподвижно | — | 3.5 |
| 5.3 | внизу справа | Резко: лицо врача над ним, усталое; он повернулся к остальным и говорит им. | неподвижно | «Очнулся. Слышите? Он очнулся.» (`END_WAKE_LINE`) — субтитр, врач говорит двоим другим | 4.5 |

Страница в конце держится 2 с. Затем титры (`CREDITS_*`).

**Откуда:**
- 5.1 — story.md («очнуться — в свет»), characters.md («свет фар в финале можно связать с машиной врача»), §8х.10;
- 5.2 — story.md («открывает глаза в сиденье в кузове, над ним настоящие трое»); в подвале он так же приходит в себя в сиденье, а над ним врач (story.md, «Смерть и возвращение»);
- 5.3 — story.md; строка — characters.md («Очнуться — настоящий врач»).

**Для генерации**
1. *32:9.* Almost the whole frame is white glare. Inside it, two round warm headlights and the barely visible outline of the front of the old van.
2. *16:9.* A first-person view from a car seat looking up, the top and bottom of the frame closed by dark blurred eyelid edges. Three faces lean over, out of focus: closest the lean man with an implant by his eye, behind him the big man with a mechanical arm and a welding mask on his forehead, and the bespectacled man with a cable bow tie. The rusted roof of the van, a warm lamp.
3. *16:9.* The same first-person view, now sharp: the lean man's tired face close above, the implant beside his eye, the collar of his jacket with a reflective stripe; he has turned his head to the other two and is speaking to them. The edges of their faces behind him, a warm lamp.


## 6. «Остаться»

*Игрок видит: он выбрал подвал — и что это значит там, в реальности.*

Автор (7 декабря 2026): «он уходит к троим в убежище и потом сцена из реальности, где они понимают, что он умер». Это новый факт сюжета, внесён в story.md («Финал — пять прохождений»).

Две страницы:
- **первая — дом**, палитра игры;
- **вторая — реальность**, палитра реальности: бирюзы нет, тусклый янтарь техники, тёплая лампа, звуков нет.

Две страницы склеивает автомобильное сиденье: в убежище Рыжий в него садится, в реальности он в нём лежит. Смерть без слов (навык chekhov-dramaturgy: главное событие — не репликой, а бытовым действием; самое тяжёлое — самым коротким). Пальцы врача уходят с запястья, капельница перекрыта, фары погашены, тетрадь закрыта. Единственная строка комикса — табло дома на лестнице.

**Страница 1 — дом**: широкая сверху и две под ней.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 6.1 | широкая сверху | Крыша ночью. Вдали тёплый столб света фар из-за парапета. Ближе открытый люк, из него тёплый свет подвала. Рыжий у люка, спиной к свету фар, шагает вниз. | проезд от света к люку | — | 3.5 |
| 6.2 | внизу слева | Лестница вниз, площадка. На стене табло дома горит янтарём. Рыжий проходит мимо, вниз. | наезд на табло | «ПРОПИСКА НА ЯРУС ПОЖИЗНЕННАЯ · СПАСИБО ЗА ПОНИМАНИЕ» (`LED_T1_10`, уже есть) — надписью на табло | 4 |
| 6.3 | внизу справа | Убежище. Учитель под зелёной лампой, инженер у верстака, врач у автомобильного сиденья. Рыжий садится в сиденье. Тепло. | наезд на сиденье | — | 3.5 |

**Страница 2 — реальность**: широкая сверху и две под ней.

| # | Место | Что на панели | Камера | Реплика | с |
| --- | --- | --- | --- | --- | --- |
| 6.4 | широкая сверху | Ночь. Фургон через открытую боковую дверь, расстановка как в 6.3: Рыжий в том же сиденье под капельницей, врач рядом, пальцы на его запястье; инженер у капота, учитель у окна с тетрадью. | неподвижно | — | 4 |
| 6.5 | внизу слева | Крупно: пальцы врача уходят с запястья. Другой рукой он перекрывает зажим капельницы. | наезд на зажим | — | 3.5 |
| 6.6 | внизу справа | Тот же двор, тот же кадр, что 1.1 и 3.1. Фары гаснут: инженер у открытой двери кабины. Учитель на ящике, тетрадь закрыта на коленях. | неподвижно | — | 4.5 |

Страница 1 в конце — целиком, 1 с; страница 2 — 2 с. Всего около 26 с. Потом подвал и строки троих `stay` (characters.md, «Остаться»).

**Откуда:**
- 6.1–6.3:
  - story.md, «Крыша — выбор»: «Остаться — вернуться вниз, к ним… тем, кто пробовал и остался»;
  - люк и тёплый свет подвала — §8х.4, §8х.10;
  - убежище троих и сиденье врача — story.md, «Подвал: трое»; characters.md;
  - табло на лестнице — Управдом есть в каждом помещении дома (арт-библия). Строка — уже написанная строка дома яруса 1 («прими свой этаж», общий лор characters.md);
- 6.4–6.6:
  - решение автора 7 декабря 2026 — в реальности Рыжий умирает;
  - фургон, сиденье, капельница, пульс — story.md, «Кузов»; characters.md («капельница, пульс, сиденье»);
  - фары — §8х.10 и «свет фар больше не появляется» (§8х.6);
  - тетрадь в клетку — story.md («зачёркивает дни»).

Постановка, а не факт: кто гасит фары, зажим капельницы, закрытая тетрадь.

**Хвост запроса:** для 6.1–6.3 — палитра игры (ниже); для 6.4–6.6 — хвост прорывов (реальность, «Стиль»).

```
Style: painted photo-real graphic novel panel, noir, hard shadows, deep blacks. The house's technology glows dim amber; the shelter is warm with incandescent lamps and the three companions wear warm ochre tones. No red anywhere, no purple. Leave clean empty space for a caption box but do not draw it. No text, no letters, no numbers, no speech balloons.
```

**Для генерации**
1. *32:9.* A skyscraper roof at night after a battle: at the far end, beyond the broken base of a spire, a wide warm column of light rises from below the parapet like the beams of two headlights. In the foreground an open roof hatch glows with warm light from below; the hero stands at its edge with his back to the distant light and steps down into it.
2. *16:9.* A landing of a narrow stairwell in an old Stalinist building: on the wall a long dot-matrix board glows dim amber, its letters blank — the engine writes the words. The hero passes it going down, face turned away; warm light rises from below.
3. *16:9.* A cosy basement shelter lit by warm lamps: a bespectacled man in a patched tweed jacket at a desk under a green lamp, a big man with a mechanical arm at a workbench by a generator, a lean man in a jacket with reflective stripes beside an old car seat. The hero is sitting down into the car seat, all three close to him.
4. *32:9.* Night: the inside of an old rusty unmarked van seen through its open side door, composed like the previous panel. The hero lies in the same kind of old car seat under a drip bag, the six-chamber drum on his arm grey and unlit; the lean man sits beside the seat with two fingers on his wrist; through the windscreen the big man stands at the raised bonnet; the bespectacled man sits by the back window with a squared notebook. One warm lamp.
5. *16:9.* Close-up: the lean man's long fingers in driver's gloves lift away from the hero's wrist, while his other hand closes the small plastic clamp on the drip tube. Nothing else moves.
6. *16:9.* The same night courtyard from the same high viewpoint as panel 1.1: the rusted hulk of the van, its two headlights just switched off; the big man stands at the open cab door, his hand still inside. The bespectacled man sits on a crate beside the hulk, the notebook closed on his knees. A single window is lit in the towers around.

---

## Вопросы автору

**Открыто** (ждут ответа автора): нет.

**Решено автором** (7 декабря 2026):
- (3) бирюзы у Рыжего в реальности нет — ни во вступлении, ни в прорывах: линзы и барабан не светятся. Внесено в «Правила для всех комиксов» и в хвосты запросов;
- (9) барабан во вступлении не показываем;
- (10) город — ночью;
- (2) машина врача — старый ржавый фургон без опознавательных знаков, с кузовом сзади (внесено в «Правила» и в описания панелей с машиной);
- (4) аккумулятор не продан: фары горят в «Перед делом», «Кузове» и «Времени» (characters.md, «После дела», поправлено);
- янтарь техники светится и в реальном городе — экраны и огни, тусклые, как в игре (внесено в «Правила» и в хвост запроса прорывов);
- (1) звука в комиксах нет: голосов и звуков реального мира нет (задание 27, «Рамки для всех текстов»); в тишине или под музыку, шумов места тоже нет. Звуки убраны из правил, таблиц и JSON;
- (8) монологи А и Б не подошли — Б «очень рвано и абстрактно»; вместо них вариант В, связный рассказ по библии. Показывается автору;
- (5) «Остаться» — комикс нужен: черновик — раздел 6;
- (6) ракурсы свободные, как в нуарном комиксе, без привязки к игровой камере: правило в «Стиле», описания 1.1, 2.1, 3.2 поправлены.
- (7) строка врача в «Пробуждении» — «Очнулся. Слышите? Он очнулся.» (вариант б), врач говорит её двоим другим: `END_WAKE_LINE`, 5.3, characters.md, world.md;
- (11) «Остаться» — переделан: дом, потом реальность, где трое понимают, что он умер (новый факт сюжета — story.md, «Финал — пять прохождений»); раздел 6.

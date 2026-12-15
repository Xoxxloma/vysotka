# Ворота цеха, большие раздвижные (№ 16)

**Статус: встроен, ff06833** (задание 28, пачка A без болванок; раскладка game-developer2).

- Модель: `game/art/props/factory_gates/model.glb` — копия `model.glb` без правок, с импортом и вынутой `model_0.jpg`.
- Набор: `game/rooms/kits/factory_gates.tscn` (Kit с block, один KitItem по высоте модели); PropScale NONE.
- Где стоит: Арена Бригады (`AssemblyHall.KITS`): у северной стены между рамой двери выхода (`PlaceRooms.DOOR_HALF`) и северо-восточным станком, вплотную к стене и к станку. 3.5 × 2.16 × 0.46 м, block 3.5 × 0.5, не ломаются (bearing). Дальняя стена: камера под 55° рисует их над стеной, не поперёк боя. Входы (§8яи) не тронуты: стахановцы перекуров выходят своими путями (WaveDirector.send_in), ворота — вид.
- Тест: `game/tests/test_t2_props_a28.gd`. Кадры боевой камерой: `.logs/game-developer2/t28/props_frames/props_sheet.jpg`.

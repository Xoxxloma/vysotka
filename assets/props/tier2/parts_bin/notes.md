# Решётчатый контейнер с заготовками (№ 11)

**Статус: встроен, ff06833** (задание 28, пачка A без болванок; раскладка game-developer2).

- Модель: `game/art/props/parts_bin/model.glb` — копия `model.glb` без правок, с импортом и вынутой `model_0.jpg`.
- Набор: `game/rooms/kits/parts_bin.tscn` (Kit с block, один KitItem по высоте модели); PropScale NONE.
- Где стоит: Токарно-сборочный цех (`WorkshopRooms._lathe_hall`): по одному с каждой стороны — у западного станка z −1.7 и у восточного z 4.0, вплотную к внутренней стороне станка и к южной грани его колонны (одна масса, R-55), не в нишах между станками (там опасности). 1.0 × 0.78 × 1.0 м, block 1.0 × 1.0, ломается как small.
- Тест: `game/tests/test_t2_props_a28.gd`. Кадры боевой камерой: `.logs/game-developer2/t28/props_frames/props_sheet.jpg`.

# Цепная таль на балке (№ 24)

Модель Meshy пачки B/C (задание 28, по «да» автора).

## В игре

`game/art/props/chain_hoist/model.glb` — модель Meshy, крюк отдельным мешем `Hook` (начало координат — его верх), точка `ChainTop` под корпусом (`tools/models/props/hoist.py`). Набор `chain_hoist` — консоль на западной стене литейного над южными опоками (декор, без тела): кронштейн, балка 1.6 м, таль; крюк опущен на 0.7 м, между ним и корпусом — цепь из звеньев Godot (`PlaceLook._chain_hoist`). Через `tools/models/props/ochre_to_yellow.py`.

## A track's own swells taken back by its place, so that a fight's blows stand as far over it from its first minute to its
## last. A track that needs it is a row here; the rest sound as they are recorded.
## No class_name: preload("res://audio/music_swells.gd").
extends RefCounted

## Track -> how much louder (dB) it is played at each STEP_SEC of it, straight between them: its mean loudness less that
## of the twelve seconds round the place, K-weighted. The waltz: quiet as it begins, its loudest at a minute.
const BACK_DB: Dictionary[StringName, Array] = {
	&"conductor_boss": [2.0, 1.5, 1.0, 0.5, -0.5, -1.0, -1.5, -1.0, 0.0, 0.0, 0.0, 0.0, 0.5, 0.0, 0.0],
}
const STEP_SEC := 10.0


static func back_db(id: StringName, at: float) -> float:
	if not BACK_DB.has(id):
		return 0.0
	var row: Array = BACK_DB[id]
	var step := clampf(at / STEP_SEC, 0.0, row.size() - 1.0)
	var index := floori(step)
	var from: float = row[index]
	var to: float = row[mini(index + 1, row.size() - 1)]
	return lerpf(from, to, step - index)

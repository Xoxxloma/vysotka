# tools/knob_snapshot.gd's dump: the knobs' defaults and the run's cards, as JSON.
extends RefCounted


static func dump() -> String:
	DebugHud.register_every_knob()
	var knobs := {}
	for key: StringName in Tuning.keys():
		knobs[String(key)] = Tuning.default_of(key)
	var cards := {}
	for id: StringName in StyleCards.all_ids():
		var row := StyleCards.row(id)
		var own := {}
		for key: StringName in StyleCards.knobs():
			if Upgrades.owner_of(key) == id and not String(key).contains("_l2") and not String(key).contains("_l3"):
				own[String(key)] = [Upgrades.powered_at(key, 1), Upgrades.powered_at(key, 2), Upgrades.powered_at(key, 3)]
		cards[String(id)] = {
			"title": Upgrades.title_of(id), "style": String(StyleCards.style_of(id)), "catalog": int(row.get("catalog", 0)),
			"verb": StyleCards.is_verb(id), "rung": StyleCards.is_rung(id), "pair": StyleCards.pair(id).map(func(each: StringName) -> String: return String(each)),
			"knobs": own,
		}
	return JSON.stringify({"power": CardMarks.power(), "knobs": knobs, "cards": cards}, "\t", true) + "\n"

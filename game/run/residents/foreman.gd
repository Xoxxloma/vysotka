## The foreman's deal (§8ш.3, §8яц.3): a competition on fists with his man, an elite shock-worker under «Норма»; won -
## scrap and a choice of upgrades. On the neighbours' tour, where nobody fights, the prize after his line.
extends ResidentDeal

const NORM := preload("res://run/foreman_norm.gd")
const TUNING: Dictionary[StringName, float] = {
	&"event/foreman/scrap": 40.0,
}

## «Норма» on his man this competition (its record); null before it.
var _norm: NORM


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"scrap": roundi(tuned(&"event/foreman/scrap"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	if NeighbourTour.lap_of(port.plan, port.run.room) > 0:
		port.after_talk(fight_won)
		return
	deal.fight = true
	port.after_talk(_start_fight)


## The room shut, his man - one of his tier's mass - through its way in; its fall the prize.
func _start_fight() -> void:
	var rival: PackedScene = port.enemy_scenes.get(Tiers.def(def.tier).mass)
	if not port.quiet_room() or rival == null:
		return
	var wave := WaveDef.new()
	wave.add(rival, 1, 1)
	# §8ш.7: the elite keeps its shield (no snitch's word on it); §8яц.3: «Норма» on him.
	port.waves.bare_elites = 0
	_norm = NORM.new()
	port.waves.enemy_spawned.connect(_norm.apply, CONNECT_ONE_SHOT)
	port.start_fight(wave)


func fight_won() -> void:
	var deal := EventDeal.new()
	deal.event = def.id
	deal.choice = &"won"
	give_scrap(roundi(tuned(&"event/foreman/scrap")), deal)
	port.open_doors()
	# §8яц.3: the fight's seconds, his blows and damage, his shield broken.
	if _norm != null:
		_norm.record_into(deal)
		_norm = null
	port.told(deal)
	port.offer_upgrades(Styles.draw_upgrades(port.run, port.upgrade_rng(), port.perks))

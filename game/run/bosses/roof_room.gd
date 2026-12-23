## The roof's boss's room (§8ф): the horde's first wave by the ways in as the roof begins, the core calling the
## others; the roof's entrance first over the core held (roof/intro), else the core and its antennas with the waves.
## The core's fight is the director's bosses part's (the port's roof calls).
extends BossRoom


func waves(rng: RandomNumberGenerator) -> Array:
	by_ways_in = true
	timed = true
	# §8ф.3 with §8ф.7: the horde's first wave as the roof begins; the core calls the others one at a time.
	var rows := port.roof_waves(rng)
	return [rows[0]] if not rows.is_empty() else []


## §8ф.5: the entrance first - the core held, the hero still, no wave; the fight (its first wave, the room's count)
## as it ends.
func begin(due: Array[WaveDef]) -> bool:
	if port.tuned(&"roof/intro") < 0.5:
		return false
	port.roof_fight(false, due)
	port.roof_intro()
	return true


## §8ф.3: the roof's core and its antennas, in the room's count, with the waves.
func on_begun(took: bool) -> void:
	if not took:
		port.roof_fight(true, [] as Array[WaveDef])

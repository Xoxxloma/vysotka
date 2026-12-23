## A boss's room with no boss to fight yet (§8с.12, tier 4's «Генеральная репетиция»): the tier's horde by the ways in
## with its roles (BossRoom.stand_in_rows), won when all are down.
extends BossRoom


func waves(rng: RandomNumberGenerator) -> Array:
	return stand_in_roles(stand_in_rows(rng))

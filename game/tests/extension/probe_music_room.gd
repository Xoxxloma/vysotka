## The extension probe's room of a boss that leads its music (test_extension_music_lead.gd): its boss alone; the test
## speaks through its BossRoom.music. Its own file only: the director makes it by its BossDef's path.
extends BossRoom


func waves(_rng: RandomNumberGenerator) -> Array:
	return boss_waves()

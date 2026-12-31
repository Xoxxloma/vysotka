## The surroundings' numbers (§2.16-19): the one place where the defaults of the env keys live, read by
## where they go (EnvSpots) and what they do (EnvTarget, EnvTargets). The room's kit (§1.1 sublayers).
class_name EnvKnobs
extends RefCounted

const DEFAULTS: Dictionary[StringName, float] = {
	&"env/count_min": 2.0,
	&"env/count_max": 4.0,
	&"env/recharge": 5.0,
	&"env/hatch_size": 1.5,
	&"env/panel_stun_radius": 2.0,
	&"env/panel_stun": 1.5,
	&"env/panel_hero_reach": 0.8,
	&"env/panel_hero_damage": 10.0,
	&"env/pipe_damage": 30.0,
	&"env/pipe_stun": 1.5,
	&"env/pipe_period": 6.0,
	&"env/pipe_hiss": 1.0,
	&"env/pipe_jet_sec": 1.5,
	&"env/pipe_jet_damage": 10.0,
	&"env/pipe_jet_length": 3.0,
	&"env/barrel_radius": 3.0,
	&"env/barrel_damage": 40.0,
	&"env/barrel_knockback": 10.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, DEFAULTS[key])

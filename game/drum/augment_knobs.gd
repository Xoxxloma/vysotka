## The passive augments' knobs (rules §8б.11-12, §8яу.19, §8яо.3): their defaults, level 1's - Augments works by
## them, the levels (drum/module_levels.gd) grow them, the cards' lines say them. No class_name: preload it.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"aug/kinetic/radius": 2.5,
	&"aug/kinetic/damage": 10.0,
	&"aug/kinetic/push": 10.0,
	&"aug/nozzle/sec": 2.0,
	## Level 1; levels 2-3 in module_levels.gd.
	&"aug/nozzle/boost": 0.2,
	&"aug/neverov_break/blows": 3.0,
	&"aug/neverov_break/scale": 2.0,
	## §8яу.19: armed not more often than this, s.
	&"aug/neverov_break/cooldown": 15.0,
	## A slam's seconds off the drum's recharge (level 1; more by level) ...
	&"aug/five_year/cut": 0.5,
	## ... and the most of them one deed of the hero's gives.
	&"aug/five_year/most": 1.5,
	&"aug/chapaev/min_speed": 6.0,
	&"aug/chapaev/damage": 20.0,
	&"aug/chapaev/push": 8.0,
	&"aug/chapaev/down": 1.0,
	&"aug/utilizer/heal": 5.0,
	## Level 3: each such kill also this scrap (RunDirector's fight part pays it: the run's
	## scrap is the director's).
	&"aug/utilizer/scrap": 0.0,
	## Level 1's numbers; levels 2-3 in module_levels.gd.
	&"aug/counter/stun": 1.0,
	## The dash passes an enemy within this of its body, m.
	&"aug/counter/pass": 1.0,
	## Level 3: all within this of the pass stunned too (0 - only the one passed).
	&"aug/counter/radius": 0.0,
	&"aug/screen/hits": 1.0,
	## Armed by every such shot of the drum.
	&"aug/screen/every": 3.0,
	&"aug/screen/push": 0.0,
	# Rules §8яо.3: «Колючка»'s share of a blow from close by, back; its striker thrown off this fast.
	&"thorns/share": 0.3,
	&"thorns/push": 8.0,
	# Rules §8яу.19: «Инжектор» - the prick's floor rise this (on top of psychosis/ampoule_floor),
	# without the hero's prick stop; «Обратная связь» - a phantom the hero killed, this much psychosis.
	&"aug/vent/floor": 3.0,
	&"aug/whisper/psychosis": 3.0,
	## Level 3 (0 below): «Инжектор»'s prick heals; «Обратная связь»'s phantom killed bursts
	## this much in WHISPER_RADIUS.
	&"aug/vent/heal": 0.0,
	&"aug/whisper/burst": 0.0,
}

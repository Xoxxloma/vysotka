## The traits of a body in a fight (docs/engineering.md §14 П10): what a system asks of a body - Actor.has_trait() -
## instead of a list of roles or classes of its own. Each rule reads a trait of its own, named by what it means to
## that rule; a body declares its set (its role's row or its script's constant, Actor.traits), a new body sets them
## itself. Only the names live here: a new trait is added by the work that needs it.
class_name Traits
extends RefCounted

## A boss's own body (the Trio, the Brigade and its workers, the Host, the Kadrovik, the roof's core): the HUD's big
## bar is its bar, none over its head (EnemyHealthBar); the psychosis ladder's «Злые» only (§8яу.42).
const BOSS_BODY := &"boss_body"
## The world's slow takes it for slowtime/boss_share of its time only, and while one lives the whole slow is that
## share (§64.8, 70.2; WorldTime): the Trio, the Brigade and its workers, the Kadrovik, the roof's core.
const SLOWTIME_BOSS := &"slowtime_boss"
## No stun of the drum's passives holds it, nor does «Разрядник» (a slow takes everyone): the Trio, the Brigade's workers,
## the Host, the roof's core, the Kadrovik at his desk, the Conductor and his orchestra, tier 3's chief.
const DAZE_PROOF := &"daze_proof"
## No wall's blow, no bump into others, never flung over the shaft's edge (§2.15, §8яш.1; EnemyFlight): the bosses'
## bodies and tier 3's chief.
const STANDS_FIRM := &"stands_firm"
## The drum's pulls never move it - a core's draw, the harpoon's pull (§8яб.2; drum/effects/heartburst.gd,
## harpoon.gd): the Trio, the Brigade's workers, the Kadrovik, the fused, the roof's core and its antennas.
const NO_PULL := &"no_pull"
## A decoy never turns it to itself (Decoy.ignores): the Trio, the Brigade's workers, the Host, the Kadrovik, the
## roof's core and its antennas.
const DECOY_PROOF := &"decoy_proof"
## A boss trophy's blow knows it as a boss (§8яф.22: «Росчерк» strikes it by half, «Штемпель»'s plate misses it;
## Trophies.boss_body): the Trio, the Brigade's workers, the Host, the roof's core, the Kadrovik.
const TROPHY_BOSS := &"trophy_boss"
## The inspector's mark does not make its blow on the hero harder (§8ял.3; Inspector): every boss's body - the
## Trio, the Brigade and its workers, the Host, the Kadrovik, the roof's core.
const MARK_PROOF := &"mark_proof"
## Its blows are heavy (§8г.22): the hero takes them with his whole body (HitInfo.from_heavy): the Trio, the brute
## and its kin.
const HITS_HEAVY := &"hits_heavy"
## Never put back out of walls (EnemyUnstuck): it stands where the room set it - the Trio, the Brigade's workers, the
## roof's core and antennas, the training dummy.
const FIXED_BODY := &"fixed_body"
## Jammed among enemies it never passes through them (EnemyUnstuck): its layers are its own (the Trio: the charge,
## the finale).
const NO_SQUEEZE := &"no_squeeze"
## Its body rings as metal under a blow (the loader, the welder, the inspector, the fixer, the Brigade's workers, the
## roof's core and antennas).
const METAL := &"metal"
## Heavy (rules §2.17): «Чапаев» does not knock it down, a room's hazard does not take it (Actor.stops_thrown).
const HEAVY := &"heavy_body"
## Stands where it stands: a push never moves it (the fused, the roof's core and antennas).
const ROOTED := &"rooted"
## «Импульс Гарина» throws it at its heavy push (`module/wave/brute_knockback`) whatever its weight, not at the
## crowd's (§3а): the brute and its kin (the loader, the nomenklatura man and his chief, the piano).
const WAVE_HEAVY_PUSH := &"wave_heavy_push"
## The drum's pulls move it at half their speed - a core's draw, the harpoon's pull (§8яб.2, §8яу.32): the brute and
## its kin.
const HALF_PULL := &"half_pull"

## No danger to the hero: no red bar over its head (EnemyHealthBar).
const HARMLESS := &"harmless"

## Every trait above, once (the contract's test checks a body's traits against it).
const ALL: Array[StringName] = [
	BOSS_BODY, SLOWTIME_BOSS, DAZE_PROOF, STANDS_FIRM, NO_PULL, DECOY_PROOF, TROPHY_BOSS, MARK_PROOF, HITS_HEAVY,
	FIXED_BODY, NO_SQUEEZE, METAL, HEAVY, ROOTED, WAVE_HEAVY_PUSH, HALF_PULL, HARMLESS,
]

## The traits of a body in a fight (docs/engineering.md §14 П10): what a system asks of a body - Actor.has_trait() -
## instead of a list of roles or classes of its own. A body's traits come from its role's row or its script's
## constant (Actor.traits). Only the names live here: a new trait is added by the work that needs it.
class_name Traits
extends RefCounted

## A boss's own body (the Trio, the Brigade and its workers, the Host, the roof's core, the Kadrovik): no bar of its
## own over it (the HUD's big one), a slow takes it for slowtime/boss_share only, a decoy never turns it, a core never
## draws it, a boss trophy's blow knows it (§8яф.22).
const BOSS_BODY := &"boss_body"
## No slow takes it besides a boss's body: the Kadrovik at his desk, tier 3's chief (EnemyDaze).
const DAZE_PROOF := &"daze_proof"
## Its body rings as metal under a blow (the loader, the welder, the inspector, the fixer, the Brigade's workers, the
## roof's core and antennas).
const METAL := &"metal"
## Heavy (rules §2.17): «Чапаев» does not knock it down, a room's hazard does not take it (Actor.stops_thrown).
const HEAVY := &"heavy_body"
## Stands where it stands: a push, a pull or a core's draw never moves it (the fused, the roof's core and antennas).
const ROOTED := &"rooted"
## The hero never throws it (drum/module_throws.gd).
const NO_THROW := &"no_throw"

## Every trait above, once (the contract's test checks a body's traits against it).
const ALL: Array[StringName] = [BOSS_BODY, DAZE_PROOF, METAL, HEAVY, ROOTED, NO_THROW]

## One instance of damage travelling from an attacker to a Hurtbox.
class_name HitInfo
extends RefCounted

## The player's fists.
const KIND_MELEE := &"melee"
## A throw: what the thrown enemy takes and what it deals to those it flies into.
const KIND_THROW := &"throw"
## The effect of a drum module.
const KIND_DRUM := &"drum"
## Enemy attacks: a blow that touches (the creep's lunge) and a blow over an area (the brute's slam).
const KIND_CONTACT := &"contact"
const KIND_AREA := &"area"

## The tag of the hero's strong strike (Strike.TAG): an enemy it hits is «отброшен» (§8яа.8а).
const TAG_STRIKE := &"strike"
## The fists' heavy blows (Fists.FINISHER_TAG, Fists.DASH_STRIKE_TAG): the third punch of a series and the strike
## out of a dash, as heavy as the strong strike (§8г.15).
const TAG_FINISHER := &"finisher"
const TAG_DASH_STRIKE := &"dash_strike"
## A fall down the lift shaft (Enemy._fall): no corpse, no killer.
const TAG_SHAFT := &"shaft"
## The enemies' blows the hero's body and his strike read by their tag (§1.2: the tag, not the enemy's class): the
## concierge's mop sweep and a charge - hers and the brute's (both break his windup, Strike.BREAK_TAGS); a grab's
## slam (the brute's, the loader's: he falls from the hold, HeroLook); the kamikaze's blast (a heavy hit, §8г.22).
const TAG_MOP := &"mop"
const TAG_CHARGE := &"charge"
const TAG_GRAB := &"grab"
const TAG_BLAST := &"kamikaze_blast"

var amount: float = 0.0
var kind: StringName = KIND_MELEE
## Node that caused the hit (player, enemy). May be freed by the time the hit is read.
var source: Node = null
## Flat (y = 0) world direction the hit travels in; ZERO when it has none.
var direction: Vector3 = Vector3.ZERO
## Knockback impulse in m/s applied along `direction`.
var knockback: float = 0.0
## What exactly did it: the id of a drum module, or &"shaft" for a fall down the lift shaft.
var tag: StringName = &""
## The tag of the blow it is a part of, when its own does not say («Молот»'s ring of the strong strike): a bar several
## bodies share counts the two as one action (enemies/shared_bar.gd); &"" - a blow by itself.
var part_of: StringName = &""
## True: the owner's Health.pre_hit is not asked (the hit goes past every defence).
var true_damage: bool = false
## True: the hit never kills, it leaves 1 hp.
var non_lethal: bool = false
## How much of `amount` the target's armour took when the hit landed (Health:
## the hero's «Броня», rules §8м.2); the rest went into hp.
var armor_taken: float = 0.0
## Rules §8яс.11 (Crit.apply): a crit of the hero's fists - its amount already times crit/mult.
var crit: bool = false
## Rules §8яф.23 (ShotCrit): what a crit of the drum's shot has multiplied `amount` by; 1 - no crit in it.
var shot_crit: float = 1.0
## «Пробой» (§8яс.11): a fist's blow that breaks armour and a shield as a shot does (Guards.is_shot).
var as_shot: bool = false
## At second hand (rules §8яяд.1, §8яяг.17): no deed of the player's own - a passive's blow, a wound's bite, a card's wave
## («Кинетик»), a blow another's blow sent on («Рикошет»). It gives no strike and no crit (BuildFacts). It hurts, pushes and kills as any; of the drum's kind it is no shot and breaks no guard
## (Guards.is_drum_shot). Its maker says so.
var second_hand: bool = false
## The chamber whose shot left the wound this is a bite of (drum/wounds.gd): its tag may be a passive's id, for the trophies
## that count a shot's blows it is that shot's (ShooterEffects.is_shot); &"" - no wound's.
var wound_of: StringName = &""
## The role whose shot it is (Actor.role), told by the shot: it flies on when its shooter is gone and `source` with it;
## &"" - no such shot's.
var shot_by: StringName = &""
## «Наскок» (§8яс.11): a strike out of a dash that pushes as the strong strike (Enemy.is_knocked).
var strike_push: bool = false
## The boss's trophy whose blow this is when its tag does not say (§8яф.11: «Таран-привод»'s
## sweep is the strong strike's own); &"" none.
var trophy: StringName = &""
## The hero's card whose blow this is when its tag does not say («Молот»'s ring is the strong strike's part, a fist's to every
## rule); &"" none.
var card: StringName = &""
## A blow from a distance - a beam, a projectile, a zone on the floor - not one from close by: «Колючка» never
## answers it (§8яо.3). Its maker says so (afar()).
var from_afar: bool = false
## A rule from outside (Health.add_hit_interceptor: a room's law) took a part of it: it lands dull - a thud in place
## of the fist's ring (AudioDirector), no white flash on the body (lights_up()). The rule that scales `amount` says so.
var muffled: bool = false
## A bite of what hurts for a while - a wound, a fire that clings, a pool, a strip, a jet - and no blow that lands: the body
## neither lights up nor jerks by it, its own sign says it is there. Its maker says so (lasting()); the hero is lit by
## such a bite as by a blow, so none at him carries it.
var over_time: bool = false
## A guard on the body held it (the brute's whole armour): the guard flashes and sparks, the body under it neither lights
## up nor jerks. The guard says so.
var on_guard: bool = false
## What the marks on the body have multiplied `amount` by (drum/exposed.gd); 1 - none did. A blow that is a share of this
## one is made of dealt(): the marks of whom it lands on raise it by themselves.
var raised: float = 1.0
## What an open guard of the body itself has multiplied `amount` by (land_open); 1 - none did.
var opened: float = 1.0
## What the bar the struck body shares with others has left of `amount` (land_shared); 1 - the whole.
var shared: float = 1.0
## The blow of the wall or of another its push ends in ×this (EnemyFlight.slam_amount), over `enemy/wall_slam_max` too.
var slam: float = 1.0


static func make(
	p_amount: float,
	p_kind: StringName,
	p_source: Node = null,
	p_direction: Vector3 = Vector3.ZERO,
	p_knockback: float = 0.0,
	p_tag: StringName = &""
) -> HitInfo:
	var hit := HitInfo.new()
	hit.amount = p_amount
	hit.kind = p_kind
	hit.source = p_source
	hit.direction = p_direction
	hit.knockback = p_knockback
	hit.tag = p_tag
	return hit


## This hit marked a blow from a distance (from_afar); returns it, for the maker's one line.
func afar() -> HitInfo:
	from_afar = true
	return self


## This hit marked a bite of what hurts for a while (over_time); returns it, for the maker's one line.
func lasting() -> HitInfo:
	over_time = true
	return self


## Whether the body, or what guards it, lights up as it lands.
func lights_up() -> bool:
	return not (over_time or muffled or on_guard)


## The thing of the hero's build that made it, for whoever counts them: its trophy, its card, else its tag.
func maker() -> StringName:
	if trophy != &"":
		return trophy
	return card if card != &"" else tag


## This blow as it was before the body it struck took more of it - by the marks on it, by its open guard - and before the
## bar it shares with others cut it: what a share of it is counted from, whoever that one falls on. He takes more of the
## share, his bar less, by itself, once.
func dealt() -> float:
	return amount / (raised * opened * shared)


## The body it lands on is open (a loader stunned by the wall, the Trio in her glitch): `times` the harder.
func land_open(times: float) -> void:
	amount *= times
	opened *= times


## The bar the struck body shares with others takes `adds` of it (enemies/shared_bar.gd).
func land_shared(adds: float) -> void:
	# Nothing of it lands: there is no share to count.
	if adds > 0.0:
		shared *= adds / amount
	amount = adds


## Rules §8г.22: dealt by a heavy body (a brute's, the boss's: Traits.HITS_HEAVY) - the hero takes it with his whole
## body. False once its source is gone.
func from_heavy() -> bool:
	return source is Actor and (source as Actor).has_trait(Traits.HITS_HEAVY)

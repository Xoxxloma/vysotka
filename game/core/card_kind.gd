## The kinds of a card on offer (§8щ): an upgrade, an active chamber, a passive one, an elite's
## trophy. The run's offers name them, the cards' screens draw each its own frame (CardFrame).
class_name CardKind
extends RefCounted

const UPGRADE := &"upgrade"
const ACTIVE := &"active"
const PASSIVE := &"passive"
const ELITE := &"elite"
const KINDS: Array[StringName] = [UPGRADE, ACTIVE, PASSIVE, ELITE]

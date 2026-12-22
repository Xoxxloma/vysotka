## One drum module. Pure data: what it is called and how it weighs on the drum.
## What the module does lives in ModuleEffects; rules are in
## docs/features/drum-brawl/design.md, section 4.
class_name ModuleDef
extends RefCounted

## Its letters on a mark (the hero's ChamberMark, a copy's), as many as the widget's framed ones.
const LETTERS := 3
## A mark's letters for no module.
const NO_LETTERS := "—"

var id: StringName
## Name shown to the player.
var title: String
## One of ModuleDb.CATEGORIES: &"impact", &"elemental", &"body", &"mad", &"rare".
var category: StringName
## A strong module: the install screen names its misfire tax (no shot is taxed in the loop).
var strong: bool
## A handmade module gives the larger psychosis base.
var handmade: bool
## One line about the effect for the install screen.
var text: String
## A passive augment (rules §8б.1, 11): its effect is on while it is in the
## drum; a shot from its chamber is a misfire.
var passive: bool
## The name on the drum widget's chamber (rules §8б.20); the title when none.
var short: String


## Its letters on a mark: the short name's first LETTERS, else the title's, upper case.
func letters() -> String:
	return (short if not short.is_empty() else title).left(LETTERS).to_upper()

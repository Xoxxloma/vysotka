## One drum module. Pure data: what it is called and how it weighs on the drum.
## What the module does lives in ModuleEffects; rules are in
## docs/features/drum-brawl/design.md, section 4.
class_name ModuleDef
extends RefCounted

var id: StringName
## Name shown to the player.
var title: String
## One of ModuleDb.CATEGORIES: &"impact", &"elemental", &"body", &"mad", &"rare".
var category: StringName
## A strong module adds the misfire tax to every loaded chamber.
var strong: bool
## A handmade module gives the larger psychosis base.
var handmade: bool
## One line about the effect for the install screen.
var text: String

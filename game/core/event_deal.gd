## Rules §8ш.4: a resident's deal as it was made (RunDirector.event_done, the run's log): the event, the choice, what
## it cost and what it gave. A gift not given keeps its «none» (NAN, &"", "", false).
class_name EventDeal
extends RefCounted

var event: StringName = &""
## The row taken (its id; ResidentEvents.LEAVE gone away; &"won" the foreman's competition won;
## ResidentDeal.PICKED a card chosen after the row, PAID a prize or a debt come later).
var choice: StringName = &""
## The row was his other offer, in place of the ordinary one (ResidentDeal.Row.instead); "" the ordinary.
var instead: String = ""

# --- what it cost (or gave back) ---
## The health paid (never fatal), the psychosis changed (up +, down -), the scrap paid (-) or given (+).
var hp_paid: float = 0.0
var psychosis: float = 0.0
var scrap: int = 0

## The module given up (the Accountant's), the floor of psychosis raised (NAN: none), the rungs of the tier's alarm
## moved (up +, down -; 0 none).
var given_up: StringName = &""
var cobalt: float = NAN
var alarm: int = 0

# --- what it gave ---
## The health healed (the moonshine, the drip).
var hp_gained: float = NAN
## §8л.13: the moonshiner's swap opened.
var swap: bool = false
## The card drawn (the queue), a level up (the Deputy's copy).
var upgrade: StringName = &""
## §8ш.6: the share the fists gained (the off-shift's).
var fists: float = NAN
## §8ш.3: the notebook's gift (run/residents/stray_thing.gd) and the health or armour it raised the most by; the module
## a deal silenced or raised (the Tuner's, the Accountant's).
var gift: StringName = &""
## The levels on offer beside `gift` that came flashed (the Accountant's, AugmentDraw.flashed), it among them or not.
var flashed: Array[StringName] = []
var hp_max: float = NAN
var armor: float = NAN
## §8ш.10: the share the hero's run gained (the delivery's).
var speed: float = NAN
## §8ш.3: the stray thing touched - a note from reality dropped, the board's leak ("" none).
var reality_note: bool = false
var leak: String = ""
## §8ш.3: the foreman's competition to come.
var fight: bool = false

# --- §8яц.3: the foreman's competition won (`competed`): its seconds, his blows and damage, his shield broken ---
var competed: bool = false
var fight_sec: float = -1.0
var hits: int = 0
var hero_damage: float = 0.0
var shield_broken: int = 0

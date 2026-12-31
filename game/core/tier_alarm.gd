## One tier's alarm (rules §8яю.2; made by run/alarm.gd): its level and what is counted towards the next, in the save
## or as a run keeps it.
class_name TierAlarm
extends RefCounted

## The tier (1..Tiers.MOST).
var tier: int = 1
## Its level (0 the tier's own base alone) and the highest it goes.
var level: int = 0
var cap: int = 0
## The wins over its boss towards the next level, the deaths on it in a row.
var wins: int = 0
var deaths: int = 0
## Its boss was won once, whatever its level now.
var beaten: bool = false
## The wins over its boss left to the next level; 0 at the cap.
var to_next: int = 0
## What changed in it since the player was last told (run/alarm.gd shown()); null nothing.
var news: AlarmChange = null

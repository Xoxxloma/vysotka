## The words the things of a run's build are tied by (rules §8яяг.17): a passive's and a card's row says which it `gives` and
## which it `takes`; a word is taken from any source, no thing names another. A word is a promise: the thing gives it at any
## level, and what comes of it is what the takers hear. What each means as it happens - BuildFacts.
class_name BuildWords
extends RefCounted

## The hero's dash, a chamber's flight that counts as one.
const DASH := &"dash"
## A body stunned, slowed, burning or wounded (Actor.is_weakened).
const WEAK := &"weak"
## An enemy the hero sent into a wall or into another.
const WALL := &"wall"
## An enemy dead by the hero, whatever he did it with.
const KILL := &"kill"
const CRIT := &"crit"
## The strong strike.
const STRIKE := &"strike"
## A blow on the hero, taken or stopped.
const HURT := &"hurt"
const ALL: Array[StringName] = [DASH, WEAK, WALL, KILL, CRIT, STRIKE, HURT]
## The keys of a row that hold them.
const KEYS: Array[String] = ["gives", "takes"]


## What is wrong with the words of `row`: "unknown word <word>"; [] none.
static func row_errors(row: Dictionary) -> PackedStringArray:
	var wrong := PackedStringArray()
	for key in KEYS:
		var words: Array = row.get(key, [])
		for word: StringName in words:
			if not ALL.has(word):
				wrong.append("unknown word %s" % word)
	return wrong

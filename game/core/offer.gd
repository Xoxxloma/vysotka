## A choice the run offers the player (docs/engineering.md §14 П11): a service of the run makes it, sends it up by one
## signal and goes on by its answer; the interface opens the screen its kind names in its registry, and the screen
## answers by the offer's own methods. Taken by nobody (no interface: the tests, the bots) it passes by at once, as a
## StageCue does: its fallback chosen, or closed with no choice. The kinds are the services' own (no list here).
class_name Offer
extends RefCounted

## The player chose `id` (one of `ids`); the offer is answered.
signal chosen(id: StringName)
## The offer went with no choice (closed, or passed by with no fallback); it is answered.
signal closed

## The rule's choices the run's record keeps (opens): an upgrade's (§8б.13), an augmentation's (§8б.7), a module's
## install (§8а.11, §8у.13).
const UPGRADE_CHOICE := &"upgrade"
const AUGMENT_CHOICE := &"augment"
const MODULE_CHOICE := &"module"

## What is offered: the key of the interface's registry of screens.
var kind: StringName
## The rule's choice it opens anew (UPGRADE_CHOICE, AUGMENT_CHOICE, MODULE_CHOICE: the run's record writes it as it is
## sent); &"" - none new: a choice open already shown again (a card turned down, back from the circle), or one the
## record does not keep.
var opens: StringName = &""
## Its title ("" none) and its options: ids, a line each, a price each (0 free), an amount each (a reward's).
var title: String = ""
var ids: Array[StringName] = []
var lines: Array[String] = []
var prices: Array[int] = []
var amounts: Array[float] = []
## Chosen when nobody takes it (pass_by); &"" - it closes with no choice.
var fallback: StringName = &""
var _taken: bool = false
var _answered: bool = false


func _init(p_kind: StringName) -> void:
	kind = p_kind


## What it offers - the rule's options, in order: its ids (a kind with an extra answer of its screen's, or with options
## of its own, says so).
func options() -> Array[StringName]:
	return ids.duplicate()


## The options of its that come flashed (AugmentDraw.flashed), in order: none for a kind with nothing of the drum's.
func flashed() -> Array[StringName]:
	return []


## A screen shows it: it answers the offer later.
func take() -> void:
	_taken = true


func taken() -> bool:
	return _taken


## True once chosen or closed: a second answer is not heard.
func answered() -> bool:
	return _answered


## The player chose `id`; false (nothing said) for an id not offered or an offer answered already.
func choose(id: StringName) -> bool:
	if _answered or not ids.has(id):
		return false
	_answered = true
	chosen.emit(id)
	return true


## The player went with no choice; nothing said for an offer answered already.
func close() -> void:
	if _answered:
		return
	_answered = true
	closed.emit()


## Sent up (the service's signal emitted): taken by nobody, it passes by now (pass_by).
func after_sent() -> void:
	if not _taken:
		pass_by()


## Taken by nobody: its fallback chosen, or closed with no choice.
func pass_by() -> void:
	if fallback != &"" and choose(fallback):
		return
	close()

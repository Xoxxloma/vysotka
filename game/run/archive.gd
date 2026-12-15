## Rules §8ч (task 21, idea 9): the teacher's archive - his notes of what he
## noticed that the player gathers: the residents' notes from the rooms and the
## cards of the enemies (the scriptwriter's NOTE_<N>_TITLE / _TEXT, CARD_<ROLE>_
## TITLE / _TEXT). Kept in meta.cfg through MetaStore ([archive], game-
## developer's И12 keeps it crash-safe); «Новая игра» wipes it.
## - Notes: 10 of tier 1 (1-10), 10 of tier 2 (11-20), 4 «things from the
##   reality» (21-24: the teacher's plan, a petrol receipt, an ambulance's call
##   card, a list of tools) - those only after breakthrough 2, by psychosis
##   (§8ч.6: none under REAL_FROM_PSYCHOSIS, ×1 to REAL_PSYCHOSIS, ×2 from it);
##   the stray thing's touch (§8ш) lays one at the thing at once (real_note).
##   No repeat till all of the tier's are found.
## - Cards: a role's at its first switching off; the stranger's (the hero
##   himself) open from the first.
class_name Archive
extends RefCounted

const NOTES_TIER_1: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const NOTES_TIER_2: Array[int] = [11, 12, 13, 14, 15, 16, 17, 18, 19, 20]
const NOTES_REAL: Array[int] = [21, 22, 23, 24]
const NOTE_TITLE := "NOTE_%d_TITLE"
const NOTE_TEXT := "NOTE_%d_TEXT"
## The plaque as one is picked up: «Записка: %s».
const NOTE_PICKED := &"NOTE_PICKED"
## §8ч.3: the unread on the teacher's talk line: «новое %d».
const NEW_TEXT := &"ARCHIVE_NEW"
## The real ones: after this breakthrough; by psychosis (§8ч.6, story.md «чем
## выше психоз, тем чаще»): weight 0 under REAL_FROM_PSYCHOSIS, 1 from it,
## REAL_WEIGHT from REAL_PSYCHOSIS.
const REAL_FROM := 2
const REAL_FROM_PSYCHOSIS := 40.0
const REAL_PSYCHOSIS := 70.0
const REAL_WEIGHT := 2.0
## The cards in the archive's order: the stranger first, tier 1's six, the
## workshops' three, the elite, the phantom, the bosses, the core. Role -> its
## strings' name (CARD_<NAME>_TITLE).
const CARDS: Array[StringName] = [
	&"hero", &"creep", &"shooter", &"support", &"brute", &"jumper", &"kamikaze",
	&"fixer", &"fused", &"shock", &"loader", &"welder", &"inspector", &"elite", &"phantom", &"boss", &"brigade", &"house_core",
]
const CARD_NAMES: Dictionary[StringName, String] = {
	&"hero": "HERO", &"creep": "CREEP", &"shooter": "SHOOTER", &"support": "HEALER",
	&"brute": "BRUTE", &"jumper": "JUMPER", &"kamikaze": "KAMIKAZE", &"fixer": "FIXER",
	&"fused": "FUSED", &"shock": "SHOCK", &"loader": "LOADER", &"welder": "WELDER", &"inspector": "INSPECTOR",
	&"elite": "ELITE", &"phantom": "PHANTOM",
	&"boss": "TRIO", &"brigade": "BRIGADE", &"house_core": "CORE",
}
## Open from the first (§8ч.2): the stranger - Рыжий himself.
const OPEN_AT_ONCE: Array[StringName] = [&"hero"]
## Task 27, §9: a card not met yet - its title (its picture a dark silhouette, no text).
const UNKNOWN_TITLE := &"CARD_UNKNOWN_TITLE"


static func notes_of_tier(tier: int) -> Array[int]:
	if tier >= 2:
		return NOTES_TIER_2
	return NOTES_TIER_1


static func is_real(note: int) -> bool:
	return NOTES_REAL.has(note)


static func note_title(note: int) -> String:
	return Strings.of(StringName(NOTE_TITLE % note))


static func note_text(note: int) -> String:
	return Strings.of(StringName(NOTE_TEXT % note))


## The notes found, in the order found.
static func notes_found() -> Array[int]:
	var out: Array[int] = []
	for item in MetaStore.archive_list("notes"):
		out.append(int(item))
	return out


## The next note of a cleared room of tier `tier` (0: none left to give - never
## happens: a tier's all found, they come again): the tier's not found yet (all
## of them once they are all found); the real ones after breakthrough REAL_FROM,
## each weighing real_weight(`psychosis`); `real_due` - a real one.
static func next_note(tier: int, rng: RandomNumberGenerator, real_due: bool = false, psychosis: float = 0.0) -> int:
	var found := notes_found()
	var own: Array[int] = []
	for note in notes_of_tier(tier):
		if not found.has(note):
			own.append(note)
	if own.is_empty():
		own = notes_of_tier(tier).duplicate()
	var real: Array[int] = []
	if MetaStore.breakthroughs() >= REAL_FROM:
		for note in NOTES_REAL:
			if not found.has(note):
				real.append(note)
		if real.is_empty() and real_due:
			real = NOTES_REAL.duplicate()
	if real_due and not real.is_empty():
		return real[rng.randi_range(0, real.size() - 1)]
	var weight := real_weight(psychosis)
	var total := float(own.size()) + float(real.size()) * weight
	var pick := rng.randf() * total
	if pick < float(own.size()) or real.is_empty() or weight <= 0.0:
		return own[mini(int(pick), own.size() - 1)]
	return real[mini(int((pick - float(own.size())) / weight), real.size() - 1)]


## §8ч.6: a real note's weight at `psychosis` - 0 under 40, 1 to 70, 2 from 70.
static func real_weight(psychosis: float) -> float:
	if psychosis >= REAL_PSYCHOSIS:
		return REAL_WEIGHT
	return 1.0 if psychosis >= REAL_FROM_PSYCHOSIS else 0.0


## §8ч.6: the stray thing's note - a real one not found yet (any real one once
## all are found), whatever the breakthroughs and the psychosis.
static func real_note(rng: RandomNumberGenerator) -> int:
	var found := notes_found()
	var real: Array[int] = []
	for note in NOTES_REAL:
		if not found.has(note):
			real.append(note)
	if real.is_empty():
		real = NOTES_REAL.duplicate()
	return real[rng.randi_range(0, real.size() - 1)]


## Note `note` found (once): unread till read in the notebook.
static func find_note(note: int) -> bool:
	return MetaStore.archive_add("notes", str(note))


## Note `note` read in the notebook (§8ч.3: its dot gone; the teacher's «новое N»
## one less - Events.meta_changed, once).
static func read_note(note: int) -> void:
	if MetaStore.archive_add("notes_read", str(note)):
		Events.meta_changed.emit()


static func is_note_read(note: int) -> bool:
	return MetaStore.archive_list("notes_read").has(str(note))


## The roles whose cards are open, in the archive's order.
static func cards_open() -> Array[StringName]:
	var opened := MetaStore.archive_list("cards")
	var out: Array[StringName] = []
	for role in CARDS:
		if OPEN_AT_ONCE.has(role) or opened.has(String(role)):
			out.append(role)
	return out


## Role `role`'s card opened (once); false when it was, or it has none.
static func open_card(role: StringName) -> bool:
	if not CARD_NAMES.has(role) or OPEN_AT_ONCE.has(role):
		return false
	return MetaStore.archive_add("cards", String(role))


static func read_card(role: StringName) -> void:
	if OPEN_AT_ONCE.has(role):
		return
	if MetaStore.archive_add("cards_read", String(role)):
		Events.meta_changed.emit()


static func is_card_read(role: StringName) -> bool:
	return MetaStore.archive_list("cards_read").has(String(role))


static func card_title(role: StringName) -> String:
	return Strings.of(StringName("CARD_%s_TITLE" % CARD_NAMES.get(role, "")))


static func card_text(role: StringName) -> String:
	return Strings.of(StringName("CARD_%s_TEXT" % CARD_NAMES.get(role, "")))


## The cards an enemy switched off opens: its role's, the elite's if it was
## one, the phantom's if it was one (a phantom is no role of its own).
static func roles_of(enemy: Node) -> Array[StringName]:
	var out: Array[StringName] = []
	if enemy == null:
		return out
	if Phantom.is_phantom(enemy):
		out.append(&"phantom")
		return out
	var role: Variant = enemy.get(&"role")
	if role is StringName and CARD_NAMES.has(role):
		out.append(role)
	var elite: Variant = enemy.get(&"is_elite")
	if elite is bool and elite:
		out.append(&"elite")
	return out


## Every card `enemy` (switched off) opens; the roles newly opened.
static func open_for(enemy: Node) -> Array[StringName]:
	var out: Array[StringName] = []
	for role in roles_of(enemy):
		if open_card(role):
			out.append(role)
	return out


## Unread: the notes found and the cards open not read yet (the stranger's
## card read from the first, as the hero's own).
static func unread() -> int:
	var count := 0
	for note in notes_found():
		count += 0 if is_note_read(note) else 1
	for role in cards_open():
		if not OPEN_AT_ONCE.has(role) and not is_card_read(role):
			count += 1
	return count


## §8ч.3: on the teacher's talk line, «E — тетрадь · лом N · новое K» - the
## «новое K» ("" while all is read).
static func new_line() -> String:
	var count := unread()
	return Strings.of(NEW_TEXT) % count if count > 0 else ""


## All the notes there are (24).
static func notes_total() -> int:
	return NOTES_TIER_1.size() + NOTES_TIER_2.size() + NOTES_REAL.size()


## §8ч.3: the notebook's «Записки» (PerkShopScreen's page "notes") - the notes
## found in their numbers' order: [{"id" (its number as a string), "title",
## "text", "read"}].
static func notes_page() -> Array[Dictionary]:
	var found := notes_found()
	found.sort()
	var read := MetaStore.archive_list("notes_read")
	var out: Array[Dictionary] = []
	for note in found:
		out.append({"id": str(note), "title": note_title(note), "text": note_text(note), "read": read.has(str(note))})
	return out


## §8ч.3: its «Картотека» ("cards") - the cards open in the archive's order:
## [{"id" (the role), "title", "text", "read"}]; the stranger's read from the first.
## Task 27, §9: every card in the archive's order - the met ones (`met`) their
## title and text, read or not; the others «Наблюдений нет», no text, nothing to
## read (their picture a silhouette, the screen's).
static func cards_page() -> Array[Dictionary]:
	var read := MetaStore.archive_list("cards_read")
	var open := cards_open()
	var out: Array[Dictionary] = []
	for role in CARDS:
		if open.has(role):
			out.append({"id": String(role), "title": card_title(role), "text": card_text(role),
				"read": OPEN_AT_ONCE.has(role) or read.has(String(role)), "met": true})
		else:
			out.append({"id": String(role), "title": Strings.of(UNKNOWN_TITLE), "text": "", "read": true, "met": false})
	return out

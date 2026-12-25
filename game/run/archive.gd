## Rules §8ч: the teacher's archive - the residents' notes from the rooms and the enemies' cards
## (a role's at its first switching off) that the player gathers. Kept in meta.cfg through
## MetaStore ([archive]); «Новая игра» wipes it.
class_name Archive
extends RefCounted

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
## workshops' three, the elite, the phantom, the bosses, the core (cards(): a role's card not here comes before
## the elite's). A role's strings' name (CARD_<NAME>_TITLE) is its row's (RoleDef.card).
const CARDS: Array[StringName] = [
	&"hero", &"creep", &"shooter", &"support", &"brute", &"jumper", &"kamikaze",
	&"fixer", &"fused", &"shock", &"loader", &"welder", &"inspector", &"elite", &"phantom", &"boss", &"brigade", &"house_core",
]
## The strings' names of the cards that are no role's of the registry.
const OWN_CARDS: Dictionary[StringName, String] = {
	&"hero": "HERO", &"elite": "ELITE", &"phantom": "PHANTOM", &"boss": "TRIO", &"brigade": "BRIGADE", &"house_core": "CORE",
}
## A role's card not in CARDS comes before this one.
const ROLES_END := &"elite"
## Open from the first (§8ч.2): the stranger - Рыжий himself.
const OPEN_AT_ONCE: Array[StringName] = [&"hero"]
## A card not met yet - its title (its picture a dark silhouette, no text).
const UNKNOWN_TITLE := &"CARD_UNKNOWN_TITLE"


## The notes the cleared rooms of `tier` give (its TierDef.notes).
static func notes_of_tier(tier: int) -> Array[int]:
	return Tiers.def(tier).notes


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
## each weighing real_weight(`psychosis`); `real_due` - a real one. §8ц.10: the note about the tier's boss never comes
## last - half of the tier's found without it, it is the tier's next.
static func next_note(tier: int, rng: RandomNumberGenerator, real_due: bool = false, psychosis: float = 0.0) -> int:
	var found := notes_found()
	var own: Array[int] = []
	for note in notes_of_tier(tier):
		if not found.has(note):
			own.append(note)
	var of_boss := Tiers.def(tier).boss.note
	var boss_due := own.has(of_boss) and own.size() * 2 <= notes_of_tier(tier).size()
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
		return of_boss if boss_due else own[mini(int(pick), own.size() - 1)]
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


## Every card in the archive's order: CARDS with the registry's roles' cards it has not got before ROLES_END.
static func cards() -> Array[StringName]:
	var out: Array[StringName] = CARDS.duplicate()
	var at := out.find(ROLES_END)
	for def: RoleDef in Roles.all():
		if def.card != "" and not out.has(def.id):
			out.insert(at, def.id)
			at += 1
	return out


## The strings' name of card `role` (OWN_CARDS, else its role's row); "" for none.
static func card_name(role: StringName) -> String:
	if OWN_CARDS.has(role):
		return OWN_CARDS[role]
	var def := Roles.of(role)
	return def.card if def != null else ""


## The roles whose cards are open, in the archive's order.
static func cards_open() -> Array[StringName]:
	var opened := MetaStore.archive_list("cards")
	var out: Array[StringName] = []
	for role in cards():
		if OPEN_AT_ONCE.has(role) or opened.has(String(role)):
			out.append(role)
	return out


## Role `role`'s card opened (once); false when it was, or it has none.
static func open_card(role: StringName) -> bool:
	if card_name(role) == "" or OPEN_AT_ONCE.has(role):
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
	return Strings.of(StringName("CARD_%s_TITLE" % card_name(role)))


static func card_text(role: StringName) -> String:
	return Strings.of(StringName("CARD_%s_TEXT" % card_name(role)))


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
	if role is StringName and card_name(role as StringName) != "":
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


## All the notes there are: the tiers' (TierDef.notes) and the real ones.
static func notes_total() -> int:
	var all: Array[int] = NOTES_REAL.duplicate()
	for tier in range(1, Tiers.MOST + 1):
		for note in Tiers.def(tier).notes:
			if not all.has(note):
				all.append(note)
	return all.size()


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
## Every card in the archive's order - the met ones (`met`) their title and text, read or not;
## the others «Наблюдений нет», no text, nothing to read (their picture a silhouette, the screen's).
static func cards_page() -> Array[Dictionary]:
	var read := MetaStore.archive_list("cards_read")
	var open := cards_open()
	var out: Array[Dictionary] = []
	for role in cards():
		if open.has(role):
			out.append({"id": String(role), "title": card_title(role), "text": card_text(role),
				"read": OPEN_AT_ONCE.has(role) or read.has(String(role)), "met": true})
		else:
			out.append({"id": String(role), "title": Strings.of(UNKNOWN_TITLE), "text": "", "read": true, "met": false})
	return out

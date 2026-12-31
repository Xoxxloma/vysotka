## The screen of one of the three (§8л.5) as an offer (docs/engineering.md §14 П11): his page - his rows, the scrap,
## the engineer's reset (§8л.6), the teacher's tasks, pages of lore and his notebook's archive (§8л.12, §8ч.3); the
## screen asks by the offer's methods - buy a row, the reset, an archive's item read - and the run answers and gives
## the page anew (paged). The screen shut closes it. No class_name: preload("res://run/director/ally_offer.gd").
extends Offer

const SELF := preload("res://run/director/ally_offer.gd")
const KIND := &"ally"

## A row with a step to sell asked to be bought (the run's MetaPerks.buy decides by its scrap).
signal buy_asked(id: StringName)
## The engineer's reset confirmed.
signal reset_asked
## §8ч.3: a note or a card of the notebook's archive shown for the first time (the run marks it read).
signal note_read(note: int)
signal card_read(role: StringName)
## The page given anew (after a purchase, the reset, F1's actions).
signal paged

## Whose screen: BasementAlly.DOCTOR / ENGINEER / TEACHER.
var who: StringName
## What the screen shows (PerkShopScreen's page): "who", "title", "scrap", "rows", "reset", "tasks", "pages", "notes"...
var page: Dictionary


func _init(p_page: Dictionary) -> void:
	super(KIND)
	page = p_page
	who = page.get("who", &"")


## `p_who`'s screen as the meta stands now.
static func of(p_who: StringName) -> SELF:
	return SELF.new(_page_of(p_who))


## The page anew from the meta as it stands (paged).
func repage() -> void:
	page = _page_of(who)
	paged.emit()


func buy(id: StringName) -> void:
	if not answered():
		buy_asked.emit(id)


func reset() -> void:
	if not answered():
		reset_asked.emit()


## §8ч.3: the note `note` shown in the notebook for the first time.
func read_note(note: int) -> void:
	note_read.emit(note)


## §8ч.3: the card of `role` shown in the notebook for the first time.
func read_card(role: StringName) -> void:
	card_read.emit(role)


## What `p_who`'s screen shows: his rows, the scrap; the engineer's reset (§8л.6: MetaPerks.spent(), all but the
## notebook); the teacher's tasks and the pages of lore open (§8л.12), his notebook's «Записки» and «Картотека» (§8ч.3).
static func _page_of(p_who: StringName) -> Dictionary:
	var built := {
		"who": p_who, "title": BasementAlly.title_of(p_who), "scrap": MetaPerks.scrap(),
		"rows": MetaPerks.rows(p_who),
	}
	if p_who == BasementAlly.ENGINEER:
		built["reset"] = MetaPerks.spent()
	if p_who == BasementAlly.TEACHER:
		built["tasks"] = TeacherTasks.tasks()
		var pages: Array[Dictionary] = []
		for lore: Dictionary in TeacherTasks.lore():
			if lore.get("open", false):
				pages.append(lore)
		built["pages"] = pages
		built["notes"] = Archive.notes_page()
		built["notes_total"] = Archive.notes_total()
		built["cards"] = Archive.cards_page()
		built["cards_total"] = Archive.cards().size()
	return built

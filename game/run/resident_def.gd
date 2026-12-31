## One resident as data (docs/engineering.md §14 П4): everything a resident of the event rooms (§8ш) differs by from the
## others, in one row - his tier, his looks, the thing by him, who says which line, his deal's script. The run reads the
## fields and names no resident; his deal is a file of its own (ResidentDeal), its numbers in it. from_row() checks the
## row's keys.
class_name ResidentDef
extends RefCounted

## Who says a line: the key part of his plate's name (NAME the event's own) or HERO.
const NAME := "NAME"
const HERO := "HERO"
## The greetings of one with no `greets` of his own: this many, in his own voice.
const GREET_COUNT := 4
## The keys a row must have.
const KEYS: Array[String] = ["tier", "ready", "deal"]
## The keys a row may leave out: a field left out stays empty.
const OPTIONAL: Array[String] = [
	"model", "companions", "named", "thing", "goods", "beside", "overlays", "talk", "greets", "asides", "portrait",
	"voices", "strays", "breakthroughs", "tour",
]

## Its id: the key part of its texts (EVENT_<ID>_*), its room's (rooms/neighbour_rooms.gd).
var id: StringName
## The tier he lives on; 0 - any.
var tier: int = 0
## He comes in a run. Not ready: on the neighbours' tour's second stand alone (NeighbourTour), his tier's room given to
## the tier below's.
var ready: bool = false
## His deal's script (res://...gd, a ResidentDeal).
var deal: String = ""
## His model (art/characters/<model>/fixed.glb, NeighbourLook); "" - a thing alone, no one by it (§8ш.3).
var model: String = ""
## Who stands with him, silent; the companion his plate's name hangs over ("" - over him).
var companions: Array[String] = []
var named: String = ""
## The thing he stands by (a prop of the house): [prop, size]; [] none.
var thing: Array = []
## The goods (FindLook) in place of `thing` - its prop where the finds' models are missing; &"" none.
var goods: StringName = &""
## A second thing by the first, as `thing`.
var beside: Array = []
## The epoch's overlays bolted onto his thing (Overlays' kinds and rows: [overlay, where, its height's band]).
var overlays: Array = []
## His meeting talk: a speaker a line (TALK_1..N); [] no talk (a thing).
var talk: Array[String] = []
## His greetings (GREET_1..N), a speaker each.
var greets: Array[String] = []
## The second voice in his talk (NeighbourTalks._add_aside): the part of his it comes after -> [who says it, its lines'
## parts].
var asides: Dictionary[String, Array] = {}
## His portrait in the dialogue window (art/portraits/<who>): the model's where his row names none; &"" none. Another voice's own, by the voice.
var portrait: StringName = &""
var voices: Dictionary[String, StringName] = {}
## A thing alone: the things it may be, one a room by the run's seed - the key part of its texts -> its `thing`.
var strays: Dictionary[StringName, Array] = {}
## He comes only after this many breakthroughs (§8ш.5).
var breakthroughs: int = 0
## The tier of the neighbours' tour he stands on: `tier`'s, one of any tier by his row.
var tour: int = 0


## The resident `p_id` of `row` (KEYS and what of OPTIONAL it has); null, with an error, for a row missing a key or
## holding one more.
static func from_row(p_id: StringName, row: Dictionary) -> ResidentDef:
	var wrong := row_errors(row)
	if not wrong.is_empty():
		push_error("ResidentDef %s: %s" % [p_id, ", ".join(wrong)])
		return null
	var out := ResidentDef.new()
	out.id = p_id
	out.tier = row["tier"]
	out.ready = row["ready"]
	out.deal = row["deal"]
	out.model = row.get("model", "")
	out.companions.assign(row.get("companions", []) as Array)
	out.named = row.get("named", "")
	out.thing = row.get("thing", [])
	out.goods = row.get("goods", &"")
	out.beside = row.get("beside", [])
	out.overlays = row.get("overlays", [])
	out.talk.assign(row.get("talk", []) as Array)
	out.greets.assign(row.get("greets", _own_greets()) as Array)
	out.asides.assign(row.get("asides", {}) as Dictionary)
	out.portrait = row.get("portrait", StringName(out.model))
	out.voices.assign(row.get("voices", {}) as Dictionary)
	out.strays.assign(row.get("strays", {}) as Dictionary)
	out.breakthroughs = row.get("breakthroughs", 0)
	out.tour = row.get("tour", out.tier)
	return out


## What is wrong with `row`'s keys: "missing <key>", "unknown <key>"; [] none.
static func row_errors(row: Dictionary) -> PackedStringArray:
	var wrong := PackedStringArray()
	for each: String in KEYS:
		if not row.has(each):
			wrong.append("missing %s" % each)
	for each: Variant in row:
		if not KEYS.has(str(each)) and not OPTIONAL.has(str(each)):
			wrong.append("unknown %s" % each)
	return wrong


static func _own_greets() -> Array[String]:
	var out: Array[String] = []
	out.resize(GREET_COUNT)
	out.fill(NAME)
	return out


## The key of his text `part` (NAME, LINE_1, OPT_1, AFTER_1...); a thing's by which of `strays` it is (`stray`), its
## OPT_n its own where the table has it, else the one all of them share.
func key(part: String, stray: StringName = &"") -> StringName:
	if not strays.is_empty():
		var own := StringName("EVENT_STRAY_%s_%s" % [stray, part])
		if not part.begins_with("OPT") or Strings.of(own) != String(own):
			return own
	return StringName("EVENT_%s_%s" % [String(id).to_upper(), part])


## The thing by him: `thing`, or the one of `strays` it is.
func thing_of(stray: StringName) -> Array:
	return thing if strays.is_empty() else strays.get(stray, [])

## Extension probe «a card's line «now → then»» (rules §8яяг.27; docs/ARCHITECTURE.md, «Как добавить вещь»): a stand-in card
## says which of the hero's numbers it changes by one entry of its row, `says`, and the choice's card has the line - by
## the number the hero then has. No file of the game knows the card.
extends TestCase

const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const Words := preload("res://tests/stubs/words.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CARD := &"probe_said"
const GAIN := 11.0


class SaidTable:
	extends CardTable

	func _init() -> void:
		super([{"id": CARD, "style": &"heavy", "says": [&"max_hp", &"damage_taken"]}] as Array[Dictionary])

	func apply(taken: Dictionary, add: Callable) -> void:
		if holds(taken, CARD):
			add.call(&"player/max_hp", Tuning.Op.ADD, GAIN)


var _table := SaidTable.new()
var _words := Words.new()


func cleanup() -> void:
	Upgrades.clear()
	StyleCards.register_table(_table, false)
	_words.drop()
	super()


func test_a_row_s_says_is_the_card_s_line() -> bool:
	StyleCards.register_table(_table)
	_words.put({&"UPGRADE_PROBE_SAID_TITLE": "Проба", &"UPGRADE_PROBE_SAID_LINE": "Здоровья больше."})
	var hero := PLAYER_SCENE.instantiate() as Player
	add_node(hero)
	var run := RunState.new()
	var before := hero.health.max_hp
	var card: Dictionary = REWARD_CARDS.upgrades(run, null, [CARD] as Array[StringName], 0).cards[0]
	run.upgrades[CARD] = 1
	Upgrades.apply(run.upgrades)
	check_near(hero.health.max_hp, before + GAIN, "control: taken, it works")
	check_eq(card.get("now_then"), "Здоровье: %d → %d" % [roundi(before), roundi(hero.health.max_hp)], "its line, the number it does not move left out")
	return true

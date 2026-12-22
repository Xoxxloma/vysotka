## Rules §8н.13 (task 19): the player's texts by key - game/text/strings.csv,
## Godot's translation in the language of Settings.locale(). A Node says tr(key);
## code with no Node at hand (a static function) says Strings.of(key). A hint
## with keys in it («{interact} — выйти») by the device: Strings.hint(key, gamepad).
class_name Strings
extends RefCounted


## The text of `key` in the language now (the key itself when the table has none).
static func of(key: StringName) -> String:
	return String(TranslationServer.translate(key))


## The text of `key` with each "{action}" the key it has now (Settings.hint).
static func hint(key: StringName, gamepad: bool) -> String:
	return Settings.hint(of(key), gamepad)


## A number as the catalog writes it, a decimal comma: 2.8 -> "2,8"; 3.0 -> "3";
## 0.375 -> "0,38".
static func decimal(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	var tenths := is_equal_approx(value, snappedf(value, 0.1))
	return ("%.1f" % value if tenths else "%.2f" % snappedf(value, 0.01)).replace(".", ",")


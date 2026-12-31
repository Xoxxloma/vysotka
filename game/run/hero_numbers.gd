## The hero's numbers a card may change, one row each (row()): the count is the fight's own function, its limits in it -
## a blow, a recharge, a dash are counted here by the code that strikes, recharges and dashes. A thing that changes one
## names it in its row's `says` (CardTable, ModuleDef); run/now_then.gd writes «now → then». Its words are the strings
## table's, NUMBER_<ID>, with {n}, {chamber}, {what} (what the metres are of), {at} (PSYCHOSIS_AT). No class_name:
## preload("res://run/hero_numbers.gd").
extends RefCounted

const LEVELS := preload("res://drum/module_levels.gd")
const PASSIVES := preload("res://drum/passive_numbers.gd")
const OVERCLOCK := preload("res://drum/overclock.gd")
const RECHARGE := preload("res://drum/recharge.gd")
const BODY := preload("res://player/player_numbers.gd")
const DASH_UPS := preload("res://run/dash_upgrades.gd")
const PSYCH := preload("res://run/psych_effects.gd")
const HOT_SHOP := preload("res://drum/trophies/hot_shop.gd")
## The kind of its texts in the strings table.
const TEXTS := &"NUMBER"
## The psychosis over the floor the psychosis' numbers are said at (they grow by it, and by nothing on the card).
const PSYCHOSIS_AT := 10.0


## One number: how it is counted and written.
class Number:
	extends RefCounted
	## It is written to this step.
	var step: float
	## (build: Build) -> float: the number as the fight has it now; NAN - the build has none.
	var count: Callable
	## The same with no limit in it: the number at its limit is told by it. None - it has no limit.
	var unbound: Callable
	## It is the card's own blow: before the card there was none.
	var own: bool

	func _init(p_step: float, p_count: Callable, p_unbound: Callable = Callable(), p_own: bool = false) -> void:
		step = p_step
		count = p_count
		unbound = p_unbound
		own = p_own


## The hero's build a number is counted in, as it is or as a thing would make it.
class Build:
	extends RefCounted
	var taken: Dictionary
	var drum: Drum
	## The chamber whose shot strikes; null - none.
	var chamber: ModuleDef
	var overclocked: bool = false
	## A chamber's own passive as if held at `level`.
	var with: StringName = ModuleDb.NONE
	var level: int = 0
	## Source -> what it lays on the knobs in place of what it does now: key -> [{op, value}].
	var laid: Dictionary[StringName, Dictionary] = {}

	func _init(p_taken: Dictionary, p_drum: Drum) -> void:
		taken = p_taken
		drum = p_drum
		chamber = ModuleEffects.striker(drum) if drum != null else null
		overclocked = chamber != null and drum.is_overclocked(chamber.id)

	## `what` (func(add: Callable)) laid under `source`, in place of what it lays now.
	func lay(source: StringName, what: Callable) -> void:
		var by_key: Dictionary[StringName, Array] = {}
		what.call(func(key: StringName, op: Tuning.Op, value: float) -> void:
			(by_key.get_or_add(key, []) as Array).append({"op": op, "value": value}))
		laid[source] = by_key

	## What `count` (a Number's) comes to in this build.
	func counted(count: Callable) -> float:
		var out := count.bind(self)
		for source in laid:
			var inner := out
			out = func() -> float: return Tuning.supposing(source, laid[source], inner)
		return out.call()

	## The chamber's shot as the drum would fire it at one nothing more is said of, its passives' shares together at most
	## `most`; it goes nowhere.
	func shot(most: float) -> Shot:
		var out := Shot.new(chamber.id)
		out.damage = ShooterEffects.damage_scale(chamber.id)
		out.scale = LEVELS.strength(drum, chamber.id, overclocked, out.damage)
		out.size = LEVELS.sizes(OVERCLOCK.scale(&"overclock/area", chamber.id) if overclocked else 1.0)
		out.overclocked = overclocked and not chamber.always_overclocked
		out.might = ShotMight.new(most, [])
		out.might.raise(PASSIVES.stronger(drum, chamber.id, with, level))
		PASSIVES.grow(out.size, drum, chamber.id, with, level)
		PASSIVES.turn(out, drum, with, level)
		return out


static var _table_cache: Dictionary[StringName, Number] = {}


## Number `id`'s row; null - there is none.
static func row(id: StringName) -> Number:
	if _table_cache.is_empty():
		for rows: Dictionary[StringName, Number] in [_body(), _hands(), _drum(), _chamber(), _psychosis()]:
			_table_cache.merge(rows)
	return _table_cache.get(id)


## Number `id`'s line with `n` for its number, in `build`.
static func line(id: StringName, build: Build, n: String) -> String:
	var what := build.chamber
	return Strings.fill(Strings.key_of(TEXTS, id), {
		"n": n, "at": roundi(PSYCHOSIS_AT), "chamber": what.short if what != null else "",
		"what": Strings.word(what.text_key("SIZE")) if what != null else "",
	})


static func _body() -> Dictionary[StringName, Number]:
	var rows := Player.TUNING_DEFAULTS
	return {
		&"max_hp": Number.new(1.0, func(_build: Build) -> float: return BODY.max_hp(rows)),
		&"damage_taken": Number.new(1.0, func(_build: Build) -> float: return BODY.damage_taken(rows) * 100.0),
		&"run_speed": Number.new(0.1, func(_build: Build) -> float: return BODY.run_speed(rows)),
		&"dash_charges": Number.new(1.0, func(_build: Build) -> float: return BODY.dash_charges(rows),
			func(_build: Build) -> float: return Tuning.f(Hero.DASH_CHARGES, rows[Hero.DASH_CHARGES])),
		&"dash_recharge": Number.new(0.01, func(_build: Build) -> float: return BODY.dash_recharge(rows)),
		&"dash_length": Number.new(0.1, func(_build: Build) -> float: return BODY.dash_length(rows)),
		&"dash_ram": Number.new(1.0, func(_build: Build) -> float: return DASH_UPS.ram_damage() * PlayerDamage.scale(), Callable(), true),
		&"dash_landing": Number.new(1.0, func(_build: Build) -> float: return DASH_UPS.landing_damage() * PlayerDamage.scale(), Callable(), true),
	}


static func _hands() -> Dictionary[StringName, Number]:
	return {
		&"fist_damage": Number.new(1.0, func(_build: Build) -> float: return _fist()),
		&"fist_pace": Number.new(0.1, func(_build: Build) -> float: return Fists.pace()),
		&"third_damage": Number.new(1.0, func(_build: Build) -> float: return Fists.blow(true) * PlayerDamage.scale()),
		&"third_push": Number.new(1.0, func(_build: Build) -> float: return Fists.finisher_push() * PlayerDamage.knockback_scale()),
		&"third_pause": Number.new(0.01, func(_build: Build) -> float: return Fists.recovery(),
			func(_build: Build) -> float: return Tuning.f(&"fists/finisher_recovery", Fists.TUNING[&"fists/finisher_recovery"])),
		&"strike_damage": Number.new(1.0, func(_build: Build) -> float: return Strike.blow() * PlayerDamage.scale()),
		&"strike_rested": Number.new(1.0, func(_build: Build) -> float: return Strike.blow(1.0) * PlayerDamage.scale()),
		&"strike_ring": Number.new(1.0, func(_build: Build) -> float: return Strike.ring() * PlayerDamage.scale(), Callable(), true),
		&"strike_every": Number.new(0.01, func(_build: Build) -> float: return Strike.every()),
		&"strike_push": Number.new(1.0, func(_build: Build) -> float: return Strike.push() * PlayerDamage.knockback_scale()),
		# The least a slam takes; the faster the body, the more.
		&"wall_slam": Number.new(1.0, func(_build: Build) -> float: return _least_slam()),
		&"crit_chance": Number.new(1.0, func(_build: Build) -> float: return Crit.chance() * 100.0,
			func(_build: Build) -> float: return Crit.tuned(&"crit/chance")),
		&"crit_weakened": Number.new(1.0, func(_build: Build) -> float: return Crit.chance_of(true) * 100.0,
			func(_build: Build) -> float: return Crit.tuned(&"crit/chance") + Crit.tuned(&"crit/weakened")),
	}


static func _drum() -> Dictionary[StringName, Number]:
	return {
		&"recharge": Number.new(0.01, func(build: Build) -> float: return _recharge(build, 0), func(_build: Build) -> float: return _cards_share()),
		&"recharge_row": Number.new(0.01, func(build: Build) -> float: return _recharge(build, ShooterEffects.bolt_most()),
			func(_build: Build) -> float: return _cards_share() * ShooterEffects.bolt_share(ShooterEffects.bolt_most())),
		&"swing_cut": Number.new(0.01, func(build: Build) -> float:
			var own := Tuning.f(&"drum/charge_per_hit", DrumController.TUNING[&"drum/charge_per_hit"])
			return own + StyleCards.SHOOTER.swing_cut(build.taken)),
	}


static func _chamber() -> Dictionary[StringName, Number]:
	var out: Dictionary[StringName, Number] = {
		&"chamber_damage": Number.new(1.0, func(build: Build) -> float: return _blow(build, LEVELS.tuned(&"module/might_most")),
			func(build: Build) -> float: return _blow(build, INF) * _over(build)),
		&"chamber_size": Number.new(0.1, func(build: Build) -> float: return _metres(build),
			func(build: Build) -> float: return _metres(build, INF)),
		&"chamber_repeat": Number.new(1.0, func(build: Build) -> float: return _share_of_blow(build, 1.0, ShooterEffects.tuned(&"doubler/scale")), Callable(), true),
		&"chamber_ricochet": Number.new(1.0, func(build: Build) -> float: return _share_of_blow(build, ShooterEffects.tuned(&"ricochet/scale"), 1.0), Callable(), true),
	}
	# What the chamber's own effect says of its shot (ModuleEffect.says).
	for id: StringName in [&"chamber_targets", &"chamber_burn", &"chamber_fire", &"chamber_seconds"]:
		out[id] = Number.new(0.1, func(build: Build) -> float: return _said(build, id))
	return out


static func _psychosis() -> Dictionary[StringName, Number]:
	var fists := func(_build: Build) -> float: return PSYCH.tuned(&"psy/fists_per") * PSYCH.tuned(&"psy/rung_scale")
	var held := func(_build: Build) -> float: return PSYCH.tuned(&"psy/held_per") * PSYCH.tuned(&"psy/rung_scale")
	var reach := func(_build: Build) -> float: return PSYCH.tuned(&"psy/reach_per") * PSYCH.tuned(&"psy/rung_scale")
	var taken := func(_build: Build) -> float: return PSYCH.tuned(&"psy/taken_per") * PSYCH.tuned(&"psy/rung_scale")
	return {
		&"psychosis_fist": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(_fist), fists),
		&"psychosis_weakened": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(func() -> float: return _fist() * Crit.on_weakened()), held),
		&"psychosis_reach": Number.new(0.1, func(_build: Build) -> float: return _at_psychosis(_fist_reach), reach),
		&"psychosis_taken": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(_taken), taken),
		&"psychosis_crit": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(func() -> float: return Crit.chance() * 100.0),
			func(_build: Build) -> float: return PSYCH.tuned(&"psy/crit_per")),
		&"breakdown_fist": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(_fist, 0.0, true)),
		&"breakdown_taken": Number.new(1.0, func(_build: Build) -> float: return _at_psychosis(_taken, 0.0, true)),
		&"billet_damage": Number.new(1.0, func(_build: Build) -> float: return _billet(), Callable(), true),
	}


static func _fist() -> float:
	return Fists.blow() * PlayerDamage.scale()


static func _least_slam() -> float:
	return Tuning.f(&"enemy/wall_slam_damage", Enemy.BASE_TUNING[&"enemy/wall_slam_damage"]) * PlayerDamage.slam_scale() * PlayerDamage.scale()


static func _fist_reach() -> float:
	return Tuning.f(&"fists/range", Fists.TUNING[&"fists/range"])


static func _taken() -> float:
	return BODY.damage_taken(Player.TUNING_DEFAULTS) * 100.0


## `count` with the psychosis `over` its floor, its effects laid by the fight's own hand; `breakdown` - «Аварийный режим» on.
static func _at_psychosis(count: Callable, over: float = PSYCHOSIS_AT, breakdown: bool = false) -> float:
	var build := Build.new({}, null)
	build.lay(PSYCH.LIVE, PSYCH.lay.bind(PSYCH.numbers_at(over, over, breakdown)))
	return build.counted(func(_build: Build) -> float: return count.call())


## «Горячий цех»'s billet by the run's psychosis this moment; NAN - at none it does not fly.
static func _billet() -> float:
	var blow := HOT_SHOP.blow_in(Engine.get_main_loop() as SceneTree)
	return blow if blow > 0.0 else NAN


static func _cards_share() -> float:
	return maxf(Tuning.f(DrumController.CARDS_SHARE, DrumController.TUNING[DrumController.CARDS_SHARE]), 0.0)


## The recharge a shot starts with `shots` of them fired in a row, whatever row stands now.
static func _recharge(build: Build, shots: int) -> float:
	if build.chamber == null:
		return NAN
	var setup := DrumController.SETUP_MODULES.has(build.chamber.id)
	return Tuning.supposing(ShooterEffects.SOURCE_BOLT, {}, func() -> float:
		return RECHARGE.of_shot(_cards_share() * ShooterEffects.bolt_share(shots), setup, DrumController.TUNING))


static func _blow(build: Build, most: float) -> float:
	if build.chamber == null:
		return NAN
	var shot := build.shot(most)
	var effect := ModuleEffect.of(shot.id)
	var own := effect.blow_of(shot, shot.tune(build.chamber.blow, LEVELS.default_of(build.chamber.blow)))
	return own * shot.scale * shot.damage * shot.might.whole(effect.blow_more(shot)) * PlayerDamage.scale()


## How far module/damage_scale goes over what the limit of the shot's strength lets through.
static func _over(build: Build) -> float:
	return ShooterEffects.damage_scale(build.chamber.id)


## The metres of the chamber's shot, its shares together at most `most`; below 0 - the game's own limit.
static func _metres(build: Build, most: float = -1.0) -> float:
	if build.chamber == null or build.chamber.size == &"":
		return NAN
	var shot := build.shot(0.0)
	if most >= 0.0:
		shot.size.most = most
	return shot.tune(build.chamber.size, LEVELS.default_of(build.chamber.size))


## A blow at `share` of the chamber's, of a shot at `by` of its strength.
static func _share_of_blow(build: Build, share: float, by: float) -> float:
	if build.chamber == null:
		return NAN
	return ModuleEffects.blow_in(build.drum, build.chamber, ShooterEffects.damage_scale(build.chamber.id), by) * share * PlayerDamage.scale()


static func _said(build: Build, id: StringName) -> float:
	if build.chamber == null:
		return NAN
	var shot := build.shot(LEVELS.tuned(&"module/might_most"))
	return ModuleEffect.of(shot.id).says(id, shot)

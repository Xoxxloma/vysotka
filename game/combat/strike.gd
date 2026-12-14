## The hero's strong strike (rules §8в.1-2, task 10): instead of the grab, on its
## button (RMB), when `grab/enabled` is 0 or in the drum's loop (preset 7, R-46).
## Stands under Player/WeaponMount beside the Fists and the Grab; with the grab
## on it does nothing.
##
## A press roots the hero for `strike/windup` (the Fists do not punch). Rules
## §8яд (task 25, section 1) with the critic's §8яд.5б: the strong strike always
## comes out or says why. Only a blow that knocks him down breaks the windup
## off - a push of `strike/break_push` 6 m/s and more (the brute's circle,
## piston and charge, the kamikaze, the barrel, the fused's sector, the
## loader's ram) or BREAK_TAGS' (the press, the Trio's mop, charge, falling
## chunks and keys) - and a stun, a grab, a flight or his death; a creep's, a
## shooter's, a shock-worker's or the welder's blow hurts him and the windup
## goes on. Broken off: the sound and «СОРВАН» beside him (HeroCaption). His
## dash cancels it and keeps the press: the blow right after the dash (the
## weapons' buffer waits for a dash). `strike/buffer` 0.2 s: a press at the end
## of the fists' series, a dash or the pause comes out as soon as it may; a
## press earlier in the uncharged strike's pause is refused - a dry click
## (Events.strike_refused; the chamber's mark over him blinks grey) - never
## silence.
##
## The aim chambers (§8яд section 2 with §8яд.2 and the critic's §8яд.5б: the
## throws, ModuleEffects.THROWN_MODULES - «Синтез», «Керогаз» and those to come):
## under the hammer they show nothing but the mark over the hero; the first
## press with the drum charged opens the aim (aim_opened: ModuleEffects draws
## its circle under the cursor, white - grey with «ПОМЕХИ» in a fixer's field),
## no blow, the hero walks; the second press throws there - the throw alone, no
## fist (the drum fires the chamber; the hero's clip the throw's); LMB or his
## dash closes it, the charge kept; Q too (the drum turned, at Q's own cost:
## the lead); the charge gone or the
## chamber no more a throw closes it too. Not charged, a press is the plain
## uncharged strike. The pad: its trigger the same button, the right stick the
## aim. Task 51.8 (the author: «при нажатии первый раз появляется вектор и при
## нажатии второй раз по текущему вектору стреляет перк»): the chambers with a
## direction (ModuleDb.DIRECTED: «Гиперболоид», «Гарпун», «Стриж», «Помеха»)
## aim the same way while `strike/aim_directed` is 1 -
## the first press opens the aim (the shot's own shape on the floor,
## drum/aim_shape.gd), the second is the press of before: the windup, the fist's
## blow and the shot with it, along the aim then (is_aimed() till the blow: the
## shape stays through the windup); the aim closes as the windup begins (counted
## as thrown). A press refused or lost in the buffer leaves it open. Under a
## roulette's draw (the chamber not known) no aim of theirs: at once, as with
## the knob 0. Then the blow: every enemy within `strike/range` of the arc
## `strike/arc_deg` in front of the aim, measured to its body as the fists'
## punch is, takes `strike/damage` and a push of `strike/knockback` (a brute
## `strike/brute_knockback_scale` of it, Enemy._strike_knockback_scale). The
## things of the room in the arc take a heavy blow.
##
## In the loop the drum (game-developer2's DrumController.strike_shot) is asked
## at the blow, once (a windup broken off never asks it): charged - its chamber
## fired with the blow and the blow is whole, no pause of its own (the drum's
## recharge holds it); not charged (no charge, no live enemies, or a passive
## chamber's misfire) - damage and push `strike/uncharged_scale` of it and
## `strike/uncharged_cooldown` before the next; a module that carries the hero
## itself («Стриж») strikes on arrival instead of this blow, which never lands.
## With no drum in the scene the strike is not charged. Outside the loop the
## drum is not asked: the blow is whole, with `strike/uncharged_cooldown` after
## it (nothing else holds it).
##
## «Торсион» (§8яс.11а, task 51; in place of «Довесок»'s second charge): with
## `strike/torsion` over 0 the blow's damage in the arc, charged or not, grows by
## it × the share of `strike/torsion_sec` gone by since his last strong strike
## that came out (a misfire's too) - whole in a fresh room; the blow spends it
## all. A throw, a carry («Стриж»), Q's shot, a windup broken off or cancelled by
## a dash spend none. The push, the shot, «Молот»'s ring (the lead: its share is
## of the blow without the gain) and «Картечь» are as they were. Its sign is on
## the blow alone (TORSION_SIGN): the arc held twice as long, a crit's hit-stop.
##
## «Таран-привод» (§8яф.7, task 55, with §8яф.13, task 56; Trophies sets
## sweep_of): asked as a windup begins - with the trophy in its slot every blow
## goes as a sweep: the trophy's reach and arc in place of the strike's. Those the
## strike's own arc and reach take get the blow whole («Торсион»'s gain with it),
## no mark of the trophy on it; the others in the sweep the blow × its `far` and
## the blow's whole push, marked the trophy's (sweeping, before the hits: the
## trophy wets the floor). Charged or not, out of an aim too; a carry, a throw and
## a windup broken off or cancelled sweep nothing. «Молот»'s ring takes those the
## sweep did not.
##
## Its hits are the fists' (HitInfo.KIND_MELEE, `fists/damage_scale` and the
## player's scales), tagged TAG. It does not charge the drum: that is a swing of
## the fists (rules §8в.5).
class_name Strike
extends WeaponBase

## The windup began.
signal windup_started
## The windup was broken off: no blow.
signal broken_off
## §8яд (task 25): broken off by `reason` (BREAK_HIT, BREAK_STUN, BREAK_DEATH).
signal broken(reason: StringName)
## §8яд: a press refused by `reason` (REFUSE_PAUSE: the uncharged strike's pause).
signal refused(reason: StringName)
## §8яд section 2: the aim of a throw chamber opened / closed (`how`: AIM_THROWN,
## AIM_LMB, AIM_DASH, AIM_Q, AIM_LOST).
signal aim_opened
signal aim_closed(how: StringName)
## The blow landed (`carried`: a carrying module struck instead, `hits` 0).
signal struck(hits: int, kills: int, charged: bool, carried: bool)
## §8яф.7: the blow now coming out goes as a sweep along `aim` (before its hits).
signal sweeping(aim: Vector3)

const TUNING: Dictionary[StringName, float] = {
	## Seconds the hero stands before the blow (no card cuts it since §8яс: «Разгон» the third punch's now).
	&"strike/windup": 0.25,
	&"strike/range": 2.4,
	&"strike/arc_deg": 110.0,
	&"strike/damage": 20.0,
	## m/s: about 4 m at the enemies' friction.
	&"strike/knockback": 16.0,
	## The brute's push by the strike: instead of his own brute/knockback_scale.
	&"strike/brute_knockback_scale": 0.5,
	## An uncharged strike: damage and push times this, and its own pause.
	&"strike/uncharged_scale": 0.6,
	## The uncharged strike's damage alone times this, its push as it was
	## (rules §8м: «Пневмоудар» bought adds +0.15 a step).
	&"strike/uncharged_damage_scale": 1.0,
	&"strike/uncharged_cooldown": 1.2,
	## §8яд (task 25): a press this long before it may strike comes out then (was 0.1).
	&"strike/buffer": 0.2,
	## §8яд.5б (the critic): a blow on the hero breaks the windup off from this push on (m/s).
	&"strike/break_push": 6.0,
	## §8яс.11а (task 51, «Торсион»; the card lays both): the blow's damage more by
	## this share once `strike/torsion_sec` have gone by since his last strong strike
	## that came out - grown evenly from 0, spent whole by the blow; 0 - none.
	&"strike/torsion": 0.0,
	&"strike/torsion_sec": 4.0,
	## §8яс.11 («Молот»): every enemy within `strike/hammer_radius` round the hero but
	## the arc's takes this share of the blow's damage, no push; 0 - none.
	&"strike/hammer": 0.0,
	&"strike/hammer_radius": 3.0,
	## §8яу.20 (task 50, «Инерция»: the crossing sets it): from this psychosis on no blow
	## on the hero breaks the windup off; 0 off. §8яу.41 (task 58): the mark 70 gone - 60.
	&"strike/berserk": 0.0,
	&"strike/berserk_from": 60.0,
	## Task 51.8: 1 - a chamber with a direction (ModuleDb.DIRECTED) under the hammer
	## aims first, as a throw does; 0 - it fires with the one press (build task-50).
	&"strike/aim_directed": 1.0,
}
## «Неваляшка» (player/tumbler.gd): the hero's meta while he stands - no push
## moves him (Player.apply_knockback), none breaks the windup off (BREAK_TAGS' do).
const UNPUSHABLE := &"unpushable"
## The tag of its hits (HitInfo.tag).
const TAG := &"strike"
## §8яд.5б: what else breaks a windup off - heavy blows with no push of theirs
## (the press, the Trio's mop and charge, her falling chunks and keys -
## boss_chunk.gd's and boss_keys.gd's TAG, scripts with no class name).
const BREAK_TAGS: Array[StringName] = [MachinePress.TAG, Boss.MOP_TAG, Boss.CHARGE_TAG, &"chunk", &"keys"]
## Why a windup was broken off, why a press was refused (the record, §8яд.4).
const BREAK_HIT := &"hit"
const BREAK_STUN := &"stun"
const BREAK_DEATH := &"death"
const REFUSE_PAUSE := &"pause"
## How an aim closed (the record: opened aims, throws, cancels by LMB, dash, Q).
const AIM_THROWN := &"thrown"
const AIM_LMB := &"lmb"
const AIM_DASH := &"dash"
const AIM_Q := &"q"
const AIM_LOST := &"lost"
## «СОРВАН» beside him (the scriptwriter's).
const BROKEN_TEXT := &"STRIKE_BROKEN"
## Outside the loop the drum is not asked: the strike is whole (R-46).
const WHOLE := {"charged": true, "carries": false, "outcome": &"", "module": &""}
## The knob of the grab (Grab.TUNING): 0 gives its button to the strike.
const GRAB_KEY := &"grab/enabled"
## What the hints of the controls call the button (controls()).
const GRAB_HINT := &"HINT_GRAB_WORDS"
const STRIKE_HINT := &"HINT_STRIKE_WORDS"
## Rules §8в.16г, §8д.20 (task 13): in the loop the button strikes and shoots.
const LOOP_HINT := &"HINT_LOOP_WORDS"
## Where the drum's controller is found (game-developer2's DrumController.GROUP;
## a test's stand-in joins it too, hence strike_shot is called by name).
const DRUM_GROUP := DrumController.GROUP
const MAX_TARGETS := 32
const ARC_SEGMENTS := 12
const ARC_FLASH_SEC := 0.12
## §8яс.11а («Торсион»'s sign): a blow with this share of its gain and over - the
## arc held this many times longer, a crit's hit-stop (`crit/stop`) when it lands.
const TORSION_SIGN := 0.5
const TORSION_ARC := 2.0
## The blow is the hero's: his teal, the edge of its reach only (§8г.15).
const ARC_COLOR := Color(Palette.HERO, ARC_ALPHA)
const POINT_BLANK := 0.05

var _winding: bool = false
var _windup_left: float = 0.0
var _cooldown_left: float = 0.0
## «Торсион» (§8яс.11а): seconds since his last strong strike that came out, on
## the pause's clock; INF - none yet in this room (the gain whole).
var _since_blow: float = INF
## The share of «Торсион»'s gain (0..1) the blow now coming out carries - the
## record reads it at Events.strike_struck; -1: no card, or no blow of the fist.
var torsion_blow: float = -1.0
## The hurtboxes the last arc struck («Молот»'s ring spares them).
var _arc_struck: Array[Hurtbox] = []
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
## Unscaled seconds since the arc was shown: a hit-stop does not hold it.
var _arc_age: float = 0.0
## Seconds the arc shown now stays («Торсион»'s sign: longer).
var _arc_sec: float = ARC_FLASH_SEC
var _owner_health: Health
## The record's counts (§8яд.4): presses of its button, blows that came out,
## windups broken off (reason -> n), presses refused in the pause, windups a dash cancelled.
var presses: int = 0
var blows: int = 0
var broken_by: Dictionary[StringName, int] = {}
var refusals: int = 0
var dash_cancels: int = 0
## §8яд: the aim of a throw chamber open.
var _aiming: bool = false
## Task 51.8: the windup under way (and its shot) came out of an open aim.
var _aimed: bool = false
## Aims opened, and how they closed (how -> n).
var aims: int = 0
var aims_closed: Dictionary[StringName, int] = {}
## §8яф.13 («Таран-привод»): () -> {reach, arc_deg, far, trophy} - the sweep a blow
## whose windup begins now goes as; {} none. The windup's own, kept till its blow.
var sweep_of: Callable = Callable()
var _sweep: Dictionary = {}


## The grab's button is the strike's: `grab/enabled` 0, or the drum's loop
## (preset 7, whatever `grab/enabled` says: the shot needs the strike, R-46).
static func is_on() -> bool:
	return Tuning.f(GRAB_KEY, Grab.TUNING[GRAB_KEY]) < 0.5 or Guards.loop_on()


## A hint of the controls as the button is now: «захват / бросок», «сильный
## удар», or in the drum's loop «сильный удар / выстрел» (§8д.20).
static func controls(text: String) -> String:
	if not is_on():
		return text
	return text.replace(Strings.of(GRAB_HINT), Strings.of(LOOP_HINT) if Guards.loop_on() else Strings.of(STRIKE_HINT))


func _ready() -> void:
	super._ready()
	Tuning.f(GRAB_KEY, Grab.TUNING[GRAB_KEY])
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.name = "StrikeFlash"
	_arc.mesh = _arc_mesh
	_arc.material_override = make_glow_material(ARC_COLOR)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.top_level = true
	_arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arc.visible = false
	add_child(_arc)
	if is_instance_valid(aimer):
		_owner_health = aimer.get_node_or_null(^"Health") as Health
		if _owner_health != null:
			_owner_health.damaged.connect(_on_owner_damaged)
	# §8яс.11а: the hero comes into a room - «Торсион»'s gain whole.
	Events.tier_room_started.connect(_on_room_started)


func _exit_tree() -> void:
	if Events.tier_room_started.is_connected(_on_room_started):
		Events.tier_room_started.disconnect(_on_room_started)
	if _owner_health != null and is_instance_valid(_owner_health) and _owner_health.damaged.is_connected(_on_owner_damaged):
		_owner_health.damaged.disconnect(_on_owner_damaged)


## True from the press until the blow lands or is broken off: the hero stands.
func is_winding_up() -> bool:
	return _winding


## Seconds of the windup left; 0 when there is none.
func windup_left() -> float:
	return _windup_left if _winding else 0.0


## Seconds of the uncharged strike's pause left.
func cooldown_left() -> float:
	return _cooldown_left


## «Торсион» (§8яс.11а): the share (0..1) of its gain a strong strike now would
## carry - 0 right after one, 1 from `strike/torsion_sec` on (and in a fresh room).
func torsion_share() -> float:
	var sec := tune(&"strike/torsion_sec")
	return 1.0 if sec <= 0.0 else clampf(_since_blow / sec, 0.0, 1.0)


## The windup now (`strike/windup`).
func windup() -> float:
	return maxf(tune(&"strike/windup"), 0.0)


## A press now would start a strike.
func is_ready() -> bool:
	if not is_on() or _winding or _cooldown_left > 0.0:
		return false
	if owner_is_dashing() or not owner_in_control() or _owner_open() or _finisher_locked():
		return false
	return true


## Starts the windup. False when is_ready() says no.
func try_strike() -> bool:
	if not is_ready():
		return false
	# Task 51.8: a directed chamber's second press - the aim closes as its windup
	# begins (before windup_started: the hero's clip is the strike's, not a throw's).
	_aimed = _aiming
	_close_aim(AIM_THROWN)
	_winding = true
	_windup_left = windup()
	_sweep = sweep_of.call() if sweep_of.is_valid() else {}
	windup_started.emit()
	if _windup_left <= 0.0:
		_blow()
	return true


## Its button pressed: remembered for the buffer as any weapon's - but earlier
## in the uncharged strike's pause than the buffer it is refused (a dry click,
## never silence).
func press() -> void:
	if not enabled:
		return
	presses += 1
	# §8яд: the second press with the aim open throws; the first, charged with a
	# throw under the hammer, opens it - no blow either time. Task 51.8: a directed
	# chamber's second press goes on as the press of before (try_strike closes the aim).
	if _aiming:
		if not ModuleDb.DIRECTED.has(_aim_module()):
			_throw()
			return
	elif is_on() and not _winding and not owner_is_dashing() and _aim_due():
		_open_aim()
		return
	if is_on() and _cooldown_left > _buffer_sec():
		refusals += 1
		refused.emit(REFUSE_PAUSE)
		Events.strike_refused.emit(REFUSE_PAUSE)
		return
	super.press()


## True when `hit` on the hero breaks a windup off (§8яд.5б): a push of
## strike/break_push or more, or one of BREAK_TAGS' (a barrel's too).
static func breaks(hit: HitInfo) -> bool:
	if hit == null:
		return false
	if hit.knockback >= Tuning.f(&"strike/break_push", TUNING[&"strike/break_push"]) - 0.0001:
		return true
	return BREAK_TAGS.has(hit.tag) or hit.tag == EnvTarget.TAGS[EnvTarget.KIND_BARREL]


## True while the aim of a throw chamber is open.
func is_aiming() -> bool:
	return _aiming


## Task 51.8: true from the second press of a directed chamber's aim till its blow
## (or its windup broken off, cancelled): the shot comes out of an open aim.
func is_aimed() -> bool:
	return _aimed


## §8яф.7: the windup under way ends in a sweep («Таран-привод»; the hero's clip its own).
func is_sweeping() -> bool:
	return _winding and not _sweep.is_empty()


## Task 51.8: `id` under the hammer takes an aim first - a throw always, a chamber
## with a direction while `strike/aim_directed` is 1.
static func takes_aim(id: StringName) -> bool:
	if ModuleEffects.THROWN_MODULES.has(id):
		return true
	return ModuleDb.DIRECTED.has(id) and Tuning.f(&"strike/aim_directed", TUNING[&"strike/aim_directed"]) >= 0.5


## The drum's controller in the scene (DRUM_GROUP); null with none.
func _drum() -> Node:
	return get_tree().get_first_node_in_group(DRUM_GROUP) if is_inside_tree() else null


## §8яд: a press now would open the aim - the loop's drum charged (with live
## enemies) and a throw (task 51.8: or a chamber with a direction) under its hammer.
func _aim_due() -> bool:
	return _aim_module() != ModuleDb.NONE


## The chamber under the hammer a press now would aim; ModuleDb.NONE: none (not
## the loop, not charged, no aim of its kind - or, a directed one, a roulette's
## draw on: the chamber is not known before the shot, its shape would lie).
func _aim_module() -> StringName:
	if not Guards.loop_on():
		return ModuleDb.NONE
	var drum := _drum() as DrumController
	if drum == null or not drum.can_act():
		return ModuleDb.NONE
	var module := drum.drum.module_at(drum.drum.shot_chamber(drum.skip_empty()))
	if not takes_aim(module) or (ModuleDb.DIRECTED.has(module) and drum.is_drawn()):
		return ModuleDb.NONE
	return module


func _open_aim() -> void:
	_aiming = true
	# No earlier press waits in the buffer to fire it unasked.
	_buffer_left = 0.0
	aims += 1
	aim_opened.emit()
	Events.throw_aim.emit(&"opened")
	if not Events.drum_fired.is_connected(_on_drum_turned):
		Events.drum_fired.connect(_on_drum_turned)


func _close_aim(how: StringName) -> void:
	if not _aiming:
		return
	_aiming = false
	aims_closed[how] = int(aims_closed.get(how, 0)) + 1
	aim_closed.emit(how)
	Events.throw_aim.emit(how)
	if Events.drum_fired.is_connected(_on_drum_turned):
		Events.drum_fired.disconnect(_on_drum_turned)


## The second press: the throw alone - the drum fires the chamber (its module
## thrown at the cursor), no fist's arc, no pause of its own.
func _throw() -> void:
	if not _aim_due():
		_close_aim(AIM_LOST)
		return
	_close_aim(AIM_THROWN)
	_aimed = true
	var shot := _ask_drum()
	_aimed = false
	struck.emit(0, 0, bool(shot.get("charged", false)), false)


## Q turned the drum (a skip, a step or - §8яу.12, task 50 - its random shot) while
## the aim was open: it closes the aim at once, counted as Q's (§8яд.5б; Q costs
## what it always does - the lead, task 25) - not lost when Q's lock or its
## recharge follows.
func _on_drum_turned(result: Dictionary) -> void:
	var outcome := StringName(result.get("outcome", &""))
	if outcome == Drum.OUT_SKIP or outcome == Drum.OUT_STEP or StringName(result.get("via", &"")) == DrumController.VIA_Q:
		_close_aim(AIM_Q)


## The aim open: LMB, his dash or Q closes it; so does the charge gone.
func _advance_aim() -> void:
	if not _aiming:
		return
	if owner_is_dead() or not owner_in_control():
		_close_aim(AIM_LOST)
	elif owner_is_dashing():
		_close_aim(AIM_DASH)
	elif Input.is_action_just_pressed(&"punch"):
		_close_aim(AIM_LMB)
	elif not _aim_due():
		_close_aim(AIM_LOST)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"grab"


func _buffer_sec() -> float:
	return tune(&"strike/buffer")


func _use() -> bool:
	if not is_on():
		# The button is the grab's: the press is not this weapon's.
		return true
	return try_strike()


## Disabled (a screen, death): the windup is dropped quietly, no blow; an aim closed.
func _cancel() -> void:
	_close_aim(AIM_LOST)
	_aimed = false
	_sweep = {}
	if not _winding:
		return
	_winding = false
	_windup_left = 0.0
	broken_off.emit()


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_since_blow += delta
	_advance_aim()
	if _arc.visible:
		_arc_age += unscaled(delta)
		var left := arc_left(_arc_age, _arc_sec)
		var fading := _arc.material_override as StandardMaterial3D
		fading.albedo_color = Color(ARC_COLOR, ARC_COLOR.a * left)
		_arc.visible = left > 0.0
	if not _winding:
		return
	if owner_is_dead():
		_break_off(BREAK_DEATH)
		return
	if owner_is_dashing():
		# §8яд: his dash cancels it and keeps the press - the buffer waits for the
		# dash to end, then the blow comes out.
		_winding = false
		_windup_left = 0.0
		_aimed = false
		_sweep = {}
		dash_cancels += 1
		_buffer_left = maxf(_buffer_sec(), MIN_BUFFER_SEC)
		return
	if not owner_in_control():
		_break_off(BREAK_STUN)
		return
	_windup_left -= delta
	if _windup_left <= 0.0:
		_blow()


## A room of the tier begins: no strong strike in it yet («Торсион» whole).
func _on_room_started(_info: Dictionary) -> void:
	_since_blow = INF


## Broken off by `reason`: no blow, the sound and «СОРВАН» beside him (§8яд).
func _break_off(reason: StringName) -> void:
	if not _winding:
		return
	_winding = false
	_windup_left = 0.0
	_aimed = false
	_sweep = {}
	broken_by[reason] = int(broken_by.get(reason, 0)) + 1
	broken_off.emit()
	broken.emit(reason)
	Events.strike_broken.emit(reason)
	if is_instance_valid(aimer) and aimer is Node3D:
		HeroCaption.say(aimer as Node3D, Strings.of(BROKEN_TEXT))


## A blow that knocks the hero down breaks the windup off (rules §8в.1 with
## §8яд.5б); a lighter one hurts him and the windup goes on.
func _on_owner_damaged(hit: HitInfo) -> void:
	if not breaks(hit) or _unbroken():
		return
	# §8яс.11 («Неваляшка», the lead): standing, no push moves him and none breaks
	# it off; the heavy blows of BREAK_TAGS (the press, the mop, the chunks) still do.
	var tagged := BREAK_TAGS.has(hit.tag) or hit.tag == EnvTarget.TAGS[EnvTarget.KIND_BARREL]
	if not tagged and is_instance_valid(aimer) and aimer.has_meta(UNPUSHABLE):
		return
	_break_off(BREAK_HIT)


## «Инерция» (§8яу.20): at psychosis strike/berserk_from and over no hit breaks the windup.
func _unbroken() -> bool:
	var drum := _drum() as DrumController
	return tune(&"strike/berserk") >= 0.5 and drum != null and drum.psychosis_total() >= tune(&"strike/berserk_from")


## Open after an enemy broke free of the hands (Player.open_for): no strike.
func _owner_open() -> bool:
	return is_instance_valid(aimer) and aimer.has_method(&"is_open") and aimer.call(&"is_open")


## The pause after the finisher of the Fists beside it (rules 2.4a): no strike, as no grab.
func _finisher_locked() -> bool:
	var fists := get_parent().get_node_or_null(^"Fists") as Fists if get_parent() != null else null
	return fists != null and fists.finisher_lock_left() > 0.0


## What the drum says at the blow: {charged, carries, outcome, module}.
func _ask_drum() -> Dictionary:
	var none := {"charged": false, "carries": false, "outcome": &"", "module": &""}
	if not is_inside_tree():
		return none
	var drum := get_tree().get_first_node_in_group(DRUM_GROUP)
	if drum == null or not drum.has_method(&"strike_shot"):
		return none
	var shot: Variant = drum.call(&"strike_shot")
	return shot if shot is Dictionary else none


func _blow() -> void:
	_winding = false
	_windup_left = 0.0
	var sweep := _sweep
	_sweep = {}
	if owner_is_dead():
		_aimed = false
		return
	blows += 1
	var loop := Guards.loop_on()
	var shot := _ask_drum() if loop else WHOLE
	_aimed = false
	var charged := bool(shot.get("charged", false))
	var carried := bool(shot.get("carries", false))
	# §8яс.11а («Торсион»): what this blow of the fist carries of its gain (a carry: no blow, none spent).
	var gain := maxf(tune(&"strike/torsion"), 0.0)
	torsion_blow = torsion_share() if gain > 0.0 and not carried else -1.0
	# §8яд.4 (task 25): the record counts the blows that came out.
	Events.strike_struck.emit(charged)
	if carried:
		struck.emit(0, 0, charged, true)
		return
	var scale := 1.0 if charged else maxf(tune(&"strike/uncharged_scale"), 0.0)
	# Uncharged, or whole outside the loop where no drum's recharge holds it.
	if not charged or not loop:
		_cooldown_left = maxf(tune(&"strike/uncharged_cooldown"), 0.0)
	var damage := tune(&"strike/damage") * Tuning.f(&"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"]) * scale
	if not charged:
		damage *= maxf(tune(&"strike/uncharged_damage_scale"), 0.0)
	# The blow, charged or not, spends the gain whole; its push as ever.
	var share := maxf(torsion_blow, 0.0)
	var heavy := gain > 0.0 and share >= TORSION_SIGN
	_since_blow = 0.0
	_arc_sec = ARC_FLASH_SEC * (TORSION_ARC if heavy else 1.0)
	# §8яф.13: a sweep - the trophy's reach and arc; the blow whole on those its own arc takes, × `far` on the rest.
	if not sweep.is_empty():
		sweeping.emit(aim_direction())
	var landed := _hit_arc(aim_direction(), damage * (1.0 + gain * share), tune(&"strike/knockback") * scale, sweep)
	if heavy and landed.x > 0:
		Events.hit_stop_requested.emit(Crit.tuned(&"crit/stop"))
	# §8яс.11 («Молот»): the ring round him - its share of this blow's damage, no push;
	# §8яс.11а (the lead): of the blow without «Торсион»'s gain.
	if tune(&"strike/hammer") > 0.0:
		landed += _hit_ring(aim_direction(), damage * tune(&"strike/hammer"))
	struck.emit(landed.x, landed.y, charged, false)


## Damages every enemy Hurtbox in the strike's arc along `aim`, once each, as
## the fists' punch does. With `sweep` (§8яф.13) in its reach and arc: those the
## strike's own arc and reach take - the blow whole, as with no sweep; the others
## `damage` × its `far` and the whole push, marked its trophy's. Returns (hits, kills).
func _hit_arc(aim: Vector3, damage: float, knockback: float, sweep: Dictionary = {}) -> Vector2i:
	var origin := attack_origin()
	var own_half := deg_to_rad(tune(&"strike/arc_deg")) * 0.5
	var reach := float(sweep.get("reach", tune(&"strike/range")))
	var half_arc := deg_to_rad(float(sweep["arc_deg"])) * 0.5 if sweep.has("arc_deg") else own_half
	if reach <= 0.0:
		return Vector2i.ZERO
	_show_arc(origin, aim, reach, half_arc)
	var space := get_world_3d().direct_space_state
	# Whom the strike's own reach takes: in a sweep the blow whole for them.
	var near: Array[Hurtbox] = _boxes_within(origin, tune(&"strike/range")) if not sweep.is_empty() else ([] as Array[Hurtbox])
	var struck_boxes: Array[Hurtbox] = []
	var hits := 0
	var kills := 0
	for hurtbox in _boxes_within(origin, reach):
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var push := aim
		var off := 0.0
		if to_target.length() > POINT_BLANK:
			push = to_target.normalized()
			off = aim.angle_to(push)
			if off > half_arc:
				continue
		struck_boxes.append(hurtbox)
		var wall := PhysicsRayQueryParameters3D.create(
			origin, Vector3(hurtbox.global_position.x, origin.y, hurtbox.global_position.z), Layers.WORLD
		)
		if not space.intersect_ray(wall).is_empty():
			continue
		var far := not sweep.is_empty() and not (near.has(hurtbox) and off <= own_half)
		var hit := PlayerDamage.hit(damage * (maxf(float(sweep.get("far", 1.0)), 0.0) if far else 1.0), HitInfo.KIND_MELEE, attacker(), push, knockback, TAG)
		# §8яф.14: the record gives the trophy what it added - the blows on the far ones.
		hit.trophy = StringName(sweep.get("trophy", &"")) if far else &""
		Crit.apply(hit, hurtbox)
		if hurtbox.take_hit(hit):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
	_arc_struck = struck_boxes
	# Rules §2а: a heavy blow, as the third of a series - a cover breaks too.
	Breakables.strike_arc(self, origin, aim, reach, half_arc, true)
	return Vector2i(hits, kills)


## The enemies' hurtboxes within `reach` of `origin` (a sphere), once each.
func _boxes_within(origin: Vector3, reach: float) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if reach <= 0.0:
		return out
	var shape := SphereShape3D.new()
	shape.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_TARGETS):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox != null and not out.has(hurtbox):
			out.append(hurtbox)
	return out


## §8яс.11 («Молот»; the lead: round the hero, a share of the blow's own damage
## with the fists' scales, no push, no crit): every enemy Hurtbox within
## `strike/hammer_radius` of him the arc did not strike (_arc_struck), once each,
## not through a wall - a blow of the fists (its tag theirs: a brute's armour
## counts it one, a shield takes it as a fist). Returns (hits, kills).
func _hit_ring(aim: Vector3, damage: float) -> Vector2i:
	var origin := attack_origin()
	var radius := tune(&"strike/hammer_radius")
	if radius <= 0.0 or damage <= 0.0:
		return Vector2i.ZERO
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := get_world_3d().direct_space_state
	var struck_boxes: Array[Hurtbox] = _arc_struck.duplicate()
	var hits := 0
	var kills := 0
	for result: Dictionary in space.intersect_shape(query, MAX_TARGETS):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null or struck_boxes.has(hurtbox):
			continue
		struck_boxes.append(hurtbox)
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var wall := PhysicsRayQueryParameters3D.create(origin, Vector3(hurtbox.global_position.x, origin.y, hurtbox.global_position.z), Layers.WORLD)
		if not space.intersect_ray(wall).is_empty():
			continue
		var push := to_target.normalized() if to_target.length() > POINT_BLANK else aim
		if hurtbox.take_hit(PlayerDamage.hit(damage, HitInfo.KIND_MELEE, attacker(), push, 0.0, &"")):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
	return Vector2i(hits, kills)


func _show_arc(origin: Vector3, aim: Vector3, reach: float, half_arc: float) -> void:
	draw_arc_edge(_arc_mesh, origin, aim, reach, half_arc, ARC_SEGMENTS)
	_arc.global_transform = Transform3D.IDENTITY
	var shown := _arc.material_override as StandardMaterial3D
	shown.albedo_color = ARC_COLOR
	_arc.visible = true
	_arc_age = 0.0

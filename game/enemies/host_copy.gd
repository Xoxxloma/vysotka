## Rules §8яе.3 (the author's plan 26, step 11; D-078): the hero's copy - an
## enemy of the Host's studio, the hero's model in a cold white (CopyLook: no
## teal anywhere, an enemy's spot). Its `strength` (host/copy_scale_*: 0.5, 0.75)
## is what its blows and shots do of the hero's own; its health is a boss's number,
## not the hero's: host/copy_hp x strength (500 / 750) - from the hero's health a
## copy fell to one series, and two at 0.75 killed him with any build (the
## critic's). The pace of an enemy: before a series' first blow the windup
## host/copy_windup 0.4 s (a red sweep of its reach), then the hero's own blows -
## his reach, arc and interval (fists/*), his damage x strength, the third his
## finisher. Its dash the hero's (player/dash_*): off from the hero's strong strike's
## windup when its dash is ready, a window of host/copy_dash_window after; at a
## distance it closes in by it. Slice A: the fists and the dash; the drum's
## shots, the icon and the lie come with slices B-C.
class_name HostCopy
extends Enemy

## Its fight (a state each).
enum State { CHASE, WINDUP, SERIES, RECOVERY, DASH, WINDOW, WARN, RAM }

const ROLE := &"host_copy"
const SCENE := "res://enemies/host_copy.tscn"
## The series: its blows, the last the finisher.
const BLOWS := 3
## A dash closes in from this far (m) and stops this near.
const DASH_FROM := 6.0
const DASH_TO := 2.0
## Off from the hero's strong strike within its reach and this more.
const DODGE_MARGIN := 1.0
const TIMER_EPSILON := 0.00001

## What it does of the hero's own (its wave's, the Host's; set before its ready).
var strength: float = 0.5
var state: State = State.CHASE
var telegraph: Telegraph
## What its fight did (tests, the record).
var series_done: int = 0
var blows_struck: int = 0
var dashes: int = 0
var _state_left: float = 0.0
var _blow: int = 0
var _attack_direction: Vector3 = Vector3.FORWARD
var _dash_ready_in: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO
var _windup_at: float = -1.0
var _age: float = 0.0
## The seconds of the series' first blow after its windup began (tests read it).
var first_blow_after: float = -1.0
## Slice B (§8яе.3): its drum - the hero's as its wave began (the Host's; null: no shots).
var drum: CopyDrum
## The shot it warns of now (CopyCasts.plan) and what it fired (tests, the record:
## {module, class, inside}).
var shot: Dictionary = {}
var fired: Array[Dictionary] = []
var broken_shots: int = 0
## «Панцирь»'s plates: the next hits taken whole; «Ярость»'s seconds left.
var casing_left: int = 0
var rage_left: float = 0.0
## «Стриж»: its ram's end, speed, damage; struck already.
var _ram_to: Vector3 = Vector3.ZERO
var _ram_speed: float = 0.0
var _ram_damage: float = 0.0
var _ram_struck: bool = false
var _mark: Label3D
## §8яе.4: its Host (his antennas, his record); the lie its icon shows now ({} the truth),
## decided as its recharge begins; it lied at the warning now (the record's "lied").
var host: Host
var lie: Dictionary = {}
var lies_told: int = 0
var _lied_now: bool = false
var _glitch_left: float = 0.0
var _lie_rng := RandomNumberGenerator.new()


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	telegraph = make_telegraph()
	_lie_rng.seed = hash([get_instance_id(), &"copy_lie"])
	if health != null:
		health.pre_hit = _pre_hit
	_build_mark()


func _tuning() -> Dictionary[StringName, float]:
	return Host.TUNING


func _max_hp() -> float:
	return Host.tuned(&"host/copy_hp") * maxf(strength, 0.01)


## The hero's own number of `key` (his scripts' defaults).
static func hero(key: StringName) -> float:
	if Fists.TUNING.has(key):
		return Tuning.f(key, Fists.TUNING[key])
	if Strike.TUNING.has(key):
		return Tuning.f(key, Strike.TUNING[key])
	if Player.TUNING_DEFAULTS.has(key):
		return Tuning.f(key, Player.TUNING_DEFAULTS[key])
	return Tuning.f(key, 0.0)


## Its blow `index` (0-based) of a series: [damage, knockback] - the hero's x strength.
func blow_numbers(index: int) -> Vector2:
	var finisher := index >= BLOWS - 1
	var damage := hero(&"fists/finisher_damage" if finisher else &"fists/damage")
	var knock := hero(&"fists/finisher_knockback" if finisher else &"fists/knockback")
	return Vector2(damage * strength, knock)


func _tick(delta: float) -> void:
	_age += delta
	_dash_ready_in = maxf(_dash_ready_in - delta, 0.0)
	rage_left = maxf(rage_left - delta, 0.0)
	if drum != null:
		drum.advance(delta)
	_show_mark()
	if not has_live_target():
		stop()
		telegraph.clear()
		return
	match state:
		State.CHASE:
			if _dodge():
				return
			if _shot_due():
				_enter(State.WARN)
				return
			_chase(delta)
		State.WARN:
			stop()
			face(shot.get("dir", direction_to_target()))
			if _timer_done(delta):
				_fire_shot()
		State.RAM:
			_ram(delta)
		State.WINDUP:
			face(_attack_direction)
			if _timer_done(delta):
				_enter(State.SERIES)
		State.SERIES:
			if _timer_done(delta):
				_strike_blow()
				_blow += 1
				if _blow >= BLOWS:
					series_done += 1
					_enter(State.RECOVERY)
				else:
					_state_left = hero(&"fists/interval")
		State.RECOVERY:
			if _timer_done(delta):
				_enter(State.CHASE)
		State.DASH:
			move_velocity = _dash_direction * _dash_speed()
			if _timer_done(delta):
				_enter(State.WINDOW)
		State.WINDOW:
			stop()
			face(direction_to_target())
			if _timer_done(delta):
				_enter(State.CHASE)


func _enter(next: State) -> void:
	state = next
	match next:
		State.CHASE:
			telegraph.clear()
			separation_enabled = true
		State.WINDUP:
			stop()
			separation_enabled = false
			_attack_direction = direction_to_target()
			face(_attack_direction)
			_blow = 0
			_windup_at = _age
			telegraph.show_polygon(Telegraph.sweep_outline(global_position, _attack_direction, hero(&"fists/range"), _half_arc(), 0.0))
			_state_left = Host.tuned(&"host/copy_windup")
		State.SERIES:
			telegraph.clear()
			_state_left = 0.0
		State.RECOVERY:
			stop()
			telegraph.clear()
			_state_left = hero(&"fists/finisher_recovery") * rest_scale()
		State.DASH:
			telegraph.clear()
			separation_enabled = false
			dashes += 1
			_dash_ready_in = hero(&"player/dash_cooldown")
			_state_left = hero(&"player/dash_duration")
			face(_dash_direction)
		State.WINDOW:
			stop()
			separation_enabled = true
			_state_left = Host.tuned(&"host/copy_dash_window")
		State.WARN:
			# §8яе.3: its shot - the red form where it will strike, true, for host/copy_warn.
			stop()
			separation_enabled = false
			_unmask_lie()
			shot = CopyCasts.plan(self, drum.next())
			var outline: PackedVector3Array = shot["outline"]
			if outline.size() >= 3:
				telegraph.show_polygon(outline)
			_state_left = shot["warn"] if shot["class"] != CopyCasts.MISFIRE else 0.0
		State.RAM:
			telegraph.clear()
			separation_enabled = false
			_ram_struck = false
			Events.sfx.emit(&"copy_ram", global_position)  # Task 47.7, No. 133: «Таран».


## Stunned, grabbed or thrown: the windup, the series or the shot's warning is
## dropped (the charge kept).
func _interrupt() -> void:
	telegraph.clear()
	shot = {}
	_enter(State.CHASE)


## Its drum charged and the hero within the shot's reach (a self one, a misfire,
## the cursed one: anywhere).
func _shot_due() -> bool:
	if drum == null or not drum.is_charged():
		return false
	return distance_to_target() <= CopyCasts.reach(drum.next())


## The warning over: the chamber fires (the drum turns, the charge spent) and acts.
func _fire_shot() -> void:
	Events.sfx.emit(&"copy_shot", global_position)  # Task 47.7, No. 133: the hero's own shot.
	var said := drum.fire()
	var plan := shot if not shot.is_empty() else CopyCasts.plan(self, said)
	telegraph.clear()
	var inside := CopyCasts.cast(self, plan)
	var entry := {"module": String(plan["module"]), "class": String(plan["class"]), "inside": inside, "lied": _lied_now}
	fired.append(entry)
	if host != null:
		host.note_shot(entry)
	_lied_now = false
	shot = {}
	decide_lie()
	if state == State.RAM:
		return
	if plan["class"] == CopyCasts.CURSED:
		# Its own glitch: it stands - the hero's window.
		_enter(State.WINDOW)
		_state_left = Host.tuned(&"host/cursed_stand")
		return
	_enter(State.RECOVERY)


## §8яе.3 (as the hero's strong strike is broken, §8яд.5б): a knock of
## strike/break_push or more, or the series' finisher, breaks its shot's warning -
## no shot, the charge kept, a short stagger.
func _on_hit_taken(hit: HitInfo) -> void:
	if state != State.WARN or hit == null:
		return
	if hit.knockback >= hero(&"strike/break_push") or hit.tag == Fists.FINISHER_TAG:
		broken_shots += 1
		_interrupt()
		_enter(State.RECOVERY)


## «Панцирь»: a hit taken whole by a plate (none of it through), the plate gone.
func _pre_hit(hit: HitInfo) -> bool:
	if casing_left <= 0 or hit == null or hit.true_damage:
		return true
	casing_left -= 1
	ChamberFx.shatter(get_parent(), global_position + Vector3.UP)
	return false


## «Стриж»: it rams to `to` at `speed` along its red lane; the hero struck once for `damage`.
func ram_to(to: Vector3, speed: float, damage: float) -> void:
	_ram_to = Enemy.flat(to)
	_ram_speed = speed
	_ram_damage = damage
	_enter(State.RAM)
	telegraph.show_polygon(Telegraph.strip(Enemy.flat(global_position), _ram_to, CopyCasts.STRIP_WIDTH))


func _ram(delta: float) -> void:
	var left := _ram_to - Enemy.flat(global_position)
	if left.length() <= _ram_speed * delta or left.length() < 0.2:
		telegraph.clear()
		_enter(State.RECOVERY)
		return
	move_velocity = left.normalized() * _ram_speed
	face(left)
	if _ram_struck:
		return
	for found in player_hurtboxes_near(global_position, body_radius + 0.6):
		_ram_struck = true
		found.take_hit(HitInfo.make(_ram_damage, HitInfo.KIND_AREA, self, left.normalized(), hero(&"fists/finisher_knockback"), &"lunge"))
		break


## §8яе.4: while an antenna of the Host stands, as its recharge begins its icon
## lies with host/fake_chance - another chamber of its own drum (the player gets
## ready for the wrong one); the red form on the floor stays true.
func decide_lie() -> void:
	lie = {}
	if host == null or drum == null or host.standing().is_empty():
		return
	if _lie_rng.randf() >= Host.tuned(&"host/fake_chance"):
		return
	var truth: StringName = drum.next()["module"]
	var others: Array[StringName] = []
	for id in drum.layout():
		if id != DrumPresets.EMPTY and id != DrumPresets.CURSED and id != truth and not others.has(id):
			others.append(id)
	if others.is_empty():
		return
	lie = {"kind": CopyDrum.SHOT, "module": others[_lie_rng.randi_range(0, others.size() - 1)]}


## §8яе.4: its warning begins - a lie switches to the truth with a glitch's violet,
## a violet line from the nearest standing antenna to it (where the lie came from).
func _unmask_lie() -> void:
	_lied_now = not lie.is_empty()
	if not _lied_now:
		return
	lie = {}
	lies_told += 1
	_glitch_left = 0.3
	var nearest: HostAntenna = null
	if host != null:
		for antenna in host.standing():
			if nearest == null or flat_distance(antenna.global_position, global_position) < flat_distance(nearest.global_position, global_position):
				nearest = antenna
	if nearest != null:
		ChamberFx.jagged(get_parent(), nearest.global_position + RoofAntenna.LIGHT_AT, global_position + Vector3(0.0, ChamberMark.HEIGHT, 0.0), Palette.GLITCH, 0.4)


## A violet glow of its own glitch (the cursed shot, «Ярость»): a glitch's colour.
func flash_glitch() -> void:
	var look := visual.get_node_or_null(^"Look") as CharacterVisual if visual != null else null
	if look != null:
		look.flash_color(Palette.GLITCH, 0.4)


## The icon over it (§8яе.3): its next chamber's letters, white (not the family's
## colour: teal is the hero's alone); a misfire's grey and crossed. Slice C: the lie.
func _build_mark() -> void:
	_mark = Label3D.new()
	_mark.name = "CopyMark"
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.fixed_size = false
	_mark.pixel_size = 0.01
	_mark.font_size = ChamberMark.FONT
	_mark.outline_size = ChamberMark.OUTLINE
	_mark.position = Vector3(0.0, ChamberMark.HEIGHT, 0.0)
	_mark.visible = false
	add_child(_mark)


## What its icon shows now: {text, color} ({} hidden: no drum); the lie while it
## stands (§8яе.4), a glitch's violet as it switches to the truth.
func mark() -> Dictionary:
	if drum == null:
		return {}
	var said := lie if not lie.is_empty() else drum.next()
	if _glitch_left > 0.0:
		return {"text": CopyDrum.letters(said), "color": Palette.GLITCH}
	var misfire: bool = said["kind"] == CopyDrum.MISFIRE
	var text := CopyDrum.letters(said)
	return {"text": "×" + text if misfire else text, "color": ChamberMark.GREY if misfire else Color.WHITE}


func _show_mark() -> void:
	_glitch_left = maxf(_glitch_left - get_physics_process_delta_time(), 0.0)
	if _mark == null:
		return
	var shown := mark()
	_mark.visible = not shown.is_empty() and not health.is_dead()
	if shown.is_empty():
		return
	_mark.text = shown["text"]
	_mark.modulate = Color(shown["color"], 1.0 if drum.is_charged() else ChamberMark.DIM + 0.3)


func _chase(delta: float) -> void:
	var distance := distance_to_target()
	if distance <= hero(&"fists/range") * 0.9 and has_clear_line(target.global_position):
		_enter(State.WINDUP)
		return
	if distance >= DASH_FROM and _dash_ready_in <= 0.0 and has_clear_line(target.global_position):
		_dash_direction = direction_to_target()
		_enter(State.DASH)
		return
	walk_to(target.global_position, Host.tuned(&"host/copy_speed") * pace(), delta)
	face(move_velocity if move_velocity.length_squared() > 0.0001 else direction_to_target())


## Off from the hero's strong strike winding up within its reach: a dash aside
## and back, if its dash is ready (as the hero's is).
func _dodge() -> bool:
	if _dash_ready_in > 0.0 or not is_instance_valid(target):
		return false
	var strike := target.get_node_or_null(^"WeaponMount/Strike") as Strike
	if strike == null or not strike.is_winding_up():
		return false
	if distance_to_target() > hero(&"strike/range") + DODGE_MARGIN:
		return false
	var away := -direction_to_target()
	var side := away.cross(Vector3.UP).normalized() * (1.0 if get_instance_id() % 2 == 0 else -1.0)
	_dash_direction = (away + side * 0.6).normalized()
	_enter(State.DASH)
	return true


## One blow of the series: the hero's arc and reach, his damage x strength.
func _strike_blow() -> void:
	Events.sfx.emit(&"copy_swing", global_position)  # Task 47.7, No. 132: the hero's own swing.
	if _blow == 0 and _windup_at >= 0.0:
		first_blow_after = _age - _windup_at
	_attack_direction = direction_to_target()
	face(_attack_direction)
	var look := visual.get_node_or_null(^"Look") as CopyLook if visual != null else null
	if look != null:
		look.punch(_blow)
	var numbers := blow_numbers(_blow)
	var half := _half_arc()
	for found in player_hurtboxes_near(global_position, hero(&"fists/range")):
		var offset := flat(found.global_position) - flat(global_position)
		if offset.length() > 0.05 and _attack_direction.angle_to(offset) > half:
			continue
		# «Ярость»: its blows harder a while (the hero's rage scale).
		var amount := numbers.x * (CopyCasts.number(&"mod/rage_scale", 2.0) if rage_left > 0.0 else 1.0)
		var hit := HitInfo.make(amount, HitInfo.KIND_MELEE, self, _attack_direction, numbers.y)
		if found.health != null and found.health.invulnerable:
			found.health.note_dodged(hit)
			continue
		found.take_hit(hit)
		blows_struck += 1
		Events.sfx.emit(&"copy_hit", found.global_position)  # Task 47.7, No. 132.
		# As the hero's loop: a blow that landed charges its drum.
		if drum != null:
			drum.charge_by_blow()


func _half_arc() -> float:
	return deg_to_rad(hero(&"fists/arc_deg")) * 0.5


func _dash_speed() -> float:
	return hero(&"player/dash_speed")


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON


## Seconds of its shot's warning left (0 out of it): the soak bot's circle to leave.
func warn_left() -> float:
	return maxf(_state_left, 0.0) if state == State.WARN else 0.0

## Design.md §8г.15, the flash of a blow: a body lights up white and jerks by a blow that lands, never by what hurts over
## time (HitInfo.over_time) - a wound, a fire, a pool, a puddle, a strip; no body lights up more than three times in any
## second (core/flash_pace.gd), and the fists' own series lights it with every punch. The hero is lit by what hurts him over
## time too, as seldom as any body.
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const WOUNDS := preload("res://drum/wounds.gd")
const FIGHT := preload("res://tests/stubs/fight_room.gd")
const CORE := preload("res://enemies/house_core.tscn")
const ANTENNA := preload("res://enemies/roof_antenna.tscn")
const KADROVIK := preload("res://enemies/kadrovik.tscn")
const WELDER := preload("res://enemies/welder.tscn")
const HERE := Vector3(0.0, 0.0, -3.0)
const CREEP := "res://enemies/creep.tscn"
const KAMIKAZE := "res://enemies/kamikaze.tscn"
const BRUTE := "res://enemies/brute.tscn"
const PHANTOM := "res://enemies/phantom_creep.tscn"
const TRIO := "res://enemies/boss.tscn"
const CONDUCTOR := "res://enemies/conductor.tscn"
const MOST := 3
## What no flash and no jerk is told from, m.
const STILL := 0.005

var _rig: Rig
var _room: FIGHT


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	if _room != null:
		_room.close()
		_room = null
	Upgrades.clear()
	super.cleanup()


## What one body's look did while it was watched.
class Watch:
	extends RefCounted

	var look: CharacterVisual
	var rest: Material
	var stood: Vector3
	var lit: bool = false
	## The frames it was white in.
	var white: int = 0
	## The frames it lit up in; how far its model was jerked aside at most, m.
	var starts: Array[int] = []
	var jerk: float = 0.0

	func _init(body: Node) -> void:
		look = SkinShell.look_of(body) as CharacterVisual
		rest = look.body_meshes()[0].material_overlay
		stood = look.model.global_position

	func see(frame: int) -> void:
		var now := look.body_meshes()[0].material_overlay != rest
		if now and not lit:
			starts.append(frame)
		lit = now
		white += int(now)
		jerk = maxf(jerk, Flat.distance(look.model.global_position, stood))

	## The most of its flashes that began in one second.
	func most() -> int:
		var out := 0
		for first in starts:
			out = maxi(out, starts.filter(func(at: int) -> bool: return at >= first and at < first + 60).size())
		return out


func _foe(path: String, at: Vector3 = HERE) -> Enemy:
	var foe := (load(path) as PackedScene).instantiate() as Enemy
	foe.setup(null, null)
	foe.position = at
	add_node(foe)
	foe.health.set_max_hp(100000.0)
	foe.health.reset()
	foe.set_physics_process(false)
	return foe


## Watched for `sec`, `each` called every frame before it is drawn.
func _watch(bodies: Array[Enemy], sec: float, each: Callable = Callable()) -> Array[Watch]:
	var out: Array[Watch] = []
	for body in bodies:
		out.append(Watch.new(body))
	await _see(out, sec, each)
	return out


func _see(out: Array[Watch], sec: float, each: Callable = Callable()) -> void:
	for frame in roundi(sec * Engine.physics_ticks_per_second):
		if each.is_valid():
			each.call(frame)
		await frames(1)
		for watch in out:
			watch.see(frame)


func _stage(chamber: StringName, bodies: PackedStringArray) -> Array[Enemy]:
	if _rig != null:
		_rig.close()
	_rig = Rig.new(self, chamber, [] as Array[StringName])
	var out: Array[Enemy] = []
	for index in bodies.size():
		out.append(_foe(bodies[index], HERE + Vector3(index * 0.8, 0.0, 0.0)))
	await physics_frames(20)
	return out


## Each of `bodies` was hurt for `sec` by `what`, and neither lit up nor jerked.
func _quiet(bodies: Array[Enemy], sec: float, what: String) -> void:
	var before: Array[float] = []
	for body in bodies:
		before.append(Rig.lost(body))
	var watched := await _watch(bodies, sec)
	for index in bodies.size():
		check(Rig.lost(bodies[index]) > before[index], "control: %s hurts %s" % [what, bodies[index].name])
		check(watched[index].starts.is_empty(), "%s: %s does not light up: %d times" % [what, bodies[index].name, watched[index].starts.size()])
		check(watched[index].jerk < STILL, "%s: %s does not jerk: %.3f m" % [what, bodies[index].name, watched[index].jerk])
		bodies[index].queue_free()


func test_a_wound_and_a_fire_on_the_body_neither_light_nor_jerk_it() -> bool:
	var bodies := await _stage(&"lunge", [CREEP, PHANTOM, CONDUCTOR])
	for body in bodies:
		WOUNDS.lay(body, &"lunge_bleed", Shot.new(&"lunge", _rig.hero, _rig.rig.effects), 7.0, 2.0, WOUNDS.LOOK.Kind.TORN)
		WOUNDS.lay(body, &"arson", Shot.new(&"arson", _rig.hero, _rig.rig.effects), 7.0, 2.0, WOUNDS.LOOK.Kind.FIRE)
	await _quiet(bodies, 2.0, "a wound and a fire")
	return true


func test_a_pool_of_fire_neither_lights_nor_jerks_who_stands_in_it() -> bool:
	var bodies := await _stage(&"arson", [CREEP])
	_rig.hero.global_position += HERE - Shot.flat(_rig.rig.effects.throw_point())
	await physics_frames(2)  # The aim goes with him.
	_rig.fire(&"arson")
	await _rig.wait(1.0)
	await _quiet(bodies, 1.0, "the pool")
	return true


func test_boiling_water_neither_lights_nor_jerks_who_stands_in_it() -> bool:
	var bodies := await _stage(&"wave", [CREEP])
	var puddle := WaterPuddle.new().setup(_rig.hero, HERE, 2.0, 3.0)
	puddle.burns_enemies(5.0, 0.5, &"thermo_loop").divided()
	add_node(puddle)
	await _quiet(bodies, 2.0, "boiling water")
	return true


func test_the_dash_s_strip_neither_lights_nor_jerks_who_stands_in_it() -> bool:
	var bodies := await _stage(&"wave", [CREEP])
	_rig.run.upgrades = {&"chronotrail": 1}
	Upgrades.apply(_rig.run.upgrades)
	_rig.hero.global_position = HERE + Vector3.LEFT
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: a dash")
	await _rig.wait(0.6)
	await _quiet(bodies, 1.5, "the strip")
	return true


## The Brigade's five bleed in step: not one lights up.
func test_the_bleeding_brigade_does_not_blink() -> bool:
	_rig = Rig.new(self, &"lunge", [] as Array[StringName])
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.position = HERE
	add_node(brigade)
	brigade.begin_break(60.0)
	await physics_frames(20)
	var bodies: Array[Enemy] = []
	bodies.assign(brigade.workers)
	var bar := brigade.health.hp
	for body in bodies:
		WOUNDS.lay(body, &"lunge_bleed", Shot.new(&"lunge", _rig.hero, _rig.rig.effects), 7.0, 4.0, WOUNDS.LOOK.Kind.TORN)
	var watched := await _watch(bodies, 3.0)
	check(brigade.health.hp < bar, "control: the bar falls by the wounds")
	for watch in watched:
		check(watch.starts.is_empty(), "a worker's body stays as it is: lit %d times" % watch.starts.size())
	return true


func test_a_wound_does_not_twist_a_kamikaze() -> bool:
	var bodies := await _stage(&"lunge", [KAMIKAZE])
	var look := SkinShell.look_of(bodies[0]) as CharacterVisual
	WOUNDS.lay(bodies[0], &"lunge_bleed", Shot.new(&"lunge", _rig.hero, _rig.rig.effects), 7.0, 1.5, WOUNDS.LOOK.Kind.TORN)
	for frame in 80:
		await frames(1)
		if look.current_action() == KamikazeLook.HURT:
			check(false, "the hurt pose at frame %d" % frame)
			break
	check(Rig.lost(bodies[0]) > 0.0, "control: it bleeds")
	return true


## Ten blows a second on every kind of a look: the first lights it, three a second at most, and after a rest it lights again.
func test_no_body_lights_up_more_than_three_times_a_second() -> bool:
	for path: String in [CREEP, PHANTOM, TRIO, CONDUCTOR]:
		var bodies := await _stage(&"wave", [path])
		var shot := Shot.new(&"wave", _rig.hero, _rig.rig.effects)
		var blow := func(frame: int) -> void:
			if frame % 6 == 0:
				shot.strike(bodies[0], 1.0, Vector3.FORWARD, 0.0)
		var watch := (await _watch(bodies, 3.0, blow))[0]
		check(not watch.starts.is_empty() and watch.starts[0] <= 1, "%s: the first blow lights it: %s" % [path.get_file(), watch.starts])
		check(watch.most() <= MOST, "%s: %d flashes in a second" % [path.get_file(), watch.most()])
		check(watch.jerk > STILL, "control: %s jerks by a blow" % path.get_file())
		await _rig.wait(1.1)
		var again := (await _watch(bodies, 0.2, blow))[0]
		check_eq(again.starts.size(), 1, "%s: after a rest a blow lights it again" % path.get_file())
		bodies[0].queue_free()
	return true


## His series at the game's own pace: a flash with every punch.
func test_every_punch_of_a_series_lights_the_body() -> bool:
	var bodies := await _stage(&"wave", [CREEP])
	bodies[0].global_position = _rig.hero.global_position + Vector3(0.0, 0.0, -1.3)
	await physics_frames(2)
	_rig.hits.clear()
	var fists := _rig.hero.get_node(^"WeaponMount/Fists") as Fists
	var watch := (await _watch(bodies, 3.0, func(_frame: int) -> void: fists.try_swing()))[0]
	check(_rig.hits.size() >= 6, "control: two series at least: %d punches" % _rig.hits.size())
	check_eq(watch.starts.size(), _rig.hits.size(), "a flash a punch")
	return true


## §8яэ.3: a blow a rule from outside took a part of lights no body, but it jerks it.
func test_a_dulled_blow_does_not_light_the_model() -> bool:
	var bodies := await _stage(&"wave", [CREEP])
	var dulled := func(frame: int) -> void:
		if frame == 0:
			var hit := HitInfo.make(4.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.FORWARD)
			hit.muffled = true
			bodies[0].hurtbox.take_hit(hit)
	var watch := (await _watch(bodies, 0.4, dulled))[0]
	check(watch.starts.is_empty(), "no flash")
	check(watch.jerk > STILL, "it jerks: %.3f m" % watch.jerk)
	return true


## «Сцепка» hands on a part of a bite as a bite, a part of a punch as a blow.
func test_a_share_of_a_bite_is_a_bite() -> bool:
	var bodies := await _stage(&"wave", [CREEP, CREEP])
	check(_rig.rig.drum.take_trophy(&"coupling") >= 0, "control: «Сцепка» in its slot")
	_rig.hero.global_position = HERE + Vector3.LEFT
	check(_rig.hero.dash_toward(Vector3.RIGHT), "control: a dash through both")
	await _rig.wait(0.4)
	check_eq(_rig.rig.trophies.coupled().size(), 2, "control: both coupled")
	var shares: Array[bool] = []
	for blow: HitInfo in [
		PlayerDamage.hit(10.0, HitInfo.KIND_DRUM, _rig.hero, Vector3.ZERO, 0.0, &"lunge_bleed").lasting(),
		PlayerDamage.hit(10.0, HitInfo.KIND_MELEE, _rig.hero, Vector3.ZERO, 0.0),
	]:
		_rig.hits.clear()
		bodies[0].hurtbox.take_hit(blow)
		for row in _rig.hits:
			var hit: HitInfo = row[1]
			if row[0] == bodies[1]:
				shares.append(hit.over_time)
	check_eq(shares, [true, false] as Array[bool], "the share of a bite, the share of a punch")
	return true


## What guards a boss is lit by the blows it refuses as a body is by those it takes: the Kadrovik's glass.
func test_the_glass_flashes_as_a_body_does() -> bool:
	_room = FIGHT.new(self, Vector3(-9.0, 0.0, 7.6), Vector2.ZERO, RoomTemplates.make(OfficeRooms.BOSS_HALL_ID, false, null, 7504))
	var kadr := _room.enemy(KADROVIK, Vector3.ZERO) as Kadrovik
	for step in 600:
		await physics_frames(1)
		if kadr.glass_up:
			break
	await seconds(0.5)
	check(kadr.glass_up, "control: the glass up")
	var paint := (kadr.look.glass.mesh as PrimitiveMesh).material as StandardMaterial3D
	var rest := paint.albedo_color
	await _guard_lit(kadr, func() -> bool: return paint.albedo_color != rest)
	return true


## And the grey shell of the roof's core while an antenna stands.
func test_the_core_s_shell_flashes_as_a_body_does() -> bool:
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 6.0), Vector2(20.0, 20.0))
	var core := _room.enemy(CORE, Vector3.ZERO) as HouseCore
	core.held = true
	var antenna := _room.enemy(ANTENNA, Vector3(6.0, 0.0, 0.0)) as RoofAntenna
	core.add_antenna(antenna)
	await physics_frames(20)
	check(core.shielded(), "control: shielded")
	var shell := core.visual.get_node(^"Flash") as Node3D
	await _guard_lit(core, func() -> bool: return shell.visible)
	return true


## What a fist lights on an enemy's guard, however quick the fists are: the brute's plates, an elite's band. The body and
## its guard are one body: the shot that breaks the band lights no fourth flash within the second.
func test_the_plates_and_the_band_flash_as_a_body_does() -> bool:
	var brute := _foe(BRUTE) as Brute
	var elite := _foe(CREEP, HERE + Vector3(4.0, 0.0, 0.0))
	elite.face(Vector3.FORWARD)
	var shield := EliteShield.give(elite)
	await frames(BruteArmor.MODEL_WAIT_FRAMES + 4)
	await _fists_lit(brute, "the plates", brute.armor().is_flashing)
	check(brute.armor().is_intact(), "control: they held")
	var band := (shield.get_node(^"Band") as MeshInstance3D).material_override as StandardMaterial3D
	var rest := band.albedo_color.a
	await _fists_lit(elite, "the band", func() -> bool: return band.albedo_color.a > rest)
	check(shield.is_intact(), "control: it held")
	var shot := func(frame: int) -> void:
		if frame == 0:
			elite.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_DRUM, null, Vector3.BACK))
	var broken := (await _watch([elite], 0.1, shot))[0]
	check(not shield.is_intact(), "control: the shot breaks it")
	check(broken.starts.is_empty(), "the body does not light up within the second of the band's three")
	await seconds(1.1)
	var later := (await _watch([elite], 0.1, shot))[0]
	check_eq(later.starts.size(), 1, "after a rest a blow lights it")
	return true


## Five fists on `body` from before, one each 0.2 s (a flash is out by the next): `lit` with the first, MOST times in all.
func _fists_lit(body: Enemy, what: String, lit: Callable) -> void:
	var starts: Array[int] = []
	var was := false
	for frame in 54:
		if frame % 12 == 0:
			body.hurtbox.take_hit(HitInfo.make(0.1, HitInfo.KIND_MELEE, null, Vector3.BACK))
		var now: bool = lit.call()
		if now and not was:
			starts.append(frame)
		was = now
		await physics_frames(1)
	check(not starts.is_empty() and starts[0] == 0 and starts.size() == MOST, "%s: five fists in 0.9 s: lit at %s" % [what, starts])


## `body` refuses ten bites, then ten blows, a second each: `lit` never by the first, three times at most by the others.
func _guard_lit(body: Enemy, lit: Callable) -> void:
	for bites: bool in [true, false]:
		var starts: Array[int] = []
		var was := false
		for frame in 60:
			if frame % 6 == 0:
				var hit := HitInfo.make(1.0, HitInfo.KIND_DRUM, _room.hero)
				hit.over_time = bites
				check(not body.hurtbox.take_hit(hit), "control: refused")
			await physics_frames(1)
			var now: bool = lit.call()
			if now and not was:
				starts.append(frame)
			was = now
		if bites:
			check(starts.is_empty(), "a bite does not light it: lit at %s" % [starts])
		else:
			check(starts.size() >= 1 and starts.size() <= MOST, "ten blows in a second: lit at %s" % [starts])


## A welder's beam on the hero of a bare room, just lit.
func _beam_on_hero() -> void:
	_room = FIGHT.new(self, Vector3(0.0, 0.0, 3.0), Vector2(24.0, 30.0))
	var welder := _room.enemy(WELDER, Vector3(0.0, 0.0, -2.0)) as Welder
	for step in 360:
		if welder.is_beaming():
			break
		await physics_frames(1)
	check(welder.is_beaming(), "control: its beam")


## The welder's beam, ten ticks a second: the first lights him at once, then three a second at most, each of them hurts.
func test_a_welder_s_beam_does_not_make_the_hero_blink() -> bool:
	await _beam_on_hero()
	var bites: Array[HitInfo] = []
	var heard := func(hit: HitInfo) -> void: bites.append(hit)
	Events.player_hit.connect(heard)
	var first: Array[int] = []
	var watch := Watch.new(_room.hero)
	await _see([watch], 1.8, func(frame: int) -> void:
		if first.is_empty() and not bites.is_empty():
			first.append(frame))
	Events.player_hit.disconnect(heard)
	check(bites.size() >= 14, "control: every tick hurts him: %d" % bites.size())
	check(not watch.starts.is_empty() and absi(watch.starts[0] - first[0]) <= 1, "the first touch lights him: %s, the tick at %s" % [watch.starts, first])
	check(watch.starts.size() >= 4 and watch.most() <= MOST, "%d flashes in a second: %s" % [watch.most(), watch.starts])
	check(watch.white <= 40, "he is himself between them: white in %d frames of 108" % watch.white)
	return true


## A blast right after a tick's flash, no flash left for it: it is seen by his whole body, heard, and off his health.
func test_a_heavy_blow_in_the_beam_is_seen_without_a_flash() -> bool:
	var audio := AudioDirector.new()
	add_node(audio)
	await _beam_on_hero()
	var hero := _room.hero
	var watch := Watch.new(hero)
	for frame in 60:
		await _see([watch], 1.0 / Engine.physics_ticks_per_second)
		if watch.lit:
			break
	check(watch.lit, "control: a tick has just lit him")
	await frames(8)
	var look := SkinShell.look_of(hero) as HeroLook
	check(not look.current_action().ends_with(HeroLook.HURT_LARGE), "control: no heavy hurt yet")
	var hp := hero.health.hp
	var cries := audio.files.play_count(&"hurt")
	hero.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_AREA, null, Vector3.FORWARD, 0.0, HitInfo.TAG_BLAST))
	check_eq(audio.files.play_count(&"hurt"), cries + 1, "his cry")
	check(hero.health.hp <= hp - 19.0, "off his health at once: %.1f of %.1f" % [hero.health.hp, hp])
	check(look.current_action().ends_with(HeroLook.HURT_LARGE), "his whole body takes it: %s" % look.current_action())
	return true


## Fires of both kinds and boiling water over one another, each by its own clock.
func test_fire_and_boiling_water_do_not_make_the_hero_blink() -> bool:
	var at := Vector3(0.0, 0.0, 3.0)
	_room = FIGHT.new(self, at, Vector2(24.0, 30.0))
	await physics_frames(20)
	var ring := PackedVector3Array([at + Vector3(-2.0, 0.0, -2.0), at + Vector3(2.0, 0.0, -2.0), at + Vector3(2.0, 0.0, 2.0), at + Vector3(-2.0, 0.0, 2.0)])
	add_node(CopyPool.new().setup(null, at, ring, 3.0, 0.25, 1.0))
	await physics_frames(6)
	add_node(WaterPuddle.new().setup(null, at, 2.0, 3.0).burns(1.0, 0.5, &"boil"))
	await physics_frames(6)
	add_node(FirePuddle.new().setup(null, at, ring, 2.0, FirePuddle.room_of(_room.arena.get_node(^"Geometry"))))
	var hp := _room.hero.health.hp
	var watch := Watch.new(_room.hero)
	await _see([watch], 2.5)
	check(_room.hero.health.hp <= hp - 12.0, "control: they burn him: %.1f" % (hp - _room.hero.health.hp))
	check(watch.starts.size() >= 4 and watch.most() <= MOST, "%d flashes in a second: %s" % [watch.most(), watch.starts])
	return true

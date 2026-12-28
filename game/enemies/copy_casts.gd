## A copy's shots of its drum's chambers (§8яе.3), in four classes: ZONE, SELF, CONTROL (never takes the hero's
## control), MISFIRE. Each warns in red first (`host/copy_warn`), looks as the chamber's monochrome particles
## (§8яд.5в), hits with the hero's numbers x the copy's strength; the red form is always true (§8яе.4, §8яф.2).
class_name CopyCasts
extends RefCounted

const ZONE := &"zone"
const SELF := &"self"
const CONTROL := &"control"
const MISFIRE := &"misfire"
const ZONE_MODULES: Array[StringName] = [&"wave", &"chain", &"arson", &"heartburst"]
const SELF_MODULES: Array[StringName] = [&"casing", &"stim", &"rage"]
const CONTROL_MODULES: Array[StringName] = [&"stun", &"uppercut", &"lunge"]
## Their shapes where the hero's numbers do not say (m, degrees).
const STRIP_WIDTH := 1.2
const SWEEP_REACH := 3.0
const SWEEP_DEG := 140.0
const JAM_SEC := 3.0
const SYNTH_WARN := 1.5

## The hero's number of `key`: ModuleEffects registers its knobs as the drum starts. Where it never did, a
## module/* one's default is the presets' table it reads (ModuleDb.PRESET_TUNING); a mod/* one's `fallback`
## (the same as ModuleEffects.TUNING's).
static func number(key: StringName, fallback: float = 0.0) -> float:
	return Tuning.f(key, ModuleDb.PRESET_TUNING.get(key, fallback))


## The class of `said` (CopyDrum.next()/fire()).
static func class_of(said: Dictionary) -> StringName:
	match said.get("kind", CopyDrum.MISFIRE):
		CopyDrum.MISFIRE:
			return MISFIRE
	var module: StringName = said.get("module", ModuleDb.NONE)
	if ZONE_MODULES.has(module):
		return ZONE
	if SELF_MODULES.has(module):
		return SELF
	if CONTROL_MODULES.has(module):
		return CONTROL
	return MISFIRE


## How near the hero must be for it to fire `said` (INF: anywhere).
static func reach(said: Dictionary) -> float:
	match StringName(said.get("module", ModuleDb.NONE)) if class_of(said) == ZONE or class_of(said) == CONTROL else &"":
		&"wave":
			return number(&"module/wave/radius")
		&"uppercut":
			return SWEEP_REACH
		&"stun":
			return number(&"module/stun/range")
		&"chain", &"arson", &"heartburst":
			return number(&"module/chain/first_range")
		&"lunge":
			return number(&"module/lunge/lane")
	return INF


## Its plan, laid as the warning begins: {class, module, warn, outline (world,
## flat), at, dir}. The form on the floor is where it will strike.
static func plan(copy: HostCopy, said: Dictionary) -> Dictionary:
	var kind := class_of(said)
	var module: StringName = said.get("module", ModuleDb.NONE)
	var here := Flat.of(copy.global_position)
	var hero := Flat.of(copy.target.global_position) if copy.has_live_target() else here + Vector3.BACK
	var dir := hero - here
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var out := {"class": kind, "module": module, "warn": Host.tuned(&"host/copy_warn"), "outline": PackedVector3Array(), "at": here, "dir": dir}
	match module if kind == ZONE or kind == CONTROL else &"":
		&"wave":
			out["outline"] = Telegraph.circle_points(here, number(&"module/wave/radius"))
		&"chain":
			out["outline"] = Telegraph.strip(here, here + dir * number(&"module/chain/first_range"), STRIP_WIDTH)
		&"lunge":
			out["outline"] = Telegraph.strip(here, here + dir * minf(here.distance_to(hero) + 1.0, number(&"module/lunge/lane")), STRIP_WIDTH)
			out["to"] = here + dir * minf(here.distance_to(hero) + 1.0, number(&"module/lunge/lane"))
		&"arson":
			out["at"] = hero
			out["outline"] = Telegraph.strip(hero - dir * number(&"module/arson/length") * 0.5, hero + dir * number(&"module/arson/length") * 0.5, number(&"module/arson/width"))
		&"heartburst":
			out["at"] = hero
			out["warn"] = SYNTH_WARN
			out["outline"] = Telegraph.circle_points(hero, number(&"mod/synth_radius", 5.0))
		&"uppercut":
			out["outline"] = Telegraph.sweep_outline(here, dir, SWEEP_REACH, deg_to_rad(SWEEP_DEG) * 0.5, 0.0)
		&"stun":
			out["outline"] = Telegraph.sweep_outline(here, dir, number(&"module/stun/range"), deg_to_rad(number(&"module/stun/cone_deg")) * 0.5, 0.0)
	return out


## Its shot: the effect of `plan` at its end. Returns whether the hero was in
## the true zone as it struck (the record, §8яе.8).
static func cast(copy: HostCopy, shot: Dictionary) -> bool:
	var parent := copy.get_parent()
	var scale := copy.strength
	var module: StringName = shot["module"]
	var at: Vector3 = shot["at"]
	var dir: Vector3 = shot["dir"]
	match shot["class"]:
		MISFIRE:
			return false
		SELF:
			match module:
				&"casing":
					copy.casing_left = roundi(number(&"module/casing/hits"))
					ChamberFx.flash(parent, copy.global_position + Vector3.UP, ChamberFx.FLASH_WHITE, 2.0, 0.2)
				&"stim":
					var share := number(&"mod/stim_heal", 30.0) / maxf(Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"]), 1.0)
					copy.health.heal(copy.health.max_hp * share)
					ChamberFx.flash(parent, copy.global_position + Vector3.UP, ChamberFx.FLASH_WHITE, 2.0, 0.3)
				&"rage":
					copy.rage_left = number(&"mod/rage_sec", 5.0)
					copy.flash_glitch()
			return false
	var hero := copy.target as Node3D if copy.has_live_target() else null
	var inside := hero != null and _in(shot["outline"], hero.global_position)
	match module:
		&"wave":
			ChamberFx.impulse(parent, at, number(&"module/wave/radius"))
			if inside:
				_hit(copy, hero, number(&"module/wave/damage") * scale, dir, number(&"module/wave/knockback"), module)
		&"chain":
			ChamberFx.discharge(parent, at + Vector3.UP, (hero.global_position if hero != null else at + dir * 5.0) + Vector3.UP, 0.4, 1.0)
			if inside:
				_hit(copy, hero, number(&"module/chain/damage") * scale, dir, 0.0, module)
		&"arson":
			var pool := CopyPool.new()
			pool.setup(copy, at, shot["outline"], number(&"module/arson/sec"), number(&"module/arson/tick_sec"), number(&"module/arson/tick_damage") * scale)
			parent.add_child(pool)
			ChamberFx.canister_burst(parent, at)
			if inside:
				_hit(copy, hero, number(&"module/arson/hit") * scale, dir, 0.0, module)
		&"heartburst":
			ChamberFx.synth_blast(parent, at, number(&"mod/synth_radius", 5.0))
			if inside:
				_hit(copy, hero, number(&"mod/synth_damage", 60.0) * scale, (hero.global_position - at).normalized(), number(&"mod/synth_knockback", 16.0), module)
		&"uppercut":
			ChamberFx.dust(parent, copy.global_position + dir)
			if inside:
				_hit(copy, hero, number(&"mod/uppercut_damage", 15.0) * scale, dir, number(&"module/wave/knockback"), module)
		&"stun":
			ChamberFx.radio_arcs(parent, copy.global_position, dir, number(&"module/stun/range"), deg_to_rad(number(&"module/stun/cone_deg")) * 0.5)
			if inside:
				FixerZone.jam_hero(copy.get_instance_id(), JAM_SEC)
		&"lunge":
			copy.ram_to(shot.get("to", at + dir * 4.0), number(&"module/lunge/speed"), number(&"module/lunge/lane_damage") * scale)
	return inside


static func _in(outline: PackedVector3Array, point: Vector3) -> bool:
	if outline.size() < 3:
		return false
	var polygon := PackedVector2Array()
	for at in outline:
		polygon.append(Vector2(at.x, at.z))
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon)


static func _hit(copy: HostCopy, hero: Node3D, amount: float, dir: Vector3, knock: float, module: StringName) -> void:
	var box := hero.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return
	box.take_hit(HitInfo.make(amount, HitInfo.KIND_AREA, copy, dir, knock, module))

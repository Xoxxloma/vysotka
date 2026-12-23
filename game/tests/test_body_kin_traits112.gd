## A body's traits reach its kin (docs/engineering.md §14 П10): a script that extends another body keeps what the rules
## read of its parent. Rules §8г.22: the brute's blow is heavy - and its kin's (the loader, the Nomenklatura man,
## tier 3's chief, the piano); §8яо.1 and §8яб.2: the Host's antenna is a roof antenna - a decoy never turns it, a
## core never draws it. A creep: none of it.
extends TestCase

const KIN: Array[String] = [
	"res://enemies/brute.tscn", "res://enemies/loader.tscn", "res://enemies/nomenklatura.tscn",
	"res://enemies/chief.tscn", "res://enemies/piano.tscn",
]
const CREEP := "res://enemies/creep.tscn"
const HOST_ANTENNA := "res://enemies/host_antenna.tscn"
const HEARTBURST := preload("res://drum/effects/heartburst.gd")


static func _body(path: String) -> Enemy:
	return (load(path) as PackedScene).instantiate() as Enemy


func test_the_brute_s_kin_strike_heavy() -> bool:
	for path in KIN:
		var body := _body(path)
		check(body != null, "%s: an enemy" % path)
		if body == null:
			continue
		check(HitInfo.make(5.0, HitInfo.KIND_MELEE, body).from_heavy(), "§8г.22 %s (%s): its blow is heavy" % [body.role, path])
		body.free()
	var creep := _body(CREEP)
	check(not HitInfo.make(5.0, HitInfo.KIND_CONTACT, creep).from_heavy(), "§8г.22 a creep's blow: not heavy")
	creep.free()
	return true


func test_the_host_s_antenna_is_a_roof_antenna() -> bool:
	var antenna := _body(HOST_ANTENNA)
	check(antenna is RoofAntenna, "control: the Host's antenna extends the roof's")
	check(Decoy.ignores(antenna), "§8яо.1 a decoy never turns the Host's antenna")
	var synth := ModuleEffect.of(&"heartburst") as HEARTBURST
	check(not synth.drawn(antenna), "§8яб.2 a core never draws the Host's antenna")
	var creep := _body(CREEP)
	check(not Decoy.ignores(creep) and synth.drawn(creep), "control: a creep turns to a decoy and is drawn")
	creep.free()
	antenna.free()
	return true

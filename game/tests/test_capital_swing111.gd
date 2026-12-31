## Rules §8ям.6 («Капремонт»): an enemy in its swing stays on a cracked section and falls with it - its role's own
## committed moves (Actor.in_swing): the brute's charge and grab, the jumper's leap, the shooter's wind-up, the
## welder's beam. A move that is none (the brute's walk, the shooter's rivet burst) and a body with no such move (the
## creep's, the hero's) do not keep it there.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const BRUTE := preload("res://enemies/brute.tscn")
const JUMPER := preload("res://enemies/jumper.tscn")
const SHOOTER := preload("res://enemies/shooter.tscn")
const WELDER := preload("res://enemies/welder.tscn")
const CREEP := preload("res://enemies/creep.tscn")

var _made_ones: Array[Node] = []


## Out of the tree: only its state is asked.
func _made(scene: PackedScene) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	_made_ones.append(enemy)
	return enemy


func cleanup() -> void:
	for node in _made_ones:
		if is_instance_valid(node):
			node.free()
	_made_ones.clear()
	super()


func test_the_roles_committed_moves_keep_them_on_a_cracked_section() -> bool:
	var brute := _made(BRUTE) as Brute
	for state: Brute.State in [Brute.State.CHARGE_WINDUP, Brute.State.CHARGE, Brute.State.GRAB_WINDUP, Brute.State.GRAB_HOLD]:
		brute.state = state
		check(brute.in_swing(), "§8ям.6 the brute in %s: in its swing" % Brute.State.keys()[state])
	brute.state = Brute.State.CHASE
	check(not brute.in_swing(), "the brute walking at the hero: no swing")
	var jumper := _made(JUMPER) as Jumper
	jumper.state = Jumper.State.LEAP
	check(jumper.in_swing(), "§8ям.6 the jumper in its leap: in its swing")
	jumper.state = Jumper.State.ROAM
	check(not jumper.in_swing(), "the jumper roaming: no swing")
	var shooter := _made(SHOOTER) as Shooter
	shooter.state = Shooter.State.WINDUP
	check(shooter.in_swing(), "§8ям.6 the shooter winding up its bottle: in its swing")
	shooter.state = Shooter.State.BURST
	check(not shooter.in_swing(), "the shooter's rivet burst: no swing")
	var welder := _made(WELDER) as Welder
	welder.state = Shooter.State.BURST
	check(welder.in_swing(), "§8ям.6 the welder's beam burning: in its swing")
	welder.state = Shooter.State.MOVE
	check(not welder.in_swing(), "the welder moving: no swing")
	return true


func test_a_body_with_no_committed_move_is_never_in_its_swing() -> bool:
	var creep := _made(CREEP)
	check(not creep.in_swing(), "the creep: no move of its own keeps it on a cracked section")
	var hero := HeroStub.new()
	_made_ones.append(hero)
	check(not hero.in_swing(), "the hero's body (Actor's default): no swing")
	return true

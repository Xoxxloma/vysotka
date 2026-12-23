## §8к.7, §8к.10: the hero calm in the shelter - punch, strike key and dash do nothing (Player.calm); he walks
## his calm clips at hero/shelter_speed without foot slide, no teal spot, aim arrow or outline. Out by E at the
## door (§8к.5), in room 1 all as before: fight walk and stance, player/speed, spot, outline, punch, dash.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_shelter_calm"

var _director: RunDirector
var _player: Player
var _look: HeroLook
var _arena: Arena


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	for action: StringName in [&"punch", &"grab", &"dash", &"move_right", &"interact"]:
		Input.action_release(action)
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _start() -> void:
	(load("res://main.gd") as GDScript).set(&"pending_seed", 16)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	_director = scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	_player = scene.get(&"player")
	_arena = scene.get(&"arena")
	_look = _player.get_node_or_null(^"Look") as HeroLook


## One press of `action`, seen by the game on the second tick, then let go.
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


## Up by E at the basement's door into room 1 (§8к.5).
func _up() -> void:
	_player.call(&"teleport", _director.basement_exit().exit_from())
	await physics_frames(2)
	await _tap(&"interact")
	await RunSteps.room_built(_director)
	# §8н.7: a new game's first run goes through the hall into room 1.
	await RunSteps.through_the_hall(_director)


func _spot_shown() -> bool:
	return _look.spot != null and _look.spot.visible


## §8яд.5г: his ring under his feet (the spot made, hidden for good).
func _ring_shown() -> bool:
	return _look.ring() != null and _look.ring().visible


func _arrow_shown() -> bool:
	var arrow := _player.get_node_or_null(DashVanish.ARROW) as Node3D
	return arrow != null and arrow.visible


## In the shelter the punch, the strike's key and the dash do nothing; in room 1 the punch swings and the
## dash goes again.
func test_no_fight_in_the_shelter() -> bool:
	await _start()
	check(_director.in_basement() and _player.calm, "control: in the shelter, calm")
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	var strike := _player.get_node(^"WeaponMount/Strike") as Strike
	var swings := [0]
	var windups := [0]
	fists.swing_started.connect(func() -> void: swings[0] += 1)
	strike.windup_started.connect(func() -> void: windups[0] += 1)
	var charges := _player.get_dash_charges()
	await _tap(&"punch")
	await _tap(&"grab")
	await _tap(&"dash")
	await physics_frames(10)
	check_eq(swings[0], 0, "§8к.7 no punch in the shelter")
	check_eq(windups[0], 0, "no strike")
	check(not _player.is_dashing() and _player.get_dash_charges() == charges, "no dash, no charge spent")
	check(not _player.dash_toward(Vector3.RIGHT), "no dash asked for in code either")
	await _up()
	check(not _director.in_basement() and not _player.calm, "control: room 1, not calm")
	await physics_frames(30)
	await _tap(&"punch")
	await physics_frames(10)
	check(swings[0] > 0, "in room 1 the punch swings")
	await physics_frames(60)
	await _tap(&"dash")
	await physics_frames(1)
	check(_player.is_dashing() or _player.get_dash_charges() < _player.get_max_dash_charges(), "in room 1 the dash goes")
	return true


## §8к.7: no teal spot under him and no aim arrow in the shelter; back in room 1.
func test_no_spot_under_him_in_the_shelter() -> bool:
	await _start()
	if _look == null or not _look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	check(_look.ring() != null, "control: his ring made")
	check(not _spot_shown() and not _ring_shown() and not _arrow_shown(), "§8к.7 no spot, no ring, no arrow in the shelter")
	await _up()
	await physics_frames(2)
	check(_ring_shown() and _arrow_shown(), "§8яд.5г in room 1 his ring and his arrow")
	check(not _spot_shown(), "§8яд.5г the soft spot never")
	return true


## His toon materials worn now (his model's meshes, not his see-through copies).
func _toons() -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for node in _look.model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _look.xray_meshes().has(mesh):
			continue
		for surface in mesh.mesh.get_surface_count():
			var toon := mesh.get_active_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				found.append(toon)
	return found


## §8к.10: no outline on him in the shelter - no ink line round him or along his inner edges, no teal
## silhouette; his key the figures' (the allies'), live on the knob; in room 1 all of it back.
func test_no_outline_on_him_in_the_shelter() -> bool:
	await _start()
	if _look == null or not _look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	check(not _look.xray_meshes().is_empty(), "control: his see-through silhouette made")
	check(not _look.is_outlined(), "§8к.10 no outline on him in the shelter")
	for ghost in _look.xray_meshes():
		check(not ghost.visible, "no teal silhouette: %s hidden" % ghost.name)
	var toons := _toons()
	check(not toons.is_empty(), "control: he wears the toon")
	var key := Tuning.f(ArtToon.KEY_ENERGY_KEY, ArtToon.KEY_ENERGY)
	for toon in toons:
		check(toon.next_pass == null, "no ink line round him")
		check_near(float(toon.get_shader_parameter(&"ink_rim")), 0.0, "nor along his inner edges", 0.001)
		check_near(float(toon.get_shader_parameter(&"key_energy")), key, "his key the figures' (the allies')", 0.001)
	Tuning.add_modifier(SOURCE, ArtToon.KEY_ENERGY_KEY, Tuning.Op.SET, key + 0.25)
	for toon in toons:
		check_near(float(toon.get_shader_parameter(&"key_energy")), key + 0.25, "light/figure_key live on him there", 0.001)
	Tuning.remove_modifiers(SOURCE)
	await _up()
	await physics_frames(2)
	check(not _director.in_basement() and not _player.calm, "control: room 1, not calm")
	check(_look.is_outlined(), "in room 1 his outline back")
	toons = _toons()
	check(not toons.is_empty(), "control: he wears the toon there")
	for toon in toons:
		# §8яд.5г: an outline by the silhouette only - his mask, then a teal line off it; no ink line,
		# no ink on his inner edges.
		check(toon.next_pass == HeroLook.silhouette_passes(), "§8яд.5г his silhouette line round him")
		check_near(float(toon.get_shader_parameter(&"ink_rim")), 0.0, "§8яд.5г no ink on his inner edges", 0.001)
		check_near(float(toon.get_shader_parameter(&"ink_lines")), 0.0, "nor the paint's strokes", 0.001)
		check_near(float(toon.get_shader_parameter(&"key_energy")), key, "his key as it was", 0.001)
	for ghost in _look.xray_meshes():
		check(ghost.visible, "his teal silhouette through the crowd: %s" % ghost.name)
	return true


## §8к.7: his calm walk and stance at hero/shelter_speed, his feet on the floor (the clip played at the knob
## over its own speed, its planted foot's); §8к.10: twice as fast as the 0.87 of §8к.7 at least; in room 1 his
## walk and stance as before at player/speed.
func test_calm_walk_and_stance_in_the_shelter() -> bool:
	await _start()
	if _look == null or not _look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var calm_stance := "%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.IDLE_CALM]
	var player_anim := _look.animation_player
	# §8яд.6 (2.6 m/s): his calm jog (jog_forward), within its pace.
	var calm_walk := "%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.WALK_CALM]
	check_eq(String(HeroLook.WALK_CALM), "jog_forward", "§8яд.6 the lead's pick: jog_forward")
	check(player_anim.has_animation(calm_walk) and player_anim.has_animation(calm_stance), "the lead's calm clips on him")
	check_eq(_look.walk_clip(), calm_walk, "§8яд.6 at 2.6 m/s his calm jog")
	check_eq(_look.stance_clip(), calm_stance, "and his calm stance")
	# §8н.8: he comes to seated in the doctor's chair; his first move gets him up.
	Input.action_press(&"move_down")
	await physics_frames(3)
	Input.action_release(&"move_down")
	await physics_frames(10)
	check_eq(String(player_anim.current_animation), calm_stance, "standing: the calm stance plays")
	check_near(float(Player.TUNING_DEFAULTS[&"hero/shelter_speed"]), 2.6, "§8яд.6 the author's +50 %: 2.6 m/s", 0.001)
	var speed := Tuning.f(&"hero/shelter_speed", Player.TUNING_DEFAULTS[&"hero/shelter_speed"])
	var natural := _look.natural_walk_speed
	check(natural > 1.85 and natural < 2.1, "control: the jog's own speed, its planted foot's (1.98 on him): %.2f" % natural)
	check(speed / natural >= 1.2 and speed / natural <= HeroLook.CALM_WALK_MAX_RATE, "§8яд.6 the jog played to his speed within its pace (x1.31): x%.2f" % (speed / natural))
	Input.action_press(&"move_right")
	await physics_frames(20)
	var flat := Vector2(_player.velocity.x, _player.velocity.z).length()
	check_near(flat, speed, "§8к.7 he walks at hero/shelter_speed", speed * 0.05)
	check_eq(String(player_anim.current_animation), calm_walk, "on his calm walk")
	check_near(player_anim.speed_scale * natural, flat, "the clip played to his speed: the feet on the floor", flat * 0.05)
	Input.action_release(&"move_right")
	await physics_frames(5)
	# Room 1: as before.
	await _up()
	await physics_frames(2)
	check(_look.walk_clip() != calm_walk and _look.stance_clip() != calm_stance, "in room 1 his walk and stance as before")
	Input.action_press(&"move_right")
	await physics_frames(8)
	flat = Vector2(_player.velocity.x, _player.velocity.z).length()
	check_near(flat, Tuning.f(&"player/speed", Player.TUNING_DEFAULTS[&"player/speed"]), "at player/speed", 0.3)
	Input.action_release(&"move_right")
	return true


## Rules §8яд.6: at the old 1.75 m/s his calm jog slower (x0.88), its feet on the floor.
func test_a_slower_shelter_knob_walks_the_brisk_walk() -> bool:
	Tuning.add_modifier(SOURCE, &"hero/shelter_speed", Tuning.Op.SET, 1.75)
	await _start()
	if _look == null or not _look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	var calm_walk := "%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.WALK_CALM]
	check_eq(_look.walk_clip(), calm_walk, "§8к.10 at 1.75 his calm jog")
	check(1.75 / _look.natural_walk_speed <= HeroLook.CALM_WALK_MAX_RATE, "within its pace: x%.2f" % (1.75 / _look.natural_walk_speed))
	Input.action_press(&"move_right")
	await physics_frames(20)
	var flat := Vector2(_player.velocity.x, _player.velocity.z).length()
	check_near(flat, 1.75, "he walks at the knob", 0.1)
	check_near(_look.animation_player.speed_scale * _look.natural_walk_speed, flat, "the feet on the floor", flat * 0.05)
	Input.action_release(&"move_right")
	return true


## Rules §8яд.6: past HeroLook.CALM_WALK_MAX_RATE (a knob over 2.77 m/s) his fight
## run plays in the shelter, slowed to his speed (no fussy steps), its feet on the floor.
func test_past_the_jogs_pace_his_fight_run() -> bool:
	Tuning.add_modifier(SOURCE, &"hero/shelter_speed", Tuning.Op.SET, 3.2)
	await _start()
	if _look == null or not _look.has_model():
		check(not ArtModel.models_on(), "control: his model there with the art on")
		return true
	check_eq(_look.walk_clip(), _look.run_animation, "§8яд.6 at 3.2 his fight run")
	check(3.2 / _look.natural_walk_speed >= 0.5 and 3.2 / _look.natural_walk_speed <= 1.0, "slowed within the clip's play range: x%.2f" % (3.2 / _look.natural_walk_speed))
	Input.action_press(&"move_right")
	await physics_frames(20)
	var flat := Vector2(_player.velocity.x, _player.velocity.z).length()
	check_near(flat, 3.2, "he runs at the knob", 0.15)
	check_near(_look.animation_player.speed_scale * _look.natural_walk_speed, flat, "the feet on the floor", flat * 0.05)
	Input.action_release(&"move_right")
	return true

## Task 105.3 (docs/levels/tier4.md §1.0 «Опасности Дворца»): tier 4's hazards.
## Its knobs (t4/*: the chandelier, the fly batten, the stage traps - their one
## place) and the palace's look of tier 1's four shared hazards, as tier 3 has
## its own (office_hazards.gd) - nothing of their rules changes (EnvTarget):
## - the switchboard a gilt wall panel, one door of it open, the board behind (prop 02);
## - the steam pipe a cooling grille in a gilt frame, servers behind it (prop 03);
## - the barrel a crate of festive fireworks with a smouldering fuse (prop 04),
##   «К ТОРЖЕСТВЕННОМУ ВЕЧЕРУ» stencilled on it (the engine's text, stencil());
## - the chute hatch's pit by the wall under a dumbwaiter's hatch (prop 33) - on
##   the stage (the presidium) by the prompter's box instead (prop 22).
## The models are the palace's game copies, art/props/palace_<name>/
## (MODELS' names); without its file each has a stand-in of Godot's boxes
## (palace_stand_ins.gd). EnvTargets.build gives each its model on a place of
## tier 4 (on()). No class_name: preload("res://rooms/palace/palace_hazards.gd").
extends RefCounted

## Tier 4's places: their layouts' ids begin with this (the rooms of the next
## slice; RoomTemplates' T3_PREFIX's fellow).
const PREFIX := "t4_"
## The one place of the defaults of tier 4's hazards (tier4.md §1.0; F1).
const TUNING: Dictionary[StringName, float] = {
	## The chandelier: the first of a fight's starts to fall this long after the
	## fight begins (its first wave), the next this long after the last; warned
	## this long (its spot blinks, a red edge round it); its blow to everyone in
	## its circle (not the hero: task 44, the author's answer 2 of §5); at most
	## this many lie at once (the oldest beyond goes dark).
	&"t4/chandelier_first": 15.0,
	&"t4/chandelier_gap": 12.0,
	&"t4/chandelier_warn": 1.0,
	&"t4/chandelier_damage": 35.0,
	&"t4/chandelier_max": 4.0,
	## The fly batten: every period a red strip on the floor for `warn`, then it
	## falls - `damage` to everyone on the strip (not the hero) - and lies `down`
	## seconds a wall, then goes up.
	&"t4/batten_period": 8.0,
	&"t4/batten_warn": 0.8,
	&"t4/batten_damage": 30.0,
	&"t4/batten_down": 1.5,
	## The stage's traps and the hold's lifts: shut, warned (a red edge), open - a
	## pit for a flung enemy, a wall for the hero.
	&"t4/trap_shut": 6.0,
	&"t4/trap_warn": 0.6,
	&"t4/trap_open": 3.0,
	## Somebody on it: it waits this long past its warning, then skips the cycle
	## (its edge out, shut a new t4/trap_shut) - the lead, 21.12.
	&"t4/trap_hold": 2.0,
}
const PANEL := "palace_panel_switch"
const GRILLE := "palace_cooling_grille"
const CRATE := "palace_fireworks_crate"
const DUMBWAITER := "palace_dumbwaiter_hatch"
const PROMPTER := "palace_prompter_box"
## The model each kind wears on tier 4.
const MODELS: Dictionary[StringName, String] = {
	EnvTarget.KIND_PANEL: PANEL, EnvTarget.KIND_PIPE: GRILLE, EnvTarget.KIND_BARREL: CRATE,
}
## Each one's body (x, height, depth facing the room) and how high it stands
## (tier4.md §3: 02 1.2 x 0.4 x 2.4, 03 1.0 x 0.3 x 1.4, 04 0.8 x 0.6 x 0.6).
const LOOKS: Dictionary[String, Array] = {
	PANEL: [Vector3(1.2, 2.4, 0.4), 0.0],
	GRILLE: [Vector3(1.0, 1.4, 0.3), 0.2],
	CRATE: [Vector3(0.8, 0.6, 0.6), 0.0],
	DUMBWAITER: [Vector3(1.2, 1.2, 0.3), 0.7],
	PROMPTER: [Vector3(1.2, 0.8, 1.0), 0.0],
}
## The places of the stage (their ids hold one of these): the hatch is the prompter's.
const STAGE_PLACES: Array[String] = ["presidium", "stage"]
## The crate's stencil (strings.csv, task 105.16): its text's key, its look -
## a worn light grey, no signal colour.
const STENCIL_KEY := &"CAPTION_T4_SALUTE"
const STENCIL_COLOR := Color(0.72, 0.71, 0.67)
const STENCIL_PIXEL := 0.0016
const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## True on a place of tier 4.
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(PREFIX)


## The model `kind`'s hazard wears on tier 4; "" for its own.
static func model_of(kind: StringName) -> String:
	return MODELS.get(kind, "")


## [size, lift] of `model` on tier 4; [] for none of these.
static func look_of(model: String) -> Array:
	return LOOKS.get(model, [])


## The body of a model of these with no file: Godot's boxes; null for one with a
## file or none of these.
static func stand_in(model: String, size: Vector3) -> Node3D:
	if not LOOKS.has(model) or ObstacleLook.scene_of(model) != null:
		return null
	return STAND_INS.make(model, size)


## The hatch's model on tier 4: the prompter's box on the stage, else the dumbwaiter's.
static func hatch_model(layout: RoomLayout) -> String:
	var id := String(layout.id) if layout != null else ""
	for place in STAGE_PLACES:
		if id.contains(place):
			return PROMPTER
	return DUMBWAITER


## Tier 4's chute hatch: the pit stays (EnvTargets._hatch: its frame, its well,
## its rungs), the chute's iron lid goes; the dumbwaiter's hatch on the wall over
## it, or the prompter's box at the wall beside it on the stage. `body` the
## hatch's (its centre the pit's), `inward` away from the wall.
static func dress_hatch(body: Node3D, rect: Rect2, inward: Vector2, layout: RoomLayout) -> void:
	var lid := body.get_node_or_null(^"Lid")
	if lid != null:
		body.remove_child(lid)
		lid.free()
	var model := hatch_model(layout)
	var look: Array = look_of(model)
	var size: Vector3 = look[0]
	var reach := absf(inward.x) * rect.size.x + absf(inward.y) * rect.size.y
	var along := Vector2(-inward.y, inward.x)
	var width := absf(along.x) * rect.size.x + absf(along.y) * rect.size.y
	# Its back to the wall (the pit's wall side).
	var at := -inward * reach * 0.5 + inward * size.z * 0.5
	if model == PROMPTER:
		# Beside the pit along the wall.
		at += along * (width * 0.5 + size.x * 0.5 + 0.1)
	var holder := EnvTarget._model(model, size)
	if holder == null:
		holder = STAND_INS.make(model, size)
	holder.name = "PalaceHatch"
	var floor_y := -Arena.WALL_HEIGHT * 0.5
	holder.position = Vector3(at.x, floor_y + float(look[1]), at.y)
	holder.rotation.y = atan2(inward.x, inward.y)
	body.add_child(holder)


## The crate's stencil on its front (the EnvTarget's body, its first child: it
## goes with the body as the crate blows up).
static func stencil(target: EnvTarget) -> void:
	if target.get_child_count() == 0:
		return
	var body := target.get_child(0) as Node3D
	var size: Vector3 = look_of(CRATE)[0]
	var label := Label3D.new()
	label.name = "Stencil"
	label.text = Strings.of(STENCIL_KEY)
	label.font_size = 32
	label.pixel_size = STENCIL_PIXEL
	label.modulate = STENCIL_COLOR
	label.outline_size = 0
	label.position = Vector3(0.0, size.y * 0.45, size.z * 0.5 + 0.012)
	body.add_child(label)

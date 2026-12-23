## A wall's windows (PlaceLook): frames, panes of the cold light of outside, a light inside each and its pool
## on the floor; the classic hall's on its dado, the city in their glass. Its numbers are PlaceLook's.
extends RefCounted


## Windows in a wall: frames, panes of cold light, a light inside each.
static func build(look: Node3D, item: Dictionary, layout: RoomLayout) -> int:
	var wall := str(item.get("wall", "north"))
	var half := layout.size * 0.5
	var from := item.get("from", -half.x) as float
	var to := item.get("to", half.x) as float
	var count := maxi(1, item.get("count", 3) as int)
	# A workshop's tall windows (docs/levels/tier2.md) - taller, from lower, their glass darker, the cold
	# light behind it.
	var tall := item.get("tall", false) as bool
	var window_size := RoomKit.WINDOW_TALL if tall else PlaceLook.WINDOW_SIZE
	var sill := PlaceLook.WINDOW_TALL_SILL if tall else PlaceLook.WINDOW_SILL
	# The classic hall's windows on the dado's rail, the city in their glass.
	var classic := tall and ClassicPlan.on(layout)
	if classic:
		window_size = ClassicPlan.window_size(wall, layout)
		sill = ClassicHall.window_sill(wall, layout)
	var pane := StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.albedo_color = PlaceLook.COLOR_PANE_DARK if tall else PlaceLook.COLOR_PANE
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = PlaceLook.COLOR_WINDOW_FRAME
	var placed := 0
	for i in count:
		var t := from + (to - from) * (float(i) + 0.5) / count
		var holder := _holder(look, wall, half, t)
		var glass_material: Material = pane
		if classic:
			var length := layout.size.x if wall == "north" else layout.size.y
			glass_material = ClassicHall.glass((t + length * 0.5) / length, window_size)
		_glass(holder, glass_material, window_size, sill)
		_frame(holder, window_size, sill, frame_material, ClassicHall.window_bars(window_size, sill) if classic else [])
		_lights(holder, window_size, sill)
		placed += 1
	return placed


## A window's holder on `wall` at `t` along it, turned to face the room.
static func _holder(look: Node3D, wall: String, half: Vector2, t: float) -> Node3D:
	var at: Vector3
	var inward: Vector3
	match wall:
		"east":
			at = Vector3(half.x - 0.02, 0.0, t)
			inward = Vector3.LEFT
		"west":
			at = Vector3(-half.x + 0.02, 0.0, t)
			inward = Vector3.RIGHT
		_:
			at = Vector3(t, 0.0, -half.y + 0.02)
			inward = Vector3.BACK
	var holder := Node3D.new()
	holder.name = "Window%d" % look.get_child_count()
	holder.position = at
	holder.rotation.y = atan2(inward.x, inward.z)
	look.add_child(holder)
	return holder


static func _glass(holder: Node3D, material: Material, window_size: Vector2, sill: float) -> void:
	var glass := QuadMesh.new()
	glass.size = window_size
	glass.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = glass
	mesh.position = Vector3(0.0, sill + window_size.y * 0.5, ClassicHall.WINDOW_GLASS_OUT)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mesh)


## The frame's bars and `more` (the classic hall's, each [size, place, material]).
static func _frame(holder: Node3D, window_size: Vector2, sill: float, frame_material: Material, more: Array) -> void:
	for bar: Array in [[Vector3(window_size.x + 0.12, 0.08, 0.06), Vector3(0.0, sill, 0.03)],
			[Vector3(window_size.x + 0.12, 0.08, 0.06), Vector3(0.0, sill + window_size.y, 0.03)],
			[Vector3(0.08, window_size.y, 0.06), Vector3(-window_size.x * 0.5, sill + window_size.y * 0.5, 0.03)],
			[Vector3(0.08, window_size.y, 0.06), Vector3(window_size.x * 0.5, sill + window_size.y * 0.5, 0.03)],
			[Vector3(0.05, window_size.y, 0.05), Vector3(0.0, sill + window_size.y * 0.5, 0.03)]] + more:
		var box := BoxMesh.new()
		box.size = bar[0]
		box.material = frame_material if bar.size() < 3 else bar[2]
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.position = bar[1]
		holder.add_child(piece)


## The light the window lets in and its pool on the floor.
static func _lights(holder: Node3D, window_size: Vector2, sill: float) -> void:
	var light := OmniLight3D.new()
	light.name = "WindowLight"
	light.position = Vector3(0.0, sill + window_size.y * 0.5, 0.9)
	light.light_color = PlaceLook.COLOR_PANE
	light.light_energy = PlaceLook.WINDOW_ENERGY * 0.4
	light.omni_range = PlaceLook.WINDOW_REACH * 0.5
	light.light_specular = 0.2
	holder.add_child(light)
	# The window's pool of light on the floor: the light leads the eye.
	var pool := SpotLight3D.new()
	pool.name = "WindowPool"
	pool.position = Vector3(0.0, sill + window_size.y, -0.4)
	pool.rotation = Vector3(-0.75, 0.0, 0.0)
	pool.light_color = PlaceLook.COLOR_PANE
	pool.light_energy = PlaceLook.POOL_ENERGY
	pool.spot_range = PlaceLook.POOL_REACH
	pool.spot_angle = 24.0
	pool.shadow_enabled = true
	holder.add_child(pool)

class_name VehicleBuilder
extends RefCounted
## Procedurally constructs detailed 3D vehicle chassis, interior cockpit, wheels, doors, and lights.

static func build_vehicle_visuals(car: VehicleBody3D, spec: Dictionary, paint_hex: String) -> Dictionary:
	var dims: Vector3 = spec.get("dimensions", Vector3(1.85, 0.72, 4.35))
	var cab: Vector3 = spec.get("cabin_size", Vector3(1.68, 0.62, 2.05))
	var wheel_r: float = float(spec.get("wheel_radius", 0.34))
	var v_id: String = spec.get("id", "sedan")
	var paint_color := Color(paint_hex)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = paint_color
	body_mat.metallic = 0.55
	body_mat.roughness = 0.28

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.11, 0.12, 0.14)
	trim_mat.roughness = 0.65

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.18, 0.24, 0.45)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.1

	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.82, 0.85, 0.88)
	chrome_mat.metallic = 0.9
	chrome_mat.roughness = 0.18

	var interior_mat := StandardMaterial3D.new()
	interior_mat.albedo_color = Color(0.14, 0.14, 0.16)
	interior_mat.roughness = 0.8

	# Collision shape
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(dims.x, dims.y + cab.y * 0.75, dims.z)
	col.shape = box_shape
	col.position = Vector3(0, wheel_r + (dims.y + cab.y * 0.5) * 0.45, 0)
	car.add_child(col)

	var visual_root := Node3D.new()
	visual_root.name = "VisualRoot"
	car.add_child(visual_root)

	var chassis_y := wheel_r + dims.y * 0.42

	# Main lower body
	var lower_mesh := _make_box(Vector3(dims.x, dims.y, dims.z), body_mat)
	lower_mesh.position = Vector3(0, chassis_y, 0)
	visual_root.add_child(lower_mesh)

	# Front & rear bumpers
	var front_bumper := _make_box(Vector3(dims.x + 0.04, 0.22, 0.16), trim_mat)
	front_bumper.position = Vector3(0, chassis_y - dims.y * 0.35, -dims.z * 0.5 - 0.02)
	visual_root.add_child(front_bumper)

	var rear_bumper := _make_box(Vector3(dims.x + 0.04, 0.22, 0.16), trim_mat)
	rear_bumper.position = Vector3(0, chassis_y - dims.y * 0.35, dims.z * 0.5 + 0.02)
	visual_root.add_child(rear_bumper)

	# Grille
	var grille := _make_box(Vector3(dims.x * 0.52, 0.24, 0.06), chrome_mat)
	grille.position = Vector3(0, chassis_y - 0.05, -dims.z * 0.5 - 0.02)
	visual_root.add_child(grille)

	# Cabin roof & pillars (hollowed for cockpit view!)
	var roof_y := chassis_y + dims.y * 0.5 + cab.y
	var cab_z_offset := 0.15 if v_id != "pickup" else -0.35
	var roof := _make_box(Vector3(cab.x, 0.07, cab.z * 0.78), body_mat)
	roof.position = Vector3(0, roof_y, cab_z_offset)
	visual_root.add_child(roof)

	# Windshield & Rear window
	var windshield := _make_box(Vector3(cab.x * 0.92, cab.y * 0.95, 0.04), glass_mat)
	windshield.position = Vector3(0, chassis_y + dims.y * 0.5 + cab.y * 0.45, cab_z_offset - cab.z * 0.45)
	windshield.rotation_degrees.x = 24.0
	visual_root.add_child(windshield)

	var rear_win := _make_box(Vector3(cab.x * 0.9, cab.y * 0.9, 0.04), glass_mat)
	rear_win.position = Vector3(0, chassis_y + dims.y * 0.5 + cab.y * 0.45, cab_z_offset + cab.z * 0.45)
	rear_win.rotation_degrees.x = -22.0
	visual_root.add_child(rear_win)

	# A-pillars & B-pillars
	for side in [-1.0, 1.0]:
		var a_pillar := _make_box(Vector3(0.07, cab.y * 1.02, 0.08), trim_mat)
		a_pillar.position = Vector3(side * cab.x * 0.47, chassis_y + dims.y * 0.5 + cab.y * 0.48, cab_z_offset - cab.z * 0.43)
		a_pillar.rotation_degrees.x = 24.0
		visual_root.add_child(a_pillar)

		var c_pillar := _make_box(Vector3(0.08, cab.y * 1.0, 0.10), body_mat)
		c_pillar.position = Vector3(side * cab.x * 0.47, chassis_y + dims.y * 0.5 + cab.y * 0.48, cab_z_offset + cab.z * 0.43)
		c_pillar.rotation_degrees.x = -22.0
		visual_root.add_child(c_pillar)

	# Pickup bed walls if pickup
	if v_id == "pickup":
		var bed_l := _make_box(Vector3(0.09, 0.42, 1.75), body_mat)
		bed_l.position = Vector3(-dims.x * 0.46, chassis_y + dims.y * 0.5 + 0.21, 1.35)
		visual_root.add_child(bed_l)
		var bed_r := _make_box(Vector3(0.09, 0.42, 1.75), body_mat)
		bed_r.position = Vector3(dims.x * 0.46, chassis_y + dims.y * 0.5 + 0.21, 1.35)
		visual_root.add_child(bed_r)

	# Sports spoiler
	if v_id == "sports":
		var wing := _make_box(Vector3(dims.x * 0.92, 0.05, 0.24), trim_mat)
		wing.position = Vector3(0, chassis_y + dims.y * 0.5 + 0.18, dims.z * 0.46)
		visual_root.add_child(wing)

	# Side mirrors
	for side in [-1.0, 1.0]:
		var mirror := _make_box(Vector3(0.18, 0.10, 0.12), body_mat)
		mirror.position = Vector3(side * (dims.x * 0.5 + 0.09), chassis_y + dims.y * 0.48, cab_z_offset - cab.z * 0.35)
		visual_root.add_child(mirror)

	# Hinged Driver Door (Left side)
	var door_pivot := Node3D.new()
	door_pivot.name = "DriverDoorPivot"
	door_pivot.position = Vector3(-dims.x * 0.5 - 0.01, chassis_y + 0.1, cab_z_offset - 0.38)
	visual_root.add_child(door_pivot)

	var door_panel := _make_box(Vector3(0.06, dims.y * 0.72, 0.92), body_mat)
	door_panel.position = Vector3(0, 0, 0.46)
	door_pivot.add_child(door_panel)

	var door_handle := _make_box(Vector3(0.04, 0.04, 0.14), chrome_mat)
	door_handle.position = Vector3(-0.04, 0.12, 0.74)
	door_pivot.add_child(door_handle)

	# Interior Cockpit: Dashboard, Seats, Steering Wheel
	var dash_z := cab_z_offset - cab.z * 0.34
	var dash := _make_box(Vector3(cab.x * 0.88, 0.28, 0.38), interior_mat)
	dash.position = Vector3(0, chassis_y + dims.y * 0.38, dash_z)
	visual_root.add_child(dash)

	var cluster_screen := _make_box(Vector3(0.36, 0.12, 0.04), _make_emissive(Color(0.08, 0.12, 0.16), Color(0.2, 0.75, 0.95), 0.7))
	cluster_screen.position = Vector3(-0.36, chassis_y + dims.y * 0.52, dash_z + 0.16)
	visual_root.add_child(cluster_screen)

	# Seats
	for sx in [-0.36, 0.36]:
		var seat_base := _make_box(Vector3(0.46, 0.12, 0.48), interior_mat)
		seat_base.position = Vector3(sx, chassis_y + 0.12, cab_z_offset + 0.05)
		visual_root.add_child(seat_base)
		var seat_back := _make_box(Vector3(0.44, 0.56, 0.12), interior_mat)
		seat_back.position = Vector3(sx, chassis_y + 0.42, cab_z_offset + 0.26)
		seat_back.rotation_degrees.x = -10.0
		visual_root.add_child(seat_back)

	# Steering Wheel Pivot
	var sw_pivot := Node3D.new()
	sw_pivot.name = "SteeringWheelPivot"
	sw_pivot.position = Vector3(-0.36, chassis_y + dims.y * 0.52, dash_z + 0.24)
	sw_pivot.rotation_degrees.x = -22.0
	visual_root.add_child(sw_pivot)

	var sw_rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.13
	torus.outer_radius = 0.165
	sw_rim.mesh = torus
	sw_rim.material_override = trim_mat
	sw_rim.rotation_degrees.x = 90.0
	sw_pivot.add_child(sw_rim)

	var sw_spoke := _make_box(Vector3(0.28, 0.035, 0.03), chrome_mat)
	sw_pivot.add_child(sw_spoke)
	var sw_hub := _make_box(Vector3(0.08, 0.08, 0.04), _make_emissive(Color(0.15, 0.15, 0.18), Color(0.86, 0.15, 0.18), 0.5))
	sw_pivot.add_child(sw_hub)

	# Cockpit Camera Anchor
	var cockpit_anchor := Marker3D.new()
	cockpit_anchor.name = "CockpitAnchor"
	cockpit_anchor.position = Vector3(-0.36, chassis_y + dims.y * 0.5 + cab.y * 0.52, cab_z_offset + 0.05)
	visual_root.add_child(cockpit_anchor)

	# Lights: Headlights, Brake/Tail, Reverse, Indicators
	var hl_mat := _make_emissive(Color(0.9, 0.92, 0.95), Color(1.0, 0.98, 0.88), 0.0)
	var bl_mat := _make_emissive(Color(0.45, 0.05, 0.05), Color(1.0, 0.1, 0.1), 0.2)
	var rl_mat := _make_emissive(Color(0.85, 0.85, 0.85), Color(1.0, 1.0, 1.0), 0.0)
	var il_mat := _make_emissive(Color(0.75, 0.45, 0.05), Color(1.0, 0.62, 0.0), 0.0)
	var ir_mat := _make_emissive(Color(0.75, 0.45, 0.05), Color(1.0, 0.62, 0.0), 0.0)

	var hl_spots: Array[SpotLight3D] = []
	for side in [-1.0, 1.0]:
		var hl := _make_box(Vector3(0.24, 0.12, 0.05), hl_mat)
		hl.position = Vector3(side * dims.x * 0.34, chassis_y + 0.05, -dims.z * 0.5 - 0.01)
		visual_root.add_child(hl)

		var spot := SpotLight3D.new()
		spot.position = Vector3(side * dims.x * 0.34, chassis_y + 0.05, -dims.z * 0.5 - 0.08)
		spot.light_color = Color(1.0, 0.96, 0.86)
		spot.light_energy = 0.0
		spot.spot_range = 38.0
		spot.spot_angle = 32.0
		spot.shadow_enabled = false
		visual_root.add_child(spot)
		hl_spots.append(spot)

		var bl := _make_box(Vector3(0.26, 0.11, 0.05), bl_mat)
		bl.position = Vector3(side * dims.x * 0.34, chassis_y + 0.08, dims.z * 0.5 + 0.01)
		visual_root.add_child(bl)

		var rl := _make_box(Vector3(0.14, 0.09, 0.05), rl_mat)
		rl.position = Vector3(side * dims.x * 0.18, chassis_y + 0.08, dims.z * 0.5 + 0.01)
		visual_root.add_child(rl)

		var ind_mat := il_mat if side < 0 else ir_mat
		var ind_f := _make_box(Vector3(0.10, 0.08, 0.05), ind_mat)
		ind_f.position = Vector3(side * dims.x * 0.44, chassis_y + 0.05, -dims.z * 0.5 - 0.01)
		visual_root.add_child(ind_f)

		var ind_r := _make_box(Vector3(0.10, 0.08, 0.05), ind_mat)
		ind_r.position = Vector3(side * dims.x * 0.44, chassis_y - 0.04, dims.z * 0.5 + 0.01)
		visual_root.add_child(ind_r)

	# 4 VehicleWheel3D nodes
	var wheel_x := dims.x * 0.47
	var wheel_zf := -dims.z * 0.33
	var wheel_zr := dims.z * 0.33
	var wheel_configs := [
		["WheelFL", Vector3(-wheel_x, wheel_r + 0.06, wheel_zf), true, true],
		["WheelFR", Vector3(wheel_x, wheel_r + 0.06, wheel_zf), true, true],
		["WheelRL", Vector3(-wheel_x, wheel_r + 0.06, wheel_zr), false, true],
		["WheelRR", Vector3(wheel_x, wheel_r + 0.06, wheel_zr), false, true]
	]

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	tire_mat.roughness = 0.85

	for wc in wheel_configs:
		var w := VehicleWheel3D.new()
		w.name = wc[0]
		w.position = wc[1]
		w.use_as_steering = wc[2]
		w.use_as_traction = wc[3]
		w.wheel_radius = wheel_r
		w.wheel_rest_length = 0.14
		w.wheel_friction_slip = 3.2
		w.suspension_travel = 0.22
		w.suspension_stiffness = float(spec.get("suspension_stiffness", 45.0))
		w.damping_compression = 0.85
		w.damping_relaxation = 0.90

		var tire := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = wheel_r
		cyl.bottom_radius = wheel_r
		cyl.height = 0.24
		tire.mesh = cyl
		tire.material_override = tire_mat
		tire.rotation_degrees.z = 90.0
		w.add_child(tire)

		var rim := MeshInstance3D.new()
		var rim_cyl := CylinderMesh.new()
		rim_cyl.top_radius = wheel_r * 0.62
		rim_cyl.bottom_radius = wheel_r * 0.62
		rim_cyl.height = 0.25
		rim.mesh = rim_cyl
		rim.material_override = chrome_mat
		rim.rotation_degrees.z = 90.0
		w.add_child(rim)

		car.add_child(w)

	return {
		"door_pivot": door_pivot,
		"sw_pivot": sw_pivot,
		"cockpit_anchor": cockpit_anchor,
		"hl_mat": hl_mat,
		"bl_mat": bl_mat,
		"rl_mat": rl_mat,
		"il_mat": il_mat,
		"ir_mat": ir_mat,
		"hl_spots": hl_spots
	}

static func _make_box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	return mi

static func _make_emissive(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	return m

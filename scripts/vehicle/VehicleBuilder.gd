class_name VehicleBuilder
extends RefCounted
## Constructs detailed, sculpted 3D vehicles with clearcoat paint, wheel arches, multi-spoke rims, and cockpit interiors.

static func build_vehicle_visuals(car: VehicleBody3D, spec: Dictionary, paint_hex: String) -> Dictionary:
	var dims: Vector3 = spec.get("dimensions", Vector3(1.85, 0.72, 4.35))
	var cab: Vector3 = spec.get("cabin_size", Vector3(1.68, 0.62, 2.05))
	var wheel_r: float = float(spec.get("wheel_radius", 0.34))
	var v_id: String = spec.get("id", "sedan")
	var paint_color := Color(paint_hex)

	var body_mat := _make_car_paint(paint_color)
	var trim_mat := _make_trim_mat()
	var glass_mat := _make_glass_mat()
	var chrome_mat := _make_chrome_mat()
	var interior_mat := _make_interior_mat()

	# Collision shape
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(dims.x, dims.y + cab.y * 0.72, dims.z)
	col.shape = box_shape
	col.position = Vector3(0, wheel_r + (dims.y + cab.y * 0.45) * 0.45, 0)
	car.add_child(col)

	var visual_root := Node3D.new()
	visual_root.name = "VisualRoot"
	car.add_child(visual_root)

	var chassis_y := wheel_r + dims.y * 0.42
	var cab_z_offset := 0.12
	if v_id == "pickup":
		cab_z_offset = -0.45
	elif v_id == "truck":
		cab_z_offset = -dims.z * 0.30

	# Sculpted lower body (split into nose/hood, mid-body, and rear/trunk for realistic silhouette)
	if v_id == "truck":
		# Flat-front commercial cab + tall cargo box
		var cab_body := _make_box(Vector3(dims.x, dims.y * 1.1, cab.z), body_mat)
		cab_body.position = Vector3(0, chassis_y + 0.05, cab_z_offset)
		visual_root.add_child(cab_body)

		var cargo_mat := _make_car_paint(Color(0.90, 0.91, 0.93))
		cargo_mat.roughness = 0.45
		var cargo := _make_box(Vector3(dims.x + 0.06, dims.y + cab.y * 1.15, dims.z - cab.z - 0.35), cargo_mat)
		cargo.position = Vector3(0, chassis_y + cab.y * 0.55, cab_z_offset + cab.z * 0.5 + (dims.z - cab.z) * 0.5 - 0.1)
		visual_root.add_child(cargo)

		var stripe := _make_box(Vector3(dims.x + 0.08, 0.14, dims.z - cab.z - 0.33), _make_car_paint(Color(0.86, 0.15, 0.19)))
		stripe.position = Vector3(0, chassis_y + 0.35, cargo.position.z)
		visual_root.add_child(stripe)
	else:
		# Sculpted Mid-Body
		var mid_len := dims.z * 0.56
		var mid_body := _make_box(Vector3(dims.x, dims.y * 0.88, mid_len), body_mat)
		mid_body.position = Vector3(0, chassis_y, 0.05)
		visual_root.add_child(mid_body)

		# Sloped Front Hood
		var hood_len := dims.z * 0.28
		var hood := _make_box(Vector3(dims.x * 0.96, dims.y * 0.72, hood_len), body_mat)
		hood.position = Vector3(0, chassis_y - 0.03, -dims.z * 0.5 + hood_len * 0.52)
		hood.rotation_degrees.x = 6.5 if v_id == "sports" else 4.0
		visual_root.add_child(hood)

		# Rear Deck / Trunk
		var rear_len := dims.z * 0.24
		var rear := _make_box(Vector3(dims.x * 0.96, dims.y * 0.80, rear_len), body_mat)
		rear.position = Vector3(0, chassis_y + 0.02, dims.z * 0.5 - rear_len * 0.52)
		visual_root.add_child(rear)

	# Side Skirts & Wheel Arch Flares
	for side in [-1.0, 1.0]:
		var skirt := _make_box(Vector3(0.08, 0.14, dims.z * 0.52), trim_mat)
		skirt.position = Vector3(side * (dims.x * 0.5 + 0.01), wheel_r - 0.06, 0.0)
		visual_root.add_child(skirt)
		for z_arch in [-dims.z * 0.33, dims.z * 0.33]:
			var arch := _make_box(Vector3(0.09, 0.16, wheel_r * 2.15), trim_mat)
			arch.position = Vector3(side * (dims.x * 0.5 + 0.01), wheel_r + 0.22, z_arch)
			visual_root.add_child(arch)

	# Sculpted Bumpers, Front Splitter, Diffuser & License Plates
	var front_bumper := _make_box(Vector3(dims.x + 0.04, 0.22, 0.18), trim_mat)
	front_bumper.position = Vector3(0, chassis_y - dims.y * 0.32, -dims.z * 0.5 - 0.03)
	visual_root.add_child(front_bumper)

	var rear_bumper := _make_box(Vector3(dims.x + 0.04, 0.24, 0.18), trim_mat)
	rear_bumper.position = Vector3(0, chassis_y - dims.y * 0.30, dims.z * 0.5 + 0.03)
	visual_root.add_child(rear_bumper)

	# Dual Exhaust Pipes
	for sx in [-dims.x * 0.28, dims.x * 0.28]:
		var ex := MeshInstance3D.new()
		var ec := CylinderMesh.new()
		ec.top_radius = 0.045
		ec.bottom_radius = 0.045
		ec.height = 0.18
		ex.mesh = ec
		ex.material_override = chrome_mat
		ex.rotation_degrees.x = 90.0
		ex.position = Vector3(sx, chassis_y - dims.y * 0.36, dims.z * 0.5 + 0.08)
		visual_root.add_child(ex)

	# Grille & Cheremo Emblem
	var grille := _make_box(Vector3(dims.x * 0.54, 0.22, 0.06), trim_mat)
	grille.position = Vector3(0, chassis_y - 0.06, -dims.z * 0.5 - 0.02)
	visual_root.add_child(grille)
	var grille_bar := _make_box(Vector3(dims.x * 0.50, 0.04, 0.07), chrome_mat)
	grille_bar.position = Vector3(0, chassis_y - 0.04, -dims.z * 0.5 - 0.025)
	visual_root.add_child(grille_bar)

	# License Plate (Rear)
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.94, 0.94, 0.92)
	var plate := _make_box(Vector3(0.46, 0.12, 0.03), plate_mat)
	plate.position = Vector3(0, chassis_y - 0.12, dims.z * 0.5 + 0.06)
	visual_root.add_child(plate)

	# Cabin Roof, Pillars & Windows
	var roof_y := chassis_y + dims.y * 0.44 + cab.y
	var roof := _make_box(Vector3(cab.x * 0.96, 0.07, cab.z * 0.74), body_mat)
	roof.position = Vector3(0, roof_y, cab_z_offset)
	visual_root.add_child(roof)

	var ws_tilt := 28.0 if v_id == "sports" else (10.0 if v_id == "truck" else 24.0)
	var windshield := _make_box(Vector3(cab.x * 0.92, cab.y * 0.98, 0.04), glass_mat)
	windshield.position = Vector3(0, chassis_y + dims.y * 0.44 + cab.y * 0.46, cab_z_offset - cab.z * 0.44)
	windshield.rotation_degrees.x = ws_tilt
	visual_root.add_child(windshield)

	var rear_win := _make_box(Vector3(cab.x * 0.90, cab.y * 0.92, 0.04), glass_mat)
	rear_win.position = Vector3(0, chassis_y + dims.y * 0.44 + cab.y * 0.46, cab_z_offset + cab.z * 0.44)
	rear_win.rotation_degrees.x = -ws_tilt * 0.85
	visual_root.add_child(rear_win)

	for side in [-1.0, 1.0]:
		var a_pillar := _make_box(Vector3(0.065, cab.y * 1.05, 0.075), trim_mat)
		a_pillar.position = Vector3(side * cab.x * 0.46, chassis_y + dims.y * 0.44 + cab.y * 0.48, cab_z_offset - cab.z * 0.42)
		a_pillar.rotation_degrees.x = ws_tilt
		visual_root.add_child(a_pillar)

		var b_pillar := _make_box(Vector3(0.06, cab.y * 0.96, 0.12), trim_mat)
		b_pillar.position = Vector3(side * cab.x * 0.47, chassis_y + dims.y * 0.44 + cab.y * 0.48, cab_z_offset + 0.04)
		visual_root.add_child(b_pillar)

		var c_pillar := _make_box(Vector3(0.08, cab.y * 1.02, 0.12), body_mat)
		c_pillar.position = Vector3(side * cab.x * 0.46, chassis_y + dims.y * 0.44 + cab.y * 0.48, cab_z_offset + cab.z * 0.42)
		c_pillar.rotation_degrees.x = -ws_tilt * 0.85
		visual_root.add_child(c_pillar)

		# Side glass
		var side_glass := _make_box(Vector3(0.03, cab.y * 0.78, cab.z * 0.65), glass_mat)
		side_glass.position = Vector3(side * cab.x * 0.47, chassis_y + dims.y * 0.44 + cab.y * 0.46, cab_z_offset)
		visual_root.add_child(side_glass)

	if v_id == "pickup":
		var bed_l := _make_box(Vector3(0.10, 0.46, 1.85), body_mat)
		bed_l.position = Vector3(-dims.x * 0.46, chassis_y + dims.y * 0.44 + 0.22, 1.25)
		visual_root.add_child(bed_l)
		var bed_r := _make_box(Vector3(0.10, 0.46, 1.85), body_mat)
		bed_r.position = Vector3(dims.x * 0.46, chassis_y + dims.y * 0.44 + 0.22, 1.25)
		visual_root.add_child(bed_r)
		var tailgate := _make_box(Vector3(dims.x * 0.94, 0.46, 0.09), body_mat)
		tailgate.position = Vector3(0, chassis_y + dims.y * 0.44 + 0.22, 2.18)
		visual_root.add_child(tailgate)

	if v_id == "sports":
		var wing := _make_box(Vector3(dims.x * 0.92, 0.05, 0.26), trim_mat)
		wing.position = Vector3(0, chassis_y + dims.y * 0.44 + 0.20, dims.z * 0.45)
		visual_root.add_child(wing)
		for sx in [-0.45, 0.45]:
			var strut := _make_box(Vector3(0.05, 0.20, 0.14), trim_mat)
			strut.position = Vector3(sx, chassis_y + dims.y * 0.44 + 0.10, dims.z * 0.45)
			visual_root.add_child(strut)

	# Wing Mirrors with reflective glass
	for side in [-1.0, 1.0]:
		var m_arm := _make_box(Vector3(0.12, 0.05, 0.06), trim_mat)
		m_arm.position = Vector3(side * (dims.x * 0.5 + 0.04), chassis_y + dims.y * 0.42, cab_z_offset - cab.z * 0.34)
		visual_root.add_child(m_arm)
		var m_cap := _make_box(Vector3(0.18, 0.11, 0.11), body_mat)
		m_cap.position = Vector3(side * (dims.x * 0.5 + 0.12), chassis_y + dims.y * 0.44, cab_z_offset - cab.z * 0.34)
		visual_root.add_child(m_cap)
		var m_glass := _make_box(Vector3(0.15, 0.09, 0.02), chrome_mat)
		m_glass.position = Vector3(side * (dims.x * 0.5 + 0.12), chassis_y + dims.y * 0.44, cab_z_offset - cab.z * 0.34 + 0.05)
		visual_root.add_child(m_glass)

	# Hinged Driver Door
	var door_pivot := Node3D.new()
	door_pivot.name = "DriverDoorPivot"
	door_pivot.position = Vector3(-dims.x * 0.5 - 0.01, chassis_y + 0.08, cab_z_offset - 0.40)
	visual_root.add_child(door_pivot)

	var door_panel := _make_box(Vector3(0.06, dims.y * 0.72, 0.94), body_mat)
	door_panel.position = Vector3(0, 0, 0.47)
	door_pivot.add_child(door_panel)

	var door_handle := _make_box(Vector3(0.04, 0.04, 0.14), chrome_mat)
	door_handle.position = Vector3(-0.04, 0.12, 0.75)
	door_pivot.add_child(door_handle)

	# Detailed Interior Cockpit
	var dash_z := cab_z_offset - cab.z * 0.34
	var dash := _make_box(Vector3(cab.x * 0.88, 0.28, 0.40), interior_mat)
	dash.position = Vector3(0, chassis_y + dims.y * 0.36, dash_z)
	visual_root.add_child(dash)

	var center_console := _make_box(Vector3(0.28, 0.34, 0.78), interior_mat)
	center_console.position = Vector3(0, chassis_y + 0.18, dash_z + 0.42)
	visual_root.add_child(center_console)

	var infotain := _make_box(Vector3(0.22, 0.14, 0.04), _make_emissive(Color(0.06, 0.08, 0.12), Color(0.86, 0.15, 0.19), 0.7))
	infotain.position = Vector3(0, chassis_y + dims.y * 0.52, dash_z + 0.18)
	visual_root.add_child(infotain)

	var cluster_screen := _make_box(Vector3(0.36, 0.12, 0.04), _make_emissive(Color(0.06, 0.10, 0.14), Color(0.25, 0.78, 0.98), 0.8))
	cluster_screen.position = Vector3(-0.36, chassis_y + dims.y * 0.50, dash_z + 0.16)
	visual_root.add_child(cluster_screen)

	# Bolstered Seats with Headrests
	for sx in [-0.36, 0.36]:
		var seat_base := _make_box(Vector3(0.46, 0.12, 0.48), interior_mat)
		seat_base.position = Vector3(sx, chassis_y + 0.10, cab_z_offset + 0.05)
		visual_root.add_child(seat_base)
		var seat_back := _make_box(Vector3(0.44, 0.54, 0.12), interior_mat)
		seat_back.position = Vector3(sx, chassis_y + 0.40, cab_z_offset + 0.26)
		seat_back.rotation_degrees.x = -10.0
		visual_root.add_child(seat_back)
		var headrest := _make_box(Vector3(0.22, 0.16, 0.10), interior_mat)
		headrest.position = Vector3(sx, chassis_y + 0.74, cab_z_offset + 0.30)
		visual_root.add_child(headrest)

	# Steering Wheel Pivot
	var sw_pivot := Node3D.new()
	sw_pivot.name = "SteeringWheelPivot"
	sw_pivot.position = Vector3(-0.36, chassis_y + dims.y * 0.50, dash_z + 0.24)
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
	cockpit_anchor.position = Vector3(-0.36, chassis_y + dims.y * 0.44 + cab.y * 0.54, cab_z_offset + 0.04)
	visual_root.add_child(cockpit_anchor)

	# Lights
	var hl_mat := _make_emissive(Color(0.92, 0.94, 0.98), Color(1.0, 0.98, 0.88), 0.0)
	var bl_mat := _make_emissive(Color(0.55, 0.05, 0.05), Color(1.0, 0.08, 0.08), 0.2)
	var rl_mat := _make_emissive(Color(0.88, 0.88, 0.90), Color(1.0, 1.0, 1.0), 0.0)
	var il_mat := _make_emissive(Color(0.80, 0.45, 0.05), Color(1.0, 0.62, 0.0), 0.0)
	var ir_mat := _make_emissive(Color(0.80, 0.45, 0.05), Color(1.0, 0.62, 0.0), 0.0)

	var hl_spots: Array[SpotLight3D] = []
	for side in [-1.0, 1.0]:
		var hl := _make_box(Vector3(0.28, 0.11, 0.06), hl_mat)
		hl.position = Vector3(side * dims.x * 0.34, chassis_y + 0.02, -dims.z * 0.5 - 0.01)
		visual_root.add_child(hl)

		var spot := SpotLight3D.new()
		spot.position = Vector3(side * dims.x * 0.34, chassis_y + 0.04, -dims.z * 0.5 - 0.08)
		spot.light_color = Color(1.0, 0.96, 0.86)
		spot.light_energy = 0.0
		spot.spot_range = 42.0
		spot.spot_angle = 34.0
		spot.shadow_enabled = false
		visual_root.add_child(spot)
		hl_spots.append(spot)

		var bl := _make_box(Vector3(0.28, 0.11, 0.05), bl_mat)
		bl.position = Vector3(side * dims.x * 0.34, chassis_y + 0.08, dims.z * 0.5 + 0.01)
		visual_root.add_child(bl)

		var rl := _make_box(Vector3(0.14, 0.09, 0.05), rl_mat)
		rl.position = Vector3(side * dims.x * 0.18, chassis_y + 0.08, dims.z * 0.5 + 0.01)
		visual_root.add_child(rl)

		var ind_mat := il_mat if side < 0 else ir_mat
		var ind_f := _make_box(Vector3(0.10, 0.08, 0.05), ind_mat)
		ind_f.position = Vector3(side * dims.x * 0.44, chassis_y + 0.02, -dims.z * 0.5 - 0.01)
		visual_root.add_child(ind_f)

		var ind_r := _make_box(Vector3(0.10, 0.08, 0.05), ind_mat)
		ind_r.position = Vector3(side * dims.x * 0.44, chassis_y - 0.04, dims.z * 0.5 + 0.01)
		visual_root.add_child(ind_r)

	# 4 VehicleWheel3D nodes with multi-spoke alloy rims & brake calipers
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
	tire_mat.albedo_color = Color(0.07, 0.07, 0.08)
	tire_mat.roughness = 0.88

	var caliper_mat := _make_car_paint(Color(0.85, 0.12, 0.15))

	for wc in wheel_configs:
		var w := VehicleWheel3D.new()
		w.name = wc[0]
		w.position = wc[1]
		w.use_as_steering = wc[2]
		w.use_as_traction = wc[3]
		w.wheel_radius = wheel_r
		w.wheel_rest_length = 0.14
		w.wheel_friction_slip = float(spec.get("friction_slip", 3.4))
		w.suspension_travel = 0.22
		w.suspension_stiffness = float(spec.get("suspension_stiffness", 48.0))
		w.damping_compression = 0.88
		w.damping_relaxation = 0.92

		var tire := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = wheel_r
		cyl.bottom_radius = wheel_r
		cyl.height = 0.25
		tire.mesh = cyl
		tire.material_override = tire_mat
		tire.rotation_degrees.z = 90.0
		w.add_child(tire)

		# Alloy rim + 5 spokes
		var rim_inner := MeshInstance3D.new()
		var rim_cyl := CylinderMesh.new()
		rim_cyl.top_radius = wheel_r * 0.64
		rim_cyl.bottom_radius = wheel_r * 0.64
		rim_cyl.height = 0.22
		rim_inner.mesh = rim_cyl
		rim_inner.material_override = trim_mat
		rim_inner.rotation_degrees.z = 90.0
		w.add_child(rim_inner)

		var side_sign := -1.0 if wc[1].x < 0 else 1.0
		for sp_idx in range(5):
			var spoke := _make_box(Vector3(0.03, wheel_r * 1.15, 0.05), chrome_mat)
			spoke.position = Vector3(side_sign * 0.125, 0, 0)
			spoke.rotation.x = sp_idx * (PI / 5.0)
			w.add_child(spoke)

		var caliper := _make_box(Vector3(0.06, wheel_r * 0.42, wheel_r * 0.28), caliper_mat)
		caliper.position = Vector3(side_sign * 0.08, 0, wheel_r * 0.22)
		w.add_child(caliper)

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

static func build_traffic_car(paint_color: Color, is_suv: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.90, 1.45, 4.35)
	col.shape = bs
	col.position = Vector3(0, 0.72, 0)
	body.add_child(col)

	var paint_mat := _make_car_paint(paint_color)
	var trim_mat := _make_trim_mat()
	var glass_mat := _make_glass_mat()
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	var hl_mat := _make_emissive(Color(0.95, 0.95, 0.9), Color(1.0, 0.96, 0.85), 1.4)
	var tl_mat := _make_emissive(Color(0.75, 0.08, 0.08), Color(1.0, 0.1, 0.1), 1.1)

	var h_body := 0.78 if is_suv else 0.66
	var lower := _make_box(Vector3(1.86, h_body, 4.30), paint_mat)
	lower.position = Vector3(0, 0.34 + h_body * 0.5, 0)
	body.add_child(lower)

	var cab := _make_box(Vector3(1.64, 0.62 if is_suv else 0.52, 2.35 if is_suv else 1.95), paint_mat)
	cab.position = Vector3(0, 0.34 + h_body + 0.26, 0.1)
	body.add_child(cab)

	var glass := _make_box(Vector3(1.66, 0.44, 1.85), glass_mat)
	glass.position = cab.position
	body.add_child(glass)

	for sx in [-0.88, 0.88]:
		for sz in [-1.42, 1.42]:
			var wh := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.34
			wc.bottom_radius = 0.34
			wc.height = 0.22
			wh.mesh = wc
			wh.material_override = tire_mat
			wh.rotation_degrees.z = 90.0
			wh.position = Vector3(sx, 0.34, sz)
			body.add_child(wh)

	for sx in [-0.62, 0.62]:
		var hl := _make_box(Vector3(0.26, 0.11, 0.05), hl_mat)
		hl.position = Vector3(sx, 0.68, -2.16)
		body.add_child(hl)
		var tl := _make_box(Vector3(0.26, 0.11, 0.05), tl_mat)
		tl.position = Vector3(sx, 0.70, 2.16)
		body.add_child(tl)

	var bumper_f := _make_box(Vector3(1.88, 0.18, 0.12), trim_mat)
	bumper_f.position = Vector3(0, 0.40, -2.15)
	body.add_child(bumper_f)
	return body

static func _make_car_paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.62
	m.roughness = 0.24
	m.clearcoat_enabled = true
	m.clearcoat = 0.85
	m.clearcoat_roughness = 0.12
	return m

static func _make_trim_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.11, 0.13)
	m.roughness = 0.68
	return m

static func _make_glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.16, 0.22, 0.50)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.3
	return m

static func _make_chrome_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.84, 0.87, 0.90)
	m.metallic = 0.92
	m.roughness = 0.16
	return m

static func _make_interior_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.13, 0.15)
	m.roughness = 0.82
	return m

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

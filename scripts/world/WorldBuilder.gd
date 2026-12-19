class_name WorldBuilder
extends RefCounted
## Builds a realistic 3D open-world city with pavements, zebra crossings, cycling traffic lights, shops, and houses.

static func build_world(parent: Node3D) -> Dictionary:
	var streetlights: Array[MeshInstance3D] = []
	var road_mats: Array[StandardMaterial3D] = []
	var traffic_lights: Array[Dictionary] = []

	# Ground / Grass terrain with static collision
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	parent.add_child(ground_body)

	var ground_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(340.0, 1.0, 340.0)
	ground_col.shape = g_box
	ground_col.position = Vector3(0, -0.5, 0)
	ground_body.add_child(ground_col)

	var grass_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/grass.png"):
		grass_mat.albedo_texture = load("res://assets/textures/grass.png")
		grass_mat.uv1_scale = Vector3(50, 50, 1)
	else:
		grass_mat.albedo_color = Color(0.18, 0.36, 0.17)
	grass_mat.roughness = 0.94

	var ground_mesh := MeshInstance3D.new()
	var p_mesh := PlaneMesh.new()
	p_mesh.size = Vector2(340.0, 340.0)
	ground_mesh.mesh = p_mesh
	ground_mesh.material_override = grass_mat
	ground_body.add_child(ground_mesh)

	# Road Asphalt Materials
	var road_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/road_asphalt.png"):
		road_mat.albedo_texture = load("res://assets/textures/road_asphalt.png")
		road_mat.uv1_scale = Vector3(1, 18, 1)
	else:
		road_mat.albedo_color = Color(0.15, 0.15, 0.17)
	road_mat.roughness = 0.78
	road_mats.append(road_mat)

	var road_h_mat := road_mat.duplicate()
	road_h_mat.uv1_scale = Vector3(1, 18, 1)
	road_mats.append(road_h_mat)

	var road_coords := [-85.0, -42.0, 0.0, 42.0, 85.0]
	var road_len := 186.0
	var road_w := 12.0

	# North-South & East-West Roads
	for rx in road_coords:
		_add_road_strip(parent, Vector3(rx, 0.02, 0.0), Vector2(road_w, road_len), 0.0, road_mat)
	for rz in road_coords:
		_add_road_strip(parent, Vector3(0.0, 0.025, rz), Vector2(road_w, road_len), 90.0, road_h_mat)

	# Zebra Crosswalks at main city junctions
	var cw_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/road_crosswalk.png"):
		cw_mat.albedo_texture = load("res://assets/textures/road_crosswalk.png")
	else:
		cw_mat.albedo_color = Color(0.85, 0.85, 0.85)
	cw_mat.roughness = 0.72
	for jx in [-42.0, 0.0, 42.0]:
		for jz in [-42.0, 0.0, 42.0]:
			if jx == 0.0 and jz == 0.0:
				continue
			_add_road_strip(parent, Vector3(jx, 0.032, jz - 7.8), Vector2(11.4, 2.8), 0.0, cw_mat)
			_add_road_strip(parent, Vector3(jx, 0.032, jz + 7.8), Vector2(11.4, 2.8), 0.0, cw_mat)
			_add_road_strip(parent, Vector3(jx - 7.8, 0.032, jz), Vector2(11.4, 2.8), 90.0, cw_mat)
			_add_road_strip(parent, Vector3(jx + 7.8, 0.032, jz), Vector2(11.4, 2.8), 90.0, cw_mat)

	# Central Roundabout at (0, 0) with stone curb & landscaped island
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color(0.55, 0.56, 0.58)
	curb_mat.roughness = 0.85
	var island_mat := StandardMaterial3D.new()
	island_mat.albedo_color = Color(0.20, 0.42, 0.19)

	var roundabout_body := StaticBody3D.new()
	roundabout_body.position = Vector3(0, 0.22, 0)
	parent.add_child(roundabout_body)
	var r_col := CollisionShape3D.new()
	var r_cyl := CylinderShape3D.new()
	r_cyl.radius = 5.6
	r_cyl.height = 0.45
	r_col.shape = r_cyl
	roundabout_body.add_child(r_col)

	var r_curb := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 5.6
	rcm.bottom_radius = 5.85
	rcm.height = 0.36
	r_curb.mesh = rcm
	r_curb.material_override = curb_mat
	roundabout_body.add_child(r_curb)

	var r_grass := MeshInstance3D.new()
	var rgm := CylinderMesh.new()
	rgm.top_radius = 5.1
	rgm.bottom_radius = 5.1
	rgm.height = 0.40
	r_grass.mesh = rgm
	r_grass.material_override = island_mat
	roundabout_body.add_child(r_grass)
	_add_tree(parent, Vector3(0, 0.3, 0))

	# Raised Sidewalk Pavements for City Blocks
	var sidewalk_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/sidewalk_paving.png"):
		sidewalk_mat.albedo_texture = load("res://assets/textures/sidewalk_paving.png")
		sidewalk_mat.uv1_scale = Vector3(8, 8, 1)
	else:
		sidewalk_mat.albedo_color = Color(0.54, 0.54, 0.52)
	sidewalk_mat.roughness = 0.85

	# Parking Lots (City Plaza at (26, -26) & Residential Bay at (-54, 26))
	var lot_mat := StandardMaterial3D.new()
	lot_mat.albedo_color = Color(0.16, 0.17, 0.20)
	lot_mat.roughness = 0.80
	_add_road_strip(parent, Vector3(26.0, 0.03, -26.0), Vector2(18.0, 18.0), 0.0, lot_mat)
	_add_road_strip(parent, Vector3(-54.0, 0.03, 26.0), Vector2(18.0, 18.0), 0.0, lot_mat)

	# Detailed Petrol Station at (-26, -26)
	_build_gas_station(parent, Vector3(-26.0, 0.0, -26.0))

	# City Buildings with Shopfronts & Residential Houses
	var bldg_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/building_facade.png"):
		bldg_mat.albedo_texture = load("res://assets/textures/building_facade.png")
		bldg_mat.uv1_scale = Vector3(2, 3, 1)
	else:
		bldg_mat.albedo_color = Color(0.32, 0.34, 0.38)

	var house_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/house_wall.png"):
		house_mat.albedo_texture = load("res://assets/textures/house_wall.png")
		house_mat.uv1_scale = Vector3(2, 1, 1)
	else:
		house_mat.albedo_color = Color(0.70, 0.64, 0.56)

	var block_centers := [-63.5, -21.0, 21.0, 63.5]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	for bx in block_centers:
		for bz in block_centers:
			var is_city := absf(bx) < 40.0 and absf(bz) < 40.0
			# Sidewalk plinth under each block
			if is_city:
				_add_pavement_slab(parent, Vector3(bx, 0.06, bz), Vector3(28.0, 0.12, 28.0), sidewalk_mat)

			if (absf(bx - 21.0) < 2.0 and absf(bz + 21.0) < 2.0) or (absf(bx + 21.0) < 2.0 and absf(bz + 21.0) < 2.0) or (absf(bx + 63.5) < 2.0 and absf(bz - 21.0) < 2.0):
				continue

			if is_city:
				var h := rng.randf_range(14.0, 32.0)
				_add_commercial_building(parent, Vector3(bx, 0.12, bz), Vector3(17.0, h, 17.0), bldg_mat, curb_mat)
				_add_bench(parent, Vector3(bx + 11.5, 0.12, bz + 8.0))
			else:
				_add_residential_house(parent, Vector3(bx - 3.5, 0.0, bz - 3.5), house_mat)
				_add_tree(parent, Vector3(bx + 7.5, 0.0, bz + 6.0))
				_add_tree(parent, Vector3(bx - 7.5, 0.0, bz + 7.0))

	# Streetlights along main avenues
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.95, 0.8)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.88, 0.65)
	bulb_mat.emission_energy_multiplier = 0.0

	for pos_x in [-42.0, 0.0, 42.0]:
		for pos_z in [-64.0, -21.0, 21.0, 64.0]:
			var bulb := _add_streetlight(parent, Vector3(pos_x + 6.8, 0.0, pos_z), bulb_mat)
			streetlights.append(bulb)

	# Cycling 3-Aspect Traffic Lights at major junctions
	for j_pos in [Vector3(7.2, 0.0, -49.2), Vector3(-7.2, 0.0, 49.2), Vector3(49.2, 0.0, 7.2), Vector3(-49.2, 0.0, -7.2)]:
		traffic_lights.append(_add_traffic_light(parent, j_pos))

	# Traffic Signs (Stop & Speed Limit)
	_add_traffic_sign(parent, Vector3(6.8, 0.0, 12.0), Color(0.85, 0.12, 0.15))
	_add_traffic_sign(parent, Vector3(-6.8, 0.0, -12.0), Color(0.92, 0.72, 0.12))
	_add_traffic_sign(parent, Vector3(48.8, 0.0, -10.0), Color(0.85, 0.12, 0.15))

	return {
		"streetlights": streetlights,
		"bulb_mat": bulb_mat,
		"road_mats": road_mats,
		"traffic_lights": traffic_lights
	}

static func _add_road_strip(parent: Node3D, pos: Vector3, size: Vector2, rot_y_deg: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = rot_y_deg
	parent.add_child(mi)

static func _add_pavement_slab(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

static func _add_commercial_building(parent: Node3D, base_pos: Vector3, size: Vector3, mat: Material, trim_mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = base_pos + Vector3(0, size.y * 0.5, 0)
	parent.add_child(body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

	# Ground-floor shop awning & rooftop parapet/HVAC
	var awning_mat := StandardMaterial3D.new()
	awning_mat.albedo_color = Color(0.76, 0.14, 0.18)
	var awning := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(size.x * 0.65, 0.25, 1.4)
	awning.mesh = am
	awning.material_override = awning_mat
	awning.position = Vector3(0, -size.y * 0.5 + 3.2, size.z * 0.5 + 0.7)
	body.add_child(awning)

	var hvac := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(3.2, 1.4, 2.6)
	hvac.mesh = hm
	hvac.material_override = trim_mat
	hvac.position = Vector3(2.0, size.y * 0.5 + 0.7, -1.5)
	body.add_child(hvac)

static func _add_residential_house(parent: Node3D, pos: Vector3, wall_mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 2.6, 0)
	parent.add_child(body)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(9.0, 5.2, 8.0)
	col.shape = cs
	body.add_child(col)

	var walls := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(9.0, 5.2, 8.0)
	walls.mesh = wm
	walls.material_override = wall_mat
	body.add_child(walls)

	# Pitched Roof
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.45, 0.18, 0.14)
	roof_mat.roughness = 0.8
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(9.8, 2.4, 8.6)
	roof.mesh = pm
	roof.material_override = roof_mat
	roof.position = Vector3(0, 3.8, 0)
	body.add_child(roof)

static func _build_gas_station(parent: Node3D, pos: Vector3) -> void:
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.86, 0.15, 0.19)
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.88, 0.90, 0.92)
	var pump_mat := StandardMaterial3D.new()
	pump_mat.albedo_color = Color(0.18, 0.20, 0.24)

	var canopy := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(13.0, 0.7, 9.0)
	canopy.mesh = bm
	canopy.material_override = canopy_mat
	canopy.position = pos + Vector3(0, 4.4, 0)
	parent.add_child(canopy)

	for sx in [-4.5, 4.5]:
		var pil := StaticBody3D.new()
		pil.position = pos + Vector3(sx, 2.1, 0)
		parent.add_child(pil)
		var col := CollisionShape3D.new()
		var cs := BoxShape3D.new()
		cs.size = Vector3(0.6, 4.2, 0.6)
		col.shape = cs
		pil.add_child(col)
		var mi := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.6, 4.2, 0.6)
		mi.mesh = pm
		mi.material_override = pillar_mat
		pil.add_child(mi)

	# Fuel Pump Islands
	for px in [-2.0, 2.0]:
		var pump := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.8, 1.5, 0.6)
		pump.mesh = pbm
		pump.material_override = pump_mat
		pump.position = pos + Vector3(px, 0.75, 0)
		parent.add_child(pump)

static func _add_tree(parent: Node3D, pos: Vector3) -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.32, 0.20, 0.11)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.14, 0.40, 0.15)
	leaf_mat.roughness = 0.9

	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.20
	tc.bottom_radius = 0.32
	tc.height = 2.6
	trunk.mesh = tc
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0, 1.3, 0)
	parent.add_child(trunk)

	for offset in [Vector3(0, 3.4, 0), Vector3(0.6, 3.0, 0.4), Vector3(-0.6, 3.1, -0.4)]:
		var leaves := MeshInstance3D.new()
		var sc := SphereMesh.new()
		sc.radius = 1.35
		leaves.mesh = sc
		leaves.material_override = leaf_mat
		leaves.position = pos + offset
		parent.add_child(leaves)

static func _add_bench(parent: Node3D, pos: Vector3) -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.45, 0.28, 0.14)
	var bench := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.5, 0.6)
	bench.mesh = bm
	bench.material_override = wood_mat
	bench.position = pos + Vector3(0, 0.25, 0)
	parent.add_child(bench)

static func _add_streetlight(parent: Node3D, pos: Vector3, bulb_mat: StandardMaterial3D) -> MeshInstance3D:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.26, 0.30)

	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.08
	pc.bottom_radius = 0.13
	pc.height = 5.8
	pole.mesh = pc
	pole.material_override = pole_mat
	pole.position = pos + Vector3(0, 2.9, 0)
	parent.add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.2, 0.08, 0.10)
	arm.mesh = am
	arm.material_override = pole_mat
	arm.position = pos + Vector3(-0.55, 5.75, 0)
	parent.add_child(arm)

	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.14, 0.26)
	bulb.mesh = bm
	bulb.material_override = bulb_mat
	bulb.position = pos + Vector3(-1.05, 5.68, 0)
	parent.add_child(bulb)
	return bulb

static func _add_traffic_light(parent: Node3D, pos: Vector3) -> Dictionary:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.18, 0.20, 0.22)

	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.08
	pc.bottom_radius = 0.11
	pc.height = 4.6
	pole.mesh = pc
	pole.material_override = pole_mat
	pole.position = pos + Vector3(0, 2.3, 0)
	parent.add_child(pole)

	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.38, 1.05, 0.34)
	housing.mesh = hm
	housing.material_override = pole_mat
	housing.position = pos + Vector3(0, 4.3, 0)
	parent.add_child(housing)

	var red_mat := _make_lamp_mat(Color(0.95, 0.1, 0.1), 0.0)
	var amb_mat := _make_lamp_mat(Color(0.95, 0.65, 0.05), 0.0)
	var grn_mat := _make_lamp_mat(Color(0.1, 0.9, 0.25), 2.5)

	var mats := [red_mat, amb_mat, grn_mat]
	var y_offs := [4.62, 4.30, 3.98]
	for i in range(3):
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		lamp.mesh = sm
		lamp.material_override = mats[i]
		lamp.position = pos + Vector3(0, y_offs[i], 0.16)
		parent.add_child(lamp)

	return {"pos": pos, "red": red_mat, "amber": amb_mat, "green": grn_mat}

static func _make_lamp_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m

static func _add_traffic_sign(parent: Node3D, pos: Vector3, sign_color: Color) -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.65, 0.68, 0.72)
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_color = sign_color

	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.05
	pc.bottom_radius = 0.05
	pc.height = 2.6
	pole.mesh = pc
	pole.material_override = pole_mat
	pole.position = pos + Vector3(0, 1.3, 0)
	parent.add_child(pole)

	var board := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.38
	bm.bottom_radius = 0.38
	bm.height = 0.06
	board.mesh = bm
	board.material_override = sign_mat
	board.position = pos + Vector3(0, 2.45, 0)
	board.rotation_degrees.x = 90.0
	parent.add_child(board)

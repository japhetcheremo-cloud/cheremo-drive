class_name WorldBuilder
extends RefCounted
## Constructs a connected, driveable 3D open-world city with highways, roundabout, buildings, signs, and trees.

static func build_world(parent: Node3D) -> Dictionary:
	var streetlights: Array[MeshInstance3D] = []
	var road_mats: Array[StandardMaterial3D] = []

	# Ground / Grass terrain with static collision
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	parent.add_child(ground_body)

	var ground_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(320.0, 1.0, 320.0)
	ground_col.shape = g_box
	ground_col.position = Vector3(0, -0.5, 0)
	ground_body.add_child(ground_col)

	var grass_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/grass.png"):
		grass_mat.albedo_texture = load("res://assets/textures/grass.png")
		grass_mat.uv1_scale = Vector3(45, 45, 1)
	else:
		grass_mat.albedo_color = Color(0.18, 0.36, 0.17)
	grass_mat.roughness = 0.92

	var ground_mesh := MeshInstance3D.new()
	var p_mesh := PlaneMesh.new()
	p_mesh.size = Vector2(320.0, 320.0)
	ground_mesh.mesh = p_mesh
	ground_mesh.material_override = grass_mat
	ground_body.add_child(ground_mesh)

	# Road Material
	var road_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/road_asphalt.png"):
		road_mat.albedo_texture = load("res://assets/textures/road_asphalt.png")
		road_mat.uv1_scale = Vector3(1, 18, 1)
	else:
		road_mat.albedo_color = Color(0.16, 0.16, 0.18)
	road_mat.roughness = 0.78
	road_mats.append(road_mat)

	var road_h_mat := road_mat.duplicate()
	road_h_mat.uv1_scale = Vector3(1, 18, 1)
	road_mats.append(road_h_mat)

	var road_coords := [-85.0, -42.0, 0.0, 42.0, 85.0]
	var road_len := 184.0
	var road_w := 11.0

	# North-South Roads
	for rx in road_coords:
		_add_road_strip(parent, Vector3(rx, 0.02, 0.0), Vector3(road_w, 0.02, road_len), 0.0, road_mat)

	# East-West Roads
	for rz in road_coords:
		_add_road_strip(parent, Vector3(0.0, 0.025, rz), Vector3(road_w, 0.02, road_len), 90.0, road_h_mat)

	# Central Roundabout at (0, 0)
	var island_mat := StandardMaterial3D.new()
	island_mat.albedo_color = Color(0.22, 0.42, 0.22)
	var roundabout_body := StaticBody3D.new()
	roundabout_body.position = Vector3(0, 0.25, 0)
	parent.add_child(roundabout_body)
	var r_col := CollisionShape3D.new()
	var r_cyl := CylinderShape3D.new()
	r_cyl.radius = 5.5
	r_cyl.height = 0.5
	r_col.shape = r_cyl
	roundabout_body.add_child(r_col)
	var r_mesh := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 5.5
	rc.bottom_radius = 5.8
	rc.height = 0.5
	r_mesh.mesh = rc
	r_mesh.material_override = island_mat
	roundabout_body.add_child(r_mesh)

	# Parking Lots (City Plaza at (26, -26) & Residential Bay at (-54, 26))
	var lot_mat := StandardMaterial3D.new()
	lot_mat.albedo_color = Color(0.18, 0.19, 0.22)
	lot_mat.roughness = 0.8
	_add_flat_pad(parent, Vector3(26.0, 0.03, -26.0), Vector2(18.0, 18.0), lot_mat)
	_add_flat_pad(parent, Vector3(-54.0, 0.03, 26.0), Vector2(18.0, 18.0), lot_mat)

	# Gas Station at (-26, -26)
	_build_gas_station(parent, Vector3(-26.0, 0.0, -26.0))

	# Buildings & Residential Neighbourhood
	var bldg_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/building_facade.png"):
		bldg_mat.albedo_texture = load("res://assets/textures/building_facade.png")
		bldg_mat.uv1_scale = Vector3(2, 3, 1)
	else:
		bldg_mat.albedo_color = Color(0.28, 0.30, 0.35)

	var house_mat := StandardMaterial3D.new()
	house_mat.albedo_color = Color(0.62, 0.56, 0.48)

	var block_centers := [-63.5, -21.0, 21.0, 63.5]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	for bx in block_centers:
		for bz in block_centers:
			# Skip blocks reserved for parking / gas station
			if (absf(bx - 21.0) < 2.0 and absf(bz + 21.0) < 2.0) or (absf(bx + 21.0) < 2.0 and absf(bz + 21.0) < 2.0) or (absf(bx + 63.5) < 2.0 and absf(bz - 21.0) < 2.0):
				continue
			var is_city := absf(bx) < 40.0 and absf(bz) < 40.0
			if is_city:
				var h := rng.randf_range(12.0, 28.0)
				_add_building(parent, Vector3(bx, h * 0.5, bz), Vector3(16.0, h, 16.0), bldg_mat)
			else:
				# Residential houses + trees
				_add_building(parent, Vector3(bx - 4.0, 3.0, bz - 4.0), Vector3(8.0, 6.0, 8.0), house_mat)
				_add_tree(parent, Vector3(bx + 6.0, 0.0, bz + 5.0))
				_add_tree(parent, Vector3(bx - 6.0, 0.0, bz + 6.0))

	# Streetlights along main avenues
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.95, 0.8)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.88, 0.65)
	bulb_mat.emission_energy_multiplier = 0.0

	for pos_x in [-42.0, 0.0, 42.0]:
		for pos_z in [-64.0, -21.0, 21.0, 64.0]:
			var bulb := _add_streetlight(parent, Vector3(pos_x + 6.5, 0.0, pos_z), bulb_mat)
			streetlights.append(bulb)

	# Traffic Signs (Stop & Speed Limit)
	_add_traffic_sign(parent, Vector3(6.5, 0.0, 12.0), Color(0.85, 0.12, 0.15))
	_add_traffic_sign(parent, Vector3(-6.5, 0.0, -12.0), Color(0.92, 0.72, 0.12))
	_add_traffic_sign(parent, Vector3(48.5, 0.0, -10.0), Color(0.85, 0.12, 0.15))

	return {
		"streetlights": streetlights,
		"bulb_mat": bulb_mat,
		"road_mats": road_mats
	}

static func _add_road_strip(parent: Node3D, pos: Vector3, size: Vector3, rot_y_deg: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x, size.z)
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = rot_y_deg
	parent.add_child(mi)

static func _add_flat_pad(parent: Node3D, pos: Vector3, size: Vector2, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

static func _add_building(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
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

static func _build_gas_station(parent: Node3D, pos: Vector3) -> void:
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.86, 0.15, 0.19)
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(0.88, 0.90, 0.92)

	var canopy := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(12.0, 0.6, 8.0)
	canopy.mesh = bm
	canopy.material_override = canopy_mat
	canopy.position = pos + Vector3(0, 4.2, 0)
	parent.add_child(canopy)

	for sx in [-4.5, 4.5]:
		var pil := StaticBody3D.new()
		pil.position = pos + Vector3(sx, 2.0, 0)
		parent.add_child(pil)
		var col := CollisionShape3D.new()
		var cs := BoxShape3D.new()
		cs.size = Vector3(0.6, 4.0, 0.6)
		col.shape = cs
		pil.add_child(col)
		var mi := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.6, 4.0, 0.6)
		mi.mesh = pm
		mi.material_override = pillar_mat
		pil.add_child(mi)

static func _add_tree(parent: Node3D, pos: Vector3) -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.35, 0.22, 0.12)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.14, 0.42, 0.16)

	var trunk := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.22
	tc.bottom_radius = 0.30
	tc.height = 2.4
	trunk.mesh = tc
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0, 1.2, 0)
	parent.add_child(trunk)

	var leaves := MeshInstance3D.new()
	var sc := SphereMesh.new()
	sc.radius = 1.65
	leaves.mesh = sc
	leaves.material_override = leaf_mat
	leaves.position = pos + Vector3(0, 3.3, 0)
	parent.add_child(leaves)

static func _add_streetlight(parent: Node3D, pos: Vector3, bulb_mat: StandardMaterial3D) -> MeshInstance3D:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.25, 0.27, 0.30)

	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.08
	pc.bottom_radius = 0.12
	pc.height = 5.5
	pole.mesh = pc
	pole.material_override = pole_mat
	pole.position = pos + Vector3(0, 2.75, 0)
	parent.add_child(pole)

	var bulb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.55, 0.16, 0.28)
	bulb.mesh = bm
	bulb.material_override = bulb_mat
	bulb.position = pos + Vector3(-0.4, 5.5, 0)
	parent.add_child(bulb)
	return bulb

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

class_name TrafficManager
extends Node3D
## Spawns and updates moving AI traffic vehicles along connected road loops.

var traffic_cars: Array[Dictionary] = []
var player_vehicle: Node3D

const LOOPS := [
	[Vector3(44.5, 0.0, -44.5), Vector3(44.5, 0.0, 44.5), Vector3(-44.5, 0.0, 44.5), Vector3(-44.5, 0.0, -44.5)],
	[Vector3(-87.5, 0.0, -87.5), Vector3(87.5, 0.0, -87.5), Vector3(87.5, 0.0, 87.5), Vector3(-87.5, 0.0, 87.5)],
	[Vector3(39.5, 0.0, 39.5), Vector3(39.5, 0.0, -39.5), Vector3(-39.5, 0.0, -39.5), Vector3(-39.5, 0.0, 39.5)]
]

func spawn_traffic(count: int, p_vehicle: Node3D) -> void:
	player_vehicle = p_vehicle
	var colors := [Color(0.85, 0.85, 0.88), Color(0.18, 0.32, 0.58), Color(0.55, 0.16, 0.18), Color(0.22, 0.24, 0.28), Color(0.18, 0.45, 0.32)]
	for i in range(count):
		var loop: Array = LOOPS[i % LOOPS.size()]
		var wp_idx := i % loop.size()
		var car := _create_traffic_body(colors[i % colors.size()])
		car.position = loop[wp_idx] + Vector3(0, 0.55, 0)
		add_child(car)
		traffic_cars.append({
			"node": car,
			"loop": loop,
			"wp": (wp_idx + 1) % loop.size(),
			"speed": randf_range(9.5, 14.5)
		})

func _create_traffic_body(col_paint: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.85, 1.3, 4.2)
	col.shape = bs
	body.add_child(col)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col_paint
	mat.roughness = 0.35

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.85, 0.72, 4.2)
	mesh.mesh = bm
	mesh.material_override = mat
	body.add_child(mesh)

	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.62, 0.58, 2.0)
	cab.mesh = cm
	cab.material_override = mat
	cab.position = Vector3(0, 0.62, 0.1)
	body.add_child(cab)

	return body

func _physics_process(delta: float) -> void:
	for tc in traffic_cars:
		var node: StaticBody3D = tc["node"]
		var loop: Array = tc["loop"]
		var target: Vector3 = loop[tc["wp"]] + Vector3(0, 0.55, 0)
		var to_target := target - node.position
		var dist := to_target.length()
		if dist < 2.2:
			tc["wp"] = (int(tc["wp"]) + 1) % loop.size()
			continue

		# Yield if player vehicle is directly ahead
		var blocked := false
		if player_vehicle:
			var p_dist := node.global_position.distance_to(player_vehicle.global_position)
			if p_dist < 7.5:
				blocked = true

		if not blocked:
			var dir := to_target.normalized()
			node.position += dir * float(tc["speed"]) * delta
			node.look_at(node.position + dir, Vector3.UP)

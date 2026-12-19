class_name TrafficManager
extends Node3D
## Spawns realistic AI traffic cars that follow lanes, obey cycling traffic lights, and avoid collisions.

var traffic_cars: Array[Dictionary] = []
var traffic_lights: Array[Dictionary] = []
var player_vehicle: Node3D

var _light_timer: float = 0.0
var _light_phase: int = 0 # 0=NS Green, 1=NS Amber, 2=NS Red

const LOOPS := [
	[Vector3(45.0, 0.0, -45.0), Vector3(45.0, 0.0, 45.0), Vector3(-45.0, 0.0, 45.0), Vector3(-45.0, 0.0, -45.0)],
	[Vector3(-88.0, 0.0, -88.0), Vector3(88.0, 0.0, -88.0), Vector3(88.0, 0.0, 88.0), Vector3(-88.0, 0.0, 88.0)],
	[Vector3(39.0, 0.0, 39.0), Vector3(39.0, 0.0, -39.0), Vector3(-39.0, 0.0, -39.0), Vector3(-39.0, 0.0, 39.0)]
]

func spawn_traffic(count: int, p_vehicle: Node3D, lights: Array = []) -> void:
	player_vehicle = p_vehicle
	for l in lights:
		traffic_lights.append(l)

	var colors := [
		Color(0.86, 0.88, 0.90),
		Color(0.14, 0.28, 0.54),
		Color(0.68, 0.14, 0.16),
		Color(0.18, 0.20, 0.24),
		Color(0.16, 0.42, 0.28),
		Color(0.75, 0.52, 0.14)
	]
	for i in range(count):
		var loop: Array = LOOPS[i % LOOPS.size()]
		var wp_idx := i % loop.size()
		var car := VehicleBuilder.build_traffic_car(colors[i % colors.size()], (i % 3 == 0))
		car.position = loop[wp_idx]
		add_child(car)
		traffic_cars.append({
			"node": car,
			"loop": loop,
			"wp": (wp_idx + 1) % loop.size(),
			"max_speed": randf_range(9.5, 14.0),
			"cur_speed": 0.0
		})

func _physics_process(delta: float) -> void:
	_update_traffic_lights(delta)

	for i in range(traffic_cars.size()):
		var tc: Dictionary = traffic_cars[i]
		var node: StaticBody3D = tc["node"]
		var loop: Array = tc["loop"]
		var target: Vector3 = loop[tc["wp"]]
		var to_target := target - node.position
		var dist := to_target.length()
		if dist < 2.6:
			tc["wp"] = (int(tc["wp"]) + 1) % loop.size()
			continue

		var blocked := false
		if player_vehicle and node.global_position.distance_to(player_vehicle.global_position) < 8.5:
			blocked = true

		# Check other AI vehicles ahead
		if not blocked:
			var fwd := -node.global_transform.basis.z
			for j in range(traffic_cars.size()):
				if i == j:
					continue
				var other: StaticBody3D = traffic_cars[j]["node"]
				var diff := other.global_position - node.global_position
				if diff.length() < 8.0 and diff.normalized().dot(fwd) > 0.65:
					blocked = true
					break

		# Obey Red/Amber traffic lights
		if not blocked and _light_phase != 0:
			for tl in traffic_lights:
				var tl_pos: Vector3 = tl["pos"]
				if node.global_position.distance_to(tl_pos) < 11.0:
					blocked = true
					break

		var target_spd := 0.0 if blocked else float(tc["max_speed"])
		tc["cur_speed"] = move_toward(float(tc["cur_speed"]), target_spd, delta * 9.0)

		if float(tc["cur_speed"]) > 0.1:
			var dir := to_target.normalized()
			node.position += dir * float(tc["cur_speed"]) * delta
			var desired_basis := Transform3D().looking_at(dir, Vector3.UP).basis
			node.basis = node.basis.slerp(desired_basis, clampf(delta * 6.0, 0.0, 1.0))

func _update_traffic_lights(delta: float) -> void:
	_light_timer += delta
	var duration := 10.0 if _light_phase == 0 else (2.5 if _light_phase == 1 else 7.5)
	if _light_timer >= duration:
		_light_timer = 0.0
		_light_phase = (_light_phase + 1) % 3
		for tl in traffic_lights:
			(tl["green"] as StandardMaterial3D).emission_energy_multiplier = 2.6 if _light_phase == 0 else 0.0
			(tl["amber"] as StandardMaterial3D).emission_energy_multiplier = 2.6 if _light_phase == 1 else 0.0
			(tl["red"] as StandardMaterial3D).emission_energy_multiplier = 2.6 if _light_phase == 2 else 0.0

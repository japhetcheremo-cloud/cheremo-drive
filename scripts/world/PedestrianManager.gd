class_name PedestrianManager
extends Node3D
## Spawns lightweight animated 3D pedestrians walking along city sidewalks.

var pedestrians: Array[Dictionary] = []

const SIDEWALK_LOOPS := [
	[Vector3(10.5, 0.12, 10.5), Vector3(31.5, 0.12, 10.5), Vector3(31.5, 0.12, 31.5), Vector3(10.5, 0.12, 31.5)],
	[Vector3(-10.5, 0.12, 10.5), Vector3(-31.5, 0.12, 10.5), Vector3(-31.5, 0.12, 31.5), Vector3(-10.5, 0.12, 31.5)],
	[Vector3(10.5, 0.12, -10.5), Vector3(31.5, 0.12, -10.5), Vector3(31.5, 0.12, -31.5), Vector3(10.5, 0.12, -31.5)]
]

func spawn_pedestrians(count: int) -> void:
	var shirt_colors := [Color(0.2, 0.4, 0.7), Color(0.75, 0.22, 0.25), Color(0.25, 0.55, 0.35), Color(0.85, 0.75, 0.25)]
	for i in range(count):
		var loop: Array = SIDEWALK_LOOPS[i % SIDEWALK_LOOPS.size()]
		var wp := i % loop.size()
		var ped := _build_pedestrian(shirt_colors[i % shirt_colors.size()])
		ped.position = loop[wp]
		add_child(ped)
		pedestrians.append({
			"node": ped,
			"loop": loop,
			"wp": (wp + 1) % loop.size(),
			"speed": randf_range(1.2, 1.8),
			"phase": randf_range(0.0, TAU)
		})

func _build_pedestrian(shirt_col: Color) -> Node3D:
	var root := Node3D.new()
	var torso_mat := StandardMaterial3D.new()
	torso_mat.albedo_color = shirt_col
	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color(0.16, 0.18, 0.22)
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.68, 0.48, 0.36)

	var legs := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.32, 0.78, 0.22)
	legs.mesh = lm
	legs.material_override = pants_mat
	legs.position = Vector3(0, 0.39, 0)
	root.add_child(legs)

	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.38, 0.58, 0.24)
	torso.mesh = tm
	torso.material_override = torso_mat
	torso.position = Vector3(0, 1.07, 0)
	root.add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.14
	head.mesh = hm
	head.material_override = skin_mat
	head.position = Vector3(0, 1.52, 0)
	root.add_child(head)
	return root

func _process(delta: float) -> void:
	for p in pedestrians:
		var node: Node3D = p["node"]
		var loop: Array = p["loop"]
		var target: Vector3 = loop[p["wp"]]
		var diff := target - node.position
		if diff.length() < 0.6:
			p["wp"] = (int(p["wp"]) + 1) % loop.size()
			continue
		var dir := diff.normalized()
		node.position += dir * float(p["speed"]) * delta
		p["phase"] = float(p["phase"]) + delta * 8.0
		node.position.y = 0.12 + absf(sin(float(p["phase"]))) * 0.04
		node.look_at(node.position + dir, Vector3.UP)

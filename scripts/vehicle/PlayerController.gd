class_name PlayerController
extends CharacterBody3D
## On-foot character controller allowing the player to walk outside and re-enter the vehicle.

const WALK_SPEED := 5.5
const GRAVITY := 18.0

var input_move: Vector2 = Vector2.ZERO

func _ready() -> void:
	_build_visual()

func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0, 0.85, 0)
	add_child(col)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.15, 0.17, 0.22)
	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.86, 0.15, 0.19)

	var torso := MeshInstance3D.new()
	var t_mesh := CapsuleMesh.new()
	t_mesh.radius = 0.24
	t_mesh.height = 1.15
	torso.mesh = t_mesh
	torso.material_override = body_mat
	torso.position = Vector3(0, 0.72, 0)
	add_child(torso)

	var head := MeshInstance3D.new()
	var h_mesh := SphereMesh.new()
	h_mesh.radius = 0.18
	head.mesh = h_mesh
	head.material_override = accent_mat
	head.position = Vector3(0, 1.48, 0)
	add_child(head)

func _physics_process(delta: float) -> void:
	if not visible:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var kb_x := Input.get_axis("steer_left", "steer_right")
	var kb_y := Input.get_axis("throttle", "brake")
	var move_x := clampf(input_move.x + kb_x, -1.0, 1.0)
	var move_y := clampf(input_move.y + kb_y, -1.0, 1.0)

	if absf(move_x) > 0.1:
		rotate_y(-move_x * delta * 2.4)
	var dir := transform.basis.z * move_y
	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	move_and_slide()

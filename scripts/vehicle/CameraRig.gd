class_name CameraRig
extends Camera3D
## Smooth 3-mode camera rig: 0 = First-person cockpit, 1 = Third-person rear, 2 = Exterior cinematic.

enum CamMode { COCKPIT, CHASE, CINEMATIC }

var mode: CamMode = CamMode.CHASE
var target_vehicle: VehicleController
var target_player: Node3D
var follow_player: bool = false

var _cinematic_angle: float = 0.45
var _shake_amount: float = 0.0

func _ready() -> void:
	mode = int(SaveManager.data["settings"].get("default_camera", 1)) as CamMode
	fov = 72.0

func cycle_mode() -> CamMode:
	mode = ((int(mode) + 1) % 3) as CamMode
	fov = 76.0 if mode == CamMode.COCKPIT else 70.0
	return mode

func add_shake(amount: float) -> void:
	_shake_amount = minf(0.45, _shake_amount + amount)

func _physics_process(delta: float) -> void:
	_shake_amount = move_toward(_shake_amount, 0.0, delta * 1.4)

	if follow_player and target_player:
		var p_pos := target_player.global_position
		var p_back := target_player.global_transform.basis.z * 3.8 + Vector3(0, 2.0, 0)
		global_position = global_position.lerp(p_pos + p_back, clampf(delta * 8.0, 0.0, 1.0))
		look_at(p_pos + Vector3(0, 1.2, 0), Vector3.UP)
		return

	if not target_vehicle:
		return

	match mode:
		CamMode.COCKPIT:
			var anchor: Marker3D = target_vehicle.refs.get("cockpit_anchor")
			if anchor:
				global_transform = anchor.global_transform
			else:
				global_transform = target_vehicle.global_transform.translated_local(Vector3(-0.35, 1.25, 0.1))
		CamMode.CHASE:
			var car_xf := target_vehicle.global_transform
			var speed_pull := clampf(target_vehicle.speed_kmh / 160.0, 0.0, 1.0) * 1.4
			var desired_pos := car_xf.origin + car_xf.basis.z * (5.6 + speed_pull) + Vector3(0, 2.35, 0)
			global_position = global_position.lerp(desired_pos, clampf(delta * 7.5, 0.0, 1.0))
			var look_target := car_xf.origin - car_xf.basis.z * 3.0 + Vector3(0, 0.9, 0)
			look_at(look_target, Vector3.UP)
		CamMode.CINEMATIC:
			_cinematic_angle += delta * 0.25
			var radius := 7.2
			var offset := Vector3(sin(_cinematic_angle) * radius, 2.8, cos(_cinematic_angle) * radius)
			var desired := target_vehicle.global_position + offset
			global_position = global_position.lerp(desired, clampf(delta * 4.5, 0.0, 1.0))
			look_at(target_vehicle.global_position + Vector3(0, 0.8, 0), Vector3.UP)

	if _shake_amount > 0.01:
		h_offset = randf_range(-_shake_amount, _shake_amount)
		v_offset = randf_range(-_shake_amount, _shake_amount)
	else:
		h_offset = 0.0
		v_offset = 0.0

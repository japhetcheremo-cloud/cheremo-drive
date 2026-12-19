class_name ModeManager
extends Node3D
## Manages active game mode objectives, 3D target markers, timers, and mission rewards.

signal objective_updated(text: String, timer_sec: float, distance_m: float)
signal mode_completed(title: String, reward_money: int, reward_xp: int)
signal mode_failed(reason: String)

var active_mission: Dictionary = {}
var checkpoints: Array[Vector3] = []
var current_cp: int = 0
var time_remaining: float = 0.0
var has_timer: bool = false
var is_finished: bool = false
var _marker_mesh: MeshInstance3D
var _vehicle: VehicleController
var _indicator_used: bool = false
var _traffic_clean_timer: float = 0.0

func setup(vehicle: VehicleController) -> void:
	_vehicle = vehicle
	_create_marker()

	var mode := GameManager.current_mode
	if mode == GameManager.GameMode.FREE_DRIVE:
		_marker_mesh.visible = false
		objective_updated.emit("FREE DRIVE — Explore the city, highways & roundabout", -1.0, 0.0)
		return
	elif mode == GameManager.GameMode.TRAFFIC:
		_marker_mesh.visible = false
		objective_updated.emit("TRAFFIC MODE — Drive cleanly in traffic for bonus rewards", -1.0, 0.0)
		return

	# Find mission matching selected_mission_id or first mission of current mode
	var all_m := GameManager.get_all_missions()
	for m in all_m:
		if GameManager.selected_mission_id != "" and m.get("id", "") == GameManager.selected_mission_id:
			active_mission = m
			break
	if active_mission.is_empty():
		for m in all_m:
			if int(m.get("mode", -1)) == int(mode):
				active_mission = m
				break

	if active_mission.is_empty():
		_marker_mesh.visible = false
		objective_updated.emit("Explore freely", -1.0, 0.0)
		return

	if active_mission.has("checkpoints"):
		for cp in active_mission["checkpoints"]:
			checkpoints.append(cp)
	elif active_mission.has("target_pos"):
		checkpoints.append(active_mission["target_pos"])

	time_remaining = float(active_mission.get("time_limit", 90.0))
	has_timer = time_remaining > 0.0
	_update_marker_pos()

func _create_marker() -> void:
	_marker_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.4
	cyl.bottom_radius = 2.6
	cyl.height = 4.5
	_marker_mesh.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.15, 0.19, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.2, 0.25)
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker_mesh.material_override = mat
	add_child(_marker_mesh)

func _update_marker_pos() -> void:
	if current_cp < checkpoints.size():
		_marker_mesh.visible = true
		_marker_mesh.global_position = checkpoints[current_cp] + Vector3(0, 2.2, 0)
	else:
		_marker_mesh.visible = false

func _process(delta: float) -> void:
	if is_finished or not _vehicle:
		return

	if _vehicle.left_indicator or _vehicle.right_indicator:
		_indicator_used = true

	var mode := GameManager.current_mode
	if mode == GameManager.GameMode.FREE_DRIVE:
		# Gas station refuel check at (-26, -26)
		if _vehicle.global_position.distance_to(Vector3(-26.0, 0.0, -26.0)) < 7.0 and _vehicle.speed_kmh < 5.0:
			_vehicle.fuel_level = minf(1.0, _vehicle.fuel_level + delta * 0.25)
		return

	if mode == GameManager.GameMode.TRAFFIC:
		if _vehicle.speed_kmh > 25.0:
			_traffic_clean_timer += delta
			if _traffic_clean_timer >= 15.0:
				_traffic_clean_timer = 0.0
				SaveManager.add_reward(250, 30)
		objective_updated.emit("TRAFFIC MODE — Clean driving streak (+250 CR / 15s)", -1.0, 0.0)
		return

	if has_timer:
		time_remaining -= delta
		if time_remaining <= 0.0:
			is_finished = true
			mode_failed.emit("Time expired!")
			return

	if current_cp >= checkpoints.size():
		return

	var target := checkpoints[current_cp]
	var dist := Vector2(_vehicle.global_position.x - target.x, _vehicle.global_position.z - target.z).length()
	var title: String = active_mission.get("title", "Objective")
	objective_updated.emit("%s (%d/%d)" % [title, current_cp + 1, checkpoints.size()], time_remaining, dist)

	# Driving school speed check
	if mode == GameManager.GameMode.DRIVING_SCHOOL:
		var limit := float(active_mission.get("speed_limit", 60.0))
		if _vehicle.speed_kmh > limit + 8.0:
			is_finished = true
			mode_failed.emit("Exceeded speed limit (%.0f km/h)!" % limit)
			return

	# Check arrival
	var arrival_radius := 3.6 if mode == GameManager.GameMode.PARKING else 5.2
	if dist <= arrival_radius:
		if mode == GameManager.GameMode.PARKING:
			if _vehicle.speed_kmh > 2.0:
				return # Must come to a stop in parking bay
		if mode == GameManager.GameMode.DRIVING_SCHOOL and active_mission.get("require_seatbelt", false):
			if not _vehicle.seatbelt_on:
				is_finished = true
				mode_failed.emit("Seatbelt was not fastened!")
				return
			if not _indicator_used:
				is_finished = true
				mode_failed.emit("You must use your turn indicators!")
				return

		current_cp += 1
		if current_cp >= checkpoints.size():
			_complete_mission()
		else:
			AudioManager.play_gear_shift()
			_update_marker_pos()

func _complete_mission() -> void:
	is_finished = true
	_marker_mesh.visible = false
	var money := int(active_mission.get("reward_money", 1500))
	var xp := int(active_mission.get("reward_xp", 150))
	SaveManager.add_reward(money, xp)

	var mid: String = active_mission.get("id", "")
	var completed: Array = SaveManager.data.get("completed_challenges", [])
	if mid != "" and not (mid in completed):
		completed.append(mid)
		SaveManager.data["completed_challenges"] = completed

	var stats: Dictionary = SaveManager.data["stats"]
	match GameManager.current_mode:
		GameManager.GameMode.PARKING:
			stats["parking_completed"] = int(stats.get("parking_completed", 0)) + 1
			SaveManager.unlock_achievement("precision_parker")
		GameManager.GameMode.DRIVING_SCHOOL:
			stats["school_passed"] = int(stats.get("school_passed", 0)) + 1
			SaveManager.unlock_achievement("certified_driver")
		GameManager.GameMode.TIME_TRIAL:
			stats["time_trials_won"] = int(stats.get("time_trials_won", 0)) + 1
		GameManager.GameMode.MISSIONS:
			stats["missions_completed"] = int(stats.get("missions_completed", 0)) + 1
	SaveManager.save_game()

	mode_completed.emit(active_mission.get("title", "Challenge Complete"), money, xp)

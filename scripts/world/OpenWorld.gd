extends Node3D
## Main 3D gameplay scene controller coordinating world, player vehicle, traffic, weather, and HUD.

var vehicle: VehicleController
var player: PlayerController
var camera_rig: CameraRig
var traffic: TrafficManager
var day_night: DayNightWeather
var mode_mgr: ModeManager
var hud: Control

var _play_timer: float = 0.0

func _ready() -> void:
	GameManager.apply_graphics_settings()
	AudioManager.start_ambient()

	var world_refs := WorldBuilder.build_world(self)

	day_night = DayNightWeather.new()
	add_child(day_night)
	day_night.setup(world_refs)

	var v_id: String = SaveManager.data.get("selected_vehicle", "sedan")
	var paint_hex: String = SaveManager.data["vehicle_colors"].get(v_id, "#DC2630")
	vehicle = VehicleController.new()
	vehicle.name = "PlayerVehicle"
	vehicle.position = Vector3(0.0, 0.2, 16.0)
	add_child(vehicle)
	vehicle.setup(v_id, paint_hex)

	player = PlayerController.new()
	player.visible = false
	add_child(player)

	camera_rig = CameraRig.new()
	camera_rig.target_vehicle = vehicle
	camera_rig.target_player = player
	add_child(camera_rig)
	camera_rig.current = true

	traffic = TrafficManager.new()
	add_child(traffic)
	var traffic_count := 10 if GameManager.current_mode == GameManager.GameMode.TRAFFIC else 6
	var q := int(SaveManager.data["settings"].get("graphics_quality", 1))
	if q == 0:
		traffic_count = mini(traffic_count, 4)
	traffic.spawn_traffic(traffic_count, vehicle, world_refs.get("traffic_lights", []))

	if q > 0:
		var peds := PedestrianManager.new()
		add_child(peds)
		peds.spawn_pedestrians(6 if q == 1 else 10)

	mode_mgr = ModeManager.new()
	add_child(mode_mgr)
	mode_mgr.setup(vehicle)

	# Instantiate Gameplay HUD
	var hud_scene := load("res://scenes/ui/GameplayHUD.tscn")
	if hud_scene:
		hud = hud_scene.instantiate()
		add_child(hud)
		hud.bind(vehicle, player, camera_rig, day_night, mode_mgr)

	vehicle.collision_occurred.connect(_on_collision)
	vehicle.player_exit_requested.connect(_on_player_exit)

func _process(delta: float) -> void:
	_play_timer += delta
	if _play_timer >= 10.0:
		SaveManager.data["stats"]["total_play_time_sec"] = float(SaveManager.data["stats"].get("total_play_time_sec", 0.0)) + _play_timer
		_play_timer = 0.0
		SaveManager.save_game()
	if day_night and vehicle:
		day_night.follow_target(vehicle.global_position)

func _on_collision(impact: float) -> void:
	if camera_rig:
		camera_rig.add_shake(clampf(impact / 60.0, 0.08, 0.4))

func _on_player_exit(exit_xf: Transform3D) -> void:
	player.global_transform = exit_xf
	player.visible = true
	camera_rig.follow_player = true

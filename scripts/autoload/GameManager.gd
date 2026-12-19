extends Node
## Central game state, vehicle catalog, missions catalog, and mode transitions.

enum GameMode {
	FREE_DRIVE,
	PARKING,
	DRIVING_SCHOOL,
	TRAFFIC,
	TIME_TRIAL,
	MISSIONS
}

const MODE_NAMES := {
	GameMode.FREE_DRIVE: "FREE DRIVE",
	GameMode.PARKING: "PARKING CHALLENGES",
	GameMode.DRIVING_SCHOOL: "DRIVING SCHOOL",
	GameMode.TRAFFIC: "TRAFFIC MODE",
	GameMode.TIME_TRIAL: "TIME TRIALS",
	GameMode.MISSIONS: "MISSIONS"
}

const PAINT_PALETTE := [
	{"name": "Cheremo Red", "hex": "#DC2630"},
	{"name": "Obsidian Black", "hex": "#1B1D22"},
	{"name": "Arctic White", "hex": "#EAECEF"},
	{"name": "Cobalt Blue", "hex": "#1F5AA6"},
	{"name": "Titanium Silver", "hex": "#8B939C"},
	{"name": "Emerald Green", "hex": "#1D7A4C"},
	{"name": "Solar Amber", "hex": "#D98218"}
]

var current_mode: GameMode = GameMode.FREE_DRIVE
var selected_mission_id: String = ""
var is_night: bool = false
var weather_mode: int = 0 # 0=Clear, 1=Overcast, 2=Rain

var base_vehicles: Dictionary = {
	"sedan": {
		"id": "sedan",
		"name": "Cheremo Solis",
		"class": "Sedan",
		"price": 0,
		"description": "Balanced everyday city sedan with smooth suspension and reliable handling.",
		"engine_force": 1950.0,
		"max_speed_kmh": 175.0,
		"brake_force": 58.0,
		"max_steer": 0.48,
		"mass": 1350.0,
		"suspension_stiffness": 42.0,
		"dimensions": Vector3(1.85, 0.72, 4.35),
		"cabin_size": Vector3(1.68, 0.62, 2.05),
		"wheel_radius": 0.34,
		"accel_rating": 0.65,
		"handling_rating": 0.75,
		"braking_rating": 0.72,
		"speed_rating": 0.68
	},
	"suv": {
		"id": "suv",
		"name": "Cheremo Atlas",
		"class": "SUV",
		"price": 18000,
		"description": "High-clearance urban SUV built for stability, comfort, and commanding road view.",
		"engine_force": 2350.0,
		"max_speed_kmh": 185.0,
		"brake_force": 64.0,
		"max_steer": 0.44,
		"mass": 1850.0,
		"suspension_stiffness": 48.0,
		"dimensions": Vector3(2.02, 0.86, 4.65),
		"cabin_size": Vector3(1.86, 0.72, 2.55),
		"wheel_radius": 0.40,
		"accel_rating": 0.62,
		"handling_rating": 0.66,
		"braking_rating": 0.70,
		"speed_rating": 0.72
	},
	"sports": {
		"id": "sports",
		"name": "Cheremo Apex R",
		"class": "Sports Car",
		"price": 45000,
		"description": "Track-tuned coupe with razor-sharp steering, aggressive acceleration, and high top speed.",
		"engine_force": 2950.0,
		"max_speed_kmh": 245.0,
		"brake_force": 82.0,
		"max_steer": 0.52,
		"mass": 1220.0,
		"suspension_stiffness": 58.0,
		"dimensions": Vector3(1.92, 0.58, 4.28),
		"cabin_size": Vector3(1.66, 0.50, 1.85),
		"wheel_radius": 0.33,
		"accel_rating": 0.94,
		"handling_rating": 0.92,
		"braking_rating": 0.90,
		"speed_rating": 0.96
	},
	"pickup": {
		"id": "pickup",
		"name": "Cheremo Titan 4x4",
		"class": "Pickup Truck",
		"price": 26000,
		"description": "Heavy-duty utility pickup with strong low-end torque and rugged suspension.",
		"engine_force": 2550.0,
		"max_speed_kmh": 168.0,
		"brake_force": 68.0,
		"max_steer": 0.42,
		"mass": 2150.0,
		"suspension_stiffness": 52.0,
		"dimensions": Vector3(2.06, 0.84, 5.05),
		"cabin_size": Vector3(1.88, 0.68, 1.75),
		"wheel_radius": 0.42,
		"accel_rating": 0.60,
		"handling_rating": 0.58,
		"braking_rating": 0.68,
		"speed_rating": 0.62,
		"friction_slip": 3.4
	},
	"truck": {
		"id": "truck",
		"name": "Cheremo Hauler",
		"class": "Commercial Truck",
		"price": 34000,
		"description": "Heavy-duty urban cargo truck with high-torque diesel power, wide stance, and air-brake feel.",
		"engine_force": 3100.0,
		"max_speed_kmh": 132.0,
		"brake_force": 88.0,
		"max_steer": 0.38,
		"mass": 3600.0,
		"suspension_stiffness": 65.0,
		"dimensions": Vector3(2.28, 0.92, 6.20),
		"cabin_size": Vector3(2.14, 1.05, 1.65),
		"wheel_radius": 0.46,
		"accel_rating": 0.44,
		"handling_rating": 0.45,
		"braking_rating": 0.64,
		"speed_rating": 0.50,
		"friction_slip": 3.6
	}
}

var default_missions: Array[Dictionary] = [
	{
		"id": "park_1",
		"mode": GameMode.PARKING,
		"title": "City Plaza Bay",
		"description": "Park cleanly inside the marked Plaza bay without hitting barriers.",
		"target_pos": Vector3(26.0, 0.2, -26.0),
		"target_rot_y": 0.0,
		"time_limit": 90.0,
		"reward_money": 1500,
		"reward_xp": 150
	},
	{
		"id": "park_2",
		"mode": GameMode.PARKING,
		"title": "Reverse Garage Slot",
		"description": "Use Reverse gear (R) to back into the tight residential parking slot.",
		"target_pos": Vector3(-54.0, 0.2, 26.0),
		"target_rot_y": PI,
		"time_limit": 100.0,
		"reward_money": 2200,
		"reward_xp": 220
	},
	{
		"id": "school_1",
		"mode": GameMode.DRIVING_SCHOOL,
		"title": "Lesson 1: Safe Urban Turn",
		"description": "Start engine, buckle seatbelt, signal with Left/Right indicators, and reach the checkpoint under 55 km/h.",
		"target_pos": Vector3(60.0, 0.2, 0.0),
		"speed_limit": 55.0,
		"require_seatbelt": true,
		"time_limit": 120.0,
		"reward_money": 1800,
		"reward_xp": 200
	},
	{
		"id": "school_2",
		"mode": GameMode.DRIVING_SCHOOL,
		"title": "Lesson 2: Roundabout & Yield",
		"description": "Navigate the central roundabout smoothly and park at the Driving Academy bay.",
		"target_pos": Vector3(0.0, 0.2, -64.0),
		"speed_limit": 65.0,
		"require_seatbelt": true,
		"time_limit": 120.0,
		"reward_money": 2400,
		"reward_xp": 260
	},
	{
		"id": "trial_1",
		"mode": GameMode.TIME_TRIAL,
		"title": "Highway Sprint",
		"description": "Hit all 3 highway checkpoints before the timer runs out!",
		"checkpoints": [Vector3(0.0, 0.2, -70.0), Vector3(85.0, 0.2, -70.0), Vector3(85.0, 0.2, 70.0)],
		"time_limit": 75.0,
		"reward_money": 3500,
		"reward_xp": 350
	},
	{
		"id": "mission_1",
		"mode": GameMode.MISSIONS,
		"title": "Express Courier",
		"description": "Deliver urgent parts from Downtown to the North Residential District.",
		"target_pos": Vector3(-75.0, 0.2, -75.0),
		"time_limit": 95.0,
		"reward_money": 3000,
		"reward_xp": 300
	},
	{
		"id": "mission_2",
		"mode": GameMode.MISSIONS,
		"title": "VIP Airport Transfer",
		"description": "Pick up the VIP at City Plaza and drive safely to the East Highway Terminal.",
		"target_pos": Vector3(85.0, 0.2, 0.0),
		"time_limit": 105.0,
		"reward_money": 4000,
		"reward_xp": 400
	}
]

func get_vehicle_spec(vehicle_id: String) -> Dictionary:
	var spec: Dictionary = base_vehicles.get(vehicle_id, base_vehicles["sedan"]).duplicate(true)
	# Apply admin overrides if present
	var overrides: Dictionary = SaveManager.data["admin"].get("vehicle_overrides", {})
	if overrides.has(vehicle_id):
		for k in overrides[vehicle_id].keys():
			spec[k] = overrides[vehicle_id][k]
	# Apply player upgrades
	var upg: Dictionary = SaveManager.data["vehicle_upgrades"].get(vehicle_id, {"engine": 0, "brakes": 0, "handling": 0})
	spec["engine_force"] = float(spec["engine_force"]) * (1.0 + 0.08 * int(upg.get("engine", 0)))
	spec["max_speed_kmh"] = float(spec["max_speed_kmh"]) * (1.0 + 0.05 * int(upg.get("engine", 0)))
	spec["brake_force"] = float(spec["brake_force"]) * (1.0 + 0.10 * int(upg.get("brakes", 0)))
	spec["max_steer"] = float(spec["max_steer"]) * (1.0 + 0.04 * int(upg.get("handling", 0)))
	return spec

func get_all_missions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var disabled: Array = SaveManager.data["admin"].get("disabled_missions", [])
	for m in default_missions:
		if not (m["id"] in disabled):
			result.append(m)
	var custom: Array = SaveManager.data["admin"].get("custom_missions", [])
	for cm in custom:
		if typeof(cm) == TYPE_DICTIONARY and not (cm.get("id", "") in disabled):
			result.append(cm)
	return result

func start_game(mode: GameMode, mission_id: String = "") -> void:
	current_mode = mode
	selected_mission_id = mission_id
	AudioManager.stop_music()
	get_tree().change_scene_to_file("res://scenes/world/OpenWorld.tscn")

func return_to_menu() -> void:
	get_tree().paused = false
	AudioManager.stop_all_sfx()
	get_tree().change_scene_to_file("res://scenes/main/MainMenu.tscn")

func apply_graphics_settings() -> void:
	var q := int(SaveManager.data["settings"].get("graphics_quality", 1))
	var vp := get_viewport()
	if vp:
		match q:
			0:
				vp.scaling_3d_scale = 0.75
				vp.msaa_3d = Viewport.MSAA_DISABLED
			1:
				vp.scaling_3d_scale = 0.90
				vp.msaa_3d = Viewport.MSAA_2X
			2:
				vp.scaling_3d_scale = 1.0
				vp.msaa_3d = Viewport.MSAA_4X

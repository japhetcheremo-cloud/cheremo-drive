extends Node
## Persistent save/load manager for player progression, garage, settings, and admin data.

const SAVE_PATH := "user://cheremo_save.json"

signal data_loaded
signal data_saved

var data: Dictionary = {}

func _ready() -> void:
	load_game()

func get_default_data() -> Dictionary:
	return {
		"player_name": "Driver 01",
		"money": 15000,
		"xp": 0,
		"level": 1,
		"selected_vehicle": "sedan",
		"unlocked_vehicles": ["sedan"],
		"vehicle_colors": {
			"sedan": "#C81E28",
			"suv": "#1E3A5F",
			"sports": "#DC2630",
			"pickup": "#2E353B",
			"truck": "#EAECEF"
		},
		"vehicle_upgrades": {
			"sedan": {"engine": 0, "brakes": 0, "handling": 0},
			"suv": {"engine": 0, "brakes": 0, "handling": 0},
			"sports": {"engine": 0, "brakes": 0, "handling": 0},
			"pickup": {"engine": 0, "brakes": 0, "handling": 0},
			"truck": {"engine": 0, "brakes": 0, "handling": 0}
		},
		"odometer_km": {
			"sedan": 0.0,
			"suv": 0.0,
			"sports": 0.0,
			"pickup": 0.0,
			"truck": 0.0
		},
		"completed_challenges": [],
		"achievements": [],
		"stats": {
			"total_distance_km": 0.0,
			"total_play_time_sec": 0.0,
			"missions_completed": 0,
			"parking_completed": 0,
			"school_passed": 0,
			"time_trials_won": 0,
			"collisions": 0,
			"sessions": 0
		},
		"settings": {
			"graphics_quality": 1, # 0=Low, 1=Medium, 2=High
			"sound_volume": 0.85,
			"music_volume": 0.55,
			"control_sensitivity": 1.0,
			"steering_mode": 0, # 0=Wheel, 1=Buttons
			"default_camera": 1 # 0=Cockpit, 1=Chase, 2=Cinematic
		},
		"admin": {
			"announcement": "Welcome to cheremo drive! Start your engine, buckle up, and explore the city.",
			"vehicle_overrides": {},
			"disabled_missions": [],
			"custom_missions": [],
			"players_registry": [
				{"name": "Driver 01", "level": 1, "xp": 0, "money": 15000, "distance_km": 0.0}
			]
		}
	}

func load_game() -> void:
	data = get_default_data()
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var text := f.get_as_text()
			f.close()
			var parsed = JSON.parse_string(text)
			if typeof(parsed) == TYPE_DICTIONARY:
				_merge_dict(data, parsed)
	data["stats"]["sessions"] = int(data["stats"].get("sessions", 0)) + 1
	save_game()
	data_loaded.emit()

func save_game() -> void:
	# Keep primary player entry synced in registry
	var registry: Array = data["admin"].get("players_registry", [])
	if registry.is_empty():
		registry.append({})
	registry[0] = {
		"name": data.get("player_name", "Driver 01"),
		"level": data.get("level", 1),
		"xp": data.get("xp", 0),
		"money": data.get("money", 0),
		"distance_km": snappedf(float(data["stats"].get("total_distance_km", 0.0)), 0.1)
	}
	data["admin"]["players_registry"] = registry

	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
		data_saved.emit()

func reset_progress() -> void:
	var admin_keep: Dictionary = data.get("admin", {}).duplicate(true)
	data = get_default_data()
	data["admin"] = admin_keep
	save_game()

func _merge_dict(target: Dictionary, src: Dictionary) -> void:
	for k in src.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(src[k]) == TYPE_DICTIONARY:
			_merge_dict(target[k], src[k])
		else:
			target[k] = src[k]

func add_reward(money_gain: int, xp_gain: int) -> void:
	data["money"] = int(data.get("money", 0)) + money_gain
	data["xp"] = int(data.get("xp", 0)) + xp_gain
	var new_level := 1 + int(floor(float(data["xp"]) / 500.0))
	data["level"] = max(int(data.get("level", 1)), new_level)
	save_game()

func unlock_achievement(ach_id: String) -> bool:
	var list: Array = data.get("achievements", [])
	if ach_id in list:
		return false
	list.append(ach_id)
	data["achievements"] = list
	save_game()
	return true

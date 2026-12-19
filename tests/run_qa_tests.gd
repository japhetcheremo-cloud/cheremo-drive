extends SceneTree
## Automated QA test suite for cheremo drive core systems, vehicle physics, save/load, and 5-tap admin.

var _failures: int = 0

func _init() -> void:
	print("=== cheremo drive QA Test Suite ===")
	call_deferred("_run_all")

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("[FAIL] ", msg)
	else:
		print("[PASS] ", msg)

func _run_all() -> void:
	var sm := root.get_node("SaveManager")
	var gm := root.get_node("GameManager")
	var am := root.get_node("AudioManager")
	var adm := root.get_node("AdminManager")

	_assert(sm != null and gm != null and am != null and adm != null, "All 4 autoloads initialized")

	# 1. Save & Load roundtrip
	var orig_money: int = int(sm.data.get("money", 0))
	sm.add_reward(500, 100)
	sm.load_game()
	_assert(int(sm.data.get("money", 0)) == orig_money + 500, "Save/load persisted reward money")

	# 2. Five-tap admin access & authentication
	var tap_state := {"triggered": false}
	adm.admin_login_requested.connect(func(): tap_state["triggered"] = true)
	adm.reset_taps()
	for i in range(4):
		adm.register_title_tap()
	_assert(not tap_state["triggered"], "4 taps do NOT trigger admin login")
	adm.register_title_tap()
	_assert(tap_state["triggered"], "5th tap triggers admin login screen")
	_assert(not adm.is_admin_authenticated, "5 taps do NOT auto-grant admin privileges")
	_assert(not adm.authenticate("admin", "wrongpass"), "Invalid admin password rejected")
	_assert(adm.authenticate("admin", "cheremo2026"), "Valid admin credentials authenticated")
	adm.logout()
	_assert(not adm.is_admin_authenticated, "Admin logout clears privileges")

	# 3. Vehicle specs & upgrades
	for vid in ["sedan", "suv", "sports", "pickup", "truck"]:
		var spec: Dictionary = gm.get_vehicle_spec(vid)
		_assert(float(spec["max_speed_kmh"]) > 100.0, "Vehicle spec valid for " + vid)

	# 4. MainMenu & OpenWorld scene instantiation
	var mm_scene: PackedScene = load("res://scenes/main/MainMenu.tscn")
	_assert(mm_scene != null, "MainMenu.tscn loads cleanly")
	var mm := mm_scene.instantiate()
	root.add_child(mm)
	_assert(mm != null, "MainMenu instantiates cleanly")
	mm.queue_free()

	var ow_scene: PackedScene = load("res://scenes/world/OpenWorld.tscn")
	_assert(ow_scene != null, "OpenWorld.tscn loads cleanly")
	var ow := ow_scene.instantiate()
	root.add_child(ow)
	await process_frame
	_assert(ow.vehicle != null, "Player VehicleController spawned in OpenWorld")
	_assert(not ow.vehicle.engine_running, "Vehicle engine starts OFF")
	ow.vehicle.start_engine()
	for _f in range(45):
		await physics_frame
	_assert(ow.vehicle.engine_running, "Vehicle engine starts after cranking")
	ow.vehicle.set_gear(3) # Gear.D
	ow.vehicle.handbrake_active = false
	ow.vehicle.input_throttle = 1.0
	for _f in range(30):
		await physics_frame
	_assert(ow.vehicle.speed_kmh > 1.0, "Vehicle accelerates in Gear D with engine running")
	ow.vehicle.cycle_headlights()
	_assert(ow.vehicle.headlight_mode == 1, "Headlights cycle to Low Beam")
	ow.vehicle.toggle_left_indicator()
	_assert(ow.vehicle.left_indicator, "Left indicator toggles on")
	ow.vehicle.stop_engine()
	_assert(not ow.vehicle.engine_running, "Vehicle engine stops cleanly")
	ow.queue_free()

	print("=== QA Summary: %d failure(s) ===" % _failures)
	quit(1 if _failures > 0 else 0)

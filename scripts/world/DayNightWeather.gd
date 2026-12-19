class_name DayNightWeather
extends Node3D
## Controls Day/Night cycle, dynamic lighting, streetlights, and 3D rain weather effects.

var sun: DirectionalLight3D
var env: WorldEnvironment
var rain_particles: GPUParticles3D
var world_refs: Dictionary = {}

func setup(refs: Dictionary) -> void:
	world_refs = refs
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = int(SaveManager.data["settings"].get("graphics_quality", 1)) > 0
	sun.rotation_degrees = Vector3(-48, 35, 0)
	add_child(sun)

	env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.fog_enabled = true
	e.fog_density = 0.0025
	env.environment = e
	add_child(env)

	_setup_rain()
	apply_state()

func _setup_rain() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.amount = 650
	rain_particles.lifetime = 0.85
	rain_particles.visibility_aabb = AABB(Vector3(-25, -10, -25), Vector3(50, 30, 50))
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(22, 1, 22)
	pmat.direction = Vector3(0.08, -1, 0)
	pmat.initial_velocity_min = 18.0
	pmat.initial_velocity_max = 24.0
	rain_particles.process_material = pmat

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.03, 0.45, 0.03)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.75, 0.85, 0.98, 0.55)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mesh.material = dmat
	rain_particles.draw_pass_1 = drop_mesh
	rain_particles.emitting = false
	add_child(rain_particles)

func follow_target(pos: Vector3) -> void:
	if rain_particles:
		rain_particles.global_position = pos + Vector3(0, 14, 0)

func toggle_day_night() -> void:
	GameManager.is_night = not GameManager.is_night
	apply_state()

func cycle_weather() -> void:
	GameManager.weather_mode = (GameManager.weather_mode + 1) % 3
	apply_state()

func apply_state() -> void:
	var night := GameManager.is_night
	var w := GameManager.weather_mode
	var e: Environment = env.environment
	var sky_mat: ProceduralSkyMaterial = e.sky.sky_material

	if night:
		sun.light_energy = 0.18
		sun.light_color = Color(0.55, 0.65, 0.9)
		sky_mat.sky_top_color = Color(0.03, 0.04, 0.08)
		sky_mat.sky_horizon_color = Color(0.07, 0.09, 0.14)
		e.ambient_light_energy = 0.35
		e.fog_light_color = Color(0.06, 0.08, 0.12)
	else:
		sun.light_energy = 1.15 if w == 0 else 0.65
		sun.light_color = Color(1.0, 0.96, 0.90)
		sky_mat.sky_top_color = Color(0.22, 0.45, 0.78) if w == 0 else Color(0.35, 0.38, 0.44)
		sky_mat.sky_horizon_color = Color(0.62, 0.74, 0.88) if w == 0 else Color(0.48, 0.50, 0.55)
		e.ambient_light_energy = 0.85 if w == 0 else 0.55
		e.fog_light_color = sky_mat.sky_horizon_color

	e.fog_density = 0.002 if w == 0 else (0.006 if w == 1 else 0.010)
	if rain_particles:
		rain_particles.emitting = (w == 2)

	var bulb_mat: StandardMaterial3D = world_refs.get("bulb_mat")
	if bulb_mat:
		bulb_mat.emission_energy_multiplier = 3.2 if night else 0.0

	for rm in world_refs.get("road_mats", []):
		if rm is StandardMaterial3D:
			rm.roughness = 0.18 if w == 2 else 0.78
			rm.metallic = 0.25 if w == 2 else 0.0

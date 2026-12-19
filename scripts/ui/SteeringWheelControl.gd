class_name SteeringWheelControl
extends Control
## Touch-draggable on-screen steering wheel that emits normalized steer [-1, 1].

var steer_value: float = 0.0
var _dragging_index: int = -1
var _wheel_angle: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _dragging_index == -1:
			_dragging_index = event.index
			_update_from_pos(event.position)
		elif not event.pressed and event.index == _dragging_index:
			_dragging_index = -1
			steer_value = 0.0
	elif event is InputEventScreenDrag and event.index == _dragging_index:
		_update_from_pos(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_index = 99
			_update_from_pos(event.position)
		else:
			_dragging_index = -1
			steer_value = 0.0
	elif event is InputEventMouseMotion and _dragging_index == 99:
		_update_from_pos(event.position)

func _update_from_pos(pos: Vector2) -> void:
	var center := size * 0.5
	var dx := (pos.x - center.x) / maxf(size.x * 0.45, 1.0)
	# Left is positive steer in VehicleBody3D, Right is negative
	steer_value = clampf(-dx, -1.0, 1.0)
	queue_redraw()

func _process(delta: float) -> void:
	var target_angle := -steer_value * deg_to_rad(135.0)
	if not is_equal_approx(_wheel_angle, target_angle):
		_wheel_angle = move_toward(_wheel_angle, target_angle, delta * 10.0)
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	# Outer rim
	draw_arc(c, r, 0, TAU, 40, Color(0.16, 0.18, 0.22, 0.9), 14.0, true)
	draw_arc(c, r, 0, TAU, 40, Color(0.86, 0.15, 0.19, 0.85), 3.0, true)
	# Rotating spokes
	var dir_r := Vector2(cos(_wheel_angle), sin(_wheel_angle))
	var dir_d := Vector2(-sin(_wheel_angle), cos(_wheel_angle))
	draw_line(c - dir_r * r * 0.9, c + dir_r * r * 0.9, Color(0.75, 0.78, 0.82, 0.9), 8.0, true)
	draw_line(c, c + dir_d * r * 0.9, Color(0.75, 0.78, 0.82, 0.9), 8.0, true)
	# Center hub
	draw_circle(c, r * 0.24, Color(0.10, 0.11, 0.14, 0.95))
	draw_arc(c, r * 0.24, 0, TAU, 24, Color(0.86, 0.15, 0.19, 1.0), 2.5, true)

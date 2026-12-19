extends Node
## Manages hidden five-tap administrator access, authentication, and admin privileges.

signal admin_login_requested
signal admin_authenticated
signal admin_logged_out

const REQUIRED_TAPS := 5
const TAP_TIMEOUT_SEC := 1.6
const ADMIN_USERNAME := "admin"
# SHA-256("cheremo2026")
const ADMIN_PASS_HASH := "bef41f47500e6c2e03529bfc064469f8401f597bdf49a0e106282e8abe935d0b"

var _tap_count: int = 0
var _last_tap_msec: int = 0
var is_admin_authenticated: bool = false

func register_title_tap() -> int:
	var now := Time.get_ticks_msec()
	if now - _last_tap_msec > int(TAP_TIMEOUT_SEC * 1000.0):
		_tap_count = 0
	_last_tap_msec = now
	_tap_count += 1
	if _tap_count >= REQUIRED_TAPS:
		_tap_count = 0
		admin_login_requested.emit()
	return _tap_count

func reset_taps() -> void:
	_tap_count = 0

func authenticate(username: String, password: String) -> bool:
	var clean_user := username.strip_edges().to_lower()
	var pass_hash := password.sha256_text()
	if clean_user == ADMIN_USERNAME and pass_hash == ADMIN_PASS_HASH:
		is_admin_authenticated = true
		admin_authenticated.emit()
		return true
	return false

func logout() -> void:
	is_admin_authenticated = false
	admin_logged_out.emit()

func get_diagnostics() -> Dictionary:
	return {
		"engine_version": Engine.get_version_info().string,
		"os_name": OS.get_name(),
		"processor_count": OS.get_processor_count(),
		"fps": Engine.get_frames_per_second(),
		"static_memory_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"save_exists": FileAccess.file_exists(SaveManager.SAVE_PATH)
	}

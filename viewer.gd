extends XROrigin3D

@onready var preview: Camera3D = $Preview

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized() and not "--preview" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		$Head.make_current()
		get_viewport().use_xr = true
		set_process(false)
		set_process_unhandled_input(false)
	else:
		preview.make_current()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		preview.rotation.y -= event.relative.x * 0.004
		preview.rotation.x = clampf(preview.rotation.x - event.relative.y * 0.004, -1.5, 1.5)

func _process(delta: float) -> void:
	var direction := Vector3(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		0, int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	preview.position += direction.normalized().rotated(Vector3.UP, preview.rotation.y) * delta * 1.7
	preview.global_position = preview.global_position.clamp(Vector3(-2.8, 0, -2.6), Vector3(2.8, 3, 2.7))

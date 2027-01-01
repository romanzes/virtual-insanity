extends XROrigin3D

const FLOOR := 0.045 # Keep the marker above the woven rug.
const ROOM := AABB(Vector3(-2.95, FLOOR, -2.9), Vector3(5.9, 2.74, 5.8))
const VALID := Color("44ffdf")
const BLOCKED := Color("ff5146")

@onready var preview: Camera3D = $Preview
@onready var cabin := $"../Cabin"
@onready var hands: Array[XRController3D] = [$Left, $Right]
var vr := false
var hand: XRController3D
var armed := [false, false]
var beam := ImmediateMesh.new()
var material := StandardMaterial3D.new()
var landing := Vector3.ZERO
var valid := false

func _ready() -> void:
	$Aim.mesh = beam
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var xr := XRServer.find_interface("OpenXR") as OpenXRInterface
	vr = xr != null and xr.is_initialized() and not "--preview" in OS.get_cmdline_user_args()
	if vr:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		$Head.make_current()
		get_viewport().use_xr = true
		xr.session_visible.connect(cancel)
		xr.session_stopping.connect(cancel)
	else:
		preview.make_current()

func cancel() -> void:
	hand = null
	armed.fill(false)
	valid = false
	beam.clear_surfaces()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()

func _unhandled_input(event: InputEvent) -> void:
	if vr:
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		preview.rotation.y -= event.relative.x * 0.004
		preview.rotation.x = clampf(preview.rotation.x - event.relative.y * 0.004, -1.5, 1.5)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		aim(preview.global_position, preview.project_ray_normal(event.position))
		if not event.pressed:
			commit_move(preview)

func _process(delta: float) -> void:
	if vr:
		update_controllers()
		return
	var direction := Vector3(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		0, int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	preview.position += direction.normalized().rotated(Vector3.UP, preview.rotation.y) * delta * 1.7
	preview.global_position = preview.global_position.clamp(Vector3(-2.8, 0, -2.6), Vector3(2.8, 3, 2.7))
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		aim(preview.global_position, preview.project_ray_normal(get_viewport().get_mouse_position()))

func update_controllers() -> void:
	if hand:
		if not hand.get_has_tracking_data() or hand.is_button_pressed("by_button"):
			cancel()
		elif hand.get_float("trigger") < 0.25:
			commit_move($Head)
		else:
			aim(hand.global_position, -hand.global_basis.z)
		return
	for i in hands.size():
		var controller := hands[i]
		if not controller.get_has_tracking_data():
			armed[i] = false
			continue
		var trigger := controller.get_float("trigger")
		if trigger < 0.25:
			armed[i] = true
		elif armed[i] and trigger > 0.65 and not controller.is_button_pressed("by_button"):
			hand = controller
			aim(hand.global_position, -hand.global_basis.z)
			return

func commit_move(camera: Camera3D) -> void:
	if valid:
		# Move the tracking origin, compensating for room-scale head offset.
		var offset := landing - camera.global_position
		offset.y = 0
		if vr:
			global_position += offset
		else:
			camera.global_position += offset
	cancel()

func aim(start: Vector3, direction: Vector3) -> void:
	beam.clear_surfaces()
	valid = false
	if not ROOM.has_point(start):
		return
	var points := PackedVector3Array([start])
	var last := start
	for i in range(1, 61):
		var t := i * 0.025
		var p := start + direction * (7.3 * t) + Vector3.DOWN * (5.0 * t * t)
		if not ROOM.has_point(p):
			# Intersect from outside so the first hit is the exit surface.
			landing = ROOM.intersects_segment(p, last)
			valid = landing.y <= FLOOR + 0.001 and cabin.can_stand(cabin.to_local(landing))
			points.append(landing)
			break
		points.append(p)
		last = p
	material.no_depth_test = not valid
	material.albedo_color = VALID if valid else BLOCKED
	beam.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	var side := direction.cross(Vector3.UP).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	for i in range(1, points.size()):
		strip(points[i-1], points[i], side * 0.009)
	if valid:
		for i in 48:
			var a := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/48)
			var b := Vector3.RIGHT.rotated(Vector3.UP, TAU*(i+1)/48)
			quad(landing+a*0.17, landing+b*0.17, landing+b*0.20, landing+a*0.20)
	else:
		var up := side.cross(direction).normalized()
		for s in [-1, 1]:
			var axis: Vector3 = (side + up*s)*0.085
			strip(landing-axis, landing+axis, (side-up*s)*0.014)
	beam.surface_end()

func strip(a: Vector3, b: Vector3, width: Vector3) -> void:
	quad(a-width, a+width, b+width, b-width)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a,b,c,a,c,d]:
		beam.surface_add_vertex(point)

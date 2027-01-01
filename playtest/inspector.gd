extends Node3D

const Session = preload("res://playtest/session.gd")
const NotePanel = preload("res://playtest/panel.gd")
const Voice = preload("res://playtest/voice.gd")
const MINT := Color("63f4cd")
@onready var viewer = $Game/Viewer
@onready var room = $Game/Cabin
@onready var camera: Camera3D = viewer.get_node("Head") if viewer.vr else viewer.preview
var logbook := Session.new()
var panel := NotePanel.new()
var mic := Voice.new()
var sync := preload("res://playtest/sync.gd").new()
var pending_id := ""
var ray := MeshInstance3D.new()
var dot := MeshInstance3D.new()
var picker: TriangleMesh
var inspecting := false
var selected := {}
var target := {}
var text := ""
var active := 1
var previous := [0,0]
var ready_trigger := false
var hold_time := 0.0
var finish_armed := false
var until := 0
var desktop_click := false
var look_before: Vector3
var feedback_error := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Keep tracked devices live while the game subtree is paused.
	for node in [viewer.get_node("Head"), viewer.hands[0], viewer.hands[1]]:
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(panel)
	add_child(mic)
	add_child(sync)
	sync.confirmed.connect(on_synced)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = MINT
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 101
	for marker in [dot,ray]:
		marker.material_override = material
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.visible = false
		add_child(marker)
	ray.mesh = BoxMesh.new()
	dot.mesh = SphereMesh.new()
	var xr := XRServer.find_interface("OpenXR") as OpenXRInterface
	if viewer.vr:
		xr.session_visible.connect(interrupt)
		xr.session_stopping.connect(interrupt)
	notify("Cabin   /   Playtest", "A or X   Freeze and inspect" if viewer.vr else "F   Freeze and inspect",6)

func on_synced(id: String) -> void:
	if id == pending_id:
		pending_id = ""
		if not inspecting:
			notify("Synced to PC","Session saved on both devices",4)

func interrupt() -> void:
	ready_trigger = false
	hold_time = 0
	finish_armed = false
	if mic.recording:
		feedback_error = mic.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		interrupt()

func notify(title: String, hint: String, seconds := 1.6) -> void:
	until = Time.get_ticks_msec() + int(seconds*1000)
	panel.show_status(title,hint)

func toggle() -> void:
	if not selected.is_empty():
		return
	if not inspecting:
		if get_tree().paused:
			return
		if logbook.session.is_empty() and not logbook.begin(ProjectSettings.get_setting("application/config/version","local")):
			notify("Cannot start session","Check available storage")
			return
		if not picker:
			picker = room.picking_mesh()
		look_before = camera.rotation
		inspecting = true
		until = 0
	else:
		if not viewer.vr:
			camera.rotation = look_before
		inspecting = false
		ray.hide()
		dot.hide()
		notify("Playing   /   %d saved" % logbook.session.notes.size(),"Freeze again to add more or finish")
	viewer.cancel()
	ready_trigger = false
	hold_time = 0
	finish_armed = false
	get_tree().paused = inspecting

func finish() -> void:
	if not inspecting or not selected.is_empty():
		return
	var count: int = logbook.session.notes.size()
	var id: String = logbook.session.id
	toggle()
	if logbook.finish():
		print("Cabin playtest complete ",id," notes=",count)
		pending_id = id
		var hint := "Saved locally   /   Waiting for PC" if sync.enabled else "Feedback stored locally"
		notify("Session complete   /   %d saved" % count,hint,6)
	else:
		notify("Session still open","Check storage and try again",4)

func _input(event: InputEvent) -> void:
	if not is_node_ready() or viewer.vr:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if panel.editing:
			match event.keycode:
				KEY_ESCAPE: press("Cancel")
				KEY_ENTER: press("Save")
				KEY_BACKSPACE: press("Erase")
				_:
					if event.unicode >= 32:
						press(String.chr(event.unicode))
		elif event.keycode == KEY_F:
			toggle()
		elif inspecting and event.keycode == KEY_END:
			finish()
	if inspecting and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		desktop_click = event.pressed
	if inspecting and not panel.editing and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera.rotation.y -= event.relative.x*0.004
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.004,-1.5,1.5)

func _process(delta: float) -> void:
	var clicked := desktop_click
	desktop_click = false
	if viewer.vr:
		clicked = controller_input(delta)
	panel.visible = inspecting or Time.get_ticks_msec() < until
	if not panel.editing and panel.visible:
		panel.global_transform = camera.global_transform.translated_local(Vector3(0,-0.59,-1.32))
	if not inspecting:
		return
	var origin := camera.global_position
	var direction := camera.project_ray_normal(get_viewport().get_mouse_position()) if not viewer.vr else -camera.global_basis.z
	if viewer.vr:
		var controller: XRController3D = viewer.hands[active]
		if not controller.get_has_tracking_data():
			ray.hide()
			dot.hide()
			ready_trigger = false
			if mic.recording:
				feedback_error = mic.stop()
			panel.show_status("Tracking lost","Press A or X on a tracked controller")
			return
		origin = controller.global_position
		direction = -controller.global_basis.z
	if panel.editing:
		var key := panel.key_at(origin,direction)
		panel.update_keys(key,text,mic.recording,mic.clip!=null)
		var plane := Plane(panel.global_basis.z,panel.global_position)
		var hit = plane.intersects_ray(origin,direction)
		if hit != null:
			point(origin,hit)
		else:
			ray.hide()
			dot.hide()
		if mic.recording and Time.get_ticks_msec()-mic.started >= 60000:
			feedback_error = mic.stop()
		var title := "Note   /   "+str(selected.part)
		var help := "Type or select Voice     •     Save to keep this note"
		if not feedback_error.is_empty():
			help = feedback_error
		if mic.recording:
			title = "Recording   /   %02d s of 60" % int((Time.get_ticks_msec()-mic.started)/1000.0)
			help = "Stop to finish recording    •    Cancel to discard"
		panel.show_status(title,help,mic.recording)
		if clicked:
			press(key)
	else:
		target = pick(origin,direction)
		if not target.is_empty():
			point(origin,Vector3(target.point[0],target.point[1],target.point[2]))
			if clicked:
				edit()
				return
		else:
			ray.hide()
			dot.hide()
		if Time.get_ticks_msec() >= until:
			var title := "Frozen   /   %s     •     %d saved" % [target.get("part","Aim at the room"),logbook.session.notes.size()]
			var help := "Trigger   Note      A / X   Resume      Hold B / Y   Finish" if viewer.vr else "Click   Note     Right drag   Look     F   Resume     End   Finish"
			if hold_time>0:
				title = "Ending session   /   %d%%" % int(hold_time/1.25*100)
			panel.show_status(title,help)

func controller_input(delta: float) -> bool:
	var clicked := false
	for i in 2:
		var controller: XRController3D = viewer.hands[i]
		if not controller.get_has_tracking_data():
			if active == i:
				hold_time = 0
				finish_armed = false
			previous[i] = 0
			continue
		var mask := int(controller.is_button_pressed("ax_button")) + 2*int(controller.is_button_pressed("by_button"))
		var down: int = mask & ~previous[i]
		previous[i] = mask
		if down & 1:
			ready_trigger = false
			active = i
			if not panel.editing:
				toggle()
			else:
				place_keyboard()
		if not inspecting or i!=active:
			continue
		if panel.editing:
			finish_armed = false
			if down & 2:
				press("Cancel")
		elif mask & 2 and finish_armed:
			hold_time += delta
			if hold_time >= 1.25:
				finish()
		else:
			finish_armed = not (mask & 2)
			hold_time = 0
		var trigger := controller.get_float("trigger")
		if trigger < 0.25:
			ready_trigger = true
		elif trigger > 0.65 and ready_trigger:
			ready_trigger = false
			clicked = true
	return clicked

func point(origin: Vector3, hit: Vector3) -> void:
	var length := origin.distance_to(hit)
	if length < 0.001:
		return
	var dir := origin.direction_to(hit)
	ray.visible = viewer.vr
	ray.global_transform = Transform3D(Basis(Quaternion(Vector3.FORWARD,dir)).scaled_local(Vector3(0.004,0.004,length)),(hit+origin)*0.5)
	dot.show()
	# Keep distant landscape hits visible without a huge mesh.
	dot.global_position = hit
	dot.scale = Vector3.ONE*maxf(0.012,camera.global_position.distance_to(hit)*0.011)

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func pick(origin: Vector3, dir: Vector3) -> Dictionary:
	var result := picker.intersect_ray(room.to_local(origin),room.global_basis.inverse()*dir)
	if result.is_empty():
		return {}
	return {"part":room.part_at(result.face_index),"point":xyz(room.to_global(result.position)),
		"face":result.face_index,"eye":xyz(camera.global_position),"forward":xyz(-camera.global_basis.z),
		"right":xyz(camera.global_basis.x),"pointer":xyz(origin)}

func place_keyboard() -> void:
	panel.global_transform = camera.global_transform.translated_local(Vector3(0,-0.04,-1.16))

func edit() -> void:
	selected = target.duplicate(true)
	selected["selected_utc"] = Time.get_datetime_string_from_system(true)
	panel.set_editing(true)
	place_keyboard()
	feedback_error = ""
	hold_time = 0

func press(key: String) -> void:
	match key:
		"": return
		"Voice":
			feedback_error = mic.stop() if mic.recording else mic.start()
		"Erase": text = text.left(-1)
		"Space": text += " "
		"Cancel","Save":
			if key=="Save":
				if mic.recording:
					feedback_error = mic.stop()
					if not mic.clip:
						return
				if not mic.clip and text.strip_edges().is_empty():
					feedback_error = "Add text or voice before saving"
					return
				if not logbook.append(selected,text,mic.clip):
					feedback_error = "Could not save. Check storage and retry."
					return
				notify("Saved   /   "+str(selected.part),"Point again to add another note")
			else:
				notify("Note discarded","Point again to add a note")
			mic.clear()
			text = ""
			selected = {}
			panel.set_editing(false)
			ready_trigger = false
		_: text += key

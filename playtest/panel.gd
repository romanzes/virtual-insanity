extends Node3D

const WIDTH := 1080
const HEIGHT := 650
const INK := Color("102536")
const MINT := Color("63f4cd")
const WHITE := Color("f3faff")
const CORAL := Color("ff8974")
var viewport := SubViewport.new()
var surface := MeshInstance3D.new()
var quad := QuadMesh.new()
var keys := {}
var heading: Label
var hint: Label
var entry: Label
var hover := ""
var editing := false

func _ready() -> void:
	viewport.size = Vector2i(WIDTH, HEIGHT)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	add_child(viewport)
	var material := StandardMaterial3D.new()
	material.albedo_texture = viewport.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 100
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.size = Vector2(1.14, 1.14*HEIGHT/WIDTH)
	quad.material = material
	surface.mesh = quad
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	rect(Rect2(0,0,WIDTH,124), INK)
	rect(Rect2(0,0,10,124), MINT)
	heading = label(Rect2(30,6,1020,57), 37, MINT)
	hint = label(Rect2(30,62,1020,51), 29, WHITE)
	var keyboard := rect(Rect2(0,124,WIDTH,526), INK)
	keyboard.name = "Keyboard"
	entry = label(Rect2(27,126,1026,80), 30, WHITE)
	entry.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	for row in 4:
		var letters: String = ["1234567890", "qwertyuiop", "asdfghjkl.", "zxcvbnm,?!"][row]
		for col in 10:
			key(letters[col],Rect2(20+104*col,212+84*row,96,76))
	for i in 5:
		key(["Voice","Space","Erase","Cancel","Save"][i], Rect2(20+208*i,550,200,82))
	set_editing(false)

func rect(bounds: Rect2, color: Color) -> ColorRect:
	var panel := ColorRect.new()
	panel.position = bounds.position
	panel.size = bounds.size
	panel.color = color
	viewport.add_child(panel)
	return panel

func label(bounds: Rect2, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.position = bounds.position
	l.size = bounds.size
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",color)
	viewport.add_child(l)
	return l

func key(value: String, bounds: Rect2) -> void:
	var bg := rect(bounds,Color("294456"))
	var caption := label(bounds,34,WHITE)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text = value.to_upper() if value.length()==1 else value
	keys[value] = [bg,caption]

func set_editing(active: bool) -> void:
	editing = active
	for child in viewport.get_children():
		if child.position.y >= 124:
			child.visible = active
	refresh()

func refresh() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func show_status(title: String, instructions: String, alert := false) -> void:
	if heading.text == title and hint.text == instructions:
		return
	heading.text = title
	heading.add_theme_color_override("font_color", CORAL if alert else MINT)
	hint.text = instructions
	refresh()

func update_keys(selected: String, text: String, recording: bool, audio: bool) -> void:
	var action := "Stop" if recording else ("Retake" if audio else "Voice")
	var tail := text.right(52)+"|"
	if selected == hover and entry.text == tail and keys.Voice[1].text == action:
		return
	hover = selected
	entry.text = tail
	keys.Voice[1].text = action
	for value in keys:
		var focus: bool = value == hover
		var accent := CORAL if value == "Cancel" else MINT
		keys[value][0].color = accent if focus else Color("294456")
		keys[value][1].add_theme_color_override("font_color", INK if focus else (accent if value.length()>1 else WHITE))
	refresh()

func key_at(origin: Vector3, direction: Vector3) -> String:
	var start := to_local(origin)
	var ray := global_basis.inverse()*direction
	if ray.z >= -0.001 or start.z <= 0:
		return ""
	var p := start - ray*start.z/ray.z
	var pixel := (Vector2(p.x,-p.y)/quad.size + Vector2(0.5,0.5))*Vector2(WIDTH,HEIGHT)
	for value in keys:
		if keys[value][0].get_rect().has_point(pixel):
			return value
	return ""

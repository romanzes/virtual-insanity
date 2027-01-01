# godot --headless --xr-mode off --script tests/playtest.gd
extends SceneTree

var app
var controller := XRControllerTracker.new()

func _initialize():
	run.call_deferred()

func tick():
	await process_frame
	await process_frame

func button(action: String):
	controller.set_input(action,true)
	await tick()
	controller.set_input(action,false)
	await tick()

func trigger():
	controller.set_input("trigger",1.0)
	await tick()
	controller.set_input("trigger",0.0)
	await tick()

func aim_at(point: Vector3):
	var origin := Vector3(0.25,1.3,1.5)
	var pose := Transform3D(Basis.IDENTITY,origin).looking_at(point)
	pose.origin -= app.viewer.global_position
	controller.set_pose(&"default",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	await tick()

func key(value: String):
	var pixel: Vector2 = app.panel.keys[value][0].get_rect().get_center()
	var xy: Vector2 = (pixel/Vector2(1080,650)-Vector2(0.5,0.5))*app.panel.quad.size
	await aim_at(app.panel.to_global(Vector3(xy.x,-xy.y,0)))
	assert(app.panel.hover==value)
	await trigger()

func run():
	app = load("res://playtest/playtest.tscn").instantiate()
	root.add_child(app)
	app.logbook.folder = "res://.godot/test-feedback"
	app.viewer.vr = true
	controller.name = "right_hand"
	XRServer.add_tracker(controller)
	var timer := Timer.new()
	app.get_node("Game").add_child(timer)
	timer.start(60)
	await aim_at(Vector3(-0.18,0.51,-0.47))
	await button("ax_button")
	assert(paused and app.inspecting)
	var frozen := timer.time_left
	assert(app.pick(Vector3(0.54,0.9,-2),Vector3.FORWARD).part=="Monstera")
	assert(app.pick(Vector3(0,1.97,-0.4),Vector3.LEFT).part=="Wall clock")
	assert(app.pick(Vector3(0,1.97,0),Vector3.RIGHT).part=="Wall art")
	assert(app.target.part=="Coffee table")
	await trigger()
	assert(app.panel.editing)
	await key("h")
	await key("i")
	await key("Save")
	assert(timer.time_left==frozen)
	assert(app.logbook.session.notes[0].text=="hi")
	assert(app.logbook.session.notes[0].part=="Coffee table")
	await aim_at(Vector3(0.35,0,0))
	await trigger()
	await key("Cancel")
	assert(app.logbook.session.notes.size()==1)
	await aim_at(Vector3(0.4,0,0))
	await trigger()
	await key("a")
	await key("Save")
	await button("ax_button")
	assert(not paused)
	await tick()
	assert(timer.time_left<frozen)
	await button("ax_button")
	await aim_at(Vector3(-2,0.6,0.5))
	await trigger()
	await key("b")
	await key("Save")
	var path: String = app.logbook.folder+"/"+app.logbook.session.id+"/session.json"
	controller.set_input("by_button",true)
	app.controller_input(1.3)
	assert(not paused)
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert("completed_utc" in data and data.notes.size()==3)
	assert(app.viewer.global_position.is_equal_approx(Vector3(0,0,1.73)))
	XRServer.remove_tracker(controller)
	print("PASS: gameplay pause, aiming, typing, cancellation, resume and completion")
	quit()

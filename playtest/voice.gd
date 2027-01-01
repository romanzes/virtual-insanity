extends Node

var player: AudioStreamPlayer
var effect := AudioEffectRecord.new()
var recording := false
var clip: AudioStreamWAV
var started := 0
var bus := -1

func start() -> String:
	if not ProjectSettings.get_setting("audio/driver/enable_input", false):
		return "Mic unavailable in this build. Type a note."
	if OS.get_name() == "Android" and not "android.permission.RECORD_AUDIO" in OS.get_granted_permissions():
		OS.request_permission("RECORD_AUDIO")
		return "Allow the mic, then select Voice again."
	if bus == -1:
		bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"Cabin notes")
		AudioServer.set_bus_mute(bus,true)
		AudioServer.add_bus_effect(bus,effect)
		player = AudioStreamPlayer.new()
		player.bus = AudioServer.get_bus_name(bus)
		player.stream = AudioStreamMicrophone.new()
		add_child(player)
	player.play()
	effect.set_recording_active(true)
	recording = true
	started = Time.get_ticks_msec()
	return ""

func stop() -> String:
	if not recording:
		return ""
	recording = false
	effect.set_recording_active(false)
	player.stop()
	var wav := effect.get_recording()
	if not wav or wav.get_length() < 0.35:
		return "Too short. Try Voice again."
	var data := wav.data
	for i in range(0,data.size()-1,4):
		if absi(data.decode_s16(i)) > 32:
			clip = wav
			return "Voice ready   /   %.1f s" % wav.get_length()
	return "No sound detected. Check mic or type."

func clear() -> void:
	if recording:
		effect.set_recording_active(false)
		player.stop()
	recording = false
	clip = null

func _exit_tree() -> void:
	clear()
	if bus >= 0:
		AudioServer.remove_bus(bus)

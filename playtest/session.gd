extends RefCounted

var folder := "user://feedback"
var session := {}

func begin(build: String) -> bool:
	var id := "%d-%08x" % [int(Time.get_unix_time_from_system()*1000), randi()]
	session = {"id": id, "game": "Cabin", "build": build, "scene": "cabin.tscn",
		"started_utc": Time.get_datetime_string_from_system(true), "notes": []}
	if DirAccess.make_dir_recursive_absolute(folder.path_join(id)) != OK or not persist():
		session.clear()
		return false
	return true

func persist() -> bool:
	var path := folder.path_join(session.id).path_join("session.json")
	var f := FileAccess.open(path+".tmp", FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(session, "  "))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(path+".tmp", path) == OK

func append(target: Dictionary, text: String, voice: AudioStreamWAV) -> bool:
	if session.is_empty() or (text.strip_edges().is_empty() and not voice):
		return false
	var note := target.duplicate(true)
	note["number"] = session.notes.size()+1
	note["text"] = text.strip_edges()
	if voice:
		note["audio"] = "note-%03d.wav" % note.number
		if voice.save_to_wav(folder.path_join(session.id).path_join(note.audio)) != OK:
			return false
	session.notes.append(note)
	if persist():
		return true
	session.notes.pop_back()
	return false

func finish() -> bool:
	session["completed_utc"] = Time.get_datetime_string_from_system(true)
	if persist():
		session = {}
		return true
	session.erase("completed_utc")
	return false

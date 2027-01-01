extends Node

# The PC connects outbound. Only this app's completed session files are served.
signal confirmed(id: String)
const PORT := 39741
const CONFIG := "user://wifi.json"
const FOLDER := "user://feedback/"
var worker := Thread.new()
var stopping := Semaphore.new()
var options: TLSOptions
var token: String
var address: String
var enabled := false

func _ready() -> void:
	if not FileAccess.file_exists(CONFIG):
		return
	var cfg = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not cfg is Dictionary:
		return
	var cert := X509Certificate.new()
	var key := CryptoKey.new()
	if cert.load_from_string(cfg.cert) != OK or key.load_from_string(cfg.key) != OK:
		push_error("Cabin Wi-Fi pairing is invalid")
		return
	address = cfg.address
	# Follow DHCP on the headset without exposing a listener on other adapters.
	if OS.get_name() == "Android":
		for interface_info in IP.get_local_interfaces():
			if interface_info.name == "wlan0":
				for ip in interface_info.addresses:
					if "." in ip and not ":" in ip:
						address = ip
	token = cfg.token
	if not address.is_valid_ip_address() or token.length() != 64:
		return
	options = TLSOptions.server(key,cert)
	enabled = worker.start(serve)==OK

func _exit_tree() -> void:
	if worker.is_started():
		stopping.post()
		worker.wait_to_finish()

func serve() -> void:
	var listener := TCPServer.new()
	while not stopping.try_wait():
		if not listener.is_listening():
			if listener.listen(PORT,address)!=OK:
				OS.delay_msec(500)
				continue
			print("Cabin Wi-Fi ready")
		if not listener.is_connection_available():
			OS.delay_msec(80)
			continue
		var socket := listener.take_connection()
		if socket:
			var tls := StreamPeerTLS.new()
			if tls.accept_stream(socket,options)==OK:
				exchange(tls)
				tls.disconnect_from_stream()
			socket.disconnect_from_host()
	listener.stop()

# Use partial I/O so a disconnected peer cannot hang the render loop or shutdown.
func transfer(tls: StreamPeerTLS, bytes: PackedByteArray, count := 0) -> bool:
	var reading := count>0
	var size := count if reading else bytes.size()
	var deadline := Time.get_ticks_msec()+10000
	var offset := 0
	while offset<size:
		if stopping.try_wait():
			stopping.post()
			return false
		tls.poll()
		if tls.get_status() > StreamPeerTLS.STATUS_CONNECTED or Time.get_ticks_msec()>deadline:
			return false
		if tls.get_status()!=StreamPeerTLS.STATUS_CONNECTED:
			OS.delay_msec(5)
			continue
		var result: Array
		var length := mini(16384,size-offset)
		if reading:
			result = tls.get_partial_data(length)
		else:
			result = tls.put_partial_data(bytes.slice(offset,offset+length))
		if result[0]!=OK:
			return false
		if reading:
			bytes.append_array(result[1])
		var n: int = result[1].size() if reading else result[1]
		offset += n
		if n==0:
			OS.delay_msec(5)
		else:
			deadline = Time.get_ticks_msec()+10000
	return true

func receive(tls: StreamPeerTLS, count: int) -> String:
	var data := PackedByteArray()
	return data.get_string_from_ascii() if transfer(tls,data,count) else ""

func send(tls: StreamPeerTLS, data: PackedByteArray) -> bool:
	var header := PackedByteArray()
	header.resize(4)
	header.encode_u32(0,data.size())
	return transfer(tls,header) and transfer(tls,data)

func exchange(tls: StreamPeerTLS) -> void:
	if not Crypto.new().constant_time_compare(receive(tls,64).to_ascii_buffer(),token.to_ascii_buffer()):
		return
	var available := []
	if DirAccess.dir_exists_absolute(FOLDER):
		for id in DirAccess.get_directories_at(FOLDER):
			var path := FOLDER+id+"/session.json"
			if id.length()!=22 or not FileAccess.file_exists(path):
				continue
			var session = JSON.parse_string(FileAccess.get_file_as_string(path))
			if session is Dictionary and session.get("id")==id and session.has("completed_utc"):
				available.append(id)
	if not send(tls,JSON.stringify(available).to_utf8_buffer()):
		return
	var id := receive(tls,22)
	if not available.has(id):
		return
	var folder := FOLDER+id+"/"
	var manifest := FileAccess.get_file_as_bytes(folder+"session.json")
	if not send(tls,manifest):
		return
	for note in JSON.parse_string(manifest.get_string_from_utf8()).notes:
		if note.has("audio"):
			var name: String = note.audio
			if name!=name.get_file() or not name.ends_with(".wav"):
				return
			if not send(tls,FileAccess.get_file_as_bytes(folder+name)):
				return
	if receive(tls,2)=="OK":
		call_deferred("emit_signal","confirmed",id)
		send(tls,"OK".to_ascii_buffer())

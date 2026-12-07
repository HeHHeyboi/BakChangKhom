extends Node
## [0.9.6] ส่งข้อมูลการเล่นขึ้น backend — autoload `OnlineLog` · ข้อตกลง API อยู่ Docs/BACKEND_0_9_6.md · Docs/LOGIN_0_9_6.md
## - ทุกแถวที่ Playlog.append() เขียนลง CSV → push() เข้าคิว user://outbox.json → ส่ง POST /log/{player_id} ครั้งละ ≤ 50 แถว
## - เซฟ (SaveGame.save) → push_save() → POST /save/{player_id} ไม่ถี่กว่า SAVE_EVERY วินาที (ส่งฉบับล่าสุดเท่านั้น)
## - ส่งเมื่อ: ทุก FLUSH_EVERY วินาที · ปิดเกม · flush() (จบวัน)
## - ไม่ยินยอม / ไม่มี SERVER_URL / เทสต์ (DayLoop.quiet · res://Test/) = ไม่เก็บคิว ไม่ส่ง · ส่งไม่ได้ = เก็บไว้ลองใหม่ ไม่เตือนผู้เล่น
## - 404 จาก /log = backend ยังไม่รู้จักผู้เล่น → ขอ /register ใหม่แล้วค่อยส่ง

const OUTBOX := "user://outbox.json"
const MAX_BATCH := 50
const MAX_QUEUE := 3000 ## คิวเต็ม = ทิ้งแถวเก่าสุด (ออฟไลน์นานมาก)
const FLUSH_EVERY := 30.0
const SAVE_EVERY := 60.0

var queue: Array = []
var pending_save := { }
var session_id := ""
var allow_in_tests := false ## online_log_test ตั้ง true
var _http: HTTPRequest
var _busy := false
var _t := 0.0
var _save_t := SAVE_EVERY
var _sent_batch := 0
var _backoff := 0.0


func _ready() -> void:
	session_id = "s-%s-%s" % [Time.get_datetime_string_from_system().replace(":", "").replace("-", ""), PlayerProfile.new_uuid().substr(0, 4)]
	_load()
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_http.request_completed.connect(_on_done)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_store()


func enabled() -> bool:
	return PlayerProfile.has_profile() and PlayerProfile.consent and PlayerProfile.server_url() != ""


func _quiet() -> bool:
	if allow_in_tests:
		return false
	if DayLoop.quiet:
		return true
	var cs := get_tree().current_scene if is_inside_tree() else null
	return cs != null and cs.scene_file_path.begins_with("res://Test/")


## แถวจาก Playlog → คิว (เรียกจาก Playlog.append)
func push(file: String, cols: Array, values: Array) -> void:
	if _quiet() or not (PlayerProfile.has_profile() and PlayerProfile.consent):
		return
	var data := { }
	for i in mini(cols.size(), values.size()):
		var v: Variant = values[i]
		data[String(cols[i])] = v if (v is int or v is float or v is bool or v is String) else str(v)
	var ts = get_node_or_null(^"/root/EventManager")
	var t: TimeSystem = ts.time_system if ts else null
	queue.append({
		"file": file.get_basename(), "timestamp": Time.get_datetime_string_from_system() + _zone_suffix(),
		"chapter": t.chapter() if t else 0, "day": t.shift_in_week() if t else 0, "data": data,
	})
	while queue.size() > MAX_QUEUE:
		queue.pop_front()


## เซฟทั้งก้อน → ส่งฉบับล่าสุด (saved_at เติมโซนเวลาให้ backend อ่านได้)
func push_save(d: Dictionary) -> void:
	if _quiet() or not enabled():
		return
	pending_save = d.duplicate(true)
	pending_save["saved_at"] = String(d.get("saved_at", Time.get_datetime_string_from_system())) + _zone_suffix()


## โซนเวลาของเครื่องนี้ เช่น "+07:00" · ต่อท้ายเวลาที่ไม่มีโซน (timestamp ของ event · saved_at) ให้ backend อ่านเป็น RFC 3339 ได้
func _zone_suffix() -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return "%s%02d:%02d" % ["+" if bias >= 0 else "-", absi(bias) / 60, absi(bias) % 60]


func _process(delta: float) -> void:
	_t += delta
	_save_t += delta
	_backoff = maxf(_backoff - delta, 0.0)
	if _t >= FLUSH_EVERY:
		_t = 0.0
		flush()
	elif not pending_save.is_empty() and _save_t >= SAVE_EVERY:
		flush()


## ส่งชุดถัดไป (ถ้าไม่มีอะไรค้าง/กำลังส่ง = ไม่ทำอะไร)
func flush() -> void:
	if _busy or _backoff > 0.0 or not enabled() or _quiet():
		return
	if not PlayerProfile.registered:
		PlayerProfile.register()
		return
	var url := PlayerProfile.server_url()
	var pid := PlayerProfile.player_id
	if not pending_save.is_empty() and _save_t >= SAVE_EVERY:
		_busy = true
		_sent_batch = -1
		if _http.request(url + "/save/" + pid, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(pending_save)) != OK:
			_busy = false
		return
	if queue.is_empty():
		return
	var batch := queue.slice(0, MAX_BATCH)
	var body := { "session_id": session_id, "version": Playlog.game_version(), "platform": PlayerProfile.platform(), "events": batch }
	_busy = true
	_sent_batch = batch.size()
	if _http.request(url + "/log/" + pid, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_busy = false


func _on_done(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	_busy = false
	var ok := result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	if _sent_batch < 0: # /save
		if ok:
			pending_save = { }
			_save_t = 0.0
		elif code == 400:
			pending_save = { } # backend ไม่รับรูปแบบนี้ · ไม่ส่งซ้ำวน
		else:
			_backoff = 60.0
		return
	if ok or code == 400: # 400 = ข้อมูลชุดนี้ใช้ไม่ได้ · ทิ้งไม่ให้ค้างคิว
		queue = queue.slice(_sent_batch)
		_store()
		if not queue.is_empty():
			flush.call_deferred()
	elif code == 404:
		PlayerProfile.registered = false
		PlayerProfile.register()
	else:
		_backoff = 60.0 # เน็ตหลุด/เซิร์ฟเวอร์หลับ → รอแล้วค่อยลองใหม่


func _store() -> void:
	var f := FileAccess.open(OUTBOX, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(queue))


func _load() -> void:
	if not FileAccess.file_exists(OUTBOX):
		return
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUTBOX))
	if v is Array:
		queue = v

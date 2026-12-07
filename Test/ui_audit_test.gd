extends Node
## [0.9.6] ถ่ายภาพหน้าจอหลัก ๆ ในร้านเพื่อตรวจธีม UI (ดูด้วยตา) · SHOT=<dir> · จบด้วย "T DONE fails=0"

var fails := 0
var ts: TimeSystem


func _ready() -> void:
	await get_tree().process_frame
	ts = EventManager.time_system
	DayLoop.day_skip_seconds = 0.0
	DayLoop.tutorials = false
	GameState.seed_override = 18
	DayLoop._reset_run()
	GameState.reset()
	ts.set_shift(18)
	DayLoop.reseed_day()
	await SceneRouter.go(SceneRouter.ROOM)
	await get_tree().create_timer(0.6).timeout
	EventManager.showUI()
	DayLoop.force_active = true
	var ram: CustomerCase = load("res://Resources/Customers/lv2_teacher_ram.tres")
	DayLoop._parts_seen[&"part_ram"] = true
	DayLoop.forced_case = null
	DayLoop.door_queue.clear()
	DayLoop.visitor_waves.clear()
	DayLoop.close_work_order()
	ts.set_clock(9 * 60)
	DayLoop.door_queue.append(DayLoop.door_entry(ram))
	DayLoop._show_card(DayLoop.Card.DOOR)
	EventManager.questboard.visible = true
	EventManager.questboard.set_collapsed(false)
	EventManager.questboard.refresh()
	await get_tree().create_timer(0.5).timeout
	await _shot("door")
	DayLoop.open_work_order()
	DayLoop._show_card(DayLoop.Card.WORK_ORDER)
	await _frames(3)
	await _shot("work_order")
	DayLoop.close_work_order()
	DayLoop.shelf_panel.open() if DayLoop.shelf_panel.has_method("open") else null
	await _frames(3)
	await _shot("shelf")
	if DayLoop.shelf_panel.has_method("close"):
		DayLoop.shelf_panel.close()
	PauseMenu.open() if PauseMenu.has_method("open") else null
	await _frames(3)
	await _shot("pause")
	PauseMenu.resume()
	await _frames(2)
	Storage.open() if Storage.has_method("open") else null
	await _frames(3)
	await _shot("storage")
	if Storage.has_method("close"):
		Storage.close()
	MapPanel.show()
	await _frames(3)
	await _shot("map")
	MapPanel.hide()
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)


func _shot(n: String) -> void:
	if OS.get_environment("SHOT") == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SHOT") + "/audit_%s.jpg" % n, 0.8)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

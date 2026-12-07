extends Node
## [0.9.6] ถ่ายภาพหน้าจอกล่องบทพูด/ตัวเลือก ตามธีม (ดูด้วยตา) · SHOT=<dir> · จบด้วย "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	var ds = DialogScene
	ds.show_dialog("res://Assets/Dialog/Chapter1ReturnHome.txt", "res://Assets/Background/bg_office_new.jpg", ["ยาย", "ขม"])
	await _frames(4)
	_check(ds.visible and ds.skip_btn.text.begins_with("ข้าม"), "กล่องบทพูดขึ้น · ปุ่มข้ามภาษาไทย")
	await _shot("dialog_text")
	var g := 0
	while ds.ChoiceContainer.get_child_count() == 0 and g < 50:
		ds.next_text()
		g += 1
	await _frames(3)
	_check(ds.ChoiceContainer.get_child_count() > 0, "ถึงตัวเลือก")
	await _shot("dialog_choice")
	ds.dialog_end()
	await _frames(2)
	# ---- [0.9.6] เล่นบทฝึกแรมจบแล้ว → งานลูกค้าแรมงานแรกไม่ขึ้นไกด์ซ้ำ · ข้ามบทฝึก = ยังขึ้น
	GameState.part_clears.erase(&"part_ram")
	GameState.story_flags.erase("tut_done_part_ram")
	var ram: PartMinigame = load("res://Scene/MiniGame/PartRam/part_ram.tscn").instantiate()
	ram.set_meta("work_order", CustomerCase.new())
	_check(not ram.tutorial_done(), "ยังไม่เคยเล่นแรม → ยังไม่นับว่าเรียนแล้ว")
	var tut: PartMinigame = load("res://Scene/MiniGame/PartRam/part_ram.tscn").instantiate()
	tut.skipped = true
	tut._mark_tutorial_done()
	_check(not ram.tutorial_done(), "ข้ามบทฝึก → ยังไม่นับ (งานลูกค้ายังขึ้นไกด์)")
	tut.skipped = false
	tut._mark_tutorial_done()
	_check(ram.tutorial_done(), "เล่นบทฝึกแรมจบ → นับว่าเรียนแล้ว (งานลูกค้าแรมไม่ขึ้นไกด์ซ้ำ)")
	GameState.story_flags.erase("tut_done_part_ram")
	ram.free()
	tut.free()
	# ---- [0.9.6] หน้าความก้าวหน้า
	_check(not ProgressPage.summarize({ }).started, "ไม่มีเซฟ → ยังไม่เริ่ม")
	var fake := {
		"version": 11, "time": { "shift": 18 },
		"game": {
			"money": 12450, "reputation": 46, "rank_level": 2, "playtime_sec": 5520,
			"satisfaction": [4, 5, 3, 5, 4, 5, 2, 5, 4, 5, 5, 4],
			"part_clears": { "part_ram": 4, "part_desktop": 3, "part_gpu": 2, "part_bench": 1 },
			"three_stars": { "1": 3, "2": 1 },
			"learn_log": [{ "correct": true }, { "correct": true }, { "correct": false }, { "correct": true }],
			"month_results": [{ "reached": true }, { "reached": true }, { "reached": false }, { "reached": true }],
			"ending": "", "city": { "visits": 0 },
		},
	}
	var sm := ProgressPage.summarize(fake)
	_check(sm.started and sm.chapter == 5 and sm.jobs == 12 and sm.passed == 10 and sm.three_stars == 4 and sm.quiz_right == 3 and sm.quiz_total == 4 and sm.months_reached == 3 and sm.rank == "ช่างประจำหมู่บ้าน", "สรุปจากเซฟ: บท 5 · งาน 12 ผ่าน 10 · สามดาว 4 · คำถาม 3/4 · เป้า 3/4 · ยศ")
	var had := FileAccess.file_exists(SaveGame.PATH)
	var backup := FileAccess.get_file_as_bytes(SaveGame.PATH) if had else PackedByteArray()
	var f := FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(fake))
	f.close()
	var start: Control = load("res://Scene/Start_Scene.tscn").instantiate()
	add_child(start)
	await _frames(3)
	_check(start.get_node_or_null("ProgressButton") != null, "เมนูหลักมีปุ่มความก้าวหน้า")
	await _shot("menu_buttons")
	(start.get_node("ProgressButton") as Button).pressed.emit()
	await _frames(3)
	var pp: ProgressPage = start.get_node_or_null("ProgressPage")
	_check(pp != null and pp.find_child("Stats", true, false).get_child_count() == 6 and (pp.find_child("YearBar", true, false) as ProgressBar).value == 17, "กด → หน้าความก้าวหน้า (การ์ด 6 ใบ · แถบปี 17/48)")
	await _shot("progress")
	pp.close()
	await _frames(2)
	_check(start.get_node_or_null("ProgressPage") == null, "กลับ → ปิด")
	start.queue_free()
	if had:
		f = FileAccess.open(SaveGame.PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.PATH))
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
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SHOT") + "/ui_%s.jpg" % n, 0.85)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

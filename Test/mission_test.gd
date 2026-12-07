extends Node
## [0.9.6] ภารกิจประจำเดือน (MissionBook) — เปิด Test/mission_test.tscn → F6 → "T DONE fails=0"

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.reset()
	# ครบ 12 เดือน · เดือนละ 3 · id ไม่ซ้ำ · ข้อความไม่ซ้ำในเดือนเดียวกัน
	var ids := { }
	var ok := true
	for m in range(1, 13):
		var list: Array = MissionBook.MONTHS.get(m, [])
		ok = ok and list.size() == 3
		for d in list:
			ok = ok and not ids.has(d[0])
			ids[d[0]] = true
	_check(ok and ids.size() == 36, "12 เดือน × 3 ภารกิจ · id ไม่ซ้ำ (%d)" % ids.size())
	var kinds := ["passes", "three", "on_time", "no_hint", "diag_first", "req_good", "stories", "part", "city", "rep_abs", "aff_abs"]
	var bad := []
	for m in MissionBook.MONTHS:
		for d in MissionBook.MONTHS[m]:
			if not kinds.has(d[2]):
				bad.append(d[0])
	_check(bad.is_empty(), "ทุกภารกิจใช้ metric ที่รู้จัก %s" % [bad])

	# เดือน 1: นับเฉพาะที่เพิ่มในเดือนนี้
	GameState.ach_stats["passes"] = 4 # มีมาก่อนเริ่มเดือน (ไม่นับ)
	var v: Array = MissionBook.view(1)
	_check(v.size() == 3 and v[0].cur == 0 and not v[0].done, "เริ่มเดือน → 0/3 (ไม่นับของเก่า)")
	GameState.ach_stats["passes"] = 6
	_check(MissionBook.view(1)[0].cur == 2, "ซ่อมผ่านเพิ่ม 2 → 2/3")
	var xp0 := GameState.xp
	var rep0 := GameState.reputation
	GameState.ach_stats["passes"] = 7
	var fresh := MissionBook.update(1)
	_check(fresh.size() == 1 and fresh[0].id == "m1_pass" and GameState.xp > xp0 and GameState.reputation == rep0 + MissionBook.REWARD_REP, "ครบ 3 → สำเร็จ + XP/ชื่อเสียง")
	_check(MissionBook.update(1).is_empty(), "ให้รางวัลครั้งเดียว")
	GameState.ach_stats["three_part_ram"] = 1
	_check(MissionBook.view(1)[1].done, "สามดาวนับจาก three_<part>")
	MissionBook.update(1)
	# _abs = ค่าปัจจุบัน
	GameState.reputation = 45
	_check(MissionBook.view(5)[2].done, "เดือน 5 ชื่อเสียงถึง 40 (ค่าปัจจุบัน)")
	GameState.reputation = 30
	_check(MissionBook.view(5)[2].done == false, "ยังไม่ได้รางวัล + ค่าลด → ยังไม่สำเร็จ")
	# เซฟ/โหลดผ่าน story_flags
	var st: Dictionary = GameState.story_flags.get("missions", { })
	_check(st.has("m1") and (st.m1.done as Array).has("m1_pass"), "สถานะอยู่ใน story_flags (ไปกับเซฟ)")
	var j: Variant = JSON.parse_string(JSON.stringify(GameState.story_flags))
	GameState.story_flags = j
	_check(MissionBook.update(1).is_empty() and MissionBook.view(1)[0].done, "ผ่าน JSON (เซฟ/โหลด) แล้วยังจำว่าทำแล้ว")
	GameState.reset()
	print("T DONE fails=%d" % fails)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("PASS " if ok else "FAIL ", what)

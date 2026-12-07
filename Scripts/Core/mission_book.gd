class_name MissionBook
extends RefCounted
## [0.9.6] ภารกิจประจำเดือน 3 ข้อ/เดือน (ไม่ซ้ำกันทั้งปี) — โชว์ในการ์ดเป้าหมาย (QuestBoard) ใต้เป้ากำไร
## ผลทดสอบ 7 ธ.ค.: เล่นถึงวันที่ 18 แล้วภารกิจยังเป็น "ทำกำไรให้ถึงเป้า" อันเดิม → มีเป้าใหม่ให้ทุกเดือน
## นับแบบ "เพิ่มขึ้นในเดือนนี้": ค่าสะสม (metric) − ค่าตอนเริ่มเดือน (base · จดตอนเปิดร้านวันแรกของเดือนที่เห็นการ์ด)
## ยกเว้น kind ที่ลงท้าย _abs (ชื่อเสียง · ความสนิท) = ค่าปัจจุบันถึงเป้า
## สถานะเก็บใน GameState.story_flags["missions"]["m<เดือน>"] = { base: {key: n}, done: [id] } (อยู่ในเซฟอยู่แล้ว ไม่ต้องเปลี่ยน VERSION)
## ทำได้ = XP + ชื่อเสียงเล็กน้อย (ไม่ให้เงิน · ไม่กระทบสมดุลเป้าเดือน) + ป้ายแจ้ง + playlog missions.csv

const KEY := "missions"

## id · ข้อความ · ชนิด (metric) · arg · เป้า
const MONTHS := {
	1: [["m1_pass", "ซ่อมผ่าน 3 งาน", "passes", "", 3], ["m1_three", "ได้สามดาว 1 งาน", "three", "", 1], ["m1_ontime", "ส่งเครื่องตรงนัด 1 เครื่อง", "on_time", "", 1]],
	2: [["m2_pass", "ซ่อมผ่าน 5 งาน", "passes", "", 5], ["m2_diag", "บอกสาเหตุถูกตั้งแต่ครั้งแรก 1 งาน", "diag_first", "", 1], ["m2_ram", "ซ่อมแรมผ่าน 2 งาน", "part", "part_ram", 2]],
	3: [["m3_ontime", "ส่งเครื่องตรงนัด 3 เครื่อง", "on_time", "", 3], ["m3_req", "ตอบคำขอลูกค้าได้ดี 1 ครั้ง", "req_good", "", 1], ["m3_nohint", "ซ่อมเองไม่ขอคำใบ้ 1 งาน", "no_hint", "", 1]],
	4: [["m4_three", "ได้สามดาว 2 งาน", "three", "", 2], ["m4_story", "นั่งฟังเรื่องของลูกค้า 1 เรื่อง", "stories", "", 1], ["m4_pass", "ซ่อมผ่าน 6 งาน", "passes", "", 6]],
	5: [["m5_diag", "บอกสาเหตุถูกตั้งแต่ครั้งแรก 2 งาน", "diag_first", "", 2], ["m5_desk", "แก้ปัญหาในเครื่อง (ขมOS) ผ่าน 2 งาน", "part", "part_desktop", 2], ["m5_rep", "ชื่อเสียงร้านถึง 40", "rep_abs", "", 40]],
	6: [["m6_ontime", "ส่งเครื่องตรงนัด 4 เครื่อง", "on_time", "", 4], ["m6_req", "ตอบคำขอลูกค้าได้ดี 2 ครั้ง", "req_good", "", 2], ["m6_three", "ได้สามดาว 2 งาน", "three", "", 2]],
	7: [["m7_pass", "ซ่อมผ่าน 6 งาน", "passes", "", 6], ["m7_nohint", "ซ่อมเองไม่ขอคำใบ้ 2 งาน", "no_hint", "", 2], ["m7_aff", "สนิทกับลูกค้า (♥ 40 ขึ้นไป) 3 คน", "aff_abs", "40", 3]],
	8: [["m8_diag", "บอกสาเหตุถูกตั้งแต่ครั้งแรก 3 งาน", "diag_first", "", 3], ["m8_bench", "ซ่อมงานหลังเครื่องผ่าน 1 งาน", "part", "part_bench", 1], ["m8_story", "นั่งฟังเรื่องของลูกค้า 1 เรื่อง", "stories", "", 1]],
	9: [["m9_three", "ได้สามดาว 3 งาน", "three", "", 3], ["m9_ontime", "ส่งเครื่องตรงนัด 4 เครื่อง", "on_time", "", 4], ["m9_req", "ตอบคำขอลูกค้าได้ดี 2 ครั้ง", "req_good", "", 2]],
	10: [["m10_pass", "ซ่อมผ่าน 6 งาน", "passes", "", 6], ["m10_diag", "บอกสาเหตุถูกตั้งแต่ครั้งแรก 3 งาน", "diag_first", "", 3], ["m10_rep", "ชื่อเสียงร้านถึง 60", "rep_abs", "", 60]],
	11: [["m11_nohint", "ซ่อมเองไม่ขอคำใบ้ 3 งาน", "no_hint", "", 3], ["m11_ontime", "ส่งเครื่องตรงนัด 5 เครื่อง", "on_time", "", 5], ["m11_city", "ไปลองงานที่เมือง 1 ครั้ง", "city", "", 1]],
	12: [["m12_pass", "ซ่อมผ่าน 6 งาน", "passes", "", 6], ["m12_three", "ได้สามดาว 3 งาน", "three", "", 3], ["m12_aff", "สนิทกับลูกค้า (♥ 60 ขึ้นไป) 3 คน", "aff_abs", "60", 3]],
}
const REWARD_XP := 80
const REWARD_REP := 1


## ค่าสะสมของ metric ตอนนี้
static func metric(kind: String, arg: String) -> int:
	var gs := GameState
	var ach: Dictionary = gs.ach_stats
	match kind:
		"passes":
			return int(ach.get("passes", 0))
		"three":
			var n := 0
			for k in ach:
				if String(k).begins_with("three_"):
					n += int(ach[k])
			return n
		"on_time":
			return int(ach.get("on_time", 0))
		"no_hint":
			return int(ach.get("no_hint", 0))
		"diag_first":
			return gs.scenario_log.filter(func(r: Dictionary) -> bool: return bool(r.get("first_try", false))).size()
		"req_good":
			return gs.request_log.filter(func(r: Dictionary) -> bool: return int(r.get("right", 0)) >= int(r.get("steps", 1))).size()
		"stories":
			var n := 0
			for id in gs.npc_stories_seen:
				n += (gs.npc_stories_seen[id] as Array).size()
			return n
		"part":
			return int(gs.part_clears.get(StringName(arg), gs.part_clears.get(arg, 0)))
		"city":
			return int(gs.city.get("visits", 0))
		"rep_abs":
			return gs.reputation
		"aff_abs":
			var lim := int(arg) if arg != "" else 40
			var n := 0
			for id in gs.npc_affinity:
				var npc := NpcBook.by_id(id)
				if npc and npc.has_affinity and not npc.is_group() and int(gs.npc_affinity[id]) >= lim:
					n += 1
			return n
	return 0


static func _state(m: int) -> Dictionary:
	var all: Dictionary = GameState.story_flags.get(KEY, { })
	GameState.story_flags[KEY] = all
	var k := "m%d" % m
	if not all.has(k):
		var base := { }
		for d in MONTHS.get(m, []):
			base[_bkey(d)] = metric(String(d[2]), String(d[3]))
		all[k] = { "base": base, "done": [] }
	return all[k]


static func _bkey(d: Array) -> String:
	return String(d[2]) + ":" + String(d[3])


## ภารกิจของเดือน m พร้อมความคืบหน้า → [{ id, text, cur, target, done }]
static func view(m: int) -> Array:
	var out := []
	if not MONTHS.has(m):
		return out
	var st := _state(m)
	for d in MONTHS[m]:
		var kind := String(d[2])
		var cur := metric(kind, String(d[3]))
		if not kind.ends_with("_abs"):
			cur -= int((st.base as Dictionary).get(_bkey(d), 0))
		var target := int(d[4])
		out.append({ "id": String(d[0]), "text": String(d[1]), "cur": clampi(cur, 0, target), "target": target, "done": (st.done as Array).has(String(d[0])) or cur >= target })
	return out


## ตรวจเดือน m → ให้รางวัลข้อที่เพิ่งทำได้ · คืนรายการข้อที่เพิ่งทำได้ (ใช้แจ้งผู้เล่น)
static func update(m: int) -> Array:
	var fresh := []
	if not MONTHS.has(m):
		return fresh
	var st := _state(m)
	for v in view(m):
		if v.done and not (st.done as Array).has(v.id):
			(st.done as Array).append(v.id)
			GameState.add_xp(REWARD_XP)
			GameState.add_reputation(REWARD_REP)
			Playlog.append("missions.csv", ["month", "id", "text"], [m, v.id, v.text])
			fresh.append(v)
	return fresh


static func done_count(m: int) -> int:
	return view(m).filter(func(v: Dictionary) -> bool: return v.done).size()

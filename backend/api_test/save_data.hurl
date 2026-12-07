# รัน: hurl --test api_test/save_data.hurl
# save_id สุ่มใหม่ทุกรอบ (newUuid) → รันซ้ำได้ GET แรกจึงได้ 404 เสมอ (ไม่ชนเซฟของรอบก่อน)
GET http://localhost:8081/save/{{save_id}}
[Options]
variable: save_id={{newUuid}}
output: -
HTTP 404

# ตัวอย่างเซฟ (เซิร์ฟเวอร์อ่านเฉพาะฟิลด์ใน crud.SaveReqBody · ตัวอย่างนี้ใช้ version 12)
POST http://localhost:8081/save/{{save_id}}
[Options]
output: -
```json
{
  "version": 12,
  "saved_at": "2026-12-03T10:15:42Z",
  "game": {
    "money": 3450,
    "xp": 120,
    "reputation": 12,
    "satisfaction": [4, 5, 3, 5],
    "part_clears": { "part_ram": 3, "part_mainboard": 1 },
    "story_flags": { "ch2_pick": 1, "after_storm": false },
    "level_stars": { "1": 3, "2": 2 },
    "debt": 0,
    "village_fund": 200,
    "ending": "",
    "month_results": [
      { "ch": 1, "profit": 850, "target": 600, "met": true }
    ],
    "missed_months": 0,
    "debt_streak": 0,
    "shop_closed": false,
    "help_mode": false,
    "ledger": [
      { "ch": 1, "day": 1, "kind": "repair", "amount": 250, "note": "ซ่อมแรม" },
      { "ch": 1, "day": 2, "kind": "parts", "amount": -120, "note": "ซื้อแรม DDR4" }
    ],
    "npc": {
      "affinity": { "bew": 35, "tonkla": 20 },
      "history": {
        "bew": [ { "ch": 1, "day": 1, "text": "โน้ตบุ๊กเปิดไม่ติด" } ]
      },
      "last_visit": { "bew": 1, "tonkla": 1 },
      "stories": { "bew": [20] },
      "log": [ { "ch": 1, "id": "bew", "delta": 5 } ]
    },
    "rank_level": 1,
    "learn_log": [],
    "scenario_log": [],
    "request_log": [],
    "group_fair": 0,
    "run_seed": 1234567890,
    "event_state": {},
    "event_log": [],
    "seller_blacklist": {},
    "achievements": { "R01": 1760000000 },
    "ach_stats": { "helper_runs": 0 },
    "ach_pinned": ["R01"],
    "gifts_received": {},
    "playtime_sec": 5400,
    "city": {
      "visits": 0,
      "months": [],
      "last_shift": -1,
      "arrive_shift": -1,
      "office_shift": -1,
      "cafe_shift": -1,
      "tried_office": false,
      "office_right": 0,
      "office_total": 0,
      "seen_tickets": [],
      "met_cowork": false,
      "ledger_from": 0,
      "moved_orders": 0
    },
    "exam_attempts": { "1": 1 },
    "exam_day": 2,
    "perks": { "1": "sharp_eye" },
    "three_stars": { "1": 1 }
  },
  "time": { "shift": 2, "worked": 480 },
  "loop": {
    "door": [
      {
        "case": {
          "path": "res://Resources/Customers/any_pc_no_boot.tres",
          "npc": "bew",
          "device": "คอมตั้งโต๊ะ"
        },
        "phone": false,
        "appointed": false,
        "free": false,
        "waited": 2
      },
      {
        "case": "res://Resources/Customers/w2_grandma_ram.tres",
        "phone": true,
        "appointed": true,
        "free": false,
        "waited": 0
      },
      {
        "case": "res://Resources/Customers/any_pc_no_boot.tres",
        "phone": false,
        "appointed": false,
        "free": false,
        "waited": 0,
        "pickup": {
          "order": { "key": "A01", "due": 2 },
          "late": 0,
          "mult": 1.0,
          "sat_delta": 1,
          "on_time": true
        }
      }
    ],
    "appointments": [
      { "case": "res://Resources/Customers/w2_grandma_ram.tres", "free": false }
    ],
    "accepted_today": 1,
    "helper_used": 0,
    "shelf": {},
    "vendor": { "arrive": 570, "leave": 720 },
    "ot_this_week": 0,
    "parts_seen": ["part_ram"],
    "break_done": false,
    "demo_over": false,
    "demo_ack": false,
    "week_start_money": 3000,
    "force_active": false,
    "pending_summary": 0,
    "summary_month_end": false,
    "last_bill": {},
    "waves": [ { "minute": 660, "count": 2 } ],
    "visitors_today": 4,
    "visitors_arrived": 2,
    "recent": ["res://Resources/Customers/any_pc_no_boot.tres"],
    "scenario_recent": { "part_ram": ["ram_dust"] },
    "recent_requests": [],
    "events_today": [],
    "event_cards": [ { "id": "rnd_fake_sale", "minute": 690 } ],
    "outage": [-1, -1],
    "booth": false,
    "contract": false,
    "fake_sale": false,
    "deals": []
  },
  "quest": { "task": 5, "done": true },
  "inventory": {
    "slots": 12,
    "shelf_slots": 4,
    "items": [
      {
        "id": "ram_ddr4_8gb",
        "path": "res://Resources/Shop/ram_ddr4_8gb.tres",
        "qty": 2,
        "condition": "",
        "reserved_for": "",
        "cost": 120
      }
    ],
    "bought": { "ram_ddr4_8gb": 2 },
    "week": 0,
    "upgrades": [],
    "pending": [
      {
        "id": "ssd_256gb",
        "path": "res://Resources/Shop/ssd_256gb.tres",
        "qty": 1,
        "cost": 300,
        "slots": 1,
        "arrive": 3
      }
    ]
  },
  "location": 1
}
```
HTTP 201

GET http://localhost:8081/save/{{save_id}}
[Options]
output: -
HTTP 200

# POST ซ้ำ id เดิม — ต้อง replace เซฟเดิม (upsert) ไม่ใช่สร้างใหม่/ชน unique index
# เปลี่ยนค่า money · reputation · rank_level · playtime · shift · saved_at
POST http://localhost:8081/save/{{save_id}}
[Options]
output: -
```json
{
  "version": 12,
  "saved_at": "2026-12-04T09:00:00Z",
  "game": {
    "money": 9999,
    "xp": 300,
    "reputation": 40,
    "ending": "",
    "rank_level": 2,
    "playtime_sec": 7200
  },
  "time": { "shift": 6, "worked": 120 }
}
```
HTTP 201

# หลังอัปเดต GET ต้องได้ค่าใหม่ ไม่ใช่ค่าเดิมจาก POST แรก
GET http://localhost:8081/save/{{save_id}}
[Options]
output: -
HTTP 200
# [Asserts]
# jsonpath "$.saved_at" == "2026-12-04T09:00:00Z"
# jsonpath "$.game.money" == 9999
# jsonpath "$.game.reputation" == 40
# jsonpath "$.game.rank_level" == 2
# jsonpath "$.time.shift" == 6

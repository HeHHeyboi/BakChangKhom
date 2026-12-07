# POST /log/{player_id} — เกมส่ง event เป็นชุด (Docs/BACKEND_0_9_6.md ข้อ 3)
# รัน: hurl --test api_test/log.hurl (เซิร์ฟเวอร์ที่ localhost:8081)
# player_id สุ่มใหม่ทุกรอบ (newUuid) → รันซ้ำได้ ไม่ชนข้อมูลของรอบก่อน
# key ใน events[] ใช้ตามที่เกมส่งจริง (Scripts/Core/online_log.gd): file · timestamp · chapter · day · data

# ลงทะเบียนผู้เล่นก่อน — /log รับเฉพาะ player_id ที่มีใน players แล้ว
POST http://localhost:8081/register
[Options]
variable: player_id={{newUuid}}
output: -
```json
{ "player_id": "{{player_id}}", "guest": false, "consent": true }
```
HTTP 201

# ชุดปกติ 2 แถว → 201 + จำนวนแถว (crud/events.go ตอบ StatusCreated · เอกสารข้อ 3 ยังเขียน 200 → เกมรับ 2xx ทั้งคู่)
# data มีค่าได้ทั้ง string / int / float / bool
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "session", "timestamp": "2026-12-07T20:15:00", "chapter": 1, "day": 2,
      "data": { "kind": "start" } },
    { "file": "repair", "timestamp": "2026-12-07T20:21:13", "chapter": 1, "day": 2,
      "data": { "part": "part_ram", "score": 85, "stars": 2, "seconds": 12.5, "gave_up": false } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 2

# 2 แถวเวลาเดียวกัน (timestamp ละเอียดแค่วินาที · จบวันเกมเขียนหลายไฟล์พร้อมกัน) → ต้องเข้าครบทั้งคู่
# NOTE: handler ยังไม่ insert จริง จึงผ่าน · พอ insert แล้ว index unique {player_id, timestamp} (event_unique) จะชนเคสนี้
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "day_end", "timestamp": "2026-12-07T20:30:00", "chapter": 1, "day": 2,
      "data": { "money": 1500, "reputation": 12 } },
    { "file": "missions", "timestamp": "2026-12-07T20:30:00", "chapter": 1, "day": 2,
      "data": { "id": "m1_a", "done": true } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 2

# ชุดเต็ม 50 แถว (เกมส่งครั้งละไม่เกิน 50) → เข้าครบในครั้งเดียว
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "repair", "timestamp": "2026-12-07T21:00:00", "chapter": 1, "day": 3, "data": { "n": 1 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:01", "chapter": 1, "day": 3, "data": { "n": 2 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:02", "chapter": 1, "day": 3, "data": { "n": 3 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:03", "chapter": 1, "day": 3, "data": { "n": 4 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:04", "chapter": 1, "day": 3, "data": { "n": 5 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:05", "chapter": 1, "day": 3, "data": { "n": 6 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:06", "chapter": 1, "day": 3, "data": { "n": 7 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:07", "chapter": 1, "day": 3, "data": { "n": 8 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:08", "chapter": 1, "day": 3, "data": { "n": 9 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:09", "chapter": 1, "day": 3, "data": { "n": 10 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:10", "chapter": 1, "day": 3, "data": { "n": 11 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:11", "chapter": 1, "day": 3, "data": { "n": 12 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:12", "chapter": 1, "day": 3, "data": { "n": 13 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:13", "chapter": 1, "day": 3, "data": { "n": 14 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:14", "chapter": 1, "day": 3, "data": { "n": 15 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:15", "chapter": 1, "day": 3, "data": { "n": 16 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:16", "chapter": 1, "day": 3, "data": { "n": 17 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:17", "chapter": 1, "day": 3, "data": { "n": 18 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:18", "chapter": 1, "day": 3, "data": { "n": 19 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:19", "chapter": 1, "day": 3, "data": { "n": 20 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:20", "chapter": 1, "day": 3, "data": { "n": 21 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:21", "chapter": 1, "day": 3, "data": { "n": 22 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:22", "chapter": 1, "day": 3, "data": { "n": 23 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:23", "chapter": 1, "day": 3, "data": { "n": 24 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:24", "chapter": 1, "day": 3, "data": { "n": 25 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:25", "chapter": 1, "day": 3, "data": { "n": 26 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:26", "chapter": 1, "day": 3, "data": { "n": 27 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:27", "chapter": 1, "day": 3, "data": { "n": 28 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:28", "chapter": 1, "day": 3, "data": { "n": 29 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:29", "chapter": 1, "day": 3, "data": { "n": 30 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:30", "chapter": 1, "day": 3, "data": { "n": 31 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:31", "chapter": 1, "day": 3, "data": { "n": 32 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:32", "chapter": 1, "day": 3, "data": { "n": 33 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:33", "chapter": 1, "day": 3, "data": { "n": 34 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:34", "chapter": 1, "day": 3, "data": { "n": 35 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:35", "chapter": 1, "day": 3, "data": { "n": 36 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:36", "chapter": 1, "day": 3, "data": { "n": 37 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:37", "chapter": 1, "day": 3, "data": { "n": 38 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:38", "chapter": 1, "day": 3, "data": { "n": 39 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:39", "chapter": 1, "day": 3, "data": { "n": 40 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:40", "chapter": 1, "day": 3, "data": { "n": 41 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:41", "chapter": 1, "day": 3, "data": { "n": 42 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:42", "chapter": 1, "day": 3, "data": { "n": 43 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:43", "chapter": 1, "day": 3, "data": { "n": 44 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:44", "chapter": 1, "day": 3, "data": { "n": 45 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:45", "chapter": 1, "day": 3, "data": { "n": 46 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:46", "chapter": 1, "day": 3, "data": { "n": 47 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:47", "chapter": 1, "day": 3, "data": { "n": 48 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:48", "chapter": 1, "day": 3, "data": { "n": 49 } },
    { "file": "repair", "timestamp": "2026-12-07T21:00:49", "chapter": 1, "day": 3, "data": { "n": 50 } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 50

# 51 แถว (เกิน 50) → 400 ไม่เขียนอะไร
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "repair", "timestamp": "2026-12-07T22:00:00", "chapter": 1, "day": 4, "data": { "n": 1 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:01", "chapter": 1, "day": 4, "data": { "n": 2 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:02", "chapter": 1, "day": 4, "data": { "n": 3 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:03", "chapter": 1, "day": 4, "data": { "n": 4 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:04", "chapter": 1, "day": 4, "data": { "n": 5 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:05", "chapter": 1, "day": 4, "data": { "n": 6 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:06", "chapter": 1, "day": 4, "data": { "n": 7 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:07", "chapter": 1, "day": 4, "data": { "n": 8 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:08", "chapter": 1, "day": 4, "data": { "n": 9 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:09", "chapter": 1, "day": 4, "data": { "n": 10 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:10", "chapter": 1, "day": 4, "data": { "n": 11 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:11", "chapter": 1, "day": 4, "data": { "n": 12 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:12", "chapter": 1, "day": 4, "data": { "n": 13 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:13", "chapter": 1, "day": 4, "data": { "n": 14 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:14", "chapter": 1, "day": 4, "data": { "n": 15 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:15", "chapter": 1, "day": 4, "data": { "n": 16 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:16", "chapter": 1, "day": 4, "data": { "n": 17 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:17", "chapter": 1, "day": 4, "data": { "n": 18 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:18", "chapter": 1, "day": 4, "data": { "n": 19 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:19", "chapter": 1, "day": 4, "data": { "n": 20 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:20", "chapter": 1, "day": 4, "data": { "n": 21 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:21", "chapter": 1, "day": 4, "data": { "n": 22 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:22", "chapter": 1, "day": 4, "data": { "n": 23 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:23", "chapter": 1, "day": 4, "data": { "n": 24 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:24", "chapter": 1, "day": 4, "data": { "n": 25 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:25", "chapter": 1, "day": 4, "data": { "n": 26 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:26", "chapter": 1, "day": 4, "data": { "n": 27 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:27", "chapter": 1, "day": 4, "data": { "n": 28 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:28", "chapter": 1, "day": 4, "data": { "n": 29 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:29", "chapter": 1, "day": 4, "data": { "n": 30 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:30", "chapter": 1, "day": 4, "data": { "n": 31 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:31", "chapter": 1, "day": 4, "data": { "n": 32 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:32", "chapter": 1, "day": 4, "data": { "n": 33 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:33", "chapter": 1, "day": 4, "data": { "n": 34 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:34", "chapter": 1, "day": 4, "data": { "n": 35 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:35", "chapter": 1, "day": 4, "data": { "n": 36 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:36", "chapter": 1, "day": 4, "data": { "n": 37 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:37", "chapter": 1, "day": 4, "data": { "n": 38 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:38", "chapter": 1, "day": 4, "data": { "n": 39 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:39", "chapter": 1, "day": 4, "data": { "n": 40 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:40", "chapter": 1, "day": 4, "data": { "n": 41 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:41", "chapter": 1, "day": 4, "data": { "n": 42 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:42", "chapter": 1, "day": 4, "data": { "n": 43 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:43", "chapter": 1, "day": 4, "data": { "n": 44 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:44", "chapter": 1, "day": 4, "data": { "n": 45 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:45", "chapter": 1, "day": 4, "data": { "n": 46 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:46", "chapter": 1, "day": 4, "data": { "n": 47 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:47", "chapter": 1, "day": 4, "data": { "n": 48 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:48", "chapter": 1, "day": 4, "data": { "n": 49 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:49", "chapter": 1, "day": 4, "data": { "n": 50 } },
    { "file": "repair", "timestamp": "2026-12-07T22:00:50", "chapter": 1, "day": 4, "data": { "n": 51 } }
  ]
}
```
HTTP 400

# events ว่าง (ต้องมี 1–50 แถว) → 400
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{ "session_id": "s-20261207-1a2b", "version": "0.9.6-beta1", "platform": "web", "events": [] }
```
HTTP 400

# platform ไม่รู้จัก → 400 (ย้ายมาจาก /register)
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "ps5",
  "events": [
    { "file": "session", "timestamp": "2026-12-07T22:10:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 400

# version ว่าง → 400 (ย้ายมาจาก /register)
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "",
  "platform": "web",
  "events": [
    { "file": "session", "timestamp": "2026-12-07T22:11:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 400

# id ไม่ใช่ UUID → 400
POST http://localhost:8081/log/S01
[Options]
output: -
```json
{
  "session_id": "s-20261207-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "session", "timestamp": "2026-12-07T22:12:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 400

# JSON พัง → 400
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```
not json
```
HTTP 400

# player_id ที่ยังไม่เคย /register → 404 (เกมเห็น 404 แล้วจะ register ใหม่ · ดู online_log.gd _on_done)
POST http://localhost:8081/log/{{newUuid}}
[Options]
output: -
```json
{
  "session_id": "s-20261207-9z9z",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "session", "timestamp": "2026-12-07T22:13:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 404

# platform ที่เกมส่งจริงทั้ง 4 ค่า (PlayerProfile.platform()) ต้องผ่าน — "mac" เคยถูกปฏิเสธเพราะ list เขียน "macOs"
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261208-5e6f",
  "version": "0.9.6-beta1",
  "platform": "mac",
  "events": [
    { "file": "session", "timestamp": "2026-12-08T08:00:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 1

POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261208-5e6f",
  "version": "0.9.6-beta1",
  "platform": "linux",
  "events": [
    { "file": "session", "timestamp": "2026-12-08T08:00:01", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 1

# ผู้เล่นคนเดิม เปิดเกมจากอีกเครื่อง (platform · version · session ใหม่) → รับได้
# platform / version เป็นของแต่ละชุด log ไม่ใช่ของผู้เล่น
POST http://localhost:8081/log/{{player_id}}
[Options]
output: -
```json
{
  "session_id": "s-20261208-3c4d",
  "version": "0.9.6-beta2",
  "platform": "windows",
  "events": [
    { "file": "session", "timestamp": "2026-12-08T09:00:00", "chapter": 1, "day": 4, "data": { "kind": "start" } }
  ]
}
```
HTTP 201
[Asserts]
jsonpath "$.inserted" == 1

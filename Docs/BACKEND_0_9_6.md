# Backend บักช่างขม — ขั้นตอนการทำงาน (ร่าง · 3 ธ.ค. 2569)

> ใช้คู่กับ `claude/PLAN_0_9_6.md` ข้อ 3 · โค้ดอยู่สาขา `backend` โฟลเดอร์ `backend/` (Go + MongoDB · ล่าสุด `5df0eb6`)
> เอกสารนี้อธิบายว่าระบบออนไลน์ทำงานอย่างไรตั้งแต่ผู้เล่นกดเข้าเกมจนถึงอาจารย์เปิดดูข้อมูล · ยังไม่ได้แก้โค้ด

## 1. ภาพรวม

```
 ┌───────────── เกม (Godot) ─────────────┐        ┌──── เซิร์ฟเวอร์ (Go) ────┐      ┌── MongoDB Atlas ──┐
 │ หน้าเข้าเกม → player_id               │        │                           │      │                   │
 │ Playlog.append() ── แถว event ──┐     │ HTTPS  │ POST /log/{player_id}  ───┼────► │ events            │
 │                                 ▼     │ ─────► │ POST /save/{player_id} ───┼────► │ saves (1 คน 1 อัน) │
 │ OnlineLog: outbox.json (คิว)         │        │ GET  /save/{player_id}    │      │ players           │
 │ SaveGame.save() ── เซฟทั้งก้อน ──────┘│        │ GET  /health              │      │                   │
 └───────────────────────────────────────┘        └───────────────────────────┘      └─────────┬─────────┘
                                                                                                │
                                         อาจารย์/ทีม ◄── Atlas Data Explorer / export CSV / สคริปต์สรุป
```

- **log (events)** = ประวัติว่าเกิดอะไรเมื่อไร → ตอบคำถามอาจารย์ "ถึงด่านไหน ทำอะไร เลิกตรงไหน"
- **save** = เซฟล่าสุดของแต่ละคน → เล่นต่อข้ามเครื่องได้ + ดูสถานะปัจจุบัน
- เกมต้อง **เล่นได้แม้เซิร์ฟเวอร์ล่ม** · ทุกอย่างเก็บในเครื่องก่อน แล้วค่อยส่ง

## 2. ขั้นตอนตั้งแต่เปิดเกม

| #   | เกิดอะไร                        | ฝั่งเกม                                                                                     | ฝั่งเซิร์ฟเวอร์                                                                           |
| --- | ------------------------------ | ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| 1   | เปิดเกมครั้งแรก                   | หน้าเข้าเกม: พิมพ์ User ID หรือกด Guest (`G-` + สุ่ม 6 ตัว) · ติ๊กยินยอม · เก็บใน `user://player.cfg` | —                                                                                    |
| 2   | เข้าเกม                         | `OnlineLog.start(player_id)` · ส่ง event `session_start`                                   | `POST /log` → upsert `players` (first_seen · last_seen · platform) + insert `events` |
| 3   | (ถ้ามีเซฟบนเซิร์ฟเวอร์แต่ไม่มีในเครื่อง) | ถาม "พบเซฟออนไลน์ เล่นต่อไหม"                                                                | `GET /save/{id}`                                                                     |
| 4   | เล่นไปเรื่อย ๆ                    | `Playlog.append(...)` เขียน CSV ในเครื่องเหมือนเดิม **และ** ใส่แถวลง outbox                     | —                                                                                    |
| 5   | ทุก 30 วิ / จบวัน / ปิดเกม         | ส่ง outbox ครั้งละ ≤ 50 แถว → สำเร็จค่อยลบออกจากคิว                                             | `POST /log/{id}` insert หลายแถวในครั้งเดียว                                             |
| 6   | autosave                       | ส่งเซฟทั้งก้อน (ไม่ถี่กว่า 1 ครั้ง/นาที)                                                             | `POST /save/{id}` upsert                                                             |
| 7   | ไม่มีเน็ต / เซิร์ฟเวอร์ล่ม            | คิวค้างใน `user://outbox.json` · ลองใหม่รอบหน้า · **ไม่เด้งเตือน ไม่ค้าง**                         | —                                                                                    |
| 8   | ไม่ติ๊กยินยอม                      | เก็บในเครื่องอย่างเดียว ไม่ส่ง                                                                   | —                                                                                    |

## 3. Endpoint

ทุกคำขอมี header `X-Game-Token: <token>` (ค่าคงที่ในเกม · กันสแปมพื้นฐาน) · `player_id` ต้องตรง `^[A-Za-z0-9_-]{3,20}$`

### `GET /health`

→ `200 ok` · ใช้เช็กว่าเซิร์ฟเวอร์ขึ้น (โฮสต์ฟรีบางเจ้าใช้ปลุกเครื่อง)

### `POST /log/{player_id}`

```json
{
  "session_id": "s-20261203-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "session", "ts": "2026-12-03T20:15:00", "ch": 1, "day": 2,
      "data": { "kind": "start" } },
    { "file": "repair",  "ts": "2026-12-03T20:21:13", "ch": 1, "day": 2,
      "data": { "part": "part_ram", "score": 85, "stars": 2, "gave_up": false } }
  ]
}
```

| ฟิลด์ | ชนิด | ตัวอย่าง | หมายเหตุ |
| ----- | ---- | -------- | -------- |
| `session_id` | string | `"s-20261203-1a2b"` | เกมสุ่มตอนเข้าเกมแต่ละครั้ง |
| `version` | string | `"0.9.6-beta1"` | **เวอร์ชันเกม** (คนละอย่างกับ `version` ของเซฟที่เป็นตัวเลข) |
| `platform` | string | `"web"` | `web` · `windows` · `linux` · `mac` |
| `events` | array of object | — | 1–50 แถว |
| `events[].file` | string | `"repair"` | ชื่อไฟล์ CSV เดิมของ Playlog (`session` · `repair` · `city` · `ending` · `events` · `learn_log` …) → ไม่ต้องคิดรูปแบบใหม่ |
| `events[].ts` | string (ISO 8601 ไม่มี timezone) | `"2026-12-03T20:21:13"` | เวลาในเครื่องผู้เล่น |
| `events[].ch` | int | `1` | บท 1–12 (= เดือนในเกม) |
| `events[].day` | int | `2` | วันเปิดร้านในบท 1–4 |
| `events[].data` | object | `{"part": "part_ram", "score": 85}` | คอลัมน์ของแถวนั้น · ค่าเป็น string / int / float / bool · เซิร์ฟเวอร์ไม่บังคับโครง (เก็บตามที่ส่งมา) |

- ตอบ `200 {"inserted": 2}` (`inserted`: int) · body ไม่เกิน 256 KB · events ไม่เกิน 50

### `POST /save/{player_id}`

- body = JSON จาก `SaveGame.save()` ทั้งก้อน (VERSION 11)
- เซิร์ฟเวอร์ **เก็บทั้งก้อน** + ดึงฟิลด์ไว้ค้นหา:

| ฟิลด์ที่ดึง | ชนิด | มาจากใน body | หมายเหตุ |
| ----------- | ---- | ------------ | -------- |
| `version` | int | `version` | เวอร์ชันรูปแบบเซฟ (ตอนนี้ 11) |
| `saved_at` | string (ISO 8601 ไม่มี timezone) | `saved_at` | `"2026-12-03T10:15:42"` |
| `chapter` | int (1–12) | คำนวณจาก `time.shift` | `(shift-1)/4 + 1` |
| `day` | int (1–4) | คำนวณจาก `time.shift` | `(shift-1)%4 + 1` · **ไม่มี `day` ใน body ตรง ๆ** (`time.shift` = ลำดับวันเปิดร้านตั้งแต่ 1–48) |
| `money` | int | `game.money` | บาท |
| `reputation` | int | `game.reputation` | |
| `rank_level` | int | `game.rank_level` | |
| `playtime_sec` | int | `game.playtime_sec` | วินาที |
| `ending` | string | `game.ending` | `""` = ยังไม่จบเกม |

- ตอบ `200` · body ไม่เกิน 2 MB

### `GET /save/{player_id}`

→ `200` + JSON เซฟ · ไม่มี = `404`

## 4. ข้อมูลใน MongoDB (database `bak_chang_khom`)

ทุก collection ใช้ `_id` เป็น ObjectID ที่ MongoDB สร้างให้ · `player_id` (string) เป็นฟิลด์แยกต่างหาก ใช้เป็นกุญแจของผู้เล่น (upsert / ค้นหา)

| collection | 1 document =    | ฟิลด์หลัก (ชนิด)                                                                                                                                                                                   | index                                          |
| ---------- | --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------- |
| `players`  | ผู้เล่น 1 คน       | `_id` (ObjectID) · `player_id` (string) · `guest` (bool) · `first_seen` (date) · `last_seen` (date) · `platform` (string) · `version` (string · เวอร์ชันเกม) · `consent` (bool)                      | `{player_id}` unique                           |
| `events`   | event 1 แถว     | `_id` (ObjectID) · `player_id` (string) · `session_id` (string) · `file` (string) · `ts` (string) · `ch` (int) · `day` (int) · `data` (object) · `received_at` (date · เวลาเซิร์ฟเวอร์)            | `{player_id, ts}` · `{file}`                   |
| `saves`    | เซฟล่าสุดของ 1 คน | `_id` (ObjectID) · `player_id` (string) · ฟิลด์ค้นหาข้อ 3 (`version` int · `saved_at` string · `chapter` int · `day` int · `money` int …) · `raw` (object · เซฟทั้งก้อน) · `updated_at` (date) | `{player_id}` unique · `{chapter, day}`        |

> upsert `players` / `saves` ด้วย filter `{player_id: <id>}` (ไม่ใช้ `_id`) · `players` กับ `saves` ผูกกันด้วย `player_id`
>
> เก็บเซฟเป็น `raw` ทั้งก้อน ไม่แปลงเป็น struct ทุกฟิลด์ เพื่อให้เกมเปลี่ยนรูปแบบเซฟ (v12, v13 …) ได้โดยไม่ต้องแก้ Go ทุกครั้ง · DTO ใน `crud/save_data_dto.go` เก็บไว้เป็นเอกสารอ้างอิงได้

## 5. อาจารย์ดูข้อมูลอย่างไร

| คำถาม                  | ดูจาก                                                                 |
| ---------------------- | -------------------------------------------------------------------- |
| แต่ละคนไปถึงไหน          | `saves` เรียงตาม `chapter`, `day` · หรือ event `day_end` ล่าสุดของแต่ละคน |
| เลิกเล่นตรงไหน           | event สุดท้ายของแต่ละคน + `players.last_seen`                           |
| เล่นนานเท่าไร            | `saves.playtime_sec` · หรือรวมจาก `session`                           |
| ซ่อมได้ดีแค่ไหน / ติดตรงไหน | events `file = repair` (คะแนน · ดาว · ยอมแพ้)                         |
| ตอบคำถามถูกกี่ข้อ          | events `learn_log`                                                   |

- **ง่ายสุด:** เปิด MongoDB Atlas → Data Explorer (ให้สิทธิ์อาจารย์ดูอย่างเดียว)
- **เอาไปวิเคราะห์:** `Tools/export_online.py` (ทำเพิ่ม) ดึงจาก Mongo → ไฟล์ CSV ชื่อเดียวกับที่ `merge_playlog.py` อ่านอยู่แล้ว → ใช้ t-test ชุดเดิมได้เลย

## 6. สถานะสาขา `backend` ตอนนี้ (3 ธ.ค.)

| ส่วน          | มีแล้ว                                                             | ยังขาด                                                                                                  |
| ------------ | ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| โครงเซิร์ฟเวอร์ | `main.go` · graceful shutdown · `Router` (GET/POST/…) · ต่อ Mongo | `Ping` หลังต่อ · `/health`                                                                               |
| `/save/{id}` | รับ + parse JSON ตาม DTO                                          | **ยังไม่เขียนลง Mongo** · `GET` ยังแค่ echo id                                                              |
| `/log/{id}`  | —                                                                | ทั้ง endpoint                                                                                            |
| ค่าตั้ง         | อ่าน `.env` เอง                                                   | ตัด `\r` (ไฟล์จาก Windows) · fallback `os.Getenv` (โฮสต์ใช้ env var) · พอร์ตจาก `PORT`                      |
| เว็บ          | —                                                                | **CORS** (`OPTIONS` + `Access-Control-Allow-Origin/Headers/Methods`) — ไม่มีแล้วเกมบน itch ยิงไม่ได้         |
| ความปลอดภัย   | —                                                                | `X-Game-Token` · ตรวจ `player_id` · `MaxBytesReader` · จำกัดอัตรา (ถ้าทำทัน)                               |
| เวลา         | Read/Write timeout 1 วิ                                           | ขยายเป็น ~15 วิ (เน็ตโรงเรียนช้า เซฟก้อนใหญ่)                                                                 |
| บั๊กเล็ก        | —                                                                | `set`: `Fprintf` ก่อน `WriteHeader(400)` → ส่งออกเป็น 200 · `go mod tidy` (mongo-driver ติด `// indirect`) |
| ทดสอบ        | `api_test/save_data.hurl`                                        | เคส `/log` · token ผิด · id ผิดรูป · body ใหญ่เกิน                                                          |

## 7. ขึ้นเซิร์ฟเวอร์จริง

1. **MongoDB Atlas** (ฟรี M0): สร้าง cluster → user สำหรับเซิร์ฟเวอร์ (readWrite) + user สำหรับอาจารย์ (read) → Network Access อนุญาต IP ของโฮสต์ (หรือ 0.0.0.0/0 ถ้าโฮสต์ไม่มี IP คงที่)
2. **โฮสต์ Go** ที่ให้ HTTPS ฟรี เช่น Render / Railway / Fly.io → ตั้ง env `MONGODB_URI` · `GAME_TOKEN` · `ALLOW_ORIGIN` · (`PORT` โฮสต์ใส่ให้)
   - โฮสต์ฟรีบางเจ้าหลับเมื่อไม่มีคนใช้ → คำขอแรกช้า 30–60 วิ · เกมไม่รอ (คิวไว้) จึงไม่กระทบผู้เล่น
3. เอา URL (`https://bck-xxxx.onrender.com`) ใส่ใน `OnlineLog.SERVER` ของเกม
4. ทดสอบ: `hurl --variable host=<url> api_test/*.hurl` → เล่นเกมเวอร์ชันเว็บบน itch (หน้า draft) 1 วัน → เช็กใน Atlas ว่ามี events เข้า

## 8. ฝั่งเกม (Godot) ที่ต้องเพิ่ม

| ไฟล์                                                 | หน้าที่                                                                                                                               |
| --------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| `Scene/UI/login.tscn` + `Scripts/UI/login.gd`       | หน้าเข้าเกม (ข้อ 2 ของแผน)                                                                                                            |
| `Scripts/Core/online_log.gd` (autoload `OnlineLog`) | `player_id` · `session_id` · `consent` · คิว `user://outbox.json` · `HTTPRequest` ส่งเป็นชุด · ลองใหม่แบบเว้นระยะ (30 วิ → 1 → 2 → 5 นาที) |
| `Scripts/Core/playlog.gd`                           | ใน `append()` เพิ่ม `OnlineLog.push(file, cols, values)` (บรรทัดเดียว)                                                                 |
| `Scripts/Core/save_game.gd`                         | หลังเขียนไฟล์ → `OnlineLog.push_save(d)` · เซฟแยกโฟลเดอร์ตาม player_id                                                                 |
| event ใหม่                                           | `day_end` (ch · day · เงิน · ชื่อเสียง · เป้าเดือน) · `quest_done` (ภารกิจข้อ 5 ของแผน) — เพื่อให้ตอบ "ถึงด่านไหน" ได้ตรง                        |

- เว็บ: `HTTPRequest` ใช้ได้บน HTML5 ถ้าเซิร์ฟเวอร์เปิด CORS · ส่งตอนปิดแท็บไม่ทัน → ส่งตอนจบวันเป็นหลัก
- เทสต์: `online_log_test` (จำลองเซิร์ฟเวอร์ล่ม → คิวไม่หาย · กลับมาแล้วส่งครบ ไม่ซ้ำ)

## 9. ลำดับทำ (backend)

| #   | งาน                                                    | ใครทำ              | เสร็จเมื่อ                      |
| --- | ------------------------------------------------------ | ------------------ | ---------------------------- |
| B1  | แก้ข้อ 6 (env · timeout · บั๊ก · CORS · token) + `/health` | ทีม backend         | hurl ผ่าน · เรียกจากหน้าเว็บอื่นได้ |
| B2  | `/save` เขียน/อ่าน Mongo จริง (`raw` + ฟิลด์ค้นหา)           | ทีม backend         | POST แล้ว GET ได้ของเดิม        |
| B3  | `/log` + `players` upsert + index                      | ทีม backend         | ส่ง 50 แถวเข้าในครั้งเดียว        |
| B4  | ขึ้น Atlas + โฮสต์                                        | ทีม backend         | URL https ใช้ได้               |
| B5  | `OnlineLog` + หน้าเข้าเกม ในเกม                          | ทีมเกม (Claude ช่วย) | `online_log_test` ผ่าน        |
| B6  | ทดสอบบน itch draft · `export_online.py`                | ทั้งทีม               | อาจารย์เห็นข้อมูลของเครื่องทดสอบ   |

## 10. เรื่องที่ต้องตกลงกัน

- token ฝังในเกม = ใครแกะเกมก็เห็น → พอสำหรับงานวิจัย แต่ไม่ใช่ความปลอดภัยจริง
- PDPA: เก็บแค่ player_id (ไม่เก็บชื่อจริง/อีเมล) · หน้า itch ต้องเขียนบอกว่าเก็บอะไร เพื่ออะไร ลบได้อย่างไร (ขอทางอีเมลทีม → ลบตาม player_id)
- ระยะเก็บข้อมูล: ลบหลังส่งเล่มโครงงาน?

## ประวัติ

| วันที่         | การเปลี่ยนแปลง                           |
| ----------- | -------------------------------------- |
| 3 ธ.ค. 2569 | ร่างแรกจากโค้ดสาขา `backend` (`5df0eb6`) |
| 4 ธ.ค. 2569 | ข้อ 3 ระบุชนิดข้อมูลทุกฟิลด์ (`chapter`/`day` คำนวณจาก `time.shift`) · ข้อ 4 แยก `player_id` ออกจาก `_id` |

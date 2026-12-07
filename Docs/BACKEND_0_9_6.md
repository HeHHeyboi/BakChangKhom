# Backend บักช่างขม — ขั้นตอนการทำงาน (ร่าง · อัปเดต 7 ธ.ค. 2569)

> ใช้คู่กับ `claude/PLAN_0_9_6.md` ข้อ 3 · โค้ดอยู่สาขา `backend` โฟลเดอร์ `backend/` (Go + MongoDB · ล่าสุด `47a2c76`)
> เอกสารนี้อธิบายว่าระบบออนไลน์ทำงานอย่างไรตั้งแต่ผู้เล่นกดเข้าเกมจนถึงอาจารย์เปิดดูข้อมูล · **ทำแล้ว:** `/health` · `POST /register` · `POST /log/{id}` · `GET`/`POST /save/{id}` เขียน-อ่าน Mongo จริง · **ยังไม่ทำ:** CORS · token (ดูข้อ 6)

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

| #   | เกิดอะไร                        | ฝั่งเกม                                                                                     | ฝั่งเซิร์ฟเวอร์                                                                                         |
| --- | ------------------------------ | ----------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| 1   | เปิดเกมครั้งแรก                   | หน้าเข้าเกม: พิมพ์ User ID หรือกด Guest (`G-` + สุ่ม 6 ตัว) · ติ๊กยินยอม · เก็บใน `user://player.cfg` | —                                                                                                  |
| 2   | เข้าเกม                         | `OnlineLog.start(player_id)` · ส่ง event `session_start`                                   | `POST /log` → หา `players` พร้อมอัปเดต `last_seen` (ไม่พบ = `404` → เกม register ใหม่) + insert `events` (พร้อม `version` · `platform` ของแต่ละแถว) |
| 3   | (ถ้ามีเซฟบนเซิร์ฟเวอร์แต่ไม่มีในเครื่อง) | ถาม "พบเซฟออนไลน์ เล่นต่อไหม"                                                                | `GET /save/{id}`                                                                                   |
| 4   | เล่นไปเรื่อย ๆ                    | `Playlog.append(...)` เขียน CSV ในเครื่องเหมือนเดิม **และ** ใส่แถวลง outbox                     | —                                                                                                  |
| 5   | ทุก 30 วิ / จบวัน / ปิดเกม         | ส่ง outbox ครั้งละ ≤ 50 แถว → สำเร็จค่อยลบออกจากคิว                                             | `POST /log/{id}` insert หลายแถวในครั้งเดียว                                                           |
| 6   | autosave                       | ส่งเซฟทั้งก้อน (ไม่ถี่กว่า 1 ครั้ง/นาที)                                                             | `POST /save/{id}` upsert                                                                           |
| 7   | ไม่มีเน็ต / เซิร์ฟเวอร์ล่ม            | คิวค้างใน `user://outbox.json` · ลองใหม่รอบหน้า · **ไม่เด้งเตือน ไม่ค้าง**                         | —                                                                                                  |
| 8   | ไม่ติ๊กยินยอม                      | เก็บในเครื่องอย่างเดียว ไม่ส่ง                                                                   | —                                                                                                  |

## 3. Endpoint

เป้าหมาย: ทุกคำขอมี header `X-Game-Token: <token>` (ค่าคงที่ในเกม · กันสแปมพื้นฐาน) · `player_id` ต้องตรง `^[A-Za-z0-9_-]{3,20}$`

> **ตอนนี้ในโค้ด (7 ธ.ค.):** ยังไม่ตรวจ `X-Game-Token` · `/save/{id}` · `/log/{id}` · `/register` (`player_id`) บังคับให้ id เป็น **UUID** (`uuid.Parse` → ไม่ใช่ → `400`) ซึ่งขัดกับ Guest `G-xxxxxx` ในข้อ 2 → ต้องตกลงกัน (ข้อ 10)

### `GET /health`

→ `200 ok` · ใช้เช็กว่าเซิร์ฟเวอร์ขึ้น (โฮสต์ฟรีบางเจ้าใช้ปลุกเครื่อง)

### `POST /register`

เกมเรียกตอนที่ผู้เล่นได้ `player_id` ครั้งแรก (ยังไม่มี id ใน `user://player.cfg`) → เซิร์ฟเวอร์ upsert `players` ด้วย `player_id` (`$setOnInsert` · คำสั่งเดียว ไม่ต้องหาก่อน):

- **ไม่พบ** → insert document ใหม่ (`first_seen` = `last_seen` = เวลาเซิร์ฟเวอร์ · `guest` / `consent` จาก body)
- **พบแล้ว** (เรียกซ้ำ id เดิม) → ไม่สร้างใหม่ · **ไม่เขียนอะไรเลย** (ค่าใน body เช่น `guest` ไม่ถูกเขียนทับ · `last_seen` อัปเดตจาก `/log`)
- **`last_seen`** = เวลาเซิร์ฟเวอร์ที่ได้รับ `POST /log` ล่าสุดของผู้เล่น — ใช้ `/log` เป็นตัวบอกว่าผู้เล่น **เล่นจริง** (แค่เปิดเกมแล้วยังไม่มี event ไม่นับ) · ค่าเริ่มต้นตอน insert = `first_seen` · `/register` ซ้ำไม่แตะค่านี้
- **ไม่รับ `platform` / `version`** — สองค่านี้เป็นของ "การเล่นแต่ละครั้ง" ไม่ใช่ของผู้เล่น (คนเดียวกันเล่นได้ทั้งเว็บและเดสก์ท็อป · เวอร์ชันเปลี่ยนได้) → ส่งไปกับ `POST /log` แล้วเก็บในแต่ละแถวของ `events` แทน เพื่อให้มีที่เก็บที่เดียว
- ตอบ `201` ทั้งสองกรณี (แยกจากสถานะไม่ได้ว่าสร้างใหม่หรือแค่อัปเดต) → เกมลองซ้ำได้อย่างปลอดภัย
- ถ้าผู้เล่นไม่ติ๊กยินยอม เกมไม่เรียก

```json
{ "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11", "guest": false, "consent": true }
```

| ฟิลด์         | ชนิด    | หมายเหตุ                     |
| ----------- | ------ | --------------------------- |
| `player_id` | string | ต้องเป็น UUID (เหมือน `/save`) |
| `guest`     | bool   | `true` = กด Guest           |
| `consent`   | bool   | ต้องเป็น `true`               |

- body ไม่เกิน 4 KB · ตรวจ body ก่อนแตะ Mongo (ผิดข้อใดข้อหนึ่ง = `400` ไม่เขียนอะไร)

| สถานะ | เมื่อ                                                                     | body                  |
| ----- | ----------------------------------------------------------------------- | --------------------- |
| `201` | สร้างผู้เล่นใหม่ หรือพบแล้ว (ไม่เขียนอะไร)                                | `{"msg":"ok"}` (JSON) |
| `400` | JSON ผิด · body เกิน 4 KB · `player_id` ไม่ใช่ UUID · `consent` ไม่ใช่ `true` | ข้อความ text           |
| `500` | Mongo error · decode ไม่ได้                                               | ข้อความ text           |

> ไม่มี `409` แล้ว — id ซ้ำถือเป็นการเรียกซ้ำที่ปลอดภัย (ร่างก่อนหน้าให้ตอบ `409`)

### `POST /log/{player_id}`

```json
{
  "session_id": "s-20261203-1a2b",
  "version": "0.9.6-beta1",
  "platform": "web",
  "events": [
    { "file": "session", "timestamp": "2026-12-03T20:15:00+07:00", "chapter": 1, "day": 2,
      "data": { "kind": "start" } },
    { "file": "repair",  "timestamp": "2026-12-03T20:21:13+07:00", "chapter": 1, "day": 2,
      "data": { "part": "part_ram", "score": 85, "stars": 2, "gave_up": false } }
  ]
}
```

| ฟิลด์                  | ชนิด                            | ตัวอย่าง                              | หมายเหตุ                                                                                                          |
| -------------------- | ------------------------------ | ----------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| `session_id`         | string                         | `"s-20261203-1a2b"`                 | เกมสุ่มตอนเข้าเกมแต่ละครั้ง                                                                                            |
| `version`            | string                         | `"0.9.6-beta1"`                     | **เวอร์ชันเกม** (คนละอย่างกับ `version` ของเซฟที่เป็นตัวเลข) · เซิร์ฟเวอร์คัดลอกลงทุกแถวใน `events` · ห้ามว่าง                  |
| `platform`           | string                         | `"web"`                             | `web` · `windows` · `linux` · `mac` · คัดลอกลงทุกแถวใน `events` · ค่าอื่น = `400` (ย้ายมาจาก `/register`)              |
| `events`             | array of object                | —                                   | 1–50 แถว                                                                                                         |
| `events[].file`      | string                         | `"repair"`                          | ชื่อไฟล์ CSV เดิมของ Playlog (`session` · `repair` · `city` · `ending` · `events` · `learn_log` …) → ไม่ต้องคิดรูปแบบใหม่ |
| `events[].timestamp` | string (RFC 3339 **ต้องมี timezone**) | `"2026-12-03T20:21:13+07:00"`             | เวลาในเครื่องผู้เล่นพร้อมโซนเวลา (`+07:00` หรือ `Z`) · เซิร์ฟเวอร์ parse เป็นวันที่ (BSON date) · ผิดรูปแบบหรือไม่มี = `400` ทั้งชุด (ข้อความบอกลำดับแถว) ไม่เขียนอะไร                                                                                                  |
| `events[].chapter`        | int                            | `1`                                 | บท 1–12 (= เดือนในเกม) · คีย์ต้องชื่อ `chapter` (ไม่ใช่ `ch`) — เกมแก้ให้ส่ง `chapter` แล้ว (`online_log.gd`)                                                                                            |
| `events[].day`       | int                            | `2`                                 | วันเปิดร้านในบท 1–4                                                                                                 |
| `events[].data`      | object                         | `{"part": "part_ram", "score": 85}` | คอลัมน์ของแถวนั้น · ค่าเป็น string / int / float / bool · เซิร์ฟเวอร์ไม่บังคับโครง (เก็บตามที่ส่งมา)                             |

- body ไม่เกิน 256 KB (`http.MaxBytesReader` · `maxByteReader` = 256,000 ไบต์) → เกินตอบ `400` `JSON Error: ... http: request body too large` (ไม่ใช่ `413` · ข้อความมาจากขั้นอ่าน JSON) · events ไม่เกิน 50
- ลำดับตรวจ (ผิดข้อใด = `400` ไม่แตะ Mongo): `id` เป็น UUID → ขนาด body + JSON ถูกต้อง → `version` ไม่ว่าง → `platform` เป็น `web` · `windows` · `linux` · `mac` → `events` 1–50 แถว → `events[].timestamp` ทุกแถวเป็น RFC 3339 → หา `players` ด้วย `player_id` (ไม่พบ = `404`) → `InsertMany`
- **ไม่ตรวจ:** `session_id` · `file` · `data` (เก็บตามที่ส่งมา) · คีย์ที่ไม่รู้จักถูกข้ามเงียบ ๆ
- แต่ละแถวที่ insert ได้ `player_id` (จาก path) · `session_id` · `version` · `platform` (จาก body ระดับชุด) · `received_at` = เวลาเซิร์ฟเวอร์ตอนสร้างแถว
- `/log` อัปเดต `players.last_seen` = เวลาเซิร์ฟเวอร์ ด้วย `FindOneAndUpdate` (หา player + ตั้งค่าในคำสั่งเดียว ไม่ upsert) ก่อน `InsertMany` — ทำหลังผ่านการตรวจ body เท่านั้น · ถ้า insert พังทีหลัง `last_seen` ก็ถูกอัปเดตไปแล้ว
- `InsertMany` ไม่ใช่ transaction — ถ้าพังกลางชุด แถวก่อนหน้าที่เข้าไปแล้วยังอยู่ · เกมส่งชุดเดิมซ้ำเมื่อได้ `5xx` → อาจมีแถวซ้ำ (ยังไม่มี key กันซ้ำ)

| สถานะ | เมื่อ | body |
| ----- | ----- | ---- |
| `201` | insert สำเร็จ | `{"inserted": 2}` (`inserted`: int · JSON) |
| `400` | `id` ไม่ใช่ UUID · body เกิน 256 KB · JSON ผิด · `version` ว่าง · `platform` ไม่รู้จัก · `events` ว่างหรือเกิน 50 · `timestamp` ไม่ใช่ RFC 3339 | ข้อความ text |
| `404` | ไม่มี `players` ของ `player_id` นี้ (ยังไม่ `/register`) → เกม register ใหม่แล้วส่งซ้ำ | `Event CRUD: Player with id '<id>' doesn't exist` |
| `500` | Mongo error ตอนหา/อัปเดต player (text) · `InsertMany` ผิดพลาด | ข้อความ text · หรือ `{"error": "..."}` (JSON) |

> ร่างเดิมเขียนว่าตอบ `200` — โค้ดตอบ `201` (`http.StatusCreated`) · เกมรับ 2xx ทั้งคู่ จึงใช้ตามโค้ด

### `POST /save/{player_id}`

- body = JSON จาก `SaveGame.save()` ทั้งก้อน (VERSION 11 · ตัวอย่างใน `api_test/save_data.hurl` ใช้ 12)
- เซิร์ฟเวอร์ **เก็บทั้งก้อน** (เป็น string ในฟิลด์ `raw`) + ดึงฟิลด์ไว้ค้นหา:

| ฟิลด์ที่ดึง         | ชนิด                                 | มาจากใน body          | หมายเหตุ                                                                                                                                        |
| -------------- | ----------------------------------- | --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| `version`      | int                                 | `version`             | เวอร์ชันรูปแบบเซฟ (ตอนนี้ 11)                                                                                                                       |
| `saved_at`     | string (RFC 3339 **ต้องมี timezone**) | `saved_at`            | `"2026-12-03T10:15:42Z"` · เซิร์ฟเวอร์ใช้ `time.RFC3339` parse → ไม่มี `Z`/offset จะ parse ไม่ผ่าน (เกมต้องส่งแบบนี้) · เก็บเป็นวันที่ใน `search_field.save_at` |
| `chapter`      | int (1–12)                          | คำนวณจาก `time.shift` | `(shift-1)/4 + 1`                                                                                                                              |
| `day`          | int (1–4)                           | คำนวณจาก `time.shift` | `(shift-1)%4 + 1` · **ไม่มี `day` ใน body ตรง ๆ** (`time.shift` = ลำดับวันเปิดร้านตั้งแต่ 1–48)                                                         |
| `money`        | int                                 | `game.money`          | บาท                                                                                                                                            |
| `reputation`   | int                                 | `game.reputation`     |                                                                                                                                                |
| `rank_level`   | int                                 | `game.rank_level`     |                                                                                                                                                |
| `playtime_sec` | int                                 | `game.playtime_sec`   | วินาที                                                                                                                                           |
| `ending`       | string                              | `game.ending`         | `""` = ยังไม่จบเกม                                                                                                                               |

- upsert ด้วย `FindOneAndReplace` filter `{player_id: <id>}` → POST ซ้ำ id เดิม = **แทนที่เซฟเดิมทั้งก้อน** (ไม่สร้างแถวใหม่ · ไม่ชน unique index)
- ตอบ:

| สถานะ | เมื่อ                                                                                       | body                  |
| ----- | ----------------------------------------------------------------------------------------- | --------------------- |
| `201` | บันทึกสำเร็จ (ทั้งสร้างใหม่และแทนที่)                                                              | `{"msg":"ok"}` (JSON) |
| `400` | `id` ว่าง/ไม่ใช่ UUID · อ่าน body ไม่ได้ · body เกิน 2 MB · JSON ไม่ถูกต้อง · `saved_at` parse ไม่ได้ | ข้อความ text           |
| `500` | Mongo error                                                                               | ข้อความ text           |

- body ไม่เกิน 2 MB (`http.MaxBytesReader` · `limixBody` = 2,048,000 ไบต์) → เกินตอบ `400` `the request's body must not exceed 2 MB` (ไม่ใช่ `413`)

### `GET /save/{player_id}`

คืน **JSON เซฟตัวเดิมที่ POST ไว้** (`raw` ส่งออกตรง ๆ ผ่าน `writeRawJSONResponse` — ไม่ห่อเป็น string ซ้ำ) พร้อม `Content-Type: application/json`

| สถานะ | เมื่อ                       | body                                |
| ----- | ------------------------- | ----------------------------------- |
| `200` | พบเซฟ                     | JSON เซฟทั้งก้อน (เช่น `$.game.money`)  |
| `400` | `id` ว่าง/ไม่ใช่ UUID        | ข้อความ text                         |
| `404` | ไม่มีเซฟของ `player_id` นี้   | `Can't find user data with id <id>` |
| `500` | Mongo error · decode ไม่ได้ | ข้อความ text                         |

## 4. ข้อมูลใน MongoDB (database `bak_chang_khom`)

ทุก collection ใช้ `_id` เป็น ObjectID ที่ MongoDB สร้างให้ · `player_id` (string) เป็นฟิลด์แยกต่างหาก ใช้เป็นกุญแจของผู้เล่น (upsert / ค้นหา)

| collection | 1 document =    | ฟิลด์หลัก (ชนิด)                                                                                                                                                                                                                                                                                     | index                                                                                                                     |
| ---------- | --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------- |
| `players`  | ผู้เล่น 1 คน       | `_id` (ObjectID) · `player_id` (string) · `guest` (bool) · `first_seen` (date) · `last_seen` (date · เวลาที่ได้รับ `/log` ล่าสุด) · `consent` (bool)                                                                                                                                                                           | `player_id_unique` = `{player_id}` unique (สร้างตอนเริ่มเซิร์ฟเวอร์ · `POST /register` insert ตอนไม่พบ · พบแล้วไม่ทำอะไร · `last_seen` อัปเดตจาก `POST /log`) |
| `events`   | event 1 แถว     | `_id` (ObjectID) · `player_id` (string) · `session_id` (string) · `version` (string · เวอร์ชันเกม) · `platform` (string) · `file` (string) · `timestamp` (date · parse จาก RFC 3339) · `chapter` (int) · `day` (int) · `data` (object) · `received_at` (date · เวลาเซิร์ฟเวอร์)                                               | `event_index` = `{player_id, timestamp}` (ไม่ unique) · `file_index` = `{file}` (สร้างตอนเริ่มเซิร์ฟเวอร์)                                                                                       |
| `saves`    | เซฟล่าสุดของ 1 คน | `_id` (ObjectID) · `player_id` (string · UUID) · `search_field` (object: `version` int · `chapter` int · `day` int · `save_at` date · `play_time` int · `ending` string · `money` int · `reputation` int · `rank_level` int) · `raw` (**string** · เซฟทั้งก้อน) · `update_at` (date · เวลาเซิร์ฟเวอร์) | `player_id_unique` = `{player_id}` unique (สร้างตอนเริ่มเซิร์ฟเวอร์) · `{chapter, day}` ยังไม่ทำ                                  |

> upsert `players` / `saves` ด้วย filter `{player_id: <id>}` (ไม่ใช้ `_id`) · `players` กับ `saves` ผูกกันด้วย `player_id`
>
> `players` เก็บแค่ตัวตน (ไม่มี `platform` / `version`) · เวอร์ชันและแพลตฟอร์มอยู่ที่ `events` ที่เดียว → "ตอนนี้เล่นบนอะไร" = ดู event ล่าสุดของผู้เล่น · `saves` ยังเป็น 1 คน 1 อัน ถ้า user ID เดียวกันเข้าจากเว็บและเดสก์ท็อป เซฟจะทับกัน (ตัวหลังสุดชนะ)
>
> เก็บเซฟเป็น `raw` ทั้งก้อน ไม่แปลงเป็น struct ทุกฟิลด์ เพื่อให้เกมเปลี่ยนรูปแบบเซฟ (v12, v13 …) ได้โดยไม่ต้องแก้ Go ทุกครั้ง · struct ที่ใช้จริงอยู่ `crud/saves_dto.go` (`Save` · `SearchField` เก็บลง Mongo · `SaveReqBody` อ่านเฉพาะฟิลด์ที่ต้องดึง)
>
> **ต่างจากร่างเดิม:** ฟิลด์ค้นหาซ้อนอยู่ใน `search_field` (ไม่แบน) · ชื่อ `save_at` / `play_time` / `update_at` (ร่างเดิม `saved_at` / `playtime_sec` / `updated_at`) · `raw` เป็น string ไม่ใช่ object → ค้นใน Atlas ใช้ `search_field.*` · ถ้าจะ query ลึกเข้าไปในเซฟต้อง parse `raw` เอง
>
> **Index:** ถ้า dev database เคยมี index `player_id_1` (ชื่ออัตโนมัติจากเวอร์ชันก่อน) เซิร์ฟเวอร์จะ panic ตอนเริ่ม (`IndexOptionsConflict` รหัส 85) → `db.saves.dropIndex("player_id_1")` ครั้งเดียว · ถ้าจะเปลี่ยนตัวเลือกของ index ในอนาคต อย่า drop ทุกครั้งที่เริ่ม → สร้าง index ใหม่ชื่อใหม่แล้วค่อย drop อันเก่า (ใช้ได้ใน MongoDB 7.3+; รุ่นเก่ากว่านั้น key เดิมชื่อใหม่ไม่ได้ ต้อง drop ก่อน) · `events` ไม่ใช้ unique เพราะ `timestamp` ละเอียดแค่วินาที แถวของผู้เล่นคนเดียวกันเวลาเดียวกันได้ (เช่นตอนจบวันเกมเขียนหลายไฟล์พร้อมกัน) · ถ้าเคยรันเซิร์ฟเวอร์รุ่นที่สร้าง index ชื่อ `event_unique` (unique บน `{player_id, timestamp}`) ไว้แล้ว สร้าง `event_index` ซ้ำ key ไม่ได้ เซิร์ฟเวอร์จะ panic ตอนเริ่ม → `db.events.dropIndex("event_unique")` ครั้งเดียว

## 5. อาจารย์ดูข้อมูลอย่างไร

| คำถาม                  | ดูจาก                                                                 |
| ---------------------- | -------------------------------------------------------------------- |
| แต่ละคนไปถึงไหน          | `saves` เรียงตาม `search_field.chapter`, `search_field.day` · หรือ event `day_end` ล่าสุดของแต่ละคน |
| เลิกเล่นตรงไหน           | event สุดท้ายของแต่ละคน (`events.received_at` ล่าสุด) · `players.last_seen` = เวลาที่ได้รับ `/log` ล่าสุด (เกมส่งทุก 30 วิขณะเล่น) ใช้ดูว่าผู้เล่นยังกลับมาเล่นอยู่ไหม                           |
| เล่นนานเท่าไร            | `saves.search_field.play_time` · หรือรวมจาก `session`                           |
| ซ่อมได้ดีแค่ไหน / ติดตรงไหน | events `file = repair` (คะแนน · ดาว · ยอมแพ้)                         |
| ตอบคำถามถูกกี่ข้อ          | events `learn_log`                                                   |

- **ง่ายสุด:** เปิด MongoDB Atlas → Data Explorer (ให้สิทธิ์อาจารย์ดูอย่างเดียว)
- **เอาไปวิเคราะห์:** `Tools/export_online.py` (ทำเพิ่ม) ดึงจาก Mongo → ไฟล์ CSV ชื่อเดียวกับที่ `merge_playlog.py` อ่านอยู่แล้ว → ใช้ t-test ชุดเดิมได้เลย

## 6. สถานะสาขา `backend` ตอนนี้ (7 ธ.ค.)

| ส่วน             | มีแล้ว                                                                                                                                                                                                             | ยังขาด                                                                                                                                        |
| --------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| โครงเซิร์ฟเวอร์    | `main.go` · graceful shutdown · `Router` (GET/POST/…) · ต่อ Mongo · สร้าง collection `saves`/`players`/`events` ถ้ายังไม่มี (ไม่ล้มถ้ามีแล้ว) · `GET /health` → `200 ok` · interface `CRUD` (`crud/crud.go`) ให้ save/player/event ลงทะเบียน route แบบเดียวกัน · `database/client.go` (ต่อ/ปิด Mongo)                                                    | `Ping` หลังต่อ                                                                                                                                 |
| `/save/{id}`    | `POST` ตรวจ UUID + parse `saved_at` → upsert (`raw` + `search_field`) · `GET` คืน JSON เดิม · unique index `player_id_unique` · `saved_at` ผิดรูปตอบ `400` · `MaxBytesReader` 2 MB                                   | index `{chapter, day}`                                                                                                                       |
| `/register`     | `POST` ตรวจ UUID · consent (ไม่รับ platform/version แล้ว) → upsert `players` ด้วย `$setOnInsert` (ไม่พบ insert · `first_seen`=`last_seen` · พบแล้วไม่เขียนอะไร) · ตอบ `201` ทั้งคู่ · unique index `player_id_unique`        | `api_test/register.hurl`: ครั้งแรก `201` → id ซ้ำ `201` → เคส `400` (id ไม่ใช่ UUID · consent · JSON พัง) |
| `/log/{id}`     | `POST` ตรวจ UUID · `MaxBytesReader` 256 KB · JSON · `version` · `platform` (`web`/`windows`/`linux`/`mac`) · events 1–50 · `timestamp` RFC 3339 → date → หา `players` (ไม่พบ `404`) → `InsertMany` ลง `events` (`version` · `platform` · `received_at` ต่อแถว) · ตอบ `201 {"inserted": n}` · index `event_index` + `file_index` (ไม่ unique) · **`players.last_seen` อัปเดตทุก `/log` (`FindOneAndUpdate`) — เสร็จ 7 ธ.ค.** · `api_test/log.hurl`                                                                                                                                                                                                                | insert ไม่ atomic (ส่งซ้ำอาจได้แถวซ้ำ)                                                                                          |
| response helper | `crud/util.go`: `writeResponse` (text) · `writeErrorResponse` (text + log) · `writeJSONResponse` (marshal `any`) · `writeRawJSONResponse` (string ที่เป็น JSON อยู่แล้ว) · `M` = `map[string]any`                      | —                                                                                                                                            |
| ค่าตั้ง            | `GetEnvVar` (`get_env.go`) อ่าน `.env` ก่อน (ตัด `\r`/ช่องว่าง · ข้ามบรรทัดว่าง/`#` · ไม่มีไฟล์ก็ไม่เตือน) แล้ว fallback `os.Getenv` (โฮสต์ใช้ env var) · พอร์ตจาก `PORT` ถ้าไม่มีใช้ `8081` (`DEFAULT_PORT`) · ต้องมี `MONGODB_URI`     | `GAME_TOKEN` · `ALLOW_ORIGIN` (ไว้ทำพร้อม CORS / token)                                                                                        |
| เว็บ             | —                                                                                                                                                                                                                | **CORS** (`OPTIONS` + `Access-Control-Allow-Origin/Headers/Methods`) — ไม่มีแล้วเกมบน itch ยิงไม่ได้                                               |
| ความปลอดภัย      | ตรวจ `id` เป็น UUID · `MaxBytesReader` 2 MB (`POST /save`) · 256 KB (`POST /log`) · 4 KB (`POST /register`)                                                                                                                                                        | `X-Game-Token` · จำกัดอัตรา (ถ้าทำทัน)                                                                    |
| เวลา            | `ReadHeaderTimeout` 5 วิ · Read/Write 15 วิ · Idle 30 วิ                                                                                                                                                            | —                                                                                                                                            |
| บั๊กเล็ก           | `set` ตอบ 400 ถูกแล้ว (ใช้ `writeErrorResponse`) · `get` มี `return` หลัง id ผิดรูปแล้ว · `go mod tidy` แล้ว (ตัด `mongo-driver` v1 ออกจาก `go.mod`/`go.sum`) · `get` เช็ก error ด้วย `errors.Is(err, mongo.ErrNoDocuments)` | —                                                                                                                                            |
| ทดสอบ           | `api_test/save_data.hurl`: GET 404 → POST 201 → GET 200 → POST ซ้ำ (ค่าใหม่) 201 → GET 200 (บล็อก `[Asserts]` เทียบค่าใหม่ ยัง comment ไว้) · `api_test/register.hurl` · `api_test/log.hurl` (17 request: ชุดปกติ · เวลาเดียวกัน · 50 แถว · 51 แถว · events ว่าง · platform ผิด · version ว่าง · id ผิด · JSON พัง · ยังไม่ `/register` → 404 · `mac` · `linux` · อีกเครื่อง · `timestamp` ไม่มี timezone / ไม่ใช่วันที่ / หายไป → 400) · ทั้ง 3 ไฟล์ใช้ id สุ่มจาก `newUuid` (ต้อง Hurl 6.0+) → รันซ้ำได้ · **รันกับ backend + Mongo จริงแล้ว 7 ธ.ค. ผ่านทั้ง 24 request** (ก่อนเพิ่ม `timestamp` RFC 3339 — ฉบับปัจจุบันตรวจกับ handler แล้ว แต่ยังไม่ได้รันซ้ำกับ Mongo จริง)                                                                               | เปิด `[Asserts]` · token ผิด · id ผิดรูป · body ใหญ่เกิน 2 MB (`/save`) / 256 KB (`/log`) · `last_seen` อ่านผ่าน API ไม่ได้ ต้องเช็กใน Atlas · `saved_at` ผิดรูป (ควรได้ 400)                                           |

## 7. ขึ้นเซิร์ฟเวอร์จริง

1. **MongoDB Atlas** (ฟรี M0): สร้าง cluster → user สำหรับเซิร์ฟเวอร์ (readWrite) + user สำหรับอาจารย์ (read) → Network Access อนุญาต IP ของโฮสต์ (หรือ 0.0.0.0/0 ถ้าโฮสต์ไม่มี IP คงที่)
2. **โฮสต์ Go** ที่ให้ HTTPS ฟรี เช่น Render / Railway / Fly.io → ตั้ง env `MONGODB_URI` · `GAME_TOKEN` · `ALLOW_ORIGIN` · (`PORT` โฮสต์ใส่ให้)
   - โฮสต์ฟรีบางเจ้าหลับเมื่อไม่มีคนใช้ → คำขอแรกช้า 30–60 วิ · เกมไม่รอ (คิวไว้) จึงไม่กระทบผู้เล่น
3. เอา URL (`https://bck-xxxx.onrender.com`) ใส่ใน `OnlineLog.SERVER` ของเกม
4. ทดสอบ: ไฟล์ใน `api_test/` ใส่ `http://localhost:8081` ตายตัว (ยังไม่มีตัวแปร `host`) → รันกับเครื่องตัวเองด้วย `hurl --test api_test/*.hurl` · ถ้าจะยิงโฮสต์จริงต้องแก้ URL ในไฟล์ก่อน → เล่นเกมเวอร์ชันเว็บบน itch (หน้า draft) 1 วัน → เช็กใน Atlas ว่ามี events เข้า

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

| #   | งาน                                                    | ใครทำ              | เสร็จเมื่อ                                                                                                                                              |
| --- | ------------------------------------------------------ | ------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| B1  | แก้ข้อ 6 (env · timeout · บั๊ก · CORS · token) + `/health` | ทีม backend         | hurl ผ่าน · เรียกจากหน้าเว็บอื่นได้ · **ทำแล้ว:** timeout · บั๊ก `set`/`get` · `/health` · env (`\r` · fallback `os.Getenv` · `PORT`) · **เหลือ:** CORS · token |
| B2  | `/save` เขียน/อ่าน Mongo จริง (`raw` + ฟิลด์ค้นหา)           | ทีม backend         | POST แล้ว GET ได้ของเดิม · **เสร็จ 5 ธ.ค.** (`a34f35b`)                                                                                                  |
| B3  | `/log` + index (ไม่ upsert `players` แล้ว — `/register` เป็นคนสร้างผู้เล่น)                      | ทีม backend         | ส่ง 50 แถวเข้าในครั้งเดียว · **เสร็จ 7 ธ.ค.** (`ca782aa` · `47a2c76` จำกัด body 256 KB · `log.hurl` ผ่านกับ Mongo จริง)                                                                                                                                |
| B4  | ขึ้น Atlas + โฮสต์                                        | ทีม backend         | URL https ใช้ได้                                                                                                                                       |
| B5  | `OnlineLog` + หน้าเข้าเกม ในเกม                          | ทีมเกม (Claude ช่วย) | `online_log_test` ผ่าน                                                                                                                                |
| B6  | ทดสอบบน itch draft · `export_online.py`                | ทั้งทีม               | อาจารย์เห็นข้อมูลของเครื่องทดสอบ                                                                                                                           |

## 10. เรื่องที่ต้องตกลงกัน

- **รูปแบบ `player_id`:** เซิร์ฟเวอร์ตอนนี้ (`/register` · `/log` · `/save`) รับเฉพาะ UUID แต่แผนฝั่งเกมคือ User ID ที่ผู้ใช้พิมพ์เอง (เช่น `S01`) หรือ Guest `G-xxxxxx` → เลือกอย่างใดอย่างหนึ่ง: (ก) เกมสร้าง UUID เก็บใน `user://player.cfg` แล้วโชว์ชื่อเล่นแยก หรือ (ข) ผ่อนเซิร์ฟเวอร์ให้รับ `^[A-Za-z0-9_-]{3,20}$`
- **รูปแบบ `saved_at`:** เซิร์ฟเวอร์ต้องการ RFC 3339 มี timezone (`...Z`) · ต้องเช็กว่า `SaveGame.save()` ฝั่งเกมส่งแบบนี้ ไม่งั้น POST จะล้ม
- **คีย์บทใน `/log`:** ยึดตามเซิร์ฟเวอร์ = `chapter` (เอกสารนี้เป็นตัวอธิบาย ฝั่งเกมปรับตาม) · เกมแก้แล้วตั้งแต่ 7 ธ.ค. · คีย์ที่ไม่รู้จักเซิร์ฟเวอร์ข้ามเงียบ ๆ ถ้าส่งผิดชื่อบทจะกลายเป็น 0 โดยไม่มี error → `log.hurl` ใช้ `chapter` ตามเกม · แถวที่ค้างใน `user://outbox.json` ของเครื่องทดสอบก่อนแก้ยังเป็นคีย์ `ch`
- **รูปแบบ `events[].timestamp`:** ต้องเป็น RFC 3339 มี timezone เหมือน `saved_at` · เซิร์ฟเวอร์ parse แล้วเก็บเป็น BSON date (query ช่วงเวลาได้) · เกมแก้แล้วให้ต่อโซนเวลาเครื่อง (`_zone_suffix()` ใน `online_log.gd`) · **เกมรุ่นเก่าที่ส่งไม่มี timezone จะได้ `400` ทั้งชุดและเกมทิ้งชุดนั้น** → ต้องอัปเดตเกมพร้อมเซิร์ฟเวอร์ · แถวที่ค้างใน `user://outbox.json` ของเครื่องทดสอบก่อนแก้ก็ไม่มี timezone จึงถูกทิ้งเช่นกัน · แถวใน `events` ที่ insert ก่อนเปลี่ยน `timestamp` ยังเป็น string (query ด้วยวันที่ไม่เจอ) → ลบแถวทดสอบทิ้งหรือแปลงครั้งเดียว
- token ฝังในเกม = ใครแกะเกมก็เห็น → พอสำหรับงานวิจัย แต่ไม่ใช่ความปลอดภัยจริง
- PDPA: เก็บแค่ player_id (ไม่เก็บชื่อจริง/อีเมล) · หน้า itch ต้องเขียนบอกว่าเก็บอะไร เพื่ออะไร ลบได้อย่างไร (ขอทางอีเมลทีม → ลบตาม player_id)
- ระยะเก็บข้อมูล: ลบหลังส่งเล่มโครงงาน?

## ประวัติ

| วันที่         | การเปลี่ยนแปลง                                                                                                                                                                                                                                                                                                            |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 3 ธ.ค. 2569 | ร่างแรกจากโค้ดสาขา `backend` (`5df0eb6`)                                                                                                                                                                                                                                                                                  |
| 4 ธ.ค. 2569 | ข้อ 3 ระบุชนิดข้อมูลทุกฟิลด์ (`chapter`/`day` คำนวณจาก `time.shift`) · ข้อ 4 แยก `player_id` ออกจาก `_id`                                                                                                                                                                                                                        |
| 5 ธ.ค. 2569 | ปรับให้ตรงโค้ด `a34f35b`: `/save` เขียน-อ่าน Mongo จริง (`GET` คืน raw JSON) · ข้อ 3 เพิ่มตารางสถานะตอบกลับ + `saved_at` เป็น RFC 3339 + `id` ต้องเป็น UUID · ข้อ 4 โครง `saves` จริง (`search_field` · `raw` เป็น string · index `player_id_unique`) + หมายเหตุย้าย index · ข้อ 6 อัปเดตสถานะ · ข้อ 10 เพิ่มเรื่องรูปแบบ `player_id` / `saved_at` |
| 6 ธ.ค. 2569 | ข้อ 6/9: ทำ "ค่าตั้ง" เสร็จ — `GetEnvVar` ตัด `\r` · fallback `os.Getenv` · พอร์ตจาก `PORT` (ค่าเริ่มต้น 8081)                                                                                                                                                                                                                     |
| 6 ธ.ค. 2569 | ข้อ 3/6: `POST /save` จำกัด body 2 MB (`MaxBytesReader` → `400`) · `saved_at` ผิดรูปตอบ `400` แทน `500` · `go mod tidy` ตัด `mongo-driver` v1                                                                                                                                                                                |
| 6 ธ.ค. 2569 | ข้อ 3/4/6: เพิ่ม `POST /register` (ไม่พบ `player_id` → insert `players` · พบแล้ว → อัปเดต `last_seen` · ตอบ `201` ทั้งคู่ ไม่มี `409`) + unique index `player_id_unique` ของ `players`                                                                                                                                              |
| 7 ธ.ค. 2569 | ข้อ 3/4: เปลี่ยน `events[].ts` เป็น `events[].timestamp` · ย้าย `platform` / `version` ออกจาก `POST /register` และ collection `players` ไปเก็บในแต่ละแถวของ `events` (มาจาก body ของ `/log`) เพื่อมีที่เก็บที่เดียว · ลบเคส `400` ของ platform/version · ฝั่งเกม `register_body()` ไม่ส่งสองค่านี้แล้ว |
| 7 ธ.ค. 2569 | ปรับให้ตรงโค้ด `474d754`: เพิ่ม `POST /log/{id}` (ตรวจ UUID · version · platform · events 1–50 → หา `players` ไม่พบ `404` → `InsertMany` ตอบ `201 {"inserted": n}` ไม่ใช่ `200`) · `events` ใช้คีย์ `chapter` (เกมปรับจาก `ch` ให้ตรง) · index `event_index` / `file_index` ไม่ unique · ข้อ 5 ชี้ฟิลด์ `search_field.*` ของ `saves` · ข้อ 6/9/10 อัปเดตสถานะ · เพิ่ม `api_test/log.hurl` |
| 7 ธ.ค. 2569 | `players.last_seen` อัปเดตจาก `POST /log` (`FindOneAndUpdate` หา player + ตั้ง `last_seen` ในคำสั่งเดียว) แทน `POST /register` ซึ่งไม่เขียนอะไรเมื่อ id ซ้ำ · ข้อ 6 ติ๊กเสร็จ · `last_seen` = ผู้เล่นเล่นจริง (มี `/log`) ไม่นับแค่เปิดเกม · `/register` ใช้ upsert (`$setOnInsert`) แทนการหาก่อนแล้วค่อย insert |
| 7 ธ.ค. 2569 | ปรับให้ตรงโค้ด `47a2c76`: `POST /log` จำกัด body 256 KB (`MaxBytesReader` · เกิน = `400` `JSON Error: ... request body too large`) · ข้อ 6 ย้าย 256 KB ไปช่อง "มีแล้ว" · `api_test/*.hurl` ทั้ง 3 ไฟล์ใช้ `newUuid` รันซ้ำได้ และรันกับ backend + Mongo จริงผ่านทั้ง 24 request · ข้อ 9 B3 ติ๊กเสร็จ |
| 7 ธ.ค. 2569 | `events[].timestamp` ต้องเป็น RFC 3339 มี timezone — เซิร์ฟเวอร์ parse เป็น `time.Time` เก็บเป็น BSON date (ผิดรูปแบบ/ไม่มี = `400` ทั้งชุด บอกลำดับแถว) · เกมต่อโซนเวลาให้ timestamp ของ event เหมือน `saved_at` · `log.hurl` เพิ่มเคส timestamp ไม่มี timezone / ไม่ใช่วันที่ / หายไป (17 request) · ข้อ 3/4/6/10 อัปเดต                                          |

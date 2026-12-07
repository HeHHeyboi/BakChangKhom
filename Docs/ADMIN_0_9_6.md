# หน้าสรุปผลสำหรับแอดมิน (backend `/admin`) — 0.9.6 · 7 ธ.ค. 2569

> **อัปเดต 7 ธ.ค. ค่ำ:** ปรับให้เข้ากับ backend ของเพื่อนหลัง merge (`backend/admin/`) — platform/version อ่านจาก event ล่าสุดของผู้เล่น (ไม่อยู่ใน players แล้ว) · event เรียงตาม `timestamp` (BSON date) · แสดง `chapter`/`day` · `user_id` ยังว่างจนกว่า `/register` จะรับ user_id

> สำหรับอาจารย์/ทีม · หน้าเว็บอยู่ในไบนารี backend (`backend/admin/index.html` ฝังด้วย `go:embed`) · อ่านอย่างเดียว ไม่เขียน Mongo
> ฝั่งผู้เล่นมีหน้า "ความก้าวหน้าของฉัน" ในเกมแยกต่างหาก (เมนูหลัก → ปุ่มปฏิทิน)

## ตั้งค่า
- env `ADMIN_KEY=<รหัสยาว ๆ>` (ใน `.env` หรือ env ของโฮสต์) · **ว่าง = API แอดมินปิด (503)**
- เปิด `https://<โฮสต์>/admin` → ใส่รหัส → ดูข้อมูล (รหัสเก็บใน sessionStorage ของแท็บนั้น · ปิดแท็บ = ต้องใส่ใหม่)
- ใช้ https เท่านั้นตอนขึ้นจริง (รหัสวิ่งใน header `X-Admin-Key`)

## Endpoint
| method | path | ต้องมีรหัส | คืน |
|---|---|---|---|
| GET | `/admin` | ไม่ | หน้าเว็บ |
| GET | `/admin/api/summary` | `X-Admin-Key` | ภาพรวม (ด้านล่าง) |
| GET | `/admin/api/player/{id}` | `X-Admin-Key` | `player` · `save` (เซฟทั้งก้อน parse แล้ว) · `save_meta` · `events` ล่าสุด 200 แถว · `id` = player_id หรือ user_id |

`/admin/api/summary`:
```json
{ "generated_at": "...",
  "totals": { "players": 20, "guests": 2, "with_save": 20, "finished": 1, "active_7d": 14, "stopped": 6, "play_time": 193500 },
  "chapters": [0, 3, 0, 2, ...],      // index 1–12 = ยังไม่จบเกมและอยู่บทนั้น
  "stopped_at": [0, 1, 0, 2, ...],    // ในนั้นมีกี่คนที่ไม่เข้าเกิน 7 วัน
  "endings": { "stay": 1 }, "platforms": { "web": 8 },
  "event_files": { "repair": 640, "learn_log": 210 },   // นับจาก collection events
  "quiz": { "right": 151, "total": 210 },                // events file = learn_log · data.correct
  "players": [ { "player_id", "user_id", "guest", "platform", "version", "first_seen", "last_seen",
                 "has_save", "chapter", "day", "play_time", "money", "reputation", "rank_level", "ending", "idle", "events" } ] }
```
- `idle` = ไม่มีความเคลื่อนไหว (players.last_seen / saves.update_at) เกิน 7 วัน และยังไม่จบเกม → "หยุดกลางทาง"
- ผู้เล่นที่มีเซฟแต่ไม่มีใน `players` (เวอร์ชันก่อน /register) ก็แสดง
- `platform` · `version` = ของ event ล่าสุด (`events`) · `user_id` อ่านจาก `players.user_id` (ต้องเพิ่มตาม `Docs/LOGIN_0_9_6.md` ข้อ 3) · ไม่มีจะโชว์ player_id 8 ตัวแรก

## หน้าเว็บมีอะไร
1. การ์ดตัวเลข 6 ใบ: ผู้เล่นทั้งหมด · เล่นใน 7 วัน · จบเกม · หยุดกลางทาง · เวลาเล่นเฉลี่ย · คำถามความรู้ถูก %
2. กราฟแท่ง "ผู้เล่นที่ยังไม่จบเกมอยู่บทไหน" (ม.ค.–ธ.ค.) แยกสีกำลังเล่น/หยุดเล่น + ชี้ดูตัวเลข → **ตอบคำถาม "ถึงด่านไหน / เลิกตรงไหน"**
3. ฉากจบ · แพลตฟอร์ม · จำนวน event ตามไฟล์
4. ตารางผู้เล่น: ค้นหา · กรอง (กำลังเล่น/หยุด/จบ) · กดหัวคอลัมน์เรียง · ดาวน์โหลด CSV (เปิดใน Excel ได้ ภาษาไทยไม่เพี้ยน)
5. กดแถว → แผงขวา: เซฟล่าสุด (งานซ่อม · ซ่อมผ่านแต่ละส่วน · คำถามถูก · เป้าเดือน ✓✗) + event ล่าสุด

## ทดสอบ
- ไม่มีเครื่องมือ Go 1.27 ในเครื่องที่ Claude ใช้ → ตรวจ `admin.go` ด้วย gofmt + vet กับ stub ของ mongo-driver (ผ่าน) · หน้าเว็บทดสอบกับข้อมูลจำลอง (ล็อกอินผิด/ถูก · กรอง · แผงผู้เล่น) **ยังไม่ได้รันกับ Mongo จริง** → ทีม backend รัน `go build ./...` + เปิด `/admin` กับ dev database ก่อน merge
- hurl: `GET /admin/api/summary` ไม่มี header → 401 · ADMIN_KEY ว่าง → 503

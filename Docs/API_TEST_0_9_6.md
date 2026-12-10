# ผลทดสอบ API backend — 0.9.6 · 10 ธ.ค. 2569

> อ่านคู่กับ `Docs/BACKEND_0_9_6.md` · `Docs/ADMIN_0_9_6.md` · `Docs/LOGIN_0_9_6.md` · Claude project doc `claude/HANDOFF_0_9_6.md`
> ทดสอบเฉพาะ API (ฝั่งเกมทีมเกมทดสอบเอง)

## 1. สรุป
- API ที่มีอยู่ใช้ได้ครบ: `api_test/*.hurl` ทั้ง 4 ไฟล์ผ่าน **31/31 request** กับ backend + MongoDB จริง ที่ commit `b845bac` (สาขา `Test/Beta_version1`)
- `go build` และ `go vet ./...` ไม่มี error
- ก่อน publish เวอร์ชันเว็บยังขาด: **CORS** · **`/register` รับ `user_id`** · จำกัดอัตรา · `GAME_TOKEN` (ข้อ 5)

## 2. สภาพแวดล้อม
| ส่วน | ค่าที่ใช้ |
|---|---|
| โค้ด | `b845bac` · ไม่มีไฟล์ค้างแก้ |
| Go | 1.27.4 (ตาม `go.mod`) |
| MongoDB | 8.0 ในเครื่อง `127.0.0.1:27017` · ฐานว่างตอนเริ่ม |
| เซิร์ฟเวอร์ | `MONGODB_URI=mongodb://127.0.0.1:27017` · `ADMIN_KEY=test-admin-key` · พอร์ต 8081 |
| Hurl | 8.1.0 |

## 3. ผล hurl รายไฟล์ (ผ่านทั้งหมด · 31 request ใน 44 ms)
| ไฟล์ | request | สิ่งที่ครอบคลุม |
|---|---|---|
| `register.hurl` | 5 | สมัครใหม่ 201 · id ซ้ำ 201 · id ไม่ใช่ UUID 400 · ไม่ยินยอม 400 · JSON พัง 400 |
| `log.hurl` | 17 | ชุด 2 แถว · เวลาเดียวกัน · 50 แถว (inserted 50) · 51 แถว 400 · events ว่าง · platform ผิด · version ว่าง · timestamp ไม่มี timezone / ไม่ใช่วันที่ / หาย 400 · id ผิด · JSON พัง · ยังไม่ register 404 · mac / linux / อีกเครื่อง |
| `save_data.hurl` | 5 | GET 404 → POST 201 → GET 200 → POST ค่าใหม่ 201 → GET 200 ได้ค่าใหม่ |
| `admin.hurl` | 4 | `/admin` 200 HTML · summary ไม่มี key 401 · มี key 200 · player ไม่มี 404 |

`log.hurl` ฉบับที่ใช้ `timestamp` RFC 3339 ผ่านกับ Mongo จริงแล้ว (BACKEND_0_9_6 ข้อ 6 ยังเขียนว่ายังไม่ได้รันซ้ำ)

## 4. ทดสอบเพิ่มนอก hurl (curl)
| เคส | คาดหวัง | ได้จริง | ผล |
|---|---|---|---|
| `OPTIONS /register` จาก `https://html-classic.itch.zone` | 2xx + header CORS | `405` ไม่มี `Access-Control-*` | ❌ |
| `/register` body ใหม่ของเกม (`user_id` `BCK-TEST1` · `generated` · `dev`) | 201 + `player_id` | 201 `{"msg":"ok"}` ไม่มี `player_id` · ไม่เก็บ `user_id` (แอดมินเห็นค่าว่าง) | ❌ |
| `user_id` เดิม · `player_id` ใหม่ · `generated=false` | 200 + `player_id` เจ้าของเดิม | 201 (กลายเป็นผู้เล่นใหม่) | ❌ |
| `user_id` ยาว 26 ตัว | 400 | 201 | ❌ |
| `/log` body เกิน 256 KB | 400 | 400 `request body too large` | ✅ |
| `/save` body เกิน 2 MB | 400 | 400 `must not exceed 2 MB` | ✅ |
| `/save` `saved_at` = `yesterday` | 400 | 400 `Parse time error` | ✅ |
| `/save/not-uuid` | 400 | 400 | ✅ |
| `/admin/api/summary` key ผิด | 401 | 401 | ✅ |
| route ไม่มี · method ผิด | 404 · 405 | 404 · 405 | ✅ |
| `/log` ส่งคีย์ `ch` แทน `chapter` | ข้ามเงียบ (ตามเอกสาร) | 201 · บทเป็น 0 | ตามที่ออกแบบ |
| `/health` 70 ครั้งติดกัน | 429 ถ้ามีจำกัดอัตรา | 200 ทั้ง 70 ครั้ง | ยังไม่มี |

เกมรับคำตอบ 201 ที่ไม่มี `player_id` ได้โดยไม่พัง (`PlayerProfile._on_register_done` ตั้ง `registered = true`) → ใช้งานบนเครื่องเดียวได้ตามปกติ

## 5. งานต่อ (เรียงตามความสำคัญ · โค้ดร่างอยู่ใน HANDOFF_0_9_6 ข้อ 2–5)
- [ ] **CORS** — `handler/cors.go` ตอบ `OPTIONS` + `Access-Control-Allow-Origin` จาก env `ALLOW_ORIGINS` (`https://html-classic.itch.zone` · ทดสอบในเครื่อง `http://localhost:8060`) · ไม่ทำ = เวอร์ชันเว็บส่ง log/save ไม่ได้เลย
- [ ] **`/register` รับ `user_id`** — เก็บ `user_id` `generated` `dev` · unique index แบบ partial · รหัสเดิมเครื่องอื่นตอบ 200 + `player_id` เดิม · สุ่มชนตอบ 409 · ยาวเกิน 20 ตอบ 400
- [ ] **เพิ่มเคสใน `register.hurl`** — 4 เคส ❌ ในข้อ 4 เพื่อรันซ้ำได้หลังแก้
- [ ] **จำกัดอัตรา** — เช่น 60 คำขอ/นาที/IP ตอบ 429 (เกมรอ 60 วิแล้วลองใหม่อยู่แล้ว) · อยู่หลัง proxy อ่าน IP จาก `X-Forwarded-For`
- [ ] **`GAME_TOKEN`** — ทำพร้อมฝั่งเกม (เกมยังไม่ส่ง header นี้ · บังคับก่อน = 401 ทั้งหมด)
- [ ] **ข้อความ error** — `/log` เกิน 256 KB ตอบ `JSON Error: jsontext: read error: ...` เปิดรายละเอียดภายใน · ควรเป็นข้อความสั้น (ไม่กระทบเกม)

## 6. วิธีรันซ้ำ
1. เปิด MongoDB ในเครื่อง · สร้าง `backend/.env` มี `MONGODB_URI=mongodb://127.0.0.1:27017` และ `ADMIN_KEY=test-admin-key`
2. ใน `backend/` รัน `go run .` (พอร์ต 8081)
3. อีกหน้าต่างรัน `hurl --test api_test/*.hurl` (Hurl 6.0+ เพราะใช้ `newUuid`) → ต้องได้ `Succeeded files: 4 (100.0%)`
4. เช็ก CORS: `curl -i -X OPTIONS http://localhost:8081/register -H "Origin: https://html-classic.itch.zone" -H "Access-Control-Request-Method: POST"` → ต้องได้ 2xx และมี `Access-Control-Allow-Origin`

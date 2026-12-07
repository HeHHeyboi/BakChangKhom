# หน้าเข้าเกม + ข้อตกลง `/register` + CORS (0.9.6 · 7 ธ.ค. 2569)

> ฝั่งเกมทำแล้วบนสาขา `Test/Beta_version1` (`PlayerProfile` · `LoginPanel` · เทสต์ `login_test`) · ฝั่ง backend ต้องแก้ตามข้อ 3–4
> อ่านคู่กับ `Docs/BACKEND_0_9_6.md` (สาขา `backend`)

## 1. ผู้เล่นเห็นอะไร
1. เปิดเกมครั้งแรก → **หน้าเข้าเกมขึ้นทับเมนูหลัก ปิดไม่ได้ (Esc ไม่ปิด) จนกว่าจะเลือก 1 ใน 3**
   - **สมัครผู้เล่นใหม่** → เกมสร้างรหัส `BCK-XXXXX` (5 ตัวจาก `23456789ABCDEFGHJKMNPQRSTUVWXYZ` · ไม่มี 0 O 1 I L) → หน้า "สมัครเรียบร้อย" โชว์รหัสตัวใหญ่ + ปุ่มคัดลอก + "เริ่มเล่น"
   - **มีรหัสผู้เล่นแล้ว** → พิมพ์รหัสที่เคยสมัคร หรือรหัสที่ทีมแจก (เช่น `S01`) · ตัวเล็ก/ใหญ่เหมือนกัน · 2–20 ตัว · ขึ้นต้น `G-` ไม่ได้
   - **เล่นแบบผู้เยี่ยมชม** → `G-XXXXXX` · ใช้ได้เครื่องนี้เครื่องเดียว
2. ช่องติ๊ก **ยินยอมส่งข้อมูลการเล่น** (ติ๊กไว้ให้) + ลิงก์ **อ่านนโยบายการเก็บข้อมูล** (`Assets/Text/privacy_th.txt`)
3. เมนูหลักมุมขวาบน: ป้าย `👤 BCK-AYGQE` + ปุ่ม "เปลี่ยน" (เปิดหน้าเดิมแบบมีปุ่มยกเลิก)

## 2. ข้อมูลที่เกมเก็บ (`user://player.cfg`)
| ค่า | ความหมาย |
|---|---|
| `user_id` | รหัสที่ผู้เล่นเห็น (`BCK-…` · `S01` · `G-…`) |
| `player_id` | UUID v4 ที่เกมสร้าง → ใช้กับ `/save/{id}` `/log/{id}` · รหัสเดิมบนเครื่องเดิม = UUID เดิม |
| `guest` · `consent` | ผู้เยี่ยมชม · ยินยอม |
| `generated` | รหัสนี้เกมสุ่มให้ตอนสมัคร (ใช้ตัดสินใจตอนได้ 409) |
| `registered` | backend รับ `/register` แล้ว (ส่งครั้งเดียว · ไม่สำเร็จ = ลองใหม่ตอนเปิดเกมครั้งหน้า) |

- `PlayerProfile.SERVER_URL` ยังว่าง = **ยังไม่ส่งอะไรออกนอกเครื่อง** · ใส่ URL https หลังขึ้นโฮสต์ · ทดสอบในเครื่องตั้ง env `BCK_SERVER=http://localhost:8081` ได้ (ไม่ใช้กับเวอร์ชันเว็บ)
- ไม่ยินยอม = ไม่เรียก backend เลย

## 3. ข้อตกลง `POST /register` (backend ต้องแก้ให้ตรง)
body ที่เกมส่ง:
```json
{ "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11", "user_id": "BCK-AYGQE", "generated": true,
  "guest": false, "platform": "web", "version": "0.9.6-beta1", "consent": true }
```
| กรณี | backend ทำ | ตอบ |
|---|---|---|
| `user_id` ยังไม่มีใน `players` | insert (เก็บ `user_id` เพิ่ม) | `201 {"msg":"ok","player_id":"<ที่ส่งมา>"}` |
| `user_id` มีแล้ว และ `generated = false` (เข้าด้วยรหัสเดิมจากเครื่องอื่น) | อัปเดต `last_seen` | `200 {"msg":"ok","player_id":"<UUID เดิมของรหัสนี้>"}` → **เกมเปลี่ยนไปใช้ UUID นี้** (คนเดียวกันทุกเครื่อง) |
| `user_id` มีแล้ว และ `generated = true` (สุ่มชนคนอื่น · โอกาสน้อยมาก) | ไม่เขียน | `409` → เกมสุ่มรหัสใหม่แล้วส่งอีกครั้ง |
| `player_id` เดิมเรียกซ้ำ | อัปเดต `last_seen` | `200`/`201` |

แก้ใน Go:
- `RegisterReqBody` + `Player`: เพิ่ม `UserId string \`json:"user_id" bson:"user_id"\`` และ `Generated bool \`json:"generated"\``
- index unique `{user_id}` (คู่กับ `{player_id}` ที่มีแล้ว) · หาผู้เล่นด้วย `user_id` ก่อน
- ตรวจ `user_id`: 2–20 ตัว · ไม่ว่าง (ไม่ต้องบังคับรูปแบบ BCK- เพราะทีมอาจแจกรหัสเอง)

> ไม่มีรหัสผ่าน: ใครรู้รหัสก็เข้าเป็นคนนั้นได้ → พอสำหรับงานวิจัย (ไม่มีข้อมูลส่วนตัวให้ขโมย) · ถ้าอยากกันเพิ่ม ใช้รหัสยาวขึ้นแทนการทำระบบรหัสผ่าน

## 4. CORS — ทำไมต้องมี และทำอย่างไร
เกมเวอร์ชันเว็บรันอยู่ที่ `https://html-classic.itch.zone` (หน้า itch ฝังเกมผ่าน iframe โดเมนนี้) แต่ backend อยู่อีกโดเมน → เบราว์เซอร์จะ **บล็อกคำตอบ** ถ้า backend ไม่บอกว่าอนุญาต · และคำขอ `POST` ที่เป็น JSON เบราว์เซอร์จะส่ง **`OPTIONS` (preflight) มาถามก่อน** · เวอร์ชัน Windows/Mac/Linux ไม่เกี่ยว (ไม่ใช่เบราว์เซอร์)

**ใส่ middleware ครอบ router ทั้งตัว** (`backend/handler/cors.go`):
```go
package handler

import (
	"net/http"
	"strings"
)

// CORS อนุญาตเฉพาะ origin ที่อยู่ในรายการ (ตั้งจาก env ALLOW_ORIGINS คั่นด้วย ,)
// เช่น ALLOW_ORIGINS=https://html-classic.itch.zone,http://localhost:8060
func CORS(next http.Handler, origins []string) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		origin := r.Header.Get("Origin")
		for _, o := range origins {
			if o == "*" || strings.EqualFold(o, origin) {
				w.Header().Set("Access-Control-Allow-Origin", origin)
				w.Header().Set("Vary", "Origin")
				w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
				w.Header().Set("Access-Control-Allow-Headers", "Content-Type, X-Game-Token")
				w.Header().Set("Access-Control-Max-Age", "86400")
				break
			}
		}
		if r.Method == http.MethodOptions { // preflight → ตอบเลย ไม่ต้องเข้า handler
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
```
ใน `main.go`:
```go
origins := strings.Split(GetEnvVar("ALLOW_ORIGINS"), ",")
StartServer(handler.CORS(router, origins))
```
- `OPTIONS` ต้องผ่าน middleware ก่อนถึง `ServeMux` (mux ที่ลงทะเบียนแค่ `POST /register` จะตอบ `OPTIONS` เป็น 405)
- อย่าใช้ `*` ตอนขึ้นจริงถ้าไม่จำเป็น · ทดสอบเว็บในเครื่องด้วย Godot "Run in Browser" = `http://localhost:8060`
- ตรวจ: `curl -i -X OPTIONS <url>/register -H "Origin: https://html-classic.itch.zone" -H "Access-Control-Request-Method: POST" -H "Access-Control-Request-Headers: content-type"` ต้องได้ `204` + `Access-Control-Allow-Origin`
- เบราว์เซอร์บล็อก `http://` จากหน้า `https://` (mixed content) → backend ที่ใช้กับ itch ต้องเป็น **https**

## 5. นโยบายการเก็บข้อมูล
- ในเกม: `Assets/Text/privacy_th.txt` (หน้าเข้าเกม → ลิงก์) · ใช้ข้อความเดียวกันในหน้า itch ได้
- สรุป: เก็บเฉพาะรหัสผู้เล่น + ความก้าวหน้า + ผลการเล่น + เวอร์ชัน/แพลตฟอร์ม · ไม่เก็บชื่อจริง/ข้อมูลติดต่อ · ทีม + อาจารย์ที่ปรึกษาเห็นเท่านั้น · รายงานเป็นภาพรวม · ลบเมื่อจบโครงงาน · ไม่ยินยอมก็เล่นได้ · ถอนได้ที่ปุ่ม "เปลี่ยน" · ขอลบผ่านคอมเมนต์ itch
- **ต้องตกลงกับอาจารย์:** วันลบข้อมูลที่แน่นอน · ช่องทางติดต่อ (อีเมลทีม?) · ถ้าทดสอบกับนักเรียนอายุต่ำกว่า 18 ควรมีใบยินยอมผู้ปกครอง/โรงเรียนแยกจากในเกม

## 6. โหมดนักพัฒนา (เมนูดีบัก F1 · ปุ่มข้ามขั้น F2)
- เปิดได้เฉพาะ dev 2 คน: รันจาก Godot editor = เปิดเสมอ · เกมที่ export แล้ว = หน้าเข้าเกม → "มีรหัสผู้เล่นแล้ว" → พิมพ์รหัสนักพัฒนา (`DEV-XXXX-XXXX-XXXX`) → ปลดล็อกบนเครื่องนั้น (จำใน `user://player.cfg`)
- ในโค้ดเก็บแค่ `sha256("bck-dev:" + รหัส)` ใน `PlayerProfile.DEV_HASHES` · **รหัสจริงส่งให้ dev ทางแชต ห้าม commit**
- ปิดได้ที่เมนู F1 → "ปิดโหมดนักพัฒนาบนเครื่องนี้" · ป้ายผู้เล่นมี " · DEV" ต่อท้าย · `/register` ส่ง `dev: true` ให้แอดมินกรองข้อมูล dev ออก
- เปลี่ยน/เพิ่ม dev: สร้างรหัสใหม่ → คำนวณแฮช (`PlayerProfile.dev_hash_of(code)`) → แทนใน `DEV_HASHES`
- ข้อจำกัด: ใครแกะไฟล์เกมได้ก็แก้โค้ดเปิดเองได้ (เกมออฟไลน์ไม่มีทางกันได้ 100%) แต่กดเล่น ๆ หรือเดารหัสไม่ได้แล้ว

## 7. ยังไม่ทำ
- เซฟแยกตามผู้เล่น (สลับผู้เล่นบนเครื่องเดียวกัน ปุ่ม "เล่นต่อ" ยังเป็นเซฟเดิม)
- `OnlineLog` (ส่ง event ไป `/log`) · ส่งเซฟไป `/save`

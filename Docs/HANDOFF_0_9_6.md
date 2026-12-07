# ส่งต่องาน 0.9.6 — backend: `/register` รับ `user_id` (+ CORS · GAME_TOKEN · จำกัดอัตรา) (7 ธ.ค. 2569)

> อ่านคู่กับ `Docs/LOGIN_0_9_6.md` (ข้อ 3 ข้อตกลง `/register` · ข้อ 4 CORS) · `Docs/BACKEND_0_9_6.md` · `Docs/ADMIN_0_9_6.md`
> สาขา `Test/Beta_version1` merge `backend` แล้ว (5bd9e25) · ฝั่งเกมพร้อมแล้ว ไม่ต้องแก้ GDScript

## 1. สถานะตอนนี้
| ส่วน | สถานะ |
|---|---|
| `/health` · `/save/{id}` · `/log/{id}` | ✅ เพื่อนทำแล้ว (events: `timestamp` RFC 3339 → BSON date · `chapter` · `day` · body ≤ 256 KB) |
| `/admin` (หน้าสรุปผลแอดมิน) | ✅ `backend/admin/` · env `ADMIN_KEY` · อ่าน platform/version จาก event ล่าสุด |
| `/register` รับ `user_id` | ❌ **งานหลักของ handoff นี้** (ข้อ 2) |
| CORS | ❌ ต้องมีก่อน publish เวอร์ชันเว็บ (ข้อ 3) |
| `GAME_TOKEN` · จำกัดอัตรา | ❌ (ข้อ 4–5) |
| ขึ้นโฮสต์ https + Atlas · ใส่ `PlayerProfile.SERVER_URL` | ❌ ทำหลังข้อ 2–3 |

## 2. งานหลัก: `/register` รับ `user_id`
**ทำไม:** ผู้เล่นเห็นรหัส `BCK-XXXXX` / `S01` / `G-XXXXXX` (user_id) แต่ backend รู้จักแค่ `player_id` (UUID ที่เกมสุ่มต่อเครื่อง) → ตอนนี้เอารหัสเดิมไปเข้าเครื่องอื่น = กลายเป็นผู้เล่นใหม่ · หน้าแอดมินก็ไม่เห็นรหัสที่ผู้เล่นเห็น

**body ที่เกมส่งอยู่แล้ว** (`Scripts/Core/player_profile.gd` → `register_body()`):
```json
{ "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11", "user_id": "BCK-AYGQE",
  "generated": true, "guest": false, "consent": true, "dev": false }
```
- `generated` = true เมื่อเกมสุ่มรหัสให้ตอนกด "สมัครผู้เล่นใหม่" · false = ผู้เล่นพิมพ์รหัสที่มีอยู่แล้ว (หรือผู้เยี่ยมชม)
- `dev` = เครื่องนักพัฒนา (เก็บไว้ให้แอดมินกรองออก)

**สิ่งที่เกมคาดหวังจากคำตอบ** (`_on_register_done` ใน `player_profile.gd` · ทำไว้แล้ว):
| กรณี | backend ทำ | ตอบ | เกมทำ |
|---|---|---|---|
| `user_id` ยังไม่มีใน `players` | upsert ตาม `player_id` + เก็บ `user_id` (`$setOnInsert`) | `201 {"msg":"ok","player_id":"<ที่ส่งมา>"}` | registered = true |
| `user_id` มีแล้ว · `player_id` เดียวกัน | อัปเดต `last_seen` | `200/201` + `player_id` เดิม | registered = true |
| `user_id` มีแล้ว · `player_id` ต่าง · `generated = false` (เข้าจากเครื่องอื่น) | อัปเดต `last_seen` ของเจ้าของเดิม · **ไม่สร้างใหม่** | `200 {"msg":"ok","player_id":"<UUID ของเจ้าของรหัส>"}` | **เปลี่ยนมาใช้ UUID นี้** (เซฟ/log ต่อจากเดิม) |
| `user_id` มีแล้ว · `player_id` ต่าง · `generated = true` (สุ่มชน · โอกาสน้อยมาก) | ไม่เขียน | `409` | สุ่มรหัสใหม่แล้วส่งอีกครั้ง |
| `user_id` ว่าง (เกมเวอร์ชันเก่า) | ทำแบบเดิม | `201` | — |

**แก้ใน Go (ร่าง):**
1. `crud/players_dto.go`
   ```go
   type Player struct {
       PlayerId  string    `bson:"player_id" json:"player_id"`
       UserId    string    `bson:"user_id,omitempty" json:"user_id"`
       Guest     bool      `bson:"guest" json:"guest"`
       Dev       bool      `bson:"dev" json:"dev"`
       FirstSeen time.Time `bson:"first_seen" json:"first_seen"`
       LastSeen  time.Time `bson:"last_seen" json:"last_seen"`
       Consent   bool      `bson:"consent" json:"consent"`
   }
   type RegisterReqBody struct {
       PlayerId  string `json:"player_id"`
       UserId    string `json:"user_id"`
       Generated bool   `json:"generated"`
       Guest     bool   `json:"guest"`
       Dev       bool   `json:"dev"`
       Consent   bool   `json:"consent"`
   }
   ```
2. `crud/players.go` → `Register()`: เพิ่ม index unique ที่ `user_id` แบบ partial (เอกสารเก่าไม่มีฟิลด์นี้)
   ```go
   p.coll.Indexes().CreateOne(p.ctx, mongo.IndexModel{
       Keys: bson.D{{Key: "user_id", Value: 1}},
       Options: options.Index().SetUnique(true).SetName("user_id_unique").
           SetPartialFilterExpression(bson.D{{Key: "user_id", Value: bson.D{{Key: "$type", Value: "string"}}}}),
   })
   ```
3. `crud/players.go` → `register()`: หลังเช็ก consent · ก่อน upsert
   ```go
   if len(body.UserId) > 20 { /* 400 */ }
   if body.UserId != "" {
       var owner Player
       err := p.coll.FindOne(p.ctx, bson.D{{Key: "user_id", Value: body.UserId}}).Decode(&owner)
       switch {
       case err == nil && owner.PlayerId != body.PlayerId:
           if body.Generated { writeErrorResponse(w, http.StatusConflict, "user_id already taken"); return }
           p.coll.UpdateOne(p.ctx, bson.D{{Key: "player_id", Value: owner.PlayerId}},
               bson.D{{Key: "$set", Value: bson.D{{Key: "last_seen", Value: time.Now()}}}})
           writeJSONResponse(w, http.StatusOK, M{"msg": "ok", "player_id": owner.PlayerId})
           return
       case err != nil && !errors.Is(err, mongo.ErrNoDocuments):
           /* 500 */
       }
   }
   // upsert เดิม + ใส่ UserId/Dev ใน player ($setOnInsert) · ถ้าเอกสารเดิมไม่มี user_id ให้ $set user_id ด้วย
   writeJSONResponse(w, http.StatusCreated, M{"msg": "ok", "player_id": body.PlayerId})
   ```
4. **ทดสอบ** (เพิ่มใน `api_test/register.hurl`): สมัครใหม่ → 201 + player_id · รหัสเดิม player_id ใหม่ generated=false → 200 + player_id เดิม · generated=true ชน → 409 · user_id ยาวเกิน 20 → 400
5. หน้าแอดมินใช้ `players.user_id` อยู่แล้ว (`backend/admin/admin.go` `playerDoc.UserId`) · ไม่ต้องแก้ · ถ้าเพิ่ม `dev` แล้วอยากกรองออก → เพิ่ม `Dev` ใน `playerDoc` แล้วข้ามตอนนับ `totals`

## 3. CORS (ก่อน publish เว็บ)
- เกมบน itch รันจาก `https://html-classic.itch.zone` · `POST` JSON มี preflight `OPTIONS` → ไม่มี CORS = เบราว์เซอร์บล็อก (Windows/Mac ไม่เกี่ยว)
- โค้ดพร้อมใช้: `Docs/LOGIN_0_9_6.md` ข้อ 4 (`handler/cors.go` + `StartServer(handler.CORS(router, strings.Split(GetEnvVar("ALLOW_ORIGINS"), ",")))`)
- env: `ALLOW_ORIGINS=https://html-classic.itch.zone` · ทดสอบเว็บในเครื่อง (Godot Run in Browser) เพิ่ม `http://localhost:8060`
- ใส่ `X-Game-Token` ใน `Access-Control-Allow-Headers` ด้วยถ้าทำข้อ 4

## 4. GAME_TOKEN
- เกม**ยังไม่ส่ง** header นี้ → ถ้า backend บังคับก่อน เกมจะโดน 401 ทั้งหมด
- ทำพร้อมกัน: backend เช็ก `X-Game-Token == GetEnvVar("GAME_TOKEN")` (ว่าง = ไม่เช็ก) · ฝั่งเกมเพิ่ม header ใน `player_profile.gd` (`register()`) และ `online_log.gd` (`flush()`) → บอกทีมเกม
- token ฝังในเกม = ใครแกะเกมก็เห็น · กันแค่สแปมทั่วไป

## 5. จำกัดอัตรา
- ต่อ IP (หรือ player_id) เช่น 60 คำขอ/นาที → `429`
- เกมรับมือแล้ว: ไม่ใช่ 2xx/400/404 = รอ 60 วิแล้วลองใหม่ ไม่ทิ้งคิว (`online_log.gd` `_on_done`)
- โฮสต์บางเจ้าอยู่หลัง proxy → IP จริงอยู่ใน `X-Forwarded-For`

## 6. ขึ้นใช้จริง (หลังข้อ 2–3)
1. MongoDB Atlas M0 · user สำหรับเซิร์ฟเวอร์ (readWrite) · user ให้อาจารย์ (read)
2. โฮสต์ https (Render / Railway / Fly.io) · env `MONGODB_URI` `ADMIN_KEY` `ALLOW_ORIGINS` (`GAME_TOKEN`) · `PORT` โฮสต์ใส่ให้
3. ส่ง URL ให้ทีมเกมใส่ `PlayerProfile.SERVER_URL` (`Scripts/Core/player_profile.gd`) → export ใหม่
4. ทดสอบ: hurl ทั้งชุดกับ URL จริง → เล่นเวอร์ชันเว็บบน itch (draft) 1 วัน → เปิด `/admin` ต้องเห็นผู้เล่น + event

## 7. ทดสอบฝั่งเกมกับ backend ในเครื่อง
- `BCK_SERVER=http://localhost:8081 godot --path .` (desktop เท่านั้น) → เกมยิงจริงไปเครื่องตัวเอง
- เทสต์อัตโนมัติ: `Test/online_log_test.tscn` (ใช้ `Tools/mock_backend.py` หรือ backend จริงก็ได้)

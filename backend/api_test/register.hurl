# รัน: hurl --test api_test/register.hurl
# player_id สุ่มใหม่ทุกรอบ (newUuid) → ทุกรอบครั้งแรกคือ insert ใหม่จริง · ครั้งที่สองของรอบเดียวกันคือ id ซ้ำ
# ครั้งแรก → 201 insert ใหม่
POST http://localhost:8081/register
[Options]
variable: player_id={{newUuid}}
output: -
```json
{
  "player_id": "{{player_id}}",
  "guest": false,
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id เดิมอีกครั้ง → 201 (เรียกซ้ำปลอดภัย · ไม่สร้างใหม่ · ไม่แก้ document เดิม · ไม่ชน unique index · last_seen อัปเดตจาก /log)
POST http://localhost:8081/register
[Options]
output: -
```json
{
  "player_id": "{{player_id}}",
  "guest": false,
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id ไม่ใช่ UUID → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "S01", "guest": false, "consent": true }
```
HTTP 400

# ไม่ยินยอม → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "{{player_id}}", "guest": true, "consent": false }
```
HTTP 400

# JSON พัง → 400
POST http://localhost:8081/register
[Options]
output: -
```
not json
```
HTTP 400

# ครั้งแรก → 201 insert ใหม่ (รันซ้ำได้ → 201 เหมือนกัน แต่ไม่เขียนอะไร)
POST http://localhost:8081/register
[Options]
output: -
```json
{
  "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11",
  "guest": false,
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id เดิมอีกครั้ง → 201 (ไม่สร้างใหม่ · ไม่แก้ document เดิม · ไม่ชน unique index · last_seen อัปเดตจาก /log)
POST http://localhost:8081/register
[Options]
output: -
```json
{
  "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11",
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
{ "player_id": "7c1d3a6f-4b7e-4c64-8b54-1e8f5b3a2d22", "guest": true, "consent": false }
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

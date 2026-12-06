# ครั้งแรก → 201 insert ใหม่ (รันซ้ำได้ → 201 เหมือนกัน แต่เป็นแค่อัปเดต last_seen)
POST http://localhost:8081/register
[Options]
output: -
```json
{
  "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11",
  "guest": false,
  "platform": "web",
  "version": "0.9.6-beta1",
  "consent": true
}
```
HTTP 201
[Asserts]
jsonpath "$.msg" == "ok"

# id เดิมอีกครั้ง → 201 (ไม่สร้างใหม่ · อัปเดตเฉพาะ last_seen · ไม่ชน unique index)
POST http://localhost:8081/register
[Options]
output: -
delay: 3s
```json
{
  "player_id": "5b0c2f5e-3a6d-4b53-9a43-0d7e4a2f1c11",
  "guest": false,
  "platform": "web",
  "version": "0.9.6-beta1",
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
{ "player_id": "S01", "guest": false, "platform": "web", "version": "0.9.6-beta1", "consent": true }
```
HTTP 400

# platform ไม่รู้จัก → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "7c1d3a6f-4b7e-4c64-8b54-1e8f5b3a2d22", "guest": true, "platform": "ps5", "version": "0.9.6-beta1", "consent": true }
```
HTTP 400

# ไม่ยินยอม → 400
POST http://localhost:8081/register
[Options]
output: -
```json
{ "player_id": "7c1d3a6f-4b7e-4c64-8b54-1e8f5b3a2d22", "guest": true, "platform": "web", "version": "0.9.6-beta1", "consent": false }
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

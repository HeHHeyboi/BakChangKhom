# ตั้ง ADMIN_KEY=test-admin-key ใน .env ก่อนรัน
GET http://localhost:8081/admin
HTTP 200
[Asserts]
header "Content-Type" contains "text/html"

GET http://localhost:8081/admin/api/summary
HTTP 401

GET http://localhost:8081/admin/api/summary
X-Admin-Key: test-admin-key
HTTP 200
[Asserts]
jsonpath "$.totals" exists
jsonpath "$.players" exists

GET http://localhost:8081/admin/api/player/not-a-player
X-Admin-Key: test-admin-key
HTTP 404

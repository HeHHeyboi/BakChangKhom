package crud

import "time"

var platform = []string{"web", "windows", "linux", "mac"}

type Event struct {
	PlayerId   string    `bson:"player_id"`
	SessionId  string    `bson:"session_id"`
	Version    string    `bson:"version"`  // เวอร์ชันเกม เช่น "0.9.6-beta1" (จาก body ของ /log)
	Platform   string    `bson:"platform"` // web · windows · linux · mac (จาก body ของ /log)
	File       string    `bson:"file"`
	Timestamp  time.Time `bson:"timestamp"` // เวลาที่เกิด event (parse จาก RFC 3339 → BSON date)
	Data       any       `bson:"data"`
	ReceivedAt time.Time `bson:"received_at"`
	Chapter    int       `bson:"chapter"`
	Day        int       `bson:"day"`
}

type EventData struct {
	File      string `json:"file"`
	Timestamp string `json:"timestamp"`
	Chapter   int    `json:"chapter"`
	Day       int    `json:"day"`
	Data      any    `json:"data"`
}

type EventReq struct {
	SessionId string      `json:"session_id"`
	Version   string      `json:"version"`
	Platform  string      `json:"platform"`
	Events    []EventData `json:"events"`
}

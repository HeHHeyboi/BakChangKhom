package crud

import (
	"time"
)

// NOTE: เก็บลง collection `players` (1 document = ผู้เล่น 1 คน)
type Player struct {
	PlayerId  string    `bson:"player_id" json:"player_id"`
	Guest     bool      `bson:"guest" json:"guest"`
	FirstSeen time.Time `bson:"first_seen" json:"first_seen"`
	LastSeen  time.Time `bson:"last_seen" json:"last_seen"`
	Platform  string    `bson:"platform" json:"platform"`
	Version   string    `bson:"version" json:"version"` // เวอร์ชันเกม เช่น "0.9.6-beta1"
	Consent   bool      `bson:"consent" json:"consent"`
}

// NOTE: Request Struct
type RegisterReqBody struct {
	PlayerId string `json:"player_id"`
	Guest    bool   `json:"guest"`
	Platform string `json:"platform"`
	Version  string `json:"version"`
	Consent  bool   `json:"consent"`
}

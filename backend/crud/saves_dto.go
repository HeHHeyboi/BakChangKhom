package crud

import (
	"time"
	"uuid"
)

type Save struct {
	PlayerId    uuid.UUID   `bson:"playuer_id" json:"player_id"`
	SearchField SearchField `bson:"search_field" json:"search_field"`
	Raw         string      `bson:"raw" json:"raw"`
	UpdateAt    time.Time   `bson:"update_at" json:"update_at"`
}

type SearchField struct {
	Version    int       `bson:"version" json:"version"`
	Chapter    int       `bson:"chapter" json:"chapter"`
	Day        int       `bson:"day" json:"day"`
	SaveAt     time.Time `bson:"save_at" json:"save_at"`
	PlayTime   int       `bson:"play_time" json:"play_time"`
	Ending     string    `bson:"ending" json:"ending"`
	Money      int       `bson:"money" json:"money"`
	Reputation int       `bson:"reputation" json:"reputation"`
	RankLevel  int       `bson:"rank_level" json:"rank_level"`
}

// NOTE: Request Struct
type SaveReqBody struct {
	Version int    `json:"version"`
	SavedAt string `json:"saved_at"`
	Game    struct {
		PlayTimeSec int    `json:"playtime_sec"`
		Ending      string `json:"ending"`
		Money       int    `json:"money"`
		Reputation  int    `json:"reputation"`
		RankLevel   int    `json:"rank_level"`
	} `json:"game"`
	Time struct {
		Shift  int `json:"shift"`
		Worked int `json:"worked"`
	} `json:"time"`
}

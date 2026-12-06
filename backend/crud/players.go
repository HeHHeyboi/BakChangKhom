package crud

import (
	"bak-chang-khom-backend/handler"
	"context"
	"encoding/json/v2"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"slices"
	"time"
	"uuid"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

const limitRegisterBody = 4 * 1024 // NOTE: 4 KB (body มีไม่กี่ฟิลด์)

var platforms = []string{"web", "windows", "linux", "mac"}

type PlayerCRUD struct {
	coll *mongo.Collection
	ctx  context.Context
}

func NewPlayerData(coll *mongo.Collection, ctx context.Context) PlayerCRUD {
	return PlayerCRUD{
		coll: coll,
		ctx:  ctx,
	}
}

func (p PlayerCRUD) Register(router *handler.Router) {
	fmt.Println("--- players Index ---")
	name, err := p.coll.Indexes().CreateOne(p.ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "player_id", Value: 1}},
		Options: options.Index().SetUnique(true).SetName("player_id_unique"),
	})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		panic("Register Error")
	}
	fmt.Println(name)

	router.POST("/register", p.register)
}

// register ลงทะเบียนผู้เล่นใหม่ · เกมเรียกครั้งเดียวตอนที่ผู้เล่นได้ player_id ครั้งแรก
// (id ซ้ำ = 409 · เกมถือว่าลงทะเบียนแล้ว ไม่ต้องเรียกอีก)
func (p PlayerCRUD) register(w http.ResponseWriter, req *http.Request) {
	req.Body = http.MaxBytesReader(w, req.Body, limitRegisterBody)

	data, err := io.ReadAll(req.Body)
	var tooBig *http.MaxBytesError
	switch {
	case errors.As(err, &tooBig):
		writeErrorResponse(w, http.StatusBadRequest, "the request's body must not exceed 4 KB")
		return
	case err != nil:
		writeErrorResponse(w, http.StatusBadRequest, "Read body error: "+err.Error())
		return
	}

	var body RegisterReqBody
	if err := json.Unmarshal(data, &body); err != nil {
		writeErrorResponse(w, http.StatusBadRequest, "JSON Error: "+err.Error())
		return
	}

	if _, err := uuid.Parse(body.PlayerId); err != nil {
		writeErrorResponse(w, http.StatusBadRequest, "Invalid uuid: 'player_id' must be UUID")
		return
	}
	if !slices.Contains(platforms, body.Platform) {
		writeErrorResponse(w, http.StatusBadRequest, "Invalid platform: "+body.Platform)
		return
	}
	if body.Version == "" {
		writeErrorResponse(w, http.StatusBadRequest, "Request Error: expected game version")
		return
	}
	// NOTE: ไม่ยินยอม = เก็บในเครื่องอย่างเดียว ไม่ควรส่งมา → ไม่เก็บข้อมูล
	if !body.Consent {
		writeErrorResponse(w, http.StatusBadRequest, "Request Error: consent is required")
		return
	}

	filter := bson.D{{Key: "player_id", Value: body.PlayerId}}
	var player Player
	result := p.coll.FindOne(p.ctx, filter)
	switch err := result.Err(); err {
	case mongo.ErrNoDocuments:
		now := time.Now()
		player := Player{
			PlayerId:  body.PlayerId,
			Guest:     body.Guest,
			FirstSeen: now,
			LastSeen:  now,
			Platform:  body.Platform,
			Version:   body.Version,
			Consent:   body.Consent,
		}
		_, err := p.coll.InsertOne(p.ctx, player)
		if err != nil {
			writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
			return
		}
	case nil:
		err := result.Decode(&player)
		if err != nil {
			writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
			return
		}

		player.LastSeen = time.Now()
		_, err = p.coll.ReplaceOne(p.ctx, filter, player)
		if err != nil {
			writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
			return
		}
	default:
		writeErrorResponse(w, http.StatusInternalServerError, "Player Collection Error: "+err.Error())
		return
	}

	writeJSONResponse(w, http.StatusCreated, M{"msg": "ok"})
}

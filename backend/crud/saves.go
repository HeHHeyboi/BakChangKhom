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
	"time"
	"uuid"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var limixBody = 2048 * 1_000 // NOTE: 2 MB

type SaveCRUD struct {
	coll *mongo.Collection
	ctx  context.Context
}

func NewSaveData(coll *mongo.Collection, ctx context.Context) SaveCRUD {
	return SaveCRUD{
		coll: coll,
		ctx:  ctx,
	}
}

func (s SaveCRUD) Register(router *handler.Router) {
	fmt.Println("--- saves Index ---")
	has_error := false
	name, err := s.coll.Indexes().CreateOne(s.ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "player_id", Value: 1}},
		Options: options.Index().SetUnique(true).SetName("player_id_unique"),
	})
	if err != nil {
		has_error = true
		fmt.Fprintln(os.Stderr, err)
	} else {
		fmt.Println(name)
	}

	if has_error {
		panic("Register Error")
	}
	router.GET("/save/{id}", s.get)
	router.POST("/save/{id}", s.set)
}

func (s SaveCRUD) get(w http.ResponseWriter, req *http.Request) {
	var err error
	id := req.PathValue("id")
	if id == "" {
		msg := "Request Error: expected player id"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	_, err = uuid.Parse(id)
	if err != nil {
		msg := "Invalid uuid: 'id' must be UUID\n"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	result := s.coll.FindOne(s.ctx, bson.D{{Key: "player_id", Value: id}})
	switch err := result.Err(); {
	case errors.Is(err, mongo.ErrNoDocuments):
		msg := "Can't find user data with id " + id
		writeErrorResponse(w, http.StatusNotFound, msg)
		return
	case err != nil:
		msg := "Save Collection Error: " + err.Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	var save Save
	if err := result.Decode(&save); err != nil {
		msg := "Decode save error: " + err.Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	writeRawJSONResponse(w, http.StatusOK, save.Raw)
}

func (s SaveCRUD) set(w http.ResponseWriter, req *http.Request) {
	id := req.PathValue("id")
	if id == "" {
		msg := "Request Error: expected player id"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	req.Body = http.MaxBytesReader(w, req.Body, int64(limixBody))

	data, err := io.ReadAll(req.Body)
	var tooBig *http.MaxBytesError
	switch {
	case errors.As(err, &tooBig):
		msg := "the request's body must not exceed 2 MB"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	case err != nil:
		writeResponse(w, http.StatusBadRequest, "Read body error: "+err.Error())
		return
	}

	raw_save := string(data)
	var save_req SaveReqBody
	if err := json.Unmarshal(data, &save_req); err != nil {
		msg := "JSON Error: " + err.Error()
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	_, err = uuid.Parse(id)
	if err != nil {
		msg := "Invalid uuid: 'id' must be UUID\n"
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	saved_at, err := time.Parse(time.RFC3339, save_req.SavedAt)
	if err != nil {
		msg := "Parse time error: " + save_req.SavedAt
		writeErrorResponse(w, http.StatusBadRequest, msg)
		return
	}

	save := Save{
		PlayerId: id,
		SearchField: SearchField{
			Version:    save_req.Version,
			Chapter:    (save_req.Time.Shift-1)/4 + 1,
			Day:        (save_req.Time.Shift-1)%4 + 1,
			SaveAt:     saved_at,
			PlayTime:   save_req.Game.PlayTimeSec,
			Ending:     save_req.Game.Ending,
			Money:      save_req.Game.Money,
			Reputation: save_req.Game.Reputation,
			RankLevel:  save_req.Game.RankLevel,
		},
		Raw:      raw_save,
		UpdateAt: time.Now(),
	}

	options := options.FindOneAndReplace().SetUpsert(true)
	result := s.coll.FindOneAndReplace(s.ctx, bson.D{{Key: "player_id", Value: id}}, save, options)
	if result.Err() != nil && result.Err() != mongo.ErrNoDocuments {
		msg := "Save Collection Error: " + result.Err().Error()
		writeErrorResponse(w, http.StatusInternalServerError, msg)
		return
	}

	writeJSONResponse(w, http.StatusCreated, M{"msg": "ok"})
}

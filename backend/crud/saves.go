package crud

import (
	"bak-chang-khom-backend/handler"
	"context"
	"encoding/json/v2"
	"fmt"
	"io"
	"net/http"

	"go.mongodb.org/mongo-driver/v2/mongo"
)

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
	router.GET("/save/{id}", s.get)
	router.POST("/save/{id}", s.set)
}

func (s SaveCRUD) get(w http.ResponseWriter, req *http.Request) {
	id := req.PathValue("id")
	if id == "" {
		writeResponse(w, http.StatusBadRequest, "Request Error: expected player id")
		return
	}
	w.WriteHeader(http.StatusOK)
	fmt.Fprintf(w, "request: %s\n", id)
}

func (s SaveCRUD) set(w http.ResponseWriter, req *http.Request) {
	id := req.PathValue("id")
	if id == "" {
		msg := "Request Error: expected player id"
		fmt.Println(msg)
		writeResponse(w, http.StatusBadRequest, msg)
		return
	}
	body, err := io.ReadAll(req.Body)
	if err != nil {
		writeResponse(w, http.StatusBadRequest, "Read body error: "+err.Error())
		return
	}
	raw_save := string(body)
	fmt.Println(raw_save, len(raw_save))
	var save SaveReqBody
	if err := json.Unmarshal(body, &save); err != nil {
		msg := "JSON Error: " + err.Error()
		fmt.Println(msg)
		writeResponse(w, http.StatusBadRequest, msg)
		return
	}

	w.WriteHeader(http.StatusCreated)
	fmt.Printf("%#v\n", save)
}

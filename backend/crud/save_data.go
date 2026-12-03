package crud

import (
	"bak-chang-khom-backend/handler"
	"encoding/json/v2"
	"fmt"
	"net/http"

	"go.mongodb.org/mongo-driver/v2/mongo"
)

type SaveData struct {
	coll *mongo.Collection
}

func NewSaveData(coll *mongo.Collection) SaveData {
	return SaveData{
		coll: coll,
	}
}

func (s SaveData) Register(router *handler.Router) {
	router.GET("/save/{id}", s.get)
	router.POST("/save/{id}", s.set)
}

func (s SaveData) get(w http.ResponseWriter, req *http.Request) {
	id := req.PathValue("id")
	w.WriteHeader(http.StatusOK)
	fmt.Fprintf(w, "request: %s\n", id)
}

func (s SaveData) set(w http.ResponseWriter, req *http.Request) {
	var saveInfo SaveInfo
	if err := json.UnmarshalRead(req.Body, &saveInfo); err != nil {
		fmt.Fprintf(w, "Can't read json body: %v", err)
		w.WriteHeader(http.StatusBadRequest)
		return
	}

	fmt.Printf("%#v\n", saveInfo)
	w.WriteHeader(http.StatusOK)
}

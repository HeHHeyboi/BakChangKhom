package handler

import (
	"net/http"

	"go.mongodb.org/mongo-driver/v2/mongo"
)

type Handler struct {
	Mux       *http.ServeMux
	SaveDatas *mongo.Collection
}

func NewHandler() Handler {
	return Handler{
		Mux: http.NewServeMux(),
	}
}
